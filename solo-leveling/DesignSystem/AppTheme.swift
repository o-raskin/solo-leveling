import SwiftUI

/// Dark ink surfaces and readable accents for training, with brighter color for System events.
enum AppTheme {
    // MARK: Base surfaces

    static let void = Color(red: 0.027, green: 0.043, blue: 0.073)
    static let abyss = Color(red: 0.039, green: 0.059, blue: 0.094)
    static let background = Color(red: 0.047, green: 0.071, blue: 0.118)
    static let surface = Color(red: 0.072, green: 0.098, blue: 0.151)
    static let elevatedSurface = Color(red: 0.100, green: 0.141, blue: 0.213)

    // MARK: Accents

    static let cyan = Color(red: 0.67, green: 0.85, blue: 1.00)
    static let blue = Color(red: 0.49, green: 0.71, blue: 1.00)
    static let purple = Color(red: 0.76, green: 0.66, blue: 1.00)
    static let shadowPurple = Color(red: 0.40, green: 0.25, blue: 0.90)
    static let warning = Color(red: 1.00, green: 0.74, blue: 0.47)
    static let rankGold = Color(red: 1.00, green: 0.83, blue: 0.48)
    static let danger = Color(red: 1.00, green: 0.59, blue: 0.63)
    static let recovery = Color(red: 0.57, green: 0.85, blue: 0.76)
    static let success = Color(red: 0.57, green: 0.86, blue: 0.66)

    // MARK: Semantic accents

    static let strength = warning
    static let cardio = cyan
    static let quest = blue
    static let token = rankGold
    static let penalty = danger
    static let rest = recovery
    static let locked = Color(red: 0.62, green: 0.67, blue: 0.76)

    // MARK: Text

    static let textPrimary = Color(red: 0.95, green: 0.97, blue: 1.00)
    static let textSecondary = Color(red: 0.74, green: 0.79, blue: 0.87)
    static let textMuted = Color(red: 0.61, green: 0.67, blue: 0.76)

    // MARK: Strokes

    static let hairline = Color.white.opacity(0.12)

    // MARK: Gradients

    static let xpGradient = LinearGradient(colors: [shadowPurple, purple, blue, cyan], startPoint: .leading, endPoint: .trailing)
    static let rewardGradient = LinearGradient(colors: [warning, rankGold], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let abyssGradient = LinearGradient(colors: [background, abyss, void], startPoint: .top, endPoint: .bottom)

    // MARK: Layout

    enum Radius {
        static let chip: CGFloat = 8
        static let tile: CGFloat = 10
        static let panel: CGFloat = 14
        static let hero: CGFloat = 18
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
        static let section: CGFloat = 28
    }

    /// Tint associated with a hunter or mastery rank code.
    static func rankTint(_ rankCode: String) -> Color {
        switch rankCode {
        case "S": return rankGold
        case "A": return warning
        case "B": return Color(red: 1.0, green: 0.42, blue: 0.26)
        case "C": return purple
        case "D": return blue
        default: return cyan
        }
    }
}

// MARK: - Typography

extension Font {
    static let hudCaption = Font.caption.weight(.semibold).monospacedDigit()
    static let hudFootnote = Font.footnote.weight(.semibold)
    static let hudHeadline = Font.headline
    static let hudTitle = Font.title3.weight(.bold)
    static let hudLargeTitle = Font.title.weight(.bold)

    static func metric(_ style: Font.TextStyle, weight: Font.Weight = .semibold) -> Font {
        .system(style, design: .rounded, weight: weight).monospacedDigit()
    }

    /// Rounded monospaced numerals for metrics, timers and counters.
    static func metric(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

// MARK: - Background

struct AppBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background {
                HunterBackdrop()
                    .ignoresSafeArea()
            }
            .preferredColorScheme(.dark)
    }
}

/// A shallow top light keeps content and the floating native tab bar readable.
struct HunterBackdrop: View {
    var body: some View {
        ZStack {
            AppTheme.abyssGradient

            RadialGradient(
                colors: [AppTheme.blue.opacity(0.09), .clear],
                center: .topTrailing,
                startRadius: 8,
                endRadius: 440
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    func shadowFitBackground() -> some View { modifier(AppBackground()) }
}
