import AppKit
import SwiftUI

/// Borderless windows refuse key status by default; allow it so the
/// overlay receives keyboard focus instead of the app underneath.
final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Everything that enforces a break, in one place:
/// overlay windows on every display, strict-mode presentation options,
/// keyboard/mouse blocking (InputLock), and the optional screen lock.
/// BreakTimer decides *when*; this class decides *how*.
@MainActor
final class EnforcementService {
    private var windows: [NSWindow] = []
    private weak var timer: BreakTimer?
    private let watchdog = BreakWatchdog()
    private var strict = false
    private var previousApp: NSRunningApplication?
    private var localObservers: [NSObjectProtocol] = []
    private var distributedObservers: [NSObjectProtocol] = []
    private var terminateObserver: NSObjectProtocol?

    init() {
        // Cleanup: never leave an event tap running if the app quits mid-break.
        terminateObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated { InputLock.shared.stop() }
        }
    }

    // MARK: Begin / end a break

    func begin(timer: BreakTimer, duration: TimeInterval, strict: Bool, lockScreen: Bool) {
        self.timer = timer
        self.strict = strict
        watchdog.arm(after: duration + 10)
        buildWindows()

        // Remember who had focus, to hand it back when the break ends.
        let front = NSWorkspace.shared.frontmostApplication
        previousApp = front == .current ? nil : front

        // Bring our app to the front so the overlay gets keyboard focus.
        // Deprecated on macOS 14 but still the reliable way to take focus.
        NSApp.activate(ignoringOtherApps: true)

        if strict {
            // Hides Dock and menu bar, and blocks Cmd-Tab and Force Quit
            // (Cmd-Option-Esc) while we are frontmost. The other options
            // require .hideDock, or AppKit throws.
            NSApp.presentationOptions = [
                .hideDock,
                .hideMenuBar,
                .disableProcessSwitching,
                .disableForceQuit,
                .disableHideApplication,
            ]
            // Returns false (overlay-only) if Accessibility is not granted.
            InputLock.shared.start()
        }

        observeScreensAndLock()

        if lockScreen {
            ScreenLocker.lockNow()
        }
    }

    func end() {
        watchdog.disarm()
        InputLock.shared.stop()
        localObservers.forEach { NotificationCenter.default.removeObserver($0) }
        distributedObservers.forEach { DistributedNotificationCenter.default().removeObserver($0) }
        localObservers.removeAll()
        distributedObservers.removeAll()
        closeWindows()
        NSApp.presentationOptions = []
        strict = false

        // Otherwise typing would go nowhere until the user clicks a window.
        if NSApp.isActive, let previousApp, !previousApp.isTerminated {
            NSApp.yieldActivation(to: previousApp)
            previousApp.activate()
        }
        previousApp = nil
    }

    /// The Mac woke up mid-break.
    func resumeAfterWake(remaining: TimeInterval) {
        // The watchdog's clock paused during sleep, so set it again.
        watchdog.arm(after: remaining + 10)
        // Never block typing the password. Normally the screenIsLocked
        // observer already did this; re-check in case it was missed.
        // Unlocking turns the input lock back on.
        if ScreenLocker.isLocked {
            InputLock.shared.stop()
        }
    }

    // MARK: Observers

    private func observeScreensAndLock() {
        // Rebuild windows if a display is plugged in or removed mid-break.
        localObservers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.buildWindows() }
        })

        // Strict mode only hides the Dock and blocks Cmd-Tab and Force Quit
        // while we are frontmost, so take focus back if another app gets it.
        localObservers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.strict, !ScreenLocker.isLocked else { return }
                NSApp.activate(ignoringOtherApps: true)
            }
        })

        // Safety: release the input tap while the Mac is locked, so it can
        // never interfere with typing the password, and re-apply after unlock.
        let center = DistributedNotificationCenter.default()
        distributedObservers.append(center.addObserver(
            forName: Notification.Name("com.apple.screenIsLocked"),
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated { InputLock.shared.stop() }
        })
        distributedObservers.append(center.addObserver(
            forName: Notification.Name("com.apple.screenIsUnlocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.strict else { return }
                NSApp.activate(ignoringOtherApps: true)
                InputLock.shared.start()
            }
        })
    }

    // MARK: Overlay windows

    private func closeWindows() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
    }

    private func buildWindows() {
        guard let timer else { return }
        closeWindows()

        for screen in NSScreen.screens {
            let window = OverlayWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.isReleasedWhenClosed = false
            window.level = .screenSaver
            window.collectionBehavior = [
                .canJoinAllSpaces,
                .fullScreenAuxiliary,
                .stationary,
                .ignoresCycle,
            ]
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            // Without this, a break that ends while the display is off or locked
            // leaves the overlay up, waiting to animate out.
            window.animationBehavior = .none
            window.contentView = NSHostingView(
                rootView: BreakOverlayView().environmentObject(timer)
            )
            window.setFrame(screen.frame, display: true)

            if screen == NSScreen.main {
                window.makeKeyAndOrderFront(nil)
            } else {
                window.orderFrontRegardless()
            }
            windows.append(window)
        }
    }
}

/// Locks the Mac session, like Control-Command-Q.
enum ScreenLocker {
    static var isLocked: Bool {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return session?["CGSSessionScreenIsLocked"] as? Bool == true
    }

    static func lockNow() {
        // SACLockScreenImmediate is a private Apple function in login.framework.
        // Fine outside the App Store. [unsure: Apple could remove it in a future macOS]
        typealias LockFunction = @convention(c) () -> Int32
        let path = "/System/Library/PrivateFrameworks/login.framework/Versions/Current/login"
        if let handle = dlopen(path, RTLD_NOW),
           let symbol = dlsym(handle, "SACLockScreenImmediate") {
            let lock = unsafeBitCast(symbol, to: LockFunction.self)
            _ = lock()
            return
        }
        // Fallback: sleep the display. This locks only if the user has
        // "Require password immediately after screen saver/display off" set.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["displaysleepnow"]
        try? process.run()
    }
}
