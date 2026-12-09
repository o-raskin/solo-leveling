import Accessibility
import SwiftUI

// MARK: - Panels

enum PanelEmphasis {
    /// Default content panel.
    case standard
    /// Panel that represents the current focus (selected exercise, active gate).
    case active
    /// Large status windows with corner brackets.
    case hero
    /// Low-contrast inset surface used inside other panels.
    case inset
}

struct HunterPanelModifier: ViewModifier {
    let tint: Color
    let emphasis: PanelEmphasis
    let padding: CGFloat
    let radius: CGFloat
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .background(shape.fill(fillStyle))
            .overlay {
                shape.strokeBorder(border, lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .overlay {
                if emphasis == .hero {
                    CornerBrackets(tint: tint.opacity(0.55), length: 11, lineWidth: 1)
                }
            }
    }

    private var fillStyle: AnyShapeStyle {
        switch emphasis {
        case .standard: AnyShapeStyle(AppTheme.surface)
        case .inset: AnyShapeStyle(AppTheme.abyss)
        case .active: AnyShapeStyle(AppTheme.elevatedSurface)
        case .hero:
            AnyShapeStyle(
                LinearGradient(colors: [AppTheme.elevatedSurface, AppTheme.surface], startPoint: .top, endPoint: .bottom)
            )
        }
    }

    private var border: Color {
        let boost = contrast == .increased ? 0.18 : 0
        switch emphasis {
        case .standard: return .white.opacity(0.08 + boost)
        case .active: return tint.opacity(0.35 + boost)
        case .hero: return tint.opacity(0.42 + boost)
        case .inset: return .white.opacity(0.08 + boost)
        }
    }
}

/// HUD corner brackets drawn inside a panel's corners.
struct CornerBrackets: View {
    var tint: Color
    var length: CGFloat = 14
    var lineWidth: CGFloat = 1.6
    var inset: CGFloat = 7

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            Path { path in
                path.move(to: CGPoint(x: inset, y: inset + length))
                path.addLine(to: CGPoint(x: inset, y: inset))
                path.addLine(to: CGPoint(x: inset + length, y: inset))

                path.move(to: CGPoint(x: width - inset - length, y: inset))
                path.addLine(to: CGPoint(x: width - inset, y: inset))
                path.addLine(to: CGPoint(x: width - inset, y: inset + length))

                path.move(to: CGPoint(x: width - inset, y: height - inset - length))
                path.addLine(to: CGPoint(x: width - inset, y: height - inset))
                path.addLine(to: CGPoint(x: width - inset - length, y: height - inset))

                path.move(to: CGPoint(x: inset + length, y: height - inset))
                path.addLine(to: CGPoint(x: inset, y: height - inset))
                path.addLine(to: CGPoint(x: inset, y: height - inset - length))
            }
            .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .square))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    func hunterPanel(
        tint: Color = AppTheme.cyan,
        emphasis: PanelEmphasis = .standard,
        padding: CGFloat = 16,
        radius: CGFloat? = nil
    ) -> some View {
        modifier(
            HunterPanelModifier(
                tint: tint,
                emphasis: emphasis,
                padding: padding,
                radius: radius ?? (emphasis == .hero ? AppTheme.Radius.hero : emphasis == .inset ? AppTheme.Radius.tile : AppTheme.Radius.panel)
            )
        )
    }

    /// Standard horizontal padding and bottom breathing room for scrolling screens.
    /// Content is capped to a readable column on iPad.
    func hunterScreenPadding(vertical: CGFloat? = nil) -> some View {
        frame(maxWidth: 720)
            .padding(.horizontal, AppTheme.Spacing.l)
            .padding(.top, vertical ?? AppTheme.Spacing.s)
            .padding(.bottom, vertical ?? AppTheme.Spacing.xl)
            .frame(maxWidth: .infinity)
    }
}

// MARK: - Labels

/// Uppercase HUD eyebrow label, e.g. "[SYSTEM] DAILY QUEST".
struct SystemLabel: View {
    let text: String
    var tint: Color = AppTheme.cyan
    var icon: String?

    var body: some View {
        HStack(spacing: 5) {
            if let icon {
                Image(systemName: icon)
                    .font(.caption2.weight(.bold))
                    .accessibilityHidden(true)
            }
            Text(text.uppercased())
                .font(.hudCaption)
                .tracking(0.45)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(text)
        }
        .foregroundStyle(tint)
    }
}

