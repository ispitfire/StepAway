import SwiftUI

/// App entry point. A menu bar only app: no Dock icon, no main window.
/// Requires "Application is agent (UIElement)" = YES in the target's Info settings.
///
/// MenuBarExtra is SwiftUI's wrapper around NSStatusItem, so this is a
/// native status item without the AppKit boilerplate.
@main
struct StepAwayApp: App {
    @StateObject private var timer = BreakTimer()

    var body: some Scene {
        MenuBarExtra {
            MenuBarMenu()
                .environmentObject(timer)
        } label: {
            // Icon plus countdown, e.g. "cup 24:13".
            Text("\(Image(systemName: timer.state == .idle ? "pause.circle" : "cup.and.saucer")) \(timer.menuBarText)")
                .monospacedDigit()
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView()
                .environmentObject(timer)
        }
    }
}
