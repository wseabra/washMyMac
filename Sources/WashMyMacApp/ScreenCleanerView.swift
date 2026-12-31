import SwiftUI
import WashMyMacCore

struct ScreenCleanerView: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroCard

                HStack(spacing: 16) {
                    featureCard(
                        icon: "display",
                        color: .cyan,
                        title: viewModel.t("screenCleaner.card1.title"),
                        desc: viewModel.t("screenCleaner.card1.desc")
                    )
                    featureCard(
                        icon: "keyboard.badge.eye",
                        color: .purple,
                        title: viewModel.t("screenCleaner.card2.title"),
                        desc: viewModel.t("screenCleaner.card2.desc")
                    )
                    featureCard(
                        icon: "hand.draw.fill",
                        color: .pink,
                        title: viewModel.t("screenCleaner.card3.title"),
                        desc: viewModel.t("screenCleaner.card3.desc")
                    )
                }

                HStack(spacing: 12) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.cyan)
                    Text(viewModel.t("screenCleaner.tip"))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.78))
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(cornerRadius: 14)
            }
            .padding(28)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var heroCard: some View {
        HStack(spacing: 28) {
            VStack(alignment: .leading, spacing: 12) {
                Text(viewModel.t("screenCleaner.page.title"))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text(viewModel.t("screenCleaner.page.desc"))
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    viewModel.startScreenAndKeyboardCleaner()
                } label: {
                    Label(viewModel.t("screenCleaner.startBtn"), systemImage: "lock.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 22)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(WashTheme.accentGradient))
                        .foregroundStyle(.white)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
            }

            Spacer()

            // Mini visual preview of the slide-to-unlock bar
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.black)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                        )
                        .frame(width: 210, height: 126)

                    VStack {
                        Spacer()
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.1))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
                                .frame(width: 158, height: 30)

                            Text(viewModel.t("screenCleaner.slideToUnlock"))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.white.opacity(0.55))
                                .frame(width: 158)
                                .padding(.leading, 10)

                            Circle()
                                .fill(Color.white.opacity(0.26))
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 1))
                                .overlay(
                                    Image(systemName: "chevron.right.2")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.85))
                                )
                                .frame(width: 24, height: 24)
                                .padding(.leading, 3)
                        }
                        .padding(.bottom, 14)
                    }
                    .frame(width: 210, height: 126)
                }
            }
        }
        .padding(26)
        .glassCard(cornerRadius: 20)
    }

    private func featureCard(icon: String, color: Color, title: String, desc: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(color.opacity(0.2))
                    .frame(width: 38, height: 38)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(color)
            }

            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)

            Text(desc)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 152, alignment: .leading)
        .glassCard(cornerRadius: 16)
    }
}
