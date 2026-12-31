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
            Color(red: 0.05, green: 0.04, blue: 0.12)
                .opacity(0.76)
                .background(.ultraThinMaterial.opacity(0.65))
                .ignoresSafeArea()

            VStack(spacing: 22) {
                macWashingScene
                    .frame(width: 240, height: 190)

                VStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.76))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 370)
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
            .padding(.horizontal, 42)
            .padding(.vertical, 34)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color(red: 0.11, green: 0.09, blue: 0.22).opacity(0.94))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.22), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.45), radius: 32, y: 14)
        }
    }

    private var macWashingScene: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let speed = mode == .cleaning ? 3.4 : 2.1

            // Smooth figure-eight scrubbing motion across the Mac screen
            let spongeX = CGFloat(sin(t * speed) * 44.0)
            let spongeY = CGFloat(sin(t * speed * 2.0) * 14.0 - 12.0)
            let spongeTilt = cos(t * speed) * 14.0 - 12.0

            ZStack {
                // Soft ambient glow behind the Mac
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                (mode == .cleaning ? Color.pink : Color.cyan).opacity(0.32),
                                Color.purple.opacity(0.14),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 12,
                            endRadius: 105
                        )
                    )
                    .frame(width: 210, height: 210)

                // Stylized silver MacBook / Mac display
                macIllustration(t: t, spongeX: spongeX)
                    .offset(y: 6)

                // Floating translucent soap bubbles rising from the sponge
                soapBubblesLayer(t: t, originX: spongeX, originY: spongeY)

                // Animated 3D-style cleaning sponge scrubbing the screen
                spongeIllustration
                    .rotationEffect(.degrees(spongeTilt))
                    .offset(x: spongeX, y: spongeY)
                    .shadow(color: Color.black.opacity(0.35), radius: 8, x: 2, y: 6)

                // Crisp 4-point sparkles gleaming on the freshly wiped screen
                sparklesLayer(t: t)
            }
        }
    }

    private func macIllustration(t: Double, spongeX: CGFloat) -> some View {
        VStack(spacing: 0) {
            // Lid / Screen bezel
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(white: 0.88),
                                Color(white: 0.68)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 158, height: 106)

                // Dark inner bezel
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color(red: 0.08, green: 0.09, blue: 0.14))
                    .frame(width: 150, height: 98)

                // Glowing screen
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.14, green: 0.56, blue: 0.96),
                                    Color(red: 0.45, green: 0.25, blue: 0.88),
                                    Color(red: 0.86, green: 0.24, blue: 0.58)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    // Diagonal glossy shine sweep across the screen
                    let sweep = CGFloat(((t * 0.65).truncatingRemainder(dividingBy: 1.0)) * 220.0 - 110.0)
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.clear,
                                    Color.white.opacity(0.38),
                                    Color.clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 44, height: 140)
                        .rotationEffect(.degrees(24))
                        .offset(x: sweep)

                    // Subtle soap-foam trail behind the sponge
                    Ellipse()
                        .fill(Color.white.opacity(0.26))
                        .frame(width: 58, height: 22)
                        .blur(radius: 6)
                        .offset(x: spongeX * 0.65, y: -6)

                    // Scanning light bar in scanning mode
                    if mode == .scanning {
                        let scanY = CGFloat(sin(t * 2.6) * 34.0)
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.clear, Color.cyan.opacity(0.85), Color.clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 12)
                            .offset(y: scanY)
                    }
                }
                .frame(width: 138, height: 86)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                // Tiny webcam dot
                Circle()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 3, height: 3)
                    .offset(y: -46)
            }

            // Aluminum MacBook base
            ZStack {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.85), Color(white: 0.62)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 190, height: 9)

                // Trackpad notch
                Capsule()
                    .fill(Color(white: 0.52))
                    .frame(width: 28, height: 3)
                    .offset(y: -2)
            }
            .shadow(color: Color.black.opacity(0.35), radius: 8, y: 6)
        }
    }

    private var spongeIllustration: some View {
        ZStack {
            // Soft green scrubbing pad underside
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.24, green: 0.78, blue: 0.44),
                            Color(red: 0.14, green: 0.58, blue: 0.34)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 62, height: 40)
                .offset(y: 6)

            // Plump yellow foam top
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.90, blue: 0.34),
                            Color(red: 0.97, green: 0.74, blue: 0.15)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.38), lineWidth: 1.2)
                )
                .frame(width: 62, height: 36)

            // Cute sponge pores
            Group {
                Circle().fill(Color(red: 0.82, green: 0.56, blue: 0.08).opacity(0.55))
                    .frame(width: 6, height: 6).offset(x: -16, y: -6)
                Circle().fill(Color(red: 0.82, green: 0.56, blue: 0.08).opacity(0.45))
                    .frame(width: 4.5, height: 4.5).offset(x: -4, y: 4)
                Circle().fill(Color(red: 0.82, green: 0.56, blue: 0.08).opacity(0.5))
                    .frame(width: 7, height: 7).offset(x: 14, y: -5)
                Circle().fill(Color(red: 0.82, green: 0.56, blue: 0.08).opacity(0.4))
                    .frame(width: 4, height: 4).offset(x: 19, y: 6)
                Circle().fill(Color(red: 0.82, green: 0.56, blue: 0.08).opacity(0.45))
                    .frame(width: 5, height: 5).offset(x: -18, y: 7)
                Circle().fill(Color(red: 0.82, green: 0.56, blue: 0.08).opacity(0.4))
                    .frame(width: 3.5, height: 3.5).offset(x: 4, y: -9)
            }

            // Glossy foam suds on the corner of the sponge
            Circle()
                .fill(Color.white.opacity(0.75))
                .frame(width: 12, height: 12)
                .offset(x: -24, y: 12)
            Circle()
                .fill(Color.white.opacity(0.65))
                .frame(width: 8, height: 8)
                .offset(x: -15, y: 16)
        }
    }

    private func soapBubblesLayer(t: Double, originX: CGFloat, originY: CGFloat) -> some View {
        let count = mode == .cleaning ? 11 : 7
        return ZStack {
            ForEach(0..<count, id: \.self) { i in
                let seed = Double(i)
                let life = (t * (0.58 + (seed.truncatingRemainder(dividingBy: 3)) * 0.14) + seed * 0.19)
                    .truncatingRemainder(dividingBy: 1.0)
                let driftX = CGFloat(sin(seed * 2.4 + t * 1.8) * 24.0 + (seed - Double(count) / 2.0) * 11.0)
                let riseY = CGFloat(-life * 76.0)
                let diameter = CGFloat(8 + (i % 4) * 4)
                let opacity = sin(life * .pi) * 0.92

                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(0.18),
                                    Color(red: 0.45, green: 0.88, blue: 1.0).opacity(0.32),
                                    Color(red: 0.95, green: 0.48, blue: 0.82).opacity(0.28)
                                ],
                                center: .center,
                                startRadius: 1,
                                endRadius: diameter * 0.6
                            )
                        )
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.85), Color.cyan.opacity(0.55), Color.pink.opacity(0.45)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.1
                        )
                    // Specular highlight dot on bubble
                    Circle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: diameter * 0.28, height: diameter * 0.28)
                        .offset(x: -diameter * 0.2, y: -diameter * 0.2)
                }
                .frame(width: diameter, height: diameter)
                .scaleEffect(0.65 + sin(life * .pi) * 0.45)
                .offset(x: originX * 0.45 + driftX, y: originY + riseY)
                .opacity(opacity)
            }
        }
    }

    private func sparklesLayer(t: Double) -> some View {
        let positions: [(CGFloat, CGFloat, Double, CGFloat)] = [
            (-58, -42, 0.0, 14),
            (62, -34, 1.3, 12),
            (-42, 18, 2.5, 10),
            (54, 12, 3.7, 13)
        ]
        return ZStack {
            ForEach(0..<positions.count, id: \.self) { i in
                let p = positions[i]
                let pulse = max(0, sin(t * 3.0 + p.2))
                Image(systemName: "sparkle")
                    .font(.system(size: p.3, weight: .bold))
                    .foregroundStyle(.white)
                    .scaleEffect(0.4 + pulse * 0.85)
                    .opacity(pulse)
                    .offset(x: p.0, y: p.1)
            }
        }
    }
}
