import SwiftUI

/// Flat-sided hexagon used for rank emblems.
nonisolated struct HexagonShape: InsettableShape {
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let width = rect.width
        let height = rect.height
        let points = [
            CGPoint(x: rect.minX + width * 0.5, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.minY + height * 0.25),
            CGPoint(x: rect.maxX, y: rect.minY + height * 0.75),
            CGPoint(x: rect.minX + width * 0.5, y: rect.maxY),
            CGPoint(x: rect.minX, y: rect.minY + height * 0.75),
            CGPoint(x: rect.minX, y: rect.minY + height * 0.25),
        ]
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> HexagonShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }
}

/// Rank-specific visual effects (glow, flames, light sweep) shared by emblems.
struct RankBadgeEffect {
    let rankCode: String

    var tint: Color {
        AppTheme.rankTint(rankCode)
    }

    var background: LinearGradient {
        switch rankCode {
        case "S":
            LinearGradient(colors: [Color(red: 0.16, green: 0.08, blue: 0.02), Color(red: 0.55, green: 0.32, blue: 0.04), AppTheme.rankGold], startPoint: .bottomLeading, endPoint: .topTrailing)
        case "A":
            LinearGradient(colors: [AppTheme.abyss, Color(red: 0.55, green: 0.18, blue: 0.04), AppTheme.warning], startPoint: .bottomLeading, endPoint: .topTrailing)
        case "B":
            LinearGradient(colors: [AppTheme.abyss, Color(red: 0.45, green: 0.10, blue: 0.06), Color(red: 1.0, green: 0.42, blue: 0.26)], startPoint: .bottomLeading, endPoint: .topTrailing)
        case "C":
            LinearGradient(colors: [AppTheme.abyss, AppTheme.shadowPurple, AppTheme.purple], startPoint: .bottomLeading, endPoint: .topTrailing)
        case "D":
            LinearGradient(colors: [AppTheme.abyss, Color(red: 0.10, green: 0.24, blue: 0.62), AppTheme.blue], startPoint: .bottomLeading, endPoint: .topTrailing)
        default:
            LinearGradient(colors: [AppTheme.abyss, Color(red: 0.06, green: 0.30, blue: 0.48), AppTheme.cyan], startPoint: .bottomLeading, endPoint: .topTrailing)
        }
    }

    var fireCount: Int {
        switch rankCode {
        case "S": 10
        case "A": 8
        case "B": 5
        case "C": 3
        default: 0
        }
    }

    var fireIntensity: Double {
        switch rankCode {
        case "S": 1.0
        case "A": 0.82
        case "B": 0.58
        case "C": 0.34
        default: 0
        }
    }

    var hasLightSweep: Bool {
        rankCode == "A" || rankCode == "S"
    }

    var breathDuration: Double {
        rankCode == "S" ? 1.2 : rankCode == "A" ? 1.35 : 1.7
    }

    var glowMax: Double {
        rankCode == "S" ? 0.85 : rankCode == "A" ? 0.7 : 0.5
    }
}

/// Hexagonal rank emblem with breathing glow, rank flames (C+) and a light sweep (A/S).
struct RankEmblem: View {
    let rankCode: String
    var level: Int?
    var size: CGFloat = 92
    var animated = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBreathing = false
    @State private var isSweeping = false

    private var effect: RankBadgeEffect {
        RankBadgeEffect(rankCode: rankCode)
    }

    private var isAnimating: Bool {
        animated && !reduceMotion
    }

    var body: some View {
        ZStack {
            HexagonShape()
                .fill(effect.background)

            HexagonShape()
                .fill(RadialGradient(colors: [Color.white.opacity(0.28), .clear], center: UnitPoint(x: 0.5, y: 0.2), startRadius: 2, endRadius: size * 0.7))

            if effect.fireCount > 0 {
                RankFireLayer(count: effect.fireCount, intensity: effect.fireIntensity, isActive: isBreathing, size: size)
                    .clipShape(HexagonShape())
            }

            if effect.hasLightSweep {
                GeometryReader { proxy in
                    LinearGradient(colors: [.clear, Color.white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: proxy.size.width * 0.35)
                        .rotationEffect(.degrees(20))
                        .offset(x: isSweeping ? proxy.size.width * 1.2 : -proxy.size.width * 0.6)
                }
                .clipShape(HexagonShape())
                .blendMode(.screen)
            }

            HexagonShape()
                .fill(
                    RadialGradient(colors: [AppTheme.void.opacity(0.76), .clear], center: .center, startRadius: size * 0.18, endRadius: size * 0.52)
                )

            HexagonShape()
                .inset(by: size * 0.07)
                .stroke(Color.white.opacity(0.22), lineWidth: 1)

            HexagonShape()
                .strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(0.9), effect.tint, effect.tint.opacity(0.4)], startPoint: .top, endPoint: .bottom),
                    lineWidth: max(1.5, size * 0.025)
                )

