import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.04, green: 0.05, blue: 0.10)
    static let surface = Color(red: 0.09, green: 0.10, blue: 0.18)
    static let elevatedSurface = Color(red: 0.12, green: 0.13, blue: 0.24)
    static let purple = Color(red: 0.55, green: 0.30, blue: 1.00)
    static let blue = Color(red: 0.18, green: 0.62, blue: 1.00)
    static let cyan = Color(red: 0.25, green: 0.92, blue: 1.00)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.68)
    static let warning = Color(red: 1.00, green: 0.67, blue: 0.24)

    static let glowGradient = LinearGradient(
        colors: [purple, blue, cyan],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cardGradient = LinearGradient(
        colors: [elevatedSurface, surface],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct AppBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    AppTheme.background.ignoresSafeArea()
                    RadialGradient(colors: [AppTheme.purple.opacity(0.28), .clear], center: .topLeading, startRadius: 10, endRadius: 420)
                        .ignoresSafeArea()
                    RadialGradient(colors: [AppTheme.blue.opacity(0.18), .clear], center: .bottomTrailing, startRadius: 20, endRadius: 360)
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
            .background(AppTheme.cardGradient)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AppTheme.purple.opacity(0.22), lineWidth: 1)
            )
            .shadow(color: AppTheme.purple.opacity(0.18), radius: 14, x: 0, y: 8)
    }
}
