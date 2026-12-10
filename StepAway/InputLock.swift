import AppKit

/// Blocks keyboard, mouse clicks, and scrolling system-wide during strict breaks,
/// using a CGEvent tap. Requires the Accessibility permission and an
/// unsandboxed app.
///
/// There is deliberately no unlock key combo. The lock is released when the
/// break ends, the screen locks, or the app exits (macOS removes a dead
/// process's tap). BreakWatchdog covers the app freezing.
/// The pointer can still move (macOS does not let a tap freeze it), but
/// clicks do nothing. Modifier keys pass through to avoid "stuck" keys.
@MainActor
final class InputLock {
    static let shared = InputLock()

    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    private init() {}

    // MARK: Permission

    static var hasPermission: Bool { AXIsProcessTrusted() }

    /// Shows the system prompt and opens the Accessibility settings pane.
    static func requestPermission() {
        // "AXTrustedCheckOptionPrompt" is the value of kAXTrustedCheckOptionPrompt.
        // Using the literal avoids a Swift 6 concurrency warning on the C global.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: Lock / unlock

    var isLocked: Bool { tap != nil }

    /// Starts blocking input. Returns false if permission is missing or the tap failed.
    @discardableResult
    func start() -> Bool {
        if tap != nil { return true }
        guard Self.hasPermission else { return false }

        let blocked: [CGEventType] = [
            .keyDown, .keyUp,
            .leftMouseDown, .leftMouseUp, .leftMouseDragged,
            .rightMouseDown, .rightMouseUp, .rightMouseDragged,
            .otherMouseDown, .otherMouseUp, .otherMouseDragged,
            .scrollWheel,
        ]
        let mask = blocked.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << CGEventMask($1.rawValue)) }

        guard let newTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: inputLockCallback,
            userInfo: nil
        ) else {
            return false
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, newTap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: newTap, enable: true)

        tap = newTap
        runLoopSource = source
        return true
    }

    func stop() {
        guard let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        CFMachPortInvalidate(tap)
        self.tap = nil
        runLoopSource = nil
    }

    // MARK: Called from the event tap callback (main run loop)

    /// macOS disables a tap if the callback is slow. Turn it back on.
    fileprivate func reenableIfNeeded() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
    }
}

/// C callback for the event tap. Runs on the main run loop because the
/// tap's source is added there. Return nil to swallow the event.
nonisolated private func inputLockCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        MainActor.assumeIsolated { InputLock.shared.reenableIfNeeded() }
        return Unmanaged.passUnretained(event)
    }

    return nil
}
