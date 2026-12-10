import AppKit
import Combine

/// The three states of the break cycle.
enum TimerState: Equatable {
    case idle         // paused: the countdown is frozen
    case upcoming     // counting down to the next break
    case breakActive  // break in progress, overlay showing
}

/// The single observable timer model. Drives the menu bar, the settings
/// window, and the break overlay. Uses absolute end dates (not a
/// decrementing counter) so it stays correct even if ticks arrive late.
@MainActor
final class BreakTimer: ObservableObject {
    @Published private(set) var state: TimerState = .upcoming
    @Published private(set) var now = Date()
    @Published private(set) var currentBreakIsStrict = false

    private var phaseEnd = Date()
    private var breakStart = Date()
    private var idleRemaining: TimeInterval = 0
    private var ticker: Timer?
    private var wakeObserver: NSObjectProtocol?
    private let enforcement = EnforcementService()
    private let defaults = UserDefaults.standard

    init() {
        SettingsKey.registerDefaults()
        restartWork()
        startTicking()
        observeWake()
    }

    // MARK: Settings (read live from UserDefaults)

    private var workInterval: TimeInterval {
        TimeInterval(max(1, defaults.integer(forKey: SettingsKey.workMinutes))) * 60
    }

    private var breakLength: TimeInterval {
        TimeInterval(min(15, max(1, defaults.integer(forKey: SettingsKey.breakMinutes)))) * 60
    }

    private var skipDelay: TimeInterval {
        TimeInterval(max(0, defaults.integer(forKey: SettingsKey.skipDelaySeconds)))
    }

    var holdToSkip: Bool { defaults.bool(forKey: SettingsKey.holdToSkip) }

    // MARK: Derived state for the UI

    var remaining: TimeInterval {
        state == .idle ? idleRemaining : max(0, phaseEnd.timeIntervalSince(now))
    }

    var remainingText: String { formatClock(remaining) }

    /// Short text next to the menu bar icon.
    var menuBarText: String {
        switch state {
        case .upcoming: return remainingText
        case .idle: return "Paused"
        case .breakActive: return "Break \(remainingText)"
        }
    }

    /// Longer text at the top of the menu.
    var statusText: String {
        switch state {
        case .upcoming: return "Next break in \(remainingText)"
        case .idle: return "Paused (\(remainingText) left)"
        case .breakActive: return "On a break (\(remainingText) left)"
        }
    }

    /// Seconds until skipping unlocks. 0 means skip is available.
    var skipCountdown: Int {
        max(0, Int(breakStart.addingTimeInterval(skipDelay).timeIntervalSince(now).rounded(.up)))
    }

    var canSkip: Bool {
        state == .breakActive && !currentBreakIsStrict && skipCountdown == 0
    }

    // MARK: Actions

    func startBreakNow() {
        guard state != .breakActive else { return }
        now = Date()
        breakStart = now
        phaseEnd = now.addingTimeInterval(breakLength)
        currentBreakIsStrict = defaults.bool(forKey: SettingsKey.strictMode)
        state = .breakActive
        enforcement.begin(
            timer: self,
            duration: breakLength,
            strict: currentBreakIsStrict,
            lockScreen: defaults.bool(forKey: SettingsKey.lockScreen)
        )
    }

    func skipBreak() {
        guard canSkip else { return }
        endBreak()
    }

    /// Pause: freeze the countdown.
    func pause() {
        guard state == .upcoming else { return }
        idleRemaining = max(0, phaseEnd.timeIntervalSinceNow)
        state = .idle
    }

    /// Start: resume the countdown from where it was paused.
    func start() {
        guard state == .idle else { return }
        now = Date()
        phaseEnd = now.addingTimeInterval(idleRemaining)
        state = .upcoming
    }

    func togglePause() {
        state == .idle ? start() : pause()
    }

    /// Reset: start a fresh full work interval.
    func reset() {
        guard state != .breakActive else { return }
        restartWork()
    }

    /// Call when the work length setting changes.
    func workSettingChanged() {
        switch state {
        case .upcoming: restartWork()
        case .idle: idleRemaining = workInterval
        case .breakActive: break
        }
    }

    // MARK: Internals

    private func restartWork() {
        now = Date()
        phaseEnd = now.addingTimeInterval(workInterval)
        state = .upcoming
    }

    private func endBreak() {
        guard state == .breakActive else { return }
        enforcement.end()
        currentBreakIsStrict = false
        restartWork()
    }

    private func tick() {
        now = Date()
        switch state {
        case .upcoming where now >= phaseEnd:
            startBreakNow()
        case .breakActive where now >= phaseEnd:
            endBreak()
        default:
            break
        }
    }

    private func startTicking() {
        let ticker = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        // .common keeps the timer firing while a menu is open.
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker
    }

    /// Sleeping between breaks counts as a break: start a fresh work interval.
    /// Sleeping during a break is not a way out: the break keeps its original
    /// end time and carries on after waking if that has not passed yet.
    private func observeWake() {
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                switch self.state {
                case .breakActive:
                    self.tick()  // ends the break if it ran out during sleep
                    if self.state == .breakActive {
                        self.enforcement.resumeAfterWake(remaining: self.remaining)
                    }
                case .upcoming: self.restartWork()
                case .idle: break
                }
            }
        }
    }
}
