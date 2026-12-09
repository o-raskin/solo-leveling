import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.025, green: 0.030, blue: 0.070)
    static let abyss = Color(red: 0.015, green: 0.018, blue: 0.045)
    static let void = Color(red: 0.006, green: 0.008, blue: 0.026)
    static let surface = Color(red: 0.075, green: 0.085, blue: 0.160)
    static let elevatedSurface = Color(red: 0.115, green: 0.125, blue: 0.235)
    static let glass = Color(red: 0.105, green: 0.135, blue: 0.235).opacity(0.82)
    static let purple = Color(red: 0.55, green: 0.30, blue: 1.00)
    static let shadowPurple = Color(red: 0.35, green: 0.18, blue: 0.82)
    static let blue = Color(red: 0.18, green: 0.62, blue: 1.00)
    static let cyan = Color(red: 0.25, green: 0.92, blue: 1.00)
    static let mana = Color(red: 0.18, green: 0.80, blue: 1.00)
    static let warning = Color(red: 1.00, green: 0.67, blue: 0.24)
    static let rankGold = Color(red: 1.00, green: 0.78, blue: 0.28)
    static let danger = Color(red: 1.00, green: 0.22, blue: 0.34)
    static let recovery = Color(red: 0.30, green: 0.96, blue: 0.74)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.68)
    static let textMuted = Color.white.opacity(0.44)
    static let glassStroke = Color.white.opacity(0.08)
    static let systemStroke = cyan.opacity(0.34)
    static let glowGradient = LinearGradient(colors: [shadowPurple, blue, cyan], startPoint: .leading, endPoint: .trailing)
    static let manaGradient = LinearGradient(colors: [shadowPurple, blue, mana, Color.white.opacity(0.88)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let rewardGradient = LinearGradient(colors: [warning, rankGold, Color.white.opacity(0.78)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let dangerGradient = LinearGradient(colors: [danger, Color(red: 0.55, green: 0.02, blue: 0.12), shadowPurple.opacity(0.72)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let cardGradient = LinearGradient(colors: [elevatedSurface.opacity(0.96), surface.opacity(0.92), void.opacity(0.96)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let panelGradient = LinearGradient(colors: [Color.white.opacity(0.085), Color.white.opacity(0.024), Color.black.opacity(0.24)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let abyssGradient = LinearGradient(colors: [void, abyss, Color(red: 0.020, green: 0.050, blue: 0.092)], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct AppBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    AppTheme.abyssGradient
                        .ignoresSafeArea()

                    RadialGradient(colors: [AppTheme.shadowPurple.opacity(0.26), .clear], center: .topLeading, startRadius: 16, endRadius: 460)
                        .ignoresSafeArea()
                    RadialGradient(colors: [AppTheme.mana.opacity(0.16), .clear], center: .bottomTrailing, startRadius: 22, endRadius: 390)
                        .ignoresSafeArea()
                    RadialGradient(colors: [AppTheme.blue.opacity(0.10), .clear], center: UnitPoint(x: 0.62, y: 0.18), startRadius: 12, endRadius: 280)
                        .ignoresSafeArea()

                    HunterSystemBackgroundGrid()
                        .opacity(0.72)
                        .ignoresSafeArea()

                    VStack(spacing: 22) {
                        ForEach(0..<32, id: \.self) { _ in
                            Rectangle()
                                .fill(AppTheme.cyan.opacity(0.022))
                                .frame(height: 1)
                        }
                    }
                    .rotationEffect(.degrees(-8))
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                }
            )
            .preferredColorScheme(.dark)
    }
}

struct HunterSystemBackgroundGrid: View {
    var body: some View {
        Canvas { context, size in
            let gridColor = AppTheme.cyan.opacity(0.035)
            let gateColor = AppTheme.shadowPurple.opacity(0.11)
            let step: CGFloat = 38

            var grid = Path()
            var x: CGFloat = -size.width
            while x < size.width * 2 {
                grid.move(to: CGPoint(x: x, y: 0))
                grid.addLine(to: CGPoint(x: x + size.height * 0.28, y: size.height))
                x += step
            }

            var y: CGFloat = 0
            while y < size.height {
                grid.move(to: CGPoint(x: 0, y: y))
                grid.addLine(to: CGPoint(x: size.width, y: y - size.width * 0.08))
                y += step
            }

            context.stroke(grid, with: .color(gridColor), lineWidth: 0.7)

            var gate = Path()
            let rect = CGRect(
                x: size.width * 0.08,
                y: size.height * 0.10,
                width: size.width * 0.84,
                height: size.height * 0.58
            )
            gate.addEllipse(in: rect)
            context.stroke(gate, with: .color(gateColor), lineWidth: 1.2)
        }
        .allowsHitTesting(false)
    }
}

extension View {
    func shadowFitBackground() -> some View { modifier(AppBackground()) }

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
            .overlay(alignment: .bottomTrailing) {
                Rectangle()
                    .fill(AppTheme.purple.opacity(0.30))
                    .frame(width: 64, height: 1)
                    .padding(10)
            }
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(AppTheme.systemStroke, lineWidth: 1))
            .shadow(color: AppTheme.cyan.opacity(0.12), radius: 18, y: 8)
            .shadow(color: AppTheme.shadowPurple.opacity(0.18), radius: 24, y: 12)
            .shadow(color: Color.black.opacity(0.28), radius: 18, y: 10)
    }

    func floatingSystemCard(tint: Color) -> some View {
        padding(14)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppTheme.cardGradient)
                    .overlay(AppTheme.panelGradient)
                    .overlay(tint.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(tint.opacity(0.44), lineWidth: 1)
            )
            .overlay(alignment: .topLeading) {
                Rectangle()
                    .fill(tint.opacity(0.72))
                    .frame(width: 42, height: 2)
                    .padding(10)
            }
            .shadow(color: tint.opacity(0.22), radius: 22, y: 10)
            .shadow(color: Color.black.opacity(0.42), radius: 22, y: 12)
    }
}