struct SectionHeader<Trailing: View>: View {
    let title: String
    var subtitle: String?
    var tint: Color = AppTheme.cyan
    @ViewBuilder var trailing: Trailing
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))

        layout {
            heading
            trailing.tint(tint)
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.hudTitle)
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textMuted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, tint: Color = AppTheme.cyan) {
        self.title = title
        self.subtitle = subtitle
        self.tint = tint
        trailing = EmptyView()
    }
}

struct IconBadge: View {
    let systemImage: String
    var tint: Color
    var size: CGFloat = 36
    var filled = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(filled ? AppTheme.void : tint)
            .frame(width: size, height: size)
            .background {
                if filled {
                    shape.fill(tint)
                } else {
                    shape.fill(tint.opacity(0.13))
                }
            }
            .overlay {
                shape.strokeBorder(tint.opacity(filled ? 0.0 : 0.28), lineWidth: 1)
            }
            .accessibilityHidden(true)
    }
}

struct PillView: View {
    let text: String
    let tint: Color
    var icon: String?

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .black))
                    .accessibilityHidden(true)
            }
            Text(text.uppercased())
                .font(.system(size: 10, weight: .heavy).width(.expanded))
                .tracking(0.5)
                .lineLimit(1)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(tint.opacity(0.14)))
        .overlay(Capsule().strokeBorder(tint.opacity(0.38), lineWidth: 1))
        .fixedSize()
        .accessibilityLabel(text)
    }
}

/// Small reward chip such as "+25 XP" or "+1" with a token glyph.
struct RewardChip: View {
    enum Kind {
        case xp
        case tokens

        func spokenValue(_ value: Int) -> String {
            let sign = value < 0 ? "minus " : "plus "
            let magnitude = value.magnitude
            switch self {
            case .xp: return "\(sign)\(magnitude) experience points"
            case .tokens: return "\(sign)\(magnitude) \(magnitude == 1 ? "reward token" : "reward tokens")"
            }
        }
    }

    let kind: Kind
    let value: Int
    var dimmed = false

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: kind == .xp ? "bolt.fill" : "hexagon.fill")
                .font(.system(size: 9, weight: .black))
            Text(kind == .xp ? "\(signed(value)) XP" : signed(value))
                .font(.system(size: 11, weight: .heavy, design: .rounded).monospacedDigit())
        }
        .foregroundStyle(dimmed ? AppTheme.textMuted : tint)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Capsule().fill((dimmed ? AppTheme.textMuted : tint).opacity(0.12)))
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.spokenValue(value))
    }

    private var tint: Color {
        kind == .xp ? AppTheme.purple : AppTheme.rankGold
    }

    private func signed(_ value: Int) -> String {
        value >= 0 ? "+\(value)" : "\(value)"
    }
}

// MARK: - Buttons

/// Pressable style with a gentle scale, brightness lift and light haptic tick.
struct HunterPressStyle: ButtonStyle {
    var scale: CGFloat = 0.97
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
            .brightness(configuration.isPressed ? 0.05 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.55), trigger: configuration.isPressed) { _, isPressed in
                isPressed && isEnabled && HapticFeedback.isEnabled
            }
    }
}

struct PrimaryActionButton: View {
    let title: String
    let systemImage: String
    var tint: Color?
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    init(title: String, systemImage: String, tint: Color? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.action = action
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AppTheme.Radius.panel, style: .continuous)
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.headline)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(AppTheme.void)
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(shape.fill(tint ?? AppTheme.cyan))
            .contentShape(shape)
        }
        .buttonStyle(HunterPressStyle())
        .saturation(isEnabled ? 1 : 0)
        .opacity(isEnabled ? 1 : 0.5)
    }
}

struct SecondaryActionButton: View {
    let title: String
    let systemImage: String
    var tint: Color = AppTheme.cyan
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    init(title: String, systemImage: String, tint: Color = AppTheme.cyan, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.action = action
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AppTheme.Radius.panel, style: .continuous)
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.bold))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(tint)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(shape.fill(AppTheme.surface))
            .overlay(shape.strokeBorder(tint.opacity(0.24), lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(HunterPressStyle())
        .opacity(isEnabled ? 1 : 0.45)
    }
}

