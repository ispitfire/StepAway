import SwiftUI

/// The menu that opens from the menu bar icon: status and quick controls.
struct MenuBarMenu: View {
    @EnvironmentObject private var timer: BreakTimer
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Text(timer.statusText)

        Divider()

        Button("Start Break Now") { timer.startBreakNow() }
            .disabled(timer.state == .breakActive)
        Button(timer.state == .idle ? "Resume" : "Pause") { timer.togglePause() }
            .disabled(timer.state == .breakActive)
        Button("Reset Timer") { timer.reset() }
            .disabled(timer.state == .breakActive)

        Divider()

        Button("Settings...") {
            openSettings()
            // Menu bar apps are not frontmost; bring the Settings window forward.
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")

        Divider()

        Button("Quit StepAway") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
