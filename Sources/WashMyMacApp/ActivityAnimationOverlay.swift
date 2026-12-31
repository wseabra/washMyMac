import AppKit
import SwiftUI

enum ActivityAnimationMode {
    case scanning
    case cleaning
}

struct ActivityAnimationOverlay: View {
    let mode: ActivityAnimationMode
    let title: String
    let subtitle: String
    let cancelTitle: String?
    let onCancel: (() -> Void)?

    var body: some View {
        ZStack {
            // Frosted dim backdrop over main content area
            Color(red: 0.05, green: 0.04, blue: 0.12)
                .opacity(0.76)
                .background(.ultraThinMaterial.opacity(0.65))
                .ignoresSafeArea()

            VStack(spacing: 22) {
                animatedEmblem
                    .frame(width: 200, height: 200)

                VStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                        .contentTransition(.numericText())
                }

                if let cancelTitle, let onCancel {
                    Button(action: onCancel) {
                        Text(cancelTitle)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                            .foregroundStyle(.white.opacity(0.9))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 34)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color(red: 0.11, green: 0.09, blue: 0.22).opacity(0.92))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.22),
                                Color.white.opacity(0.06)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.45), radius: 32, y: 14)
        }
    }

    private var animatedEmblem: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate

            ZStack {
                if mode == .scanning {
                    scanningCanvas(t: t)
                } else {
                    cleaningCanvas(t: t)
                }

                // Floating center app icon or emblem
                centerBadge(t: t)
            }
        }
    }

    private func scanningCanvas(t: Double) -> some View {
        ZStack {
            // 3 expanding sonar / radar pulse rings
            ForEach(0..<3, id: \.self) { index in
                let phase = (t * 0.48 + Double(index) / 3.0).truncatingRemainder(dividingBy: 1.0)
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color(red: 0.18, green: 0.82, blue: 0.96),
                                Color(red: 0.62, green: 0.36, blue: 0.98)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 2.2
                    )
                    .frame(width: 72 + phase * 124, height: 72 + phase * 124)
                    .opacity((1.0 - phase) * 0.78)
            }

            // Rotating radar sweep arc
            Circle()
                .trim(from: 0.0, to: 0.28)
                .stroke(
                    AngularGradient(
                        colors: [
                            Color.clear,
                            Color(red: 0.18, green: 0.85, blue: 0.98).opacity(0.95)
                        ],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .frame(width: 146, height: 146)
                .rotationEffect(.degrees(t * 155))

            // Orbiting sparkle dots
            ForEach(0..<5, id: \.self) { i in
                let angle = t * (1.2 + Double(i) * 0.18) + Double(i) * 1.25
                let radius: CGFloat = 62 + CGFloat(i % 2) * 18
                Image(systemName: "sparkle")
                    .font(.system(size: CGFloat(8 + (i % 3) * 3), weight: .bold))
                    .foregroundStyle(i % 2 == 0 ? Color.cyan : Color.pink.opacity(0.9))
                    .offset(
                        x: cos(angle) * radius,
                        y: sin(angle) * radius
                    )
                    .opacity(0.45 + 0.55 * abs(sin(t * 2.2 + Double(i))))
            }
        }
    }

    private func cleaningCanvas(t: Double) -> some View {
        ZStack {
            // Vibrant magenta-cyan washing halo
            Circle()
                .stroke(
                    AngularGradient(
                        colors: [
                            Color(red: 0.95, green: 0.28, blue: 0.62),
                            Color(red: 0.48, green: 0.34, blue: 0.98),
                            Color(red: 0.14, green: 0.82, blue: 0.95),
                            Color(red: 0.95, green: 0.28, blue: 0.62)
                        ],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 6, lineCap: .round)
                )
                .frame(width: 136, height: 136)
                .rotationEffect(.degrees(t * 220))
                .blur(radius: 1.5)

            // Counter-rotating dashed shimmer ring
            Circle()
                .stroke(
                    Color.white.opacity(0.32),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [8, 12])
                )
                .frame(width: 160, height: 160)
                .rotationEffect(.degrees(-t * 110))

            // Rising / swirling clean bubbles & sparkles
            ForEach(0..<8, id: \.self) { i in
                let progress = (t * 0.72 + Double(i) * 0.125).truncatingRemainder(dividingBy: 1.0)
                let angle = Double(i) * (.pi / 4.0) + t * 1.4
                let dist = CGFloat(92.0 * (1.0 - progress) + 28.0)
                let scale = CGFloat(0.4 + sin(progress * .pi) * 0.9)

                Circle()
                    .fill(
                        i % 2 == 0
                            ? Color(red: 0.20, green: 0.86, blue: 0.98)
                            : Color(red: 0.95, green: 0.36, blue: 0.68)
                    )
                    .frame(width: 9, height: 9)
                    .scaleEffect(scale)
                    .offset(x: cos(angle) * dist, y: sin(angle) * dist)
                    .opacity(sin(progress * .pi) * 0.9)
            }
        }
    }

    private func centerBadge(t: Double) -> some View {
        let bob = sin(t * 2.8) * 4.0
        let pulse = 1.0 + sin(t * 3.2) * 0.035

        return ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            (mode == .scanning ? Color.cyan : Color.pink).opacity(0.38),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 10,
                        endRadius: 62
                    )
                )
                .frame(width: 120, height: 120)

            if let icon = NSApplication.shared.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 78, height: 78)
                    .shadow(color: Color.black.opacity(0.35), radius: 10, y: 4)
            } else {
                ZStack {
                    Circle()
                        .fill(mode == .scanning ? WashTheme.cyanGradient : WashTheme.accentGradient)
                        .frame(width: 72, height: 72)
                    Image(systemName: mode == .scanning ? "magnifyingglass" : "sparkles")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .scaleEffect(pulse)
        .offset(y: bob)
    }
}
