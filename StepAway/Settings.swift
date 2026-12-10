import Foundation

/// UserDefaults keys and default values. Keep @AppStorage defaults in
/// SettingsView identical to the values registered here.
enum SettingsKey {
    static let workMinutes = "workMinutes"
    static let breakMinutes = "breakMinutes"
    static let skipDelaySeconds = "skipDelaySeconds"
    static let holdToSkip = "holdToSkip"
    static let strictMode = "strictMode"
    static let lockScreen = "lockScreen"

    static let defaultWorkMinutes = 30
    static let defaultBreakMinutes = 5
    static let defaultSkipDelaySeconds = 15

    /// How long the user must hold the skip button when hold-to-skip is on.
    static let holdToSkipSeconds: Double = 3

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            workMinutes: defaultWorkMinutes,
            breakMinutes: defaultBreakMinutes,
            skipDelaySeconds: defaultSkipDelaySeconds,
            holdToSkip: false,
            strictMode: false,
            lockScreen: false,
        ])
    }
}

/// Formats seconds as m:ss, for example 4:05.
func formatClock(_ seconds: TimeInterval) -> String {
    let total = max(0, Int(seconds.rounded(.up)))
    return String(format: "%d:%02d", total / 60, total % 60)
}
