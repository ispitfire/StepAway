import Foundation

/// Failsafe: a break has no early exit, so a bug must never trap the user.
/// If a break is still running after its time is up (for example because the
/// app froze), this kills the app from a background thread. macOS then
/// removes the overlay, the input lock, and the Force Quit block.
nonisolated final class BreakWatchdog {
    private var source: DispatchSourceTimer?

    /// The clock pauses while the Mac sleeps and ignores clock changes.
    func arm(after seconds: TimeInterval) {
        disarm()
        let source = DispatchSource.makeTimerSource(queue: .global(qos: .userInteractive))
        source.schedule(deadline: .now() + seconds)
        // _exit, not exit: skips cleanup that could hang on a frozen main thread.
        source.setEventHandler { _exit(EXIT_FAILURE) }
        source.resume()
        self.source = source
    }

    func disarm() {
        source?.cancel()
        source = nil
    }
}