/// Round icon-only button used for steppers and compact actions.
struct CircleIconButton: View {
    let systemImage: String
    var tint: Color = AppTheme.cyan
    var size: CGFloat = 40
    var accessibilityLabel: String
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size * 0.38, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(Circle().fill(tint.opacity(0.12)))
                .overlay(Circle().strokeBorder(tint.opacity(0.32), lineWidth: 1))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(HunterPressStyle(scale: 0.92))
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityLabel(accessibilityLabel)
    }
}

/// Chevron row used for navigation lists inside panels.
struct NavigationRowLabel: View {
    let title: String
    var subtitle: String?
    let systemImage: String
    var tint: Color = AppTheme.cyan
    var value: String?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: systemImage, tint: tint, size: 34)
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    heading
                    valueLabel(alignment: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                heading
                    .frame(maxWidth: .infinity, alignment: .leading)
                valueLabel(alignment: .trailing)
            }
            Image(systemName: "chevron.forward")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.textMuted)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func valueLabel(alignment: TextAlignment) -> some View {
        if let value {
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(alignment)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Progress

struct HunterProgressBar: View {
    let progress: Double
    var tint: Color?
    var height: CGFloat = 8
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clamped: Double {
        min(max(progress.isFinite ? progress : 0, 0), 1)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(fillStyle)
                    .frame(width: proxy.size.width * clamped)
            }
        }
        .frame(height: height)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: clamped)
        .accessibilityElement()
        .accessibilityValue("\(Int((clamped * 100).rounded())) percent")
    }

    private var fillStyle: AnyShapeStyle {
        if let tint {
            AnyShapeStyle(LinearGradient(colors: [tint.opacity(0.75), tint], startPoint: .leading, endPoint: .trailing))
        } else {
            AnyShapeStyle(AppTheme.xpGradient)
        }
    }
}

struct ProgressRing<Center: View>: View {
    let progress: Double
    var tint: Color
    var lineWidth: CGFloat = 8
    @ViewBuilder var center: Center
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clamped: Double {
        min(max(progress.isFinite ? progress : 0, 0), 1)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.14), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(
                    AngularGradient(colors: [tint.opacity(0.55), tint, tint], center: .center, startAngle: .degrees(0), endAngle: .degrees(360 * max(clamped, 0.01))),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            center
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: clamped)
    }
}

extension ProgressRing where Center == EmptyView {
    init(progress: Double, tint: Color, lineWidth: CGFloat = 8) {
        self.progress = progress
        self.tint = tint
        self.lineWidth = lineWidth
        center = EmptyView()
    }
}

/// Segmented pips for set / gate counts ("● ● ○").
struct SegmentPips: View {
    let total: Int
    let filled: Int
    var tint: Color
    var extra = 0
    var extraTint: Color = AppTheme.warning
    var height: CGFloat = 6
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0 ..< max(total, 0), id: \.self) { index in
                Capsule()
                    .fill(index < filled ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(Color.white.opacity(0.1)))
                    .frame(height: height)
            }
            ForEach(0 ..< max(extra, 0), id: \.self) { _ in
                Capsule()
                    .fill(extraTint.gradient)
                    .frame(width: 14, height: height)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: filled)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: extra)
        .accessibilityElement()
        .accessibilityLabel("\(min(filled, total)) of \(total) complete" + (extra > 0 ? ", \(extra) extra" : ""))
    }
}

// MARK: - Metrics

struct StatTile: View {
    let value: String
    let label: String
    let icon: String
    let tint: Color
    var caption: String?
    @ScaledMetric(relativeTo: .title3) private var valueSize: CGFloat = 22
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                IconBadge(systemImage: icon, tint: tint, size: 30)
                Spacer(minLength: 0)
                if let caption {
                    Text(caption)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(tint)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.metric(valueSize))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.75)
                    .contentTransition(.numericText())
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: tint, padding: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue([value, caption].compactMap { $0 }.joined(separator: ", "))
    }
}

/// Compact inline metric ("12 / Sessions") used inside hero cards.
struct InlineMetric: View {
    let value: String
    let label: String
    var tint: Color = AppTheme.textPrimary
    @ScaledMetric(relativeTo: .body) private var valueSize: CGFloat = 17
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.metric(valueSize))
                .foregroundStyle(tint)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.75)
                .contentTransition(.numericText())
            Text(label.uppercased())
                .font(.hudCaption)
                .tracking(0.8)
                .foregroundStyle(AppTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }
}

