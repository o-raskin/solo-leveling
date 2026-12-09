import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.025, green: 0.030, blue: 0.070)
    static let abyss = Color(red: 0.015, green: 0.018, blue: 0.045)
    static let void = Color(red: 0.006, green: 0.008, blue: 0.026)
    static let surface = Color(red: 0.075, green: 0.085, blue: 0.160)
    static let elevatedSurface = Color(red: 0.115, green: 0.125, blue: 0.235)
    static let purple = Color(red: 0.55, green: 0.30, blue: 1.00)
    static let shadowPurple = Color(red: 0.35, green: 0.18, blue: 0.82)
    static let blue = Color(red: 0.18, green: 0.62, blue: 1.00)
    static let cyan = Color(red: 0.25, green: 0.92, blue: 1.00)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.68)
    static let warning = Color(red: 1.00, green: 0.67, blue: 0.24)

    static let glowGradient = LinearGradient(
        colors: [shadowPurple, blue, cyan],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cardGradient = LinearGradient(
        colors: [elevatedSurface.opacity(0.96), surface.opacity(0.92), void.opacity(0.96)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let panelGradient = LinearGradient(
        colors: [Color.white.opacity(0.085), Color.white.opacity(0.024), Color.black.opacity(0.24)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct AppBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    LinearGradient(colors: [AppTheme.void, AppTheme.abyss, AppTheme.background], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .ignoresSafeArea()
                    RadialGradient(colors: [AppTheme.shadowPurple.opacity(0.24), .clear], center: .topLeading, startRadius: 10, endRadius: 420)
                        .ignoresSafeArea()
                    RadialGradient(colors: [AppTheme.cyan.opacity(0.14), .clear], center: .bottomTrailing, startRadius: 20, endRadius: 360)
                        .ignoresSafeArea()
                }
            )
            .preferredColorScheme(.dark)
    }
}

extension View {
    func shadowFitBackground() -> some View {
        modifier(AppBackground())
    }

    func shadowFitCard() -> some View {
        padding(16)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppTheme.cardGradient)
                    .overlay(AppTheme.panelGradient)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(AppTheme.glowGradient.opacity(0.70))
                    .frame(height: 1)
                    .padding(.horizontal, 10)
            }
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(AppTheme.cyan.opacity(0.48))
                    .frame(width: 2)
                    .padding(.vertical, 10)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AppTheme.cyan.opacity(0.34), lineWidth: 1)
            )
            .shadow(color: AppTheme.cyan.opacity(0.12), radius: 18, x: 0, y: 8)
            .shadow(color: AppTheme.shadowPurple.opacity(0.18), radius: 24, x: 0, y: 12)
    }
}