            VStack(spacing: size * 0.01) {
                Text(rankCode)
                    .font(.system(size: size * 0.42, weight: .black).width(.expanded))
                    .foregroundStyle(.white)
                if let level {
                    Text("LV \(level)")
                        .font(.system(size: max(9, size * 0.12), weight: .heavy).width(.expanded))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .offset(y: level == nil ? 0 : size * 0.02)
        }
        .frame(width: size, height: size * 1.08)
        .shadow(color: effect.tint.opacity(isBreathing ? effect.glowMax : effect.glowMax * 0.35), radius: isBreathing ? size * 0.28 : size * 0.12)
        .scaleEffect(isBreathing ? 1.02 : 1)
        .animation(isAnimating ? .easeInOut(duration: effect.breathDuration).repeatForever(autoreverses: true) : .default, value: isBreathing)
        .animation(isAnimating ? .easeInOut(duration: 2.4).repeatForever(autoreverses: false).delay(0.8) : .default, value: isSweeping)
        .onAppear {
            guard isAnimating else { return }
            isBreathing = true
            isSweeping = true
        }
        .onDisappear {
            isBreathing = false
            isSweeping = false
        }
        .accessibilityElement()
        .accessibilityLabel("\(rankCode)-Rank" + (level.map { ", level \($0)" } ?? ""))
    }
}

private struct RankFireLayer: View {
    let count: Int
    let intensity: Double
    let isActive: Bool
    let size: CGFloat

    var body: some View {
        ZStack {
            ForEach(0 ..< count, id: \.self) { index in
                let position = firePosition(for: index)
                Image(systemName: "flame.fill")
                    .font(.system(size: flameSize(for: index), weight: .black))
                    .foregroundStyle(
                        LinearGradient(colors: [Color.white.opacity(0.85), Color.yellow, AppTheme.warning, Color.red.opacity(0.8)], startPoint: .top, endPoint: .bottom)
                    )
                    .opacity(isActive ? 0.2 + intensity * 0.45 : 0.1 + intensity * 0.18)
                    .offset(x: position.x, y: isActive ? position.y - flameLift(for: index) : position.y)
                    .blur(radius: 0.4)
            }
        }
    }

    private func firePosition(for index: Int) -> CGPoint {
        let spread = size * 0.42
        let xPositions: [Double] = [-1, -0.66, -0.33, 0, 0.33, 0.66, 1, -0.85, 0.85, 0]
        let x = xPositions[index % xPositions.count] * spread
        let y = size * (index % 3 == 0 ? 0.3 : 0.38)
        return CGPoint(x: x, y: y)
    }

    private func flameSize(for index: Int) -> Double {
        (size * 0.12 + Double((index % 3) * 3)) * (0.78 + intensity * 0.5)
    }

    private func flameLift(for index: Int) -> Double {
        (3 + Double(index % 4)) * (0.5 + intensity)
    }
}

/// Small inline rank chip, e.g. "C" in a tinted hexagon.
struct RankChip: View {
    let rankCode: String
    var size: CGFloat = 26

    var body: some View {
        let tint = AppTheme.rankTint(rankCode)
        Text(rankCode)
            .font(.system(size: size * 0.48, weight: .black).width(.expanded))
            .foregroundStyle(tint)
            .frame(width: size, height: size * 1.08)
            .background(HexagonShape().fill(AppTheme.abyss))
            .overlay(HexagonShape().strokeBorder(tint.opacity(0.7), lineWidth: 1))
            .accessibilityLabel("Rank \(rankCode)")
    }
}
