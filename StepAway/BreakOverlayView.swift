import SwiftUI

/// The full-screen break screen shown on every display.
struct BreakOverlayView: View {
    @EnvironmentObject private var timer: BreakTimer

    var body: some View {
        ZStack {
            Color.black.opacity(0.88)
                .ignoresSafeArea()

            VStack(spacing: 28) {
                Image(systemName: "figure.walk")
                    .font(.system(size: 64))

                Text("Time to step away")
                    .font(.system(size: 44, weight: .semibold))

                Text(timer.remainingText)
                    .font(.system(size: 80, weight: .light, design: .rounded))
                    .monospacedDigit()

                Text("Stand up, stretch, and rest your eyes.")
                    .font(.title3)
                    .opacity(0.7)

                skipArea
                    .padding(.top, 12)
            }
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(40)
        }
    }

    @ViewBuilder
    private var skipArea: some View {
        if timer.currentBreakIsStrict {
            Text("Strict mode is on. This break cannot be skipped.")
                .font(.callout)
                .opacity(0.5)
        } else if timer.skipCountdown > 0 {
            Button("Skip available in \(timer.skipCountdown)s") {}
                .controlSize(.large)
                .disabled(true)
        } else if timer.holdToSkip {
            HoldToSkipButton { timer.skipBreak() }
        } else {
            Button("Skip break") { timer.skipBreak() }
                .controlSize(.large)
        }
    }
}

/// A button that only fires after being held down for a few seconds,
/// with a fill bar showing progress. Releasing early cancels it.
struct HoldToSkipButton: View {
    let action: () -> Void
    @State private var isHolding = false

    var body: some View {
        Text(isHolding ? "Keep holding..." : "Hold to skip")
            .font(.title3)
            .padding(.horizontal, 28)
            .padding(.vertical, 10)
            .background {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.15))
                        Capsule()
                            .fill(.white.opacity(0.35))
                            .frame(width: isHolding ? geo.size.width : 0)
                    }
                }
            }
            .clipShape(Capsule())
            .animation(
                isHolding ? .linear(duration: SettingsKey.holdToSkipSeconds) : .easeOut(duration: 0.2),
                value: isHolding
            )
            .onLongPressGesture(minimumDuration: SettingsKey.holdToSkipSeconds, maximumDistance: 50) {
                action()
            } onPressingChanged: { pressing in
                isHolding = pressing
            }
            .accessibilityAddTraits(.isButton)
    }
}
