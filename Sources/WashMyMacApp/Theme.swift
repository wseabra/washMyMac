import SwiftUI

enum WashTheme {
    static let backgroundGradient = LinearGradient(
        colors: [
            Color(red: 0.08, green: 0.07, blue: 0.16),
            Color(red: 0.13, green: 0.09, blue: 0.24),
            Color(red: 0.07, green: 0.11, blue: 0.21)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentGradient = LinearGradient(
        colors: [
            Color(red: 0.93, green: 0.28, blue: 0.62),
            Color(red: 0.49, green: 0.34, blue: 0.98)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cyanGradient = LinearGradient(
        colors: [
            Color(red: 0.14, green: 0.78, blue: 0.93),
            Color(red: 0.35, green: 0.47, blue: 0.98)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let dangerGradient = LinearGradient(
        colors: [
            Color(red: 0.93, green: 0.24, blue: 0.36),
            Color(red: 0.80, green: 0.15, blue: 0.32)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cardBackground = Color.white.opacity(0.06)
    static let cardBorder = Color.white.opacity(0.11)
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(WashTheme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(WashTheme.cardBorder, lineWidth: 1)
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 16) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }
}