struct DetailRow: View {
    let title: String
    let value: String
    var tint: Color = AppTheme.textPrimary
    var systemImage: String?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacks = dynamicTypeSize.isAccessibilitySize
        let layout = stacks
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))

        layout {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.textMuted)
                        .frame(width: 18)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
                .multilineTextAlignment(stacks ? .leading : .trailing)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

// MARK: - Empty state

struct HunterEmptyState: View {
    let systemImage: String
    let title: String
    let message: String
    var tint: Color = AppTheme.cyan

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.08))
                    .frame(width: 72, height: 72)
                Circle()
                    .strokeBorder(tint.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .frame(width: 72, height: 72)
                Image(systemName: systemImage)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(tint)
            }
            .accessibilityHidden(true)
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .hunterPanel(tint: tint, padding: 22)
    }
}

// MARK: - Result components

struct ResultHeroCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    var eyebrow: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var appeared = false

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))

        layout {
            IconBadge(systemImage: icon, tint: tint, size: 54, filled: true)
                .scaleEffect(appeared || reduceMotion ? 1 : 0.7)
                .shadow(color: tint.opacity(appeared ? 0.6 : 0), radius: 18)

            VStack(alignment: .leading, spacing: 5) {
                if let eyebrow {
                    SystemLabel(text: eyebrow, tint: tint)
                }
                Text(title)
                    .font(.hudTitle)
                    .foregroundStyle(AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: tint, emphasis: .hero, padding: 20)
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                    appeared = true
                }
            }
        }
    }
}

struct ResultSectionCard<Content: View>: View {
    let title: String
    let icon: String
    let tint: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: tint)
    }
}

// MARK: - Toasts

struct SystemToast: Identifiable, Equatable {
    let id = UUID()
    var title: String
    var message: String?
    var icon: String
    var tint: Color
    var xp: Int?
    var tokens: Int?

    var announcement: String {
        var parts = [title, message].compactMap { $0 }
        if let xp, xp != 0 {
            parts.append(RewardChip.Kind.xp.spokenValue(xp))
        }
        if let tokens, tokens != 0 {
            parts.append(RewardChip.Kind.tokens.spokenValue(tokens))
        }
        return parts.joined(separator: ". ")
    }
}

/// Brief feedback that leaves the current controls available.
@Observable
final class SystemToastCenter {
    static let shared = SystemToastCenter()

    private(set) var current: SystemToast?
    private var dismissTask: Task<Void, Never>?

    func show(_ toast: SystemToast, duration: Duration = .seconds(3.5)) {
        dismissTask?.cancel()
        current = toast
        AccessibilityNotification.Announcement(toast.announcement).post()
        dismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.current = nil
        }
    }
}

struct SystemToastView: View {
    let toast: SystemToast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacks = dynamicTypeSize.isAccessibilitySize
        let layout = stacks
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        let shape = RoundedRectangle(cornerRadius: AppTheme.Radius.panel, style: .continuous)

        layout {
            HStack(alignment: .top, spacing: 10) {
                IconBadge(systemImage: toast.icon, tint: toast.tint, size: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text(toast.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(2)
                    if let message = toast.message {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if toast.xp.map({ $0 != 0 }) == true || toast.tokens.map({ $0 != 0 }) == true {
                HStack(spacing: 6) {
                    if let xp = toast.xp, xp != 0 {
                        RewardChip(kind: .xp, value: xp)
                    }
                    if let tokens = toast.tokens, tokens != 0 {
                        RewardChip(kind: .tokens, value: tokens)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: 520)
        .background(AppTheme.elevatedSurface, in: shape)
        .overlay(shape.strokeBorder(toast.tint.opacity(0.35), lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 10, y: 3)
        .accessibilityHidden(true)
    }
}

struct SystemToastHostModifier: ViewModifier {
    let isActive: Bool
    private let center = SystemToastCenter.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                ZStack {
                    if isActive, let toast = center.current {
                        SystemToastView(toast: toast)
                            .padding(.horizontal, 16)
                            .padding(.top, 52)
                            .transition(.opacity)
                            .id(toast.id)
                    }
                }
                .allowsHitTesting(false)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: center.current?.id)
            }
    }
}

extension View {
    func systemToastHost(isActive: Bool = true) -> some View {
        modifier(SystemToastHostModifier(isActive: isActive))
    }
}
