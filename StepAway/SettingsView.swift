import ServiceManagement
import SwiftUI

/// The standard Settings window (opened from the menu, or Cmd-, ).
struct SettingsView: View {
    // Observing the timer re-renders this view every second, which keeps
    // the Accessibility permission check below up to date.
    @EnvironmentObject private var timer: BreakTimer

    // Defaults must match SettingsKey.registerDefaults().
    @AppStorage(SettingsKey.workMinutes) private var workMinutes = SettingsKey.defaultWorkMinutes
    @AppStorage(SettingsKey.breakMinutes) private var breakMinutes = SettingsKey.defaultBreakMinutes
    @AppStorage(SettingsKey.skipDelaySeconds) private var skipDelay = SettingsKey.defaultSkipDelaySeconds
    @AppStorage(SettingsKey.holdToSkip) private var holdToSkip = false
    @AppStorage(SettingsKey.strictMode) private var strictMode = false
    @AppStorage(SettingsKey.lockScreen) private var lockScreen = false

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section("Timer") {
                Stepper("Work: \(workMinutes) min", value: $workMinutes, in: 5...120, step: 5)
                    .onChange(of: workMinutes) { _, _ in timer.workSettingChanged() }
                Stepper("Break: \(breakMinutes) min", value: $breakMinutes, in: 1...15)
            }

            Section("Skipping") {
                Stepper("Skip delay: \(skipDelay) s", value: $skipDelay, in: 0...120, step: 5)
                Toggle("Hold to skip (\(Int(SettingsKey.holdToSkipSeconds)) s)", isOn: $holdToSkip)
            }
            .disabled(strictMode)

            Section("Enforcement") {
                Toggle("Strict mode", isOn: $strictMode)
                if strictMode {
                    Text("No skip. Hides the Dock and menu bar, and blocks the keyboard and mouse during breaks. There is no way out early: the break ends when the timer runs out.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !InputLock.hasPermission {
                        HStack {
                            Text("Blocking input needs Accessibility access.")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Spacer()
                            Button("Grant Access...") { InputLock.requestPermission() }
                        }
                    }
                }
                Toggle("Lock screen when a break starts", isOn: $lockScreen)
            }

            Section {
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in setLaunchAtLogin(enabled) }
                if let loginError {
                    Text(loginError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginError = nil
        } catch {
            loginError = "Could not change login item: \(error.localizedDescription)"
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
