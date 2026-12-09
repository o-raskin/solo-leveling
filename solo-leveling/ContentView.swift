import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ContentView: View {
    var body: some View {
        RootTabView()
    }
}

enum AppTab: Hashable {
    case dashboard
    case training
    case quests
    case history
    case profile
}

struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("dailyReminderEnabled") private var dailyReminderEnabled = false
    @AppStorage("dailyReminderHour") private var dailyReminderHour = 23
    @AppStorage("dailyReminderMinute") private var dailyReminderMinute = 0
    @State private var selectedTab: AppTab = .dashboard

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(selectedTab: $selectedTab)
                .tabItem { Label("Dashboard", systemImage: "sparkles") }
                .tag(AppTab.dashboard)
            TrainingView()
                .tabItem { Label("Training", systemImage: "figure.strengthtraining.traditional") }
                .tag(AppTab.training)
            DailyQuestsView()
                .tabItem { Label("Quests", systemImage: "checklist") }
                .tag(AppTab.quests)
            TrainingHistoryView()
                .tabItem { Label("History", systemImage: "list.bullet.rectangle.portrait.fill") }
                .tag(AppTab.history)
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
                .tag(AppTab.profile)
        }
        .tint(AppTheme.cyan)
        .toolbarBackground(AppTheme.abyss, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .onChange(of: selectedTab) { _, _ in
            HapticFeedback.strongImpact()
        }
        .task {
            SeedDataService.seedIfNeeded(modelContext: modelContext)
            _ = await DailyReminderNotificationService.sync(
                enabled: dailyReminderEnabled,
                hour: dailyReminderHour,
                minute: dailyReminderMinute
            )
        }
    }
}

struct RankBadgeView: View {
    let profile: UserProfile
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBreathing = false
    @State private var isTransfusing = false
    @State private var firePhase = false

    private var effect: RankBadgeEffect {
        RankBadgeEffect(rankCode: profile.rankCode)
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(effect.background)

            if effect.fireCount > 0 {
                RankFireLayer(count: effect.fireCount, intensity: effect.fireIntensity, isActive: firePhase)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .allowsHitTesting(false)
            }

            if effect.hasTransfusion {
                RankTransfusionLayer(isActive: isTransfusing, opacity: effect.transfusionOpacity)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .allowsHitTesting(false)
            }

            VStack(spacing: 5) {
                Image(systemName: ProgressionService.rankIcon(for: profile.rankCode))
                    .font(.title2.weight(.black))
                    .shadow(color: effect.glowColor.opacity(0.72), radius: 8)
                Text("\(profile.rankCode)-Rank")
                    .font(.headline.weight(.black))
                Text("Level \(profile.level)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .foregroundStyle(AppTheme.textPrimary)
            .padding(8)
        }
        .frame(width: 104, height: 92)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(effect.borderColor.opacity(isBreathing ? effect.borderMaxOpacity : effect.borderMinOpacity), lineWidth: effect.borderWidth)
        )
        .scaleEffect(isBreathing ? effect.breathScale : 1)
        .shadow(color: effect.glowColor.opacity(isBreathing ? effect.glowMaxOpacity : effect.glowMinOpacity), radius: isBreathing ? effect.glowMaxRadius : effect.glowMinRadius, y: 6)
        .animation(.easeInOut(duration: effect.breathDuration).repeatForever(autoreverses: true), value: isBreathing)
        .animation(.easeInOut(duration: effect.fireDuration).repeatForever(autoreverses: true), value: firePhase)
        .onAppear {
            isBreathing = !reduceMotion
            firePhase = !reduceMotion
            isTransfusing = !reduceMotion
        }
        .onDisappear {
            isBreathing = false
            firePhase = false
            isTransfusing = false
        }
    }
}

private struct RankBadgeEffect {
    let rankCode: String

    var background: AnyShapeStyle {
        switch rankCode {
        case "S":
            AnyShapeStyle(LinearGradient(colors: [Color.black, Color(red: 0.45, green: 0.08, blue: 0.02), AppTheme.purple], startPoint: .topLeading, endPoint: .bottomTrailing))
        case "A":
            AnyShapeStyle(LinearGradient(colors: [AppTheme.elevatedSurface, Color(red: 0.62, green: 0.16, blue: 0.04), AppTheme.warning], startPoint: .topLeading, endPoint: .bottomTrailing))
        case "B":
            AnyShapeStyle(LinearGradient(colors: [AppTheme.elevatedSurface, Color(red: 0.42, green: 0.10, blue: 0.03), AppTheme.purple.opacity(0.86)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case "C":
            AnyShapeStyle(LinearGradient(colors: [AppTheme.elevatedSurface, Color(red: 0.28, green: 0.10, blue: 0.04), AppTheme.blue.opacity(0.70)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case "D":
            AnyShapeStyle(LinearGradient(colors: [AppTheme.elevatedSurface, AppTheme.blue.opacity(0.72), AppTheme.purple.opacity(0.72)], startPoint: .topLeading, endPoint: .bottomTrailing))
        default:
            AnyShapeStyle(AppTheme.glowGradient.opacity(0.88))
        }
    }

    var breathScale: Double {
        switch rankCode {
        case "S": 1.035
        case "A": 1.025
        case "D": 1.020
        case "E": 1.010
        default: 1.014
        }
    }

    var breathDuration: Double {
        switch rankCode {
        case "S": 1.18
        case "A": 1.28
        case "D": 1.36
        case "E": 1.65
        default: 1.48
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

    var fireDuration: Double {
        switch rankCode {
        case "S": 0.86
        case "A": 1.02
        case "B": 1.22
        default: 1.36
        }
    }

    var hasTransfusion: Bool { rankCode == "A" || rankCode == "S" }
    var transfusionOpacity: Double { rankCode == "S" ? 0.62 : 0.44 }
    var glowColor: Color { fireCount > 0 ? AppTheme.warning : AppTheme.cyan }
    var borderColor: Color { rankCode == "S" ? Color.white : glowColor }
    var borderWidth: Double { rankCode == "S" ? 1.8 : 1.2 }
    var borderMinOpacity: Double { rankCode == "E" ? 0.24 : 0.34 }
    var borderMaxOpacity: Double { rankCode == "S" ? 0.95 : 0.70 }
    var glowMinOpacity: Double { rankCode == "E" ? 0.12 : 0.18 }
    var glowMaxOpacity: Double { rankCode == "S" ? 0.82 : rankCode == "A" ? 0.66 : rankCode == "D" ? 0.38 : 0.30 }
    var glowMinRadius: Double { rankCode == "E" ? 8 : 10 }
    var glowMaxRadius: Double { rankCode == "S" ? 32 : rankCode == "A" ? 26 : rankCode == "D" ? 18 : 16 }
}

private struct RankFireLayer: View {
    let count: Int
    let intensity: Double
    let isActive: Bool

    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { index in
                let position = firePosition(for: index)
                Image(systemName: "flame.fill")
                    .font(.system(size: flameSize(for: index), weight: .black))
                    .foregroundStyle(flameGradient)
                    .opacity(isActive ? 0.22 + intensity * 0.48 : 0.10 + intensity * 0.18)
                    .offset(x: position.x, y: isActive ? position.y - flameLift(for: index) : position.y)
                    .rotationEffect(.degrees(isActive ? Double(index % 2 == 0 ? 8 : -8) : 0))
                    .blur(radius: 0.35)
            }
        }
    }

    private var flameGradient: LinearGradient {
        LinearGradient(colors: [Color.white.opacity(0.82), Color.yellow, AppTheme.warning, Color.red.opacity(0.82)], startPoint: .top, endPoint: .bottom)
    }

    private func firePosition(for index: Int) -> CGPoint {
        let xPositions: [Double] = [-42, -28, -14, 0, 14, 28, 42, -36, 36, 0]
        let x = xPositions[index % xPositions.count]
        let y = index % 3 == 0 ? 28 : 34
        return CGPoint(x: x, y: Double(y))
    }

    private func flameSize(for index: Int) -> Double {
        (11 + Double((index % 3) * 3)) * (0.78 + intensity * 0.55)
    }

    private func flameLift(for index: Int) -> Double {
        (4 + Double(index % 4)) * (0.5 + intensity)
    }
}

private struct RankTransfusionLayer: View {
    let isActive: Bool
    let opacity: Double

    var body: some View {
        GeometryReader { proxy in
            LinearGradient(
                colors: [
                    Color.clear,
                    Color.white.opacity(opacity),
                    AppTheme.cyan.opacity(opacity * 0.70),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: proxy.size.width * 0.42, height: proxy.size.height * 1.7)
            .rotationEffect(.degrees(22))
            .offset(x: isActive ? proxy.size.width * 1.16 : -proxy.size.width * 0.62, y: -proxy.size.height * 0.32)
            .animation(.easeInOut(duration: 1.65).repeatForever(autoreverses: false), value: isActive)
        }
    }
}

struct XPProgressBar: View {
    let currentXP: Int
    let neededXP: Int
    private var progress: Double { neededXP > 0 ? min(Double(currentXP) / Double(neededXP), 1) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10))
                    Capsule().fill(AppTheme.glowGradient).frame(width: max(proxy.size.width * progress, 8))
                }
            }
            .frame(height: 12)
            Text("\(currentXP) / \(neededXP) XP")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}

struct RankProgressionView: View {
    let profile: UserProfile

    private var levelProgress: (level: Int, currentXP: Int) {
        ProgressionService.levelProgress(fromTotalXP: profile.totalXP)
    }

    private var summaries: [RankProgressSummary] {
        ProgressionService.rankProgress(fromTotalXP: profile.totalXP)
    }

    private var currentRankCode: String {
        ProgressionService.rankCode(for: levelProgress.level)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                progressionHeader

                ForEach(summaries) { summary in
                    RankProgressCard(summary: summary)
                }
            }
            .padding()
        }
        .contentHeaderNavigation()
        .shadowFitBackground()
    }

    private var progressionHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            SystemScreenHeader(
                eyebrow: "Hunter ladder",
                title: "\(currentRankCode)-Rank Awakening",
                subtitle: "Level \(levelProgress.level) • \(profile.totalXP.formatted()) total XP",
                icon: ProgressionService.rankIcon(for: currentRankCode),
                tint: rankTint(currentRankCode)
            )

            GateProgressRail(
                current: levelProgress.currentXP,
                required: ProgressionService.xpNeeded(for: levelProgress.level),
                tint: rankTint(currentRankCode),
                label: "Current level"
            )
        }
    }
}

private struct RankProgressCard: View {
    let summary: RankProgressSummary

    private var tint: Color { rankTint(summary.code) }
    private var statusText: String {
        if summary.isCompleted { return "completed" }
        if summary.isActive { return "current" }
        return "locked"
    }

    private var levelText: String {
        summary.isOpenEnded
            ? "Levels \(summary.startLevel)+ · showing through \(summary.endLevel)"
            : "Levels \(summary.startLevel)-\(summary.endLevel)"
    }

    private var activeSegment: RankProgressSegment? {
        summary.segments.first { $0.progress < 1 && $0.earnedXP > 0 }
            ?? (summary.isActive ? summary.segments.first { $0.progress < 1 } : nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: ProgressionService.rankIcon(for: summary.code))
                    .font(.headline.weight(.black))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("\(summary.code)-Rank")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(levelText)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 0)
                PillView(text: statusText, tint: summary.isCompleted ? .green : summary.isActive ? tint : .gray)
            }

            RankSegmentedProgressBar(segments: summary.segments, tint: tint)

            HStack {
                Text("\(summary.earnedXP.formatted()) / \(summary.requiredXP.formatted()) XP")
                    .font(.caption.weight(.black))
                    .foregroundStyle(summary.isActive || summary.isCompleted ? tint : AppTheme.textSecondary)
                Spacer()
                Text("\(Int((summary.progress * 100).rounded()))%")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if let activeSegment {
                Text("Level \(activeSegment.level): \(activeSegment.earnedXP.formatted()) / \(activeSegment.requiredXP.formatted()) XP")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .systemPanel(tint: tint, active: summary.isActive)
        .systemScanline(tint: tint, active: summary.isActive)
        .opacity(summary.isActive || summary.isCompleted ? 1 : 0.58)
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(summary.isActive ? tint.opacity(0.72) : .clear, lineWidth: 1.5)
        )
    }
}

private struct RankSegmentedProgressBar: View {
    let segments: [RankProgressSegment]
    let tint: Color

    private let spacing: CGFloat = 3

    var body: some View {
        GeometryReader { proxy in
            let totalXP = max(segments.reduce(0) { $0 + $1.requiredXP }, 1)
            let spacingWidth = spacing * CGFloat(max(segments.count - 1, 0))
            let availableWidth = max(proxy.size.width - spacingWidth, 0)

            HStack(spacing: spacing) {
                ForEach(segments) { segment in
                    let segmentWidth = availableWidth * CGFloat(segment.requiredXP) / CGFloat(totalXP)

                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(Color.white.opacity(0.09))
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(segment.progress >= 1 ? AnyShapeStyle(tint) : AnyShapeStyle(AppTheme.glowGradient))
                            .frame(width: segmentWidth * segment.progress)
                    }
                    .frame(width: segmentWidth)
                    .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                    .accessibilityLabel("Level \(segment.level)")
                    .accessibilityValue("\(segment.earnedXP) of \(segment.requiredXP) XP")
                }
            }
        }
        .frame(height: 18)
    }
}

private func rankTint(_ rankCode: String) -> Color {
    switch rankCode {
    case "S": return Color.white
    case "A": return AppTheme.warning
    case "B": return Color(red: 1.0, green: 0.36, blue: 0.18)
    case "C": return AppTheme.purple
    case "D": return AppTheme.blue
    default: return AppTheme.cyan
    }
}

struct StatCardView: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.black))
                    .foregroundStyle(tint)
                    .frame(width: 34, height: 34)
                    .background(tint.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(tint.opacity(0.28), lineWidth: 1)
                    )
                Spacer(minLength: 0)
                SystemCornerGlyph(tint: tint.opacity(0.50))
                    .frame(width: 32, height: 18)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(value)
                    .font(.title3.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 78, alignment: .leading)
        .systemPanel(tint: tint)
    }
}

struct DashboardStatButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        StrongHapticButtonStyleBody(label: configuration.label, isPressed: configuration.isPressed)
    }
}

private struct StrongHapticButtonStyleBody<Label: View>: View {
    let label: Label
    let isPressed: Bool
    @State private var wasPressed = false

    var body: some View {
        label
            .brightness(isPressed ? 0.08 : 0)
            .opacity(isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.06), value: isPressed)
            .onChange(of: isPressed) { _, newValue in
                if newValue && !wasPressed {
                    HapticFeedback.strongImpact()
                }
                wasPressed = newValue
            }
    }
}

private struct BreathingGlowModifier: ViewModifier {
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isGlowing = false

    func body(content: Content) -> some View {
        content
            .shadow(color: tint.opacity(isGlowing ? 0.58 : 0.08), radius: isGlowing ? 30 : 8, y: 8)
            .shadow(color: tint.opacity(isGlowing ? 0.26 : 0.04), radius: isGlowing ? 12 : 3, y: 3)
            .animation(.easeInOut(duration: 1.55).repeatForever(autoreverses: true), value: isGlowing)
            .onAppear {
                isGlowing = !reduceMotion
            }
            .onDisappear {
                isGlowing = false
            }
    }
}

private struct RedeemableRewardGlowModifier: ViewModifier {
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isGlowing = false

    private var yellowGradient: LinearGradient {
        LinearGradient(
            colors: [
                AppTheme.warning,
                Color.yellow.opacity(0.92),
                Color.white.opacity(0.78),
                AppTheme.warning
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(
                        yellowGradient,
                        lineWidth: isActive ? 2.2 : 0
                    )
                    .opacity(isActive ? (isGlowing ? 0.92 : 0.34) : 0)
            )
            .shadow(color: AppTheme.warning.opacity(isActive ? (isGlowing ? 0.58 : 0.12) : 0), radius: isGlowing ? 28 : 8, y: 8)
            .shadow(color: Color.yellow.opacity(isActive ? (isGlowing ? 0.26 : 0.05) : 0), radius: isGlowing ? 14 : 4, y: 4)
            .animation(.easeInOut(duration: 1.45).repeatForever(autoreverses: true), value: isGlowing)
            .onAppear {
                if isActive && !reduceMotion {
                    isGlowing = true
                }
            }
            .onChange(of: isActive) { _, newValue in
                isGlowing = newValue && !reduceMotion
            }
    }
}

private struct RedeemButtonShimmerModifier: ViewModifier {
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHighlighted = false

    private var borderGradient: LinearGradient {
        LinearGradient(
            colors: [
                AppTheme.warning.opacity(0.45),
                Color.yellow.opacity(0.95),
                Color.white.opacity(0.86),
                Color.yellow.opacity(0.95),
                AppTheme.warning.opacity(0.45)
            ],
            startPoint: isHighlighted ? .topTrailing : .bottomLeading,
            endPoint: isHighlighted ? .bottomLeading : .topTrailing
        )
    }

    func body(content: Content) -> some View {
        content
            .buttonBorderShape(.roundedRectangle(radius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(borderGradient, lineWidth: isActive ? 1.6 : 0)
                    .opacity(isActive ? (isHighlighted ? 0.95 : 0.48) : 0)
                    .allowsHitTesting(false)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.white.opacity(isActive && isHighlighted ? 0.28 : 0), lineWidth: 0.8)
                    .blur(radius: 0.7)
                    .allowsHitTesting(false)
            )
            .animation(.easeInOut(duration: 1.65).repeatForever(autoreverses: true), value: isHighlighted)
            .onAppear {
                guard isActive && !reduceMotion else { return }
                isHighlighted = true
            }
            .onChange(of: isActive) { _, newValue in
                isHighlighted = newValue && !reduceMotion
            }
    }
}

extension View {
    func breathingGlow(tint: Color) -> some View {
        modifier(BreathingGlowModifier(tint: tint))
    }

    func redeemableRewardGlow(active: Bool) -> some View {
        modifier(RedeemableRewardGlowModifier(isActive: active))
    }

    func redeemButtonShimmer(active: Bool) -> some View {
        modifier(RedeemButtonShimmerModifier(isActive: active))
    }
}

struct PrimaryActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.abyss)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.92))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(title)
                    .font(.headline.weight(.black))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                Spacer(minLength: 0)
                SystemCornerGlyph(tint: AppTheme.abyss.opacity(0.58))
                    .frame(width: 34, height: 18)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(DashboardStatButtonStyle())
        .foregroundStyle(AppTheme.abyss)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(AppTheme.glowGradient)
                .overlay(AppTheme.panelGradient.opacity(0.48))
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.white.opacity(0.24), lineWidth: 1)
        )
        .shadow(color: AppTheme.cyan.opacity(0.24), radius: 16, y: 7)
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct RestDayDashboardButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "moon.zzz.fill")
                    .font(.title3.weight(.black))
                    .foregroundStyle(AppTheme.cyan)
                    .frame(width: 42, height: 42)
                    .background(AppTheme.cyan.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Mark Rest Day")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Valid recovery day • no penalty")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .systemPanel(tint: AppTheme.recovery)
        }
        .buttonStyle(DashboardStatButtonStyle())
    }
}

struct PillView: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.black))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(tint.opacity(0.24))
                    .overlay(tint.opacity(0.32))
            )
            .overlay(
                Capsule()
                    .stroke(tint.opacity(0.68), lineWidth: 1)
            )
            .shadow(color: tint.opacity(0.16), radius: 8, y: 3)
            .clipShape(Capsule())
    }
}

private struct SystemPanelModifier: ViewModifier {
    let tint: Color
    let isActive: Bool

    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppTheme.cardGradient)
                    .overlay(AppTheme.panelGradient)
                    .overlay(tint.opacity(isActive ? 0.055 : 0.025))
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.clear, tint.opacity(isActive ? 0.76 : 0.30), Color.white.opacity(isActive ? 0.24 : 0.06), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 1)
                    .padding(.horizontal, 12)
            }
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(tint.opacity(isActive ? 0.86 : 0.42))
                    .frame(width: isActive ? 3 : 2)
                    .padding(.vertical, 10)
            }
            .overlay(alignment: .topTrailing) {
                SystemCornerGlyph(tint: tint.opacity(isActive ? 0.72 : 0.34))
                    .frame(width: 42, height: 22)
                    .padding(8)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(tint.opacity(isActive ? 0.54 : 0.24), lineWidth: isActive ? 1.2 : 1)
            )
            .overlay(alignment: .bottomTrailing) {
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { index in
                        Rectangle()
                            .fill(tint.opacity(0.16 - (Double(index) * 0.035)))
                            .frame(width: 22 - CGFloat(index * 4), height: 1)
                    }
                }
                .padding(10)
            }
            .shadow(color: tint.opacity(isActive ? 0.22 : 0.10), radius: isActive ? 24 : 14, y: 10)
            .shadow(color: Color.black.opacity(0.36), radius: 18, y: 10)
    }
}

private struct SystemCornerGlyph: View {
    let tint: Color

    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: size.width * 0.20, y: 0))
            path.addLine(to: CGPoint(x: size.width, y: 0))
            path.addLine(to: CGPoint(x: size.width, y: size.height * 0.26))
            path.move(to: CGPoint(x: size.width * 0.58, y: size.height * 0.48))
            path.addLine(to: CGPoint(x: size.width, y: size.height * 0.48))
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            context.stroke(path, with: .color(tint), lineWidth: 1)
        }
        .allowsHitTesting(false)
    }
}

private struct SystemScanlineOverlay: ViewModifier {
    let tint: Color
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isScanning = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if isActive && !reduceMotion {
                    GeometryReader { proxy in
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [.clear, tint.opacity(0.20), Color.white.opacity(0.20), .clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 32)
                            .offset(y: isScanning ? proxy.size.height + 36 : -44)
                            .blendMode(.screen)
                            .onAppear {
                                isScanning = true
                            }
                            .animation(.easeInOut(duration: 2.8).repeatForever(autoreverses: false), value: isScanning)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .allowsHitTesting(false)
                }
            }
    }
}

extension View {
    fileprivate func systemPanel(tint: Color = AppTheme.cyan, active: Bool = false) -> some View {
        modifier(SystemPanelModifier(tint: tint, isActive: active))
    }

    fileprivate func systemScanline(tint: Color = AppTheme.cyan, active: Bool = true) -> some View {
        modifier(SystemScanlineOverlay(tint: tint, isActive: active))
    }

    fileprivate func hiddenRootNavigationBar() -> some View {
        toolbar(.hidden, for: .navigationBar)
    }

    fileprivate func contentHeaderNavigation() -> some View {
        navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
    }

    fileprivate func tabBarCollisionGuard(height: CGFloat = 112) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            ZStack(alignment: .bottom) {
                LinearGradient(
                    colors: [
                        AppTheme.abyss.opacity(0),
                        AppTheme.abyss.opacity(0.86),
                        AppTheme.abyss
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: height)

                AppTheme.abyss
                    .frame(height: 44)
            }
            .background(alignment: .bottom) {
                AppTheme.abyss
                    .frame(height: 120)
                    .offset(y: 120)
                    .ignoresSafeArea(.container, edges: .bottom)
            }
            .allowsHitTesting(false)
        }
    }
}

private struct SystemScreenHeader: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3.weight(.black))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(tint.opacity(0.88))
                        .overlay(AppTheme.manaGradient.opacity(0.24))
                )
                .shadow(color: tint.opacity(0.42), radius: 16, y: 6)

            VStack(alignment: .leading, spacing: 5) {
                Text(eyebrow.uppercased())
                    .font(.caption2.weight(.black))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.title3.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                Text(subtitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .systemPanel(tint: tint, active: true)
        .systemScanline(tint: tint)
    }
}

private struct SystemSectionHeader: View {
    let title: String
    let subtitle: String?
    let icon: String
    let tint: Color
    let action: AnyView?

    init(title: String, subtitle: String? = nil, icon: String, tint: Color, action: AnyView? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.tint = tint
        self.action = action
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.black))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.textMuted)
                }
            }

            Spacer(minLength: 0)
            action
        }
    }
}

private struct SystemIconButton: View {
    let icon: String
    let tint: Color

    var body: some View {
        Image(systemName: icon)
            .font(.subheadline.weight(.black))
            .foregroundStyle(tint)
            .frame(width: 36, height: 36)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(tint.opacity(0.32), lineWidth: 1)
            )
    }
}

private struct SystemStatusStrip: View {
    let text: String
    let icon: String
    let tint: Color

    var body: some View {
        Label(text, systemImage: icon)
            .font(.caption.weight(.black))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(0.10))
                    .overlay(AppTheme.panelGradient.opacity(0.25))
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(tint.opacity(0.22), lineWidth: 1)
            )
    }
}

private struct GateProgressRail: View {
    let current: Int
    let required: Int
    let tint: Color
    let label: String

    private var progress: Double {
        guard required > 0 else { return 0 }
        return min(max(Double(current) / Double(required), 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label.uppercased())
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.textMuted)
                Spacer()
                Text("\(min(current, required))/\(required)")
                    .font(.caption.weight(.black))
                    .foregroundStyle(progress >= 1 ? .green : tint)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.09))
                    Capsule()
                        .fill(progress >= 1 ? AnyShapeStyle(Color.green) : AnyShapeStyle(AppTheme.manaGradient))
                        .frame(width: max(proxy.size.width * CGFloat(progress), progress > 0 ? 8 : 0))
                        .shadow(color: tint.opacity(0.38), radius: 8, y: 2)
                }
            }
            .frame(height: 9)
        }
    }
}

private struct HunterCommandLabel: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.abyss)
                .frame(width: 38, height: 38)
                .background(tint)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .shadow(color: tint.opacity(0.38), radius: 12, y: 5)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                Text(subtitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
        }
        .systemPanel(tint: tint, active: true)
        .systemScanline(tint: tint, active: true)
    }
}

private struct HunterRankGateCard: View {
    let profile: UserProfile

    var body: some View {
        HStack(spacing: 16) {
            RankBadgeView(profile: profile)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(AppTheme.cyan.opacity(0.34), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("HUNTER GATE")
                        .font(.caption2.weight(.black))
                        .foregroundStyle(AppTheme.cyan)
                    Text("\(profile.rankCode)-Rank Hunter")
                        .font(.title3.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    Text("Level \(profile.level) / \(profile.totalXP.formatted()) total XP")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                XPProgressBar(currentXP: profile.currentXP, neededXP: ProgressionService.xpNeeded(for: profile.level))
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.black))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .systemPanel(tint: rankTint(profile.rankCode), active: true)
        .systemScanline(tint: rankTint(profile.rankCode))
    }
}

private struct HunterMissionDeck: View {
    let nextProtocol: TrainingProtocol?
    let strengthWeekProgress: StrengthWeekProgress
    let weeklyCardioCount: Int
    let todayQuestCount: Int
    let onLogCardio: () -> Void
    let onOpenQuests: () -> Void

    private var strengthRequired: Int { max(strengthWeekProgress.required, 1) }
    private var isStrengthComplete: Bool { strengthWeekProgress.isComplete }
    private var isCardioComplete: Bool { weeklyCardioCount >= 2 }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SystemSectionHeader(
                title: "Active System Contract",
                subtitle: "Primary objective selected from current weekly state.",
                icon: "scope",
                tint: primaryTint
            )

            VStack(spacing: 10) {
                GateProgressRail(
                    current: strengthWeekProgress.completed,
                    required: strengthRequired,
                    tint: AppTheme.warning,
                    label: "Strength gate"
                )
                GateProgressRail(
                    current: weeklyCardioCount,
                    required: 2,
                    tint: AppTheme.cyan,
                    label: "Cardio gate"
                )
            }

            Divider()
                .overlay(Color.white.opacity(0.10))

            HStack(spacing: 10) {
                missionStatePill(
                    title: isStrengthComplete ? "Strength clear" : "Strength pending",
                    icon: "figure.strengthtraining.traditional",
                    tint: isStrengthComplete ? .green : AppTheme.warning
                )
                missionStatePill(
                    title: isCardioComplete ? "Cardio clear" : "Cardio pending",
                    icon: "heart.fill",
                    tint: isCardioComplete ? .green : AppTheme.cyan
                )
            }

            primaryAction
        }
        .systemPanel(tint: primaryTint, active: true)
    }

    @ViewBuilder
    private var primaryAction: some View {
        if !isStrengthComplete, let nextProtocol {
            NavigationLink {
                TrainingDetailView(training: nextProtocol)
            } label: {
                HunterCommandLabel(
                    title: "Enter Strength Gate",
                    subtitle: nextProtocol.title,
                    icon: "figure.strengthtraining.traditional",
                    tint: AppTheme.warning
                )
            }
            .buttonStyle(DashboardStatButtonStyle())
        } else if !isCardioComplete {
            Button {
                onLogCardio()
            } label: {
                HunterCommandLabel(
                    title: "Log Cardio Gate",
                    subtitle: "Complete weekly directive \(weeklyCardioCount)/2",
                    icon: "heart.fill",
                    tint: AppTheme.cyan
                )
            }
            .buttonStyle(DashboardStatButtonStyle())
        } else {
            Button {
                onOpenQuests()
            } label: {
                HunterCommandLabel(
                    title: "Review Daily Directives",
                    subtitle: "\(todayQuestCount) quest logs today",
                    icon: "checklist.checked",
                    tint: AppTheme.blue
                )
            }
            .buttonStyle(DashboardStatButtonStyle())
        }
    }

    private var primaryTint: Color {
        if !isStrengthComplete { return AppTheme.warning }
        if !isCardioComplete { return AppTheme.cyan }
        return AppTheme.blue
    }

    private func missionStatePill(title: String, icon: String, tint: Color) -> some View {
        Label(title, systemImage: icon)
            .font(.caption2.weight(.black))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(tint.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(tint.opacity(0.22), lineWidth: 1)
            )
    }
}

struct DashboardView: View {
    @Binding var selectedTab: AppTab
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var trainingCompletions: [TrainingCompletion]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    @State private var showCardioLog = false
    @State private var showPenalty = false
    @State private var showRestDay = false

    private var profile: UserProfile? { profiles.first }
    private var weeklyCardioCount: Int { min(ProgressionService.weeklyCardioSessions(from: cardioSessions).filter(\.countedTowardMandatoryWeeklyTarget).count, 2) }
    private var nextProtocol: TrainingProtocol? { protocols.first { $0.trainingNumber == (profile?.currentTrainingIndex ?? 1) } }
    private var todayQuestCount: Int { questCompletions.filter { Calendar.current.isDateInToday($0.completedAt) }.count }
    private var strengthWeekProgress: StrengthWeekProgress {
        ProgressionService.weeklyStrengthProgress(
            protocols: protocols,
            completions: trainingCompletions,
            currentTrainingIndex: profile?.currentTrainingIndex ?? 1
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SystemScreenHeader(
                        eyebrow: "System online",
                        title: "Hunter Dashboard",
                        subtitle: "Weekly gates, daily directives, and reward vault status.",
                        icon: "sparkles",
                        tint: AppTheme.cyan
                    )

                    if let profile {
                        NavigationLink {
                            RankProgressionView(profile: profile)
                        } label: {
                            HunterRankGateCard(profile: profile)
                        }
                        .buttonStyle(DashboardStatButtonStyle())

                        HunterMissionDeck(
                            nextProtocol: nextProtocol,
                            strengthWeekProgress: strengthWeekProgress,
                            weeklyCardioCount: weeklyCardioCount,
                            todayQuestCount: todayQuestCount,
                            onLogCardio: { showCardioLog = true },
                            onOpenQuests: { selectedTab = .quests }
                        )

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            NavigationLink {
                                RewardsView(wrapInNavigation: false)
                            } label: {
                                StatCardView(title: "Reward Tokens", value: "\(profile.rewardTokens)", icon: "hexagon.fill", tint: AppTheme.warning)
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                            .accessibilityIdentifier("dashboardRewardTokensCard")
                            Button { showPenalty = true } label: {
                                StatCardView(title: "Penalty Debt", value: "\(profile.penaltyDebt)", icon: "exclamationmark.triangle.fill", tint: .red)
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                        }

                        RestDayDashboardButton { showRestDay = true }
                    }
                }
                .padding()
                .padding(.bottom, 24)
            }
            .tabBarCollisionGuard()
            .hiddenRootNavigationBar()
            .shadowFitBackground()
            .sheet(isPresented: $showCardioLog) { CardioLogView() }
            .sheet(isPresented: $showPenalty) { PenaltyReportView() }
            .sheet(isPresented: $showRestDay) { RestDayReportView() }
        }
    }

}

struct TrainingView: View {
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]
    @Query private var exercises: [TrainingExercise]
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var completions: [TrainingCompletion]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @State private var showCardioLog = false

    private var profile: UserProfile? { profiles.first }
    private var weeklyCardioCount: Int { min(ProgressionService.weeklyCardioSessions(from: cardioSessions).filter(\.countedTowardMandatoryWeeklyTarget).count, 2) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SystemScreenHeader(
                        eyebrow: "Mission board",
                        title: "Training Protocols",
                        subtitle: "Advance through strength gates and complete weekly cardio directives.",
                        icon: "figure.strengthtraining.traditional",
                        tint: AppTheme.warning
                    )
                    strengthSection
                    cardioSection
                }
                .padding()
                .padding(.bottom, 24)
            }
            .tabBarCollisionGuard()
            .hiddenRootNavigationBar()
            .shadowFitBackground()
            .sheet(isPresented: $showCardioLog) { CardioLogView() }
        }
    }

    private var strengthSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SystemSectionHeader(
                title: "Strength Gates",
                subtitle: "Current protocol unlocks the next mission.",
                icon: "figure.strengthtraining.traditional",
                tint: AppTheme.warning,
                action: AnyView(
                    NavigationLink {
                        ExerciseProgressionView()
                    } label: {
                        SystemIconButton(icon: "chart.line.uptrend.xyaxis", tint: AppTheme.cyan)
                    }
                    .buttonStyle(DashboardStatButtonStyle())
                    .accessibilityLabel("Exercise Progress")
                )
            )

            ForEach([1, 2, 3, 4], id: \.self) { week in
                Text("WEEK \(week)")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.cyan)
                    .padding(.top, week == 1 ? 0 : 4)
                ForEach(protocols.filter { $0.weekNumber == week }) { training in
                    let trainingStatus = status(for: training)
                    if canOpen(training) {
                        NavigationLink {
                            TrainingDetailView(training: training)
                        } label: {
                            TrainingProtocolCard(training: training, exerciseCount: exercises.filter { $0.trainingProtocol?.id == training.id }.count, status: trainingStatus)
                        }
                        .buttonStyle(DashboardStatButtonStyle())
                        .accessibilityIdentifier("trainingProtocol-\(training.trainingNumber)")
                    } else {
                        TrainingProtocolCard(training: training, exerciseCount: exercises.filter { $0.trainingProtocol?.id == training.id }.count, status: trainingStatus)
                            .opacity(0.62)
                    }
                }
            }
        }
    }

    private var cardioSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SystemSectionHeader(
                title: "Cardio Directives",
                subtitle: "Two counted sessions complete the weekly gate.",
                icon: "heart.fill",
                tint: AppTheme.cyan,
                action: AnyView(
                    NavigationLink {
                        CardioProgressionView()
                    } label: {
                        SystemIconButton(icon: "chart.line.uptrend.xyaxis", tint: AppTheme.cyan)
                    }
                    .buttonStyle(DashboardStatButtonStyle())
                    .accessibilityLabel("Cardio Activity Progress")
                )
            )
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Weekly Cardio Protocol").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                        Text("Mandatory: 2 sessions/week • Max recommended: 3")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    PillView(text: "\(weeklyCardioCount)/2", tint: weeklyCardioCount >= 2 ? .green : AppTheme.warning)
                }
                PrimaryActionButton(title: "Log Cardio", systemImage: "heart.fill") { showCardioLog = true }
            }
            .systemPanel(tint: weeklyCardioCount >= 2 ? .green : AppTheme.cyan, active: weeklyCardioCount < 2)
            .systemScanline(tint: weeklyCardioCount >= 2 ? .green : AppTheme.cyan, active: weeklyCardioCount < 2)
        }
    }

    private func status(for training: TrainingProtocol) -> String {
        if training.trainingNumber == profile?.currentTrainingIndex { return "recommended" }
        if isCompletedInCurrentCycle(training) { return "completed" }
        return "locked"
    }

    private func canOpen(_ training: TrainingProtocol) -> Bool {
        training.trainingNumber == profile?.currentTrainingIndex
    }

    private func isCompletedInCurrentCycle(_ training: TrainingProtocol) -> Bool {
        completions.contains {
            !$0.isReverted &&
            $0.trainingProtocol?.id == training.id &&
            isInCurrentTrainingCycle($0)
        }
    }

    private func isInCurrentTrainingCycle(_ completion: TrainingCompletion) -> Bool {
        guard let cycleStart = currentCycleStartedAt else { return true }
        return completion.completedAt > cycleStart
    }

    private var currentCycleStartedAt: Date? {
        completions
            .filter { !$0.isReverted && $0.trainingProtocol?.trainingNumber == 11 }
            .map(\.completedAt)
            .max()
    }
}

private struct CardioActivityDefinition: Identifiable {
    let id: String
    let title: String
    let icon: String

    static let standard: [CardioActivityDefinition] = [
        CardioActivityDefinition(id: "running", title: "Running", icon: "figure.run"),
        CardioActivityDefinition(id: "treadmill", title: "Treadmill", icon: "figure.run"),
        CardioActivityDefinition(id: "cycling", title: "Cycling", icon: "bicycle"),
        CardioActivityDefinition(id: "elliptical", title: "Elliptical", icon: "figure.elliptical"),
        CardioActivityDefinition(id: "walking", title: "Walking", icon: "figure.walk"),
        CardioActivityDefinition(id: "hiking", title: "Hiking", icon: "figure.hiking"),
        CardioActivityDefinition(id: "custom", title: "Custom", icon: "heart.fill")
    ]

    static func definition(for type: String) -> CardioActivityDefinition {
        let normalized = type.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return standard.first { $0.id == normalized }
            ?? CardioActivityDefinition(id: normalized, title: type.capitalized, icon: "heart.fill")
    }

    var requiresDistance: Bool {
        ["running", "treadmill", "cycling", "walking", "hiking"].contains(id)
    }

    var supportsHeartRate: Bool {
        id != "hiking"
    }

    var supportsAscent: Bool {
        id == "hiking"
    }

    var supportsIncline: Bool {
        id == "treadmill"
    }
}

private struct CardioActivityProgressEntry: Identifiable {
    let definition: CardioActivityDefinition
    let progress: CardioProgress?

    var id: String { definition.id }
}

struct CardioProgressionView: View {
    @Query(sort: \CardioProgress.cardioXP, order: .reverse) private var progressRecords: [CardioProgress]

    private var entries: [CardioActivityProgressEntry] {
        let standardIDs = Set(CardioActivityDefinition.standard.map(\.id))
        let standardEntries = CardioActivityDefinition.standard.map { definition in
            CardioActivityProgressEntry(
                definition: definition,
                progress: progressRecords.first {
                    $0.cardioType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == definition.id
                }
            )
        }
        let customEntries = progressRecords
            .filter {
                !standardIDs.contains($0.cardioType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
            }
            .map {
                CardioActivityProgressEntry(
                    definition: CardioActivityDefinition.definition(for: $0.cardioType),
                    progress: $0
                )
            }

        return (standardEntries + customEntries).sorted {
            let leftTracked = $0.progress?.completionsCount ?? 0
            let rightTracked = $1.progress?.completionsCount ?? 0
            if (leftTracked > 0) != (rightTracked > 0) {
                return leftTracked > 0
            }
            if leftTracked != rightTracked {
                return leftTracked > rightTracked
            }
            return $0.definition.title < $1.definition.title
        }
    }

    private var trackedCount: Int {
        entries.filter { ($0.progress?.completionsCount ?? 0) > 0 }.count
    }

    private var totalSessions: Int {
        progressRecords.reduce(0) { $0 + $1.completionsCount }
    }

    private var totalXP: Int {
        progressRecords.reduce(0) { $0 + $1.cardioXP }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                summaryHeader

                ForEach(entries) { entry in
                    NavigationLink {
                        CardioProgressDetailView(entry: entry)
                    } label: {
                        CardioProgressCard(entry: entry)
                    }
                    .buttonStyle(DashboardStatButtonStyle())
                }
            }
            .padding()
        }
        .contentHeaderNavigation()
        .shadowFitBackground()
    }

    private var summaryHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            SystemScreenHeader(
                eyebrow: "Cardio archive",
                title: "Activity Mastery",
                subtitle: "Each cardio activity keeps its own rank, records, and weekly impact.",
                icon: "figure.run.circle.fill",
                tint: AppTheme.cyan
            )

            HStack(spacing: 0) {
                cardioSummaryMetric(value: "\(trackedCount)/\(entries.count)", label: "Tracked")
                Divider().overlay(Color.white.opacity(0.12))
                cardioSummaryMetric(value: "\(totalSessions)", label: "Sessions")
                Divider().overlay(Color.white.opacity(0.12))
                cardioSummaryMetric(value: "\(totalXP)", label: "Mastery XP")
            }
            .frame(height: 46)
            .systemPanel(tint: AppTheme.cyan)
        }
    }

    private func cardioSummaryMetric(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct CardioProgressCard: View {
    let entry: CardioActivityProgressEntry

    private var progress: CardioProgress? { entry.progress }
    private var rankCode: String { progress?.rankCode ?? "E" }
    private var tint: Color { rankTint(rankCode) }
    private var recordText: String {
        if entry.definition.id == "hiking", let ascent = progress?.bestAscentMeters {
            return String(format: "Best ascent %.0f m", ascent)
        }
        if let distance = progress?.bestDistanceKm {
            return String(format: "Best distance %.2f km", distance)
        }
        if let duration = progress?.bestDurationMinutes {
            return "Longest session \(duration) min"
        }
        return "No sessions logged"
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: entry.definition.icon)
                .font(.headline.weight(.black))
                .foregroundStyle(tint)
                .frame(width: 42, height: 42)
                .background(tint.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.definition.title)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(recordText)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("Rank \(rankCode)")
                    .font(.caption.weight(.black))
                    .foregroundStyle(tint)
                Text("\(progress?.completionsCount ?? 0) sessions")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Image(systemName: "chevron.right")
                .font(.caption.weight(.black))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .systemPanel(tint: tint, active: (progress?.completionsCount ?? 0) > 0)
    }
}

private struct CardioProgressDetailView: View {
    let entry: CardioActivityProgressEntry

    private var progress: CardioProgress? { entry.progress }
    private var rankCode: String { progress?.rankCode ?? "E" }
    private var tint: Color { rankTint(rankCode) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ResultHeroCard(
                    title: entry.definition.title,
                    subtitle: "\(progress?.completionsCount ?? 0) completed sessions",
                    icon: entry.definition.icon,
                    tint: tint
                )

                HStack(spacing: 12) {
                    ResultMetricTile(title: "Rank", value: rankCode, icon: ProgressionService.rankIcon(for: rankCode), tint: tint)
                    ResultMetricTile(title: "Mastery XP", value: "\(progress?.cardioXP ?? 0)", icon: "bolt.fill", tint: AppTheme.warning)
                }

                ResultSectionCard(title: "Personal Records", icon: "trophy.fill", tint: AppTheme.cyan) {
                    cardioProgressRow("Best distance", progress?.bestDistanceKm.map { String(format: "%.2f km", $0) } ?? "-")
                    cardioProgressRow("Longest duration", progress?.bestDurationMinutes.map { "\($0) min" } ?? "-")
                    if entry.definition.supportsAscent {
                        cardioProgressRow("Best ascent", progress?.bestAscentMeters.map { String(format: "%.0f m", $0) } ?? "-")
                        cardioProgressRow("Best effort distance", progress?.bestEffortDistanceKm.map { String(format: "%.2f km", $0) } ?? "-")
                    } else if ["running", "treadmill", "walking"].contains(entry.definition.id) {
                        cardioProgressRow("Best pace", progress?.bestPaceSecondsPerKm.map { "\($0 / 60):\(String(format: "%02d", $0 % 60)) / km" } ?? "-")
                    } else if entry.definition.id == "cycling" {
                        cardioProgressRow("Best speed", progress?.bestAverageSpeedKmh.map { String(format: "%.2f km/h", $0) } ?? "-")
                    }
                }

                ResultSectionCard(title: "Activity", icon: "calendar", tint: AppTheme.purple) {
                    cardioProgressRow("Sessions", "\(progress?.completionsCount ?? 0)")
                    cardioProgressRow("Best weekly volume", progress?.bestWeeklySessions.map(String.init) ?? "-")
                    cardioProgressRow("Last completed", progress?.lastCompletedAt?.formatted(date: .abbreviated, time: .omitted) ?? "Not logged yet")
                }
            }
            .padding()
        }
        .contentHeaderNavigation()
        .shadowFitBackground()
    }

    private func cardioProgressRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .fontWeight(.black)
                .foregroundStyle(AppTheme.textPrimary)
        }
        .font(.subheadline)
    }
}

struct TrainingProtocolCard: View {
    let training: TrainingProtocol
    let exerciseCount: Int
    let status: String
    private var tint: Color {
        status == "recommended" ? AppTheme.warning : status == "completed" ? .green : Color.gray
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: status == "completed" ? "checkmark.seal.fill" : status == "recommended" ? "scope" : "lock.fill")
                    .font(.headline.weight(.black))
                    .foregroundStyle(tint)
                    .frame(width: 40, height: 40)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 5) {
                    Text(training.title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Text("\(exerciseCount) exercises • +\(training.baseXP) base XP")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                PillView(text: status, tint: tint)
            }

            Rectangle()
                .fill(tint.opacity(status == "locked" ? 0.18 : 0.42))
                .frame(height: 1)

            HStack {
                Label("Week \(training.weekNumber)", systemImage: "calendar")
                Spacer()
                Label(training.estimatedDurationMinutes.map { "\($0) min" } ?? "Duration TBD", systemImage: "timer")
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(AppTheme.textSecondary)
        }
        .systemPanel(tint: tint, active: status == "recommended")
        .systemScanline(tint: tint, active: status == "recommended")
    }
}

private struct ExerciseCatalogEntry: Identifiable {
    let exercise: TrainingExercise
    let appearances: [TrainingExercise]
    let progress: ExerciseProgress?

    var id: String {
        ProgressionService.exerciseProgressKey(for: exercise.name)
    }
}

struct ExerciseProgressionView: View {
    @Query(sort: \TrainingExercise.name) private var exercises: [TrainingExercise]
    @Query(sort: \ExerciseProgress.exerciseXP, order: .reverse) private var progressRecords: [ExerciseProgress]
    @State private var searchText = ""

    private var entries: [ExerciseCatalogEntry] {
        let grouped = Dictionary(grouping: exercises) {
            ProgressionService.exerciseProgressKey(for: $0.name)
        }

        return grouped.compactMap { key, appearances in
            guard let representative = appearances.sorted(by: exercisePlanOrder).first else { return nil }
            let progress = progressRecords.first {
                ProgressionService.exerciseProgressKey(for: $0.exerciseName) == key
            }
            return ExerciseCatalogEntry(
                exercise: representative,
                appearances: appearances.sorted(by: exercisePlanOrder),
                progress: progress
            )
        }
        .filter {
            searchText.isEmpty ||
            $0.exercise.name.localizedCaseInsensitiveContains(searchText) ||
            $0.exercise.muscleGroupTags.localizedCaseInsensitiveContains(searchText)
        }
        .sorted {
            let leftTracked = $0.progress?.completionsCount ?? 0
            let rightTracked = $1.progress?.completionsCount ?? 0
            if (leftTracked > 0) != (rightTracked > 0) {
                return leftTracked > 0
            }
            return $0.exercise.name.localizedCaseInsensitiveCompare($1.exercise.name) == .orderedAscending
        }
    }

    private var trackedCount: Int {
        entries.filter { ($0.progress?.completionsCount ?? 0) > 0 }.count
    }

    private var totalExerciseXP: Int {
        progressRecords.reduce(0) { $0 + $1.exerciseXP }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                summaryHeader

                ForEach(entries) { entry in
                    NavigationLink {
                        ExerciseProgressDetailView(entry: entry)
                    } label: {
                        ExerciseProgressCard(entry: entry)
                    }
                    .buttonStyle(DashboardStatButtonStyle())
                }
            }
            .padding()
        }
        .contentHeaderNavigation()
        .searchable(text: $searchText, prompt: "Exercise or muscle group")
        .shadowFitBackground()
    }

    private var summaryHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            SystemScreenHeader(
                eyebrow: "Strength archive",
                title: "Exercise Mastery",
                subtitle: "Protocol results update targets, personal records, and rank progress.",
                icon: "chart.xyaxis.line",
                tint: AppTheme.warning
            )

            HStack(spacing: 0) {
                exerciseSummaryMetric(value: "\(trackedCount)/\(entries.count)", label: "Tracked")
                Divider().overlay(Color.white.opacity(0.12))
                exerciseSummaryMetric(value: "\(totalExerciseXP)", label: "Mastery XP")
                Divider().overlay(Color.white.opacity(0.12))
                exerciseSummaryMetric(value: "\(progressRecords.filter { $0.bestWeightValue != nil }.count)", label: "Load PRs")
            }
            .frame(height: 46)
            .systemPanel(tint: AppTheme.warning)
        }
    }

    private func exerciseSummaryMetric(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func exercisePlanOrder(_ lhs: TrainingExercise, _ rhs: TrainingExercise) -> Bool {
        let lhsTraining = lhs.trainingProtocol?.trainingNumber ?? .max
        let rhsTraining = rhs.trainingProtocol?.trainingNumber ?? .max
        return lhsTraining == rhsTraining ? lhs.orderIndex < rhs.orderIndex : lhsTraining < rhsTraining
    }
}

private struct ExerciseProgressCard: View {
    let entry: ExerciseCatalogEntry

    private var mastery: ExerciseMasteryProgress {
        ProgressionService.exerciseMasteryProgress(for: entry.progress?.exerciseXP ?? 0)
    }

    private var tint: Color {
        rankTint(mastery.rankCode)
    }

    private var targetText: String {
        ProgressionService.effectivePlannedWeightText(for: entry.exercise, progress: entry.progress)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: ProgressionService.rankIcon(for: mastery.rankCode))
                    .font(.headline.weight(.black))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(tint.opacity(0.13))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.exercise.name)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(entry.exercise.muscleGroupTags.replacingOccurrences(of: ",", with: " • ").capitalized)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()
                PillView(text: mastery.rankCode, tint: tint)
            }

            HStack {
                Label("Target \(targetText)", systemImage: "scope")
                Spacer()
                Text("\(entry.progress?.completionsCount ?? 0) sessions")
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(AppTheme.textSecondary)

            masteryBar(mastery, tint: tint)
        }
        .systemPanel(tint: tint, active: (entry.progress?.completionsCount ?? 0) > 0)
    }
}

private struct ExerciseProgressDetailView: View {
    fileprivate let entry: ExerciseCatalogEntry

    private var progress: ExerciseProgress? { entry.progress }
    private var mastery: ExerciseMasteryProgress {
        ProgressionService.exerciseMasteryProgress(for: progress?.exerciseXP ?? 0)
    }
    private var tint: Color { rankTint(mastery.rankCode) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                detailHeader
                currentTargetSection
                recordsSection
                protocolSection
            }
            .padding()
        }
        .contentHeaderNavigation()
        .shadowFitBackground()
    }

    private var detailHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: ProgressionService.rankIcon(for: mastery.rankCode))
                    .font(.title.weight(.black))
                    .foregroundStyle(tint)
                    .frame(width: 58, height: 58)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rank \(mastery.rankCode)")
                        .font(.title2.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("\(progress?.exerciseXP ?? 0) mastery XP • \(progress?.completionsCount ?? 0) completions")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            masteryBar(mastery, tint: tint)
        }
        .shadowFitCard()
    }

    private var currentTargetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Current Training Target", icon: "scope", tint: AppTheme.cyan)
            HStack(alignment: .firstTextBaseline) {
                Text(ProgressionService.effectivePlannedWeightText(for: entry.exercise, progress: progress))
                    .font(.title.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                if let suggestion = progress?.suggestedNextWeightText {
                    PillView(text: "Next \(suggestion)", tint: AppTheme.warning)
                }
            }
            Text(targetExplanation)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .shadowFitCard()
    }

    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Personal Records", icon: "trophy.fill", tint: AppTheme.warning)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                recordMetric("Best Weight", value: weightText(progress?.bestWeightValue), icon: "scalemass.fill")
                recordMetric("Last Weight", value: weightText(progress?.lastUsedWeightValue), icon: "clock.arrow.circlepath")
                recordMetric("Best Reps", value: progress?.bestReps.map(String.init) ?? "-", icon: "repeat")
                recordMetric("Best Sets", value: progress.map { String($0.bestCompletedSets) } ?? "-", icon: "square.stack.3d.up.fill")
                recordMetric("Best Duration", value: progress?.bestDurationSeconds.map { "\($0)s" } ?? "-", icon: "timer")
                recordMetric("Best Volume", value: progress?.bestVolume.map { "\(Int($0.rounded()))" } ?? "-", icon: "chart.bar.fill")
            }
            if let reason = progress?.lastProgressionReason {
                Label(reason, systemImage: "sparkles")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.warning)
            }
        }
        .shadowFitCard()
    }

    private var protocolSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Training Plan", icon: "list.clipboard.fill", tint: AppTheme.blue)
            ForEach(entry.appearances) { exercise in
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(exercise.trainingProtocol?.title ?? "Training")
                            .font(.subheadline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("\(exercise.plannedRepsText) • \(exercise.plannedSets) sets • RPE \(exercise.plannedRPE)")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Text(ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress))
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.cyan)
                }
                .padding(.vertical, 3)
            }
        }
        .shadowFitCard()
    }

    private var targetExplanation: String {
        guard let current = progress?.lastUsedWeightValue else {
            return "Using the original protocol target until a completed session establishes a real working weight."
        }
        let original = ProgressionService.weightValues(from: entry.exercise.plannedWeightText).max() ?? entry.exercise.plannedWeightValue
        if let original, current > original {
            return "Your latest completed working weight is above the original plan, so future protocols use the real \(ProgressionService.formatWeight(current)) kg baseline."
        }
        return "The original plan remains the target because it is above your latest completed working weight."
    }

    private func sectionTitle(_ title: String, icon: String, tint: Color) -> some View {
        Label(title, systemImage: icon)
            .font(.headline.weight(.black))
            .foregroundStyle(tint)
    }

    private func recordMetric(_ title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: icon)
                .font(.caption2.weight(.bold))
                .foregroundStyle(AppTheme.textSecondary)
            Text(value)
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func weightText(_ value: Double?) -> String {
        value.map { "\(ProgressionService.formatWeight($0)) kg" } ?? "-"
    }
}

private func masteryBar(_ mastery: ExerciseMasteryProgress, tint: Color) -> some View {
    VStack(alignment: .leading, spacing: 5) {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * mastery.progress)
            }
        }
        .frame(height: 7)

        HStack {
            Text(mastery.requiredXP == nil ? "S-Rank mastery" : "\(mastery.earnedXP)/\(mastery.requiredXP ?? 0) XP")
            Spacer()
            if let requiredXP = mastery.requiredXP {
                Text("\(max(requiredXP - mastery.earnedXP, 0)) XP to next rank")
            }
        }
        .font(.caption2.weight(.bold))
        .foregroundStyle(AppTheme.textSecondary)
    }
}

struct ExerciseSetSnapshot: Codable, Equatable {
    let setNumber: Int
    let weight: Double?
    let reps: Int?
    let durationSeconds: Int?
    let isExtraSet: Bool
}

struct ExerciseExecutionState: Codable, Equatable {
    var completedSets = 0
    var extraSets = 0
    var actualWeight: Double?
    var actualReps: Int?
    var actualDurationSeconds: Int?
    var setSnapshots: [ExerciseSetSnapshot] = []
    var didIncreaseWeight = false
    var hasWeightProgression = false
    var isClosed = false
    var usesPlannedSetWeights = false
    var hasMetricEdits = false
}

struct RestTimerContext: Identifiable {
    let id = UUID()
    let exerciseName: String
    let completedSetNumber: Int
    let startedAt: Date = .now
    let restDuration: TimeInterval = 120
}

struct ExerciseMetricEditContext: Identifiable {
    let id = UUID()
    let exercise: TrainingExercise
    let support: ExerciseMetricInputSupport
    let currentWeight: Double?
    let currentDurationSeconds: Int?
    let currentReps: Int?
}

struct ExerciseMetricEditResult {
    let weight: Double?
    let durationSeconds: Int?
    let reps: Int?
}

struct ExerciseGuide: Identifiable {
    let id: String
    let exerciseName: String
    let aliases: [String]
    let equipment: String
    let targetMuscles: String
    let howTo: [String]
    let commonMistakes: [String]
    let trainerNotes: String
    let source: String
}

struct ExerciseGuideContext: Identifiable {
    let id = UUID()
    let exercise: TrainingExercise
    let guide: ExerciseGuide
}

enum ExerciseGuideProvider {
    static func guide(for exercise: TrainingExercise) -> ExerciseGuide {
        guide(named: exercise.name) ?? fallbackGuide(for: exercise)
    }

    private static func guide(named name: String) -> ExerciseGuide? {
        let key = normalized(name)
        return guides.first { guide in
            normalized(guide.exerciseName) == key || guide.aliases.map { normalized($0) }.contains(key)
        }
    }

    private static func normalized(_ value: String) -> String {
        value
            .lowercased()
            .replacingOccurrences(of: "°", with: "")
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "/", with: " ")
            .replacingOccurrences(of: "dumbell", with: "dumbbell")
            .replacingOccurrences(of: "rises", with: "raises")
            .replacingOccurrences(of: "cossac", with: "cossack")
            .replacingOccurrences(of: "kopenhagen", with: "copenhagen")
            .split(separator: " ")
            .joined(separator: " ")
    }

    private static func fallbackGuide(for exercise: TrainingExercise) -> ExerciseGuide {
        ExerciseGuide(
            id: normalized(exercise.name),
            exerciseName: exercise.name,
            aliases: [],
            equipment: exercise.plannedWeightText == "bodyweight" ? "Bodyweight or available station from the plan." : "Use the equipment listed in the training plan.",
            targetMuscles: exercise.muscleGroupTags.isEmpty ? "Target muscles vary by movement." : exercise.muscleGroupTags,
            howTo: [
                "Set up with stable posture before starting.",
                "Move through a controlled range of motion.",
                "Match the planned reps, sets, and RPE for this protocol.",
                "Stop if the movement causes sharp pain."
            ],
            commonMistakes: [
                "Do not rush the reps.",
                "Do not lose posture to finish the set.",
                "Do not chase load if form breaks."
            ],
            trainerNotes: "Rest 1-2 minutes between sets. RPE means target effort after each set.",
            source: "Fallback guide"
        )
    }

    private static let guides: [ExerciseGuide] = [
        ExerciseGuide(id: "chest-press", exerciseName: "Chest press", aliases: ["Chest press on machine", "Chest press with dumbbells"], equipment: "Chest press machine or dumbbells with bench.", targetMuscles: "Chest, front shoulders, triceps.", howTo: ["Keep back supported and feet planted.", "Set shoulder blades stable before pressing.", "Press without aggressively locking the elbows.", "Return slowly until chest is stretched but shoulders stay controlled."], commonMistakes: ["Do not shrug shoulders.", "Do not bounce at the bottom.", "Do not flare elbows too aggressively.", "Do not use weight that breaks control."], trainerNotes: "Use the planned RPE target. Rest 1-2 minutes between sets.", source: "Training Plan PDF"),
        ExerciseGuide(id: "pec-fly", exerciseName: "Pec fly on butterfly machine", aliases: ["Pec fly on butterfly machine"], equipment: "Butterfly / pec fly machine.", targetMuscles: "Chest, especially inner chest control.", howTo: ["Sit tall with back against the pad.", "Keep elbows softly bent.", "Bring handles together under control.", "Return slowly without letting shoulders roll forward."], commonMistakes: ["Do not slam the machine stack.", "Do not over-stretch the shoulders.", "Do not turn it into a press.", "Keep wrists and elbows relaxed."], trainerNotes: "Controlled tempo matters more than load here.", source: "Training Plan PDF"),
        ExerciseGuide(id: "shoulder-press", exerciseName: "Shoulder press", aliases: ["Shoulder press"], equipment: "Dumbbells or shoulder press station.", targetMuscles: "Shoulders, triceps, upper chest support.", howTo: ["Brace torso before pressing.", "Start with weights near shoulder level.", "Press upward while ribs stay down.", "Lower under control to the start position."], commonMistakes: ["Do not over-arch the lower back.", "Do not shrug into the neck.", "Do not let wrists collapse.", "Avoid uncontrolled lockout."], trainerNotes: "Match the plan RPE and keep reps smooth.", source: "Training Plan PDF"),
        ExerciseGuide(id: "lateral-raises", exerciseName: "Lateral dumbbell raises", aliases: ["Lateral dumbell rises", "Lateral dumbbell raises"], equipment: "Pair of dumbbells.", targetMuscles: "Side delts.", howTo: ["Stand tall with slight elbow bend.", "Raise dumbbells out to the sides.", "Stop around shoulder height.", "Lower slowly and keep tension."], commonMistakes: ["Do not swing with the hips.", "Do not shrug shoulders.", "Do not turn thumbs sharply down.", "Use lighter weight if control breaks."], trainerNotes: "Small dumbbells are enough when form is strict.", source: "Training Plan PDF"),
        ExerciseGuide(id: "lat-pulldown", exerciseName: "Lat pulldown with wide grip", aliases: ["Lat pulldown with wide grip"], equipment: "Cable pulldown machine with wide grip handle.", targetMuscles: "Lats, upper back, biceps.", howTo: ["Sit locked under the pad.", "Grip wide and keep chest tall.", "Pull elbows down toward the ribs.", "Return slowly until arms are long."], commonMistakes: ["Do not pull behind the neck.", "Do not lean back excessively.", "Do not yank with momentum.", "Do not let shoulders rise uncontrolled."], trainerNotes: "Wide grip handle is listed in the plan equipment.", source: "Training Plan PDF"),
        ExerciseGuide(id: "cable-row", exerciseName: "Cable row with semi-wide handle", aliases: ["Cable row with semi-wide handle"], equipment: "Seated cable row with semi-wide handle.", targetMuscles: "Mid back, lats, rear delts, biceps.", howTo: ["Sit tall and brace.", "Start with arms long and shoulders controlled.", "Pull handle toward torso by driving elbows back.", "Return slowly without rounding hard."], commonMistakes: ["Do not rock the torso.", "Do not shrug.", "Do not turn it into a lower-back pull.", "Avoid half reps."], trainerNotes: "Semi-wide handle is listed in the PDF equipment.", source: "Training Plan PDF"),
        ExerciseGuide(id: "single-arm-row", exerciseName: "Single arm dumbbell row", aliases: ["Single arm dumbbell row"], equipment: "Dumbbell and bench/support.", targetMuscles: "Lats, mid back, rear delts, biceps.", howTo: ["Support the body with one hand.", "Keep spine neutral.", "Row dumbbell toward the hip.", "Lower with control and repeat each side."], commonMistakes: ["Do not twist aggressively.", "Do not shrug the shoulder.", "Do not pull only with the hand.", "Keep reps even on both sides."], trainerNotes: "Plan uses side-based sets; track both sides consistently.", source: "Training Plan PDF"),
        ExerciseGuide(id: "cable-forearm-extension", exerciseName: "Cable forearm extension", aliases: ["Cable forearm extension"], equipment: "Cable station with rope/bar handle.", targetMuscles: "Triceps.", howTo: ["Stand close to the cable.", "Pin elbows near your sides.", "Extend forearms down until triceps contract.", "Return slowly without moving elbows forward."], commonMistakes: ["Do not swing the torso.", "Do not let elbows drift.", "Do not rush the return.", "Avoid wrist collapse."], trainerNotes: "This is tracked as cable arm extension in the plan.", source: "Training Plan PDF"),
        ExerciseGuide(id: "ez-curl", exerciseName: "Forearm flexion with EZ-bar", aliases: ["Forearm flexion with EZ-bar"], equipment: "EZ-bar.", targetMuscles: "Biceps and forearm flexors.", howTo: ["Stand tall holding the EZ-bar.", "Keep elbows close to the body.", "Curl up without swinging.", "Lower slowly to full control."], commonMistakes: ["Do not lean back to lift.", "Do not let elbows travel far forward.", "Do not bounce out of the bottom.", "Use a load that keeps wrists comfortable."], trainerNotes: "EZ-bar is listed in the plan equipment.", source: "Training Plan PDF"),
        ExerciseGuide(id: "back-squat", exerciseName: "Back squat", aliases: ["Back squat"], equipment: "Barbell and squat rack.", targetMuscles: "Quads, glutes, hamstrings, core.", howTo: ["Set the bar securely on upper back.", "Brace before descending.", "Squat with knees tracking over feet.", "Drive up while keeping torso controlled."], commonMistakes: ["Do not collapse knees inward.", "Do not lose brace.", "Do not bounce uncontrolled.", "Avoid depth that causes pain or form loss."], trainerNotes: "Use controlled form and planned RPE.", source: "Training Plan PDF"),
        ExerciseGuide(id: "split-squat", exerciseName: "Split squat with dumbbells", aliases: ["Split squat with dumbbells", "Bulgarian split squat"], equipment: "Dumbbells; bench if Bulgarian variation.", targetMuscles: "Quads, glutes, hamstrings, adductors.", howTo: ["Set a stable split stance.", "Lower straight down under control.", "Keep front foot planted.", "Drive through the front leg and repeat each side."], commonMistakes: ["Do not wobble through reps.", "Do not let front knee cave inward.", "Do not push mostly from the back leg.", "Avoid rushing side changes."], trainerNotes: "Plan uses side-based sets; complete both sides.", source: "Training Plan PDF"),
        ExerciseGuide(id: "rdl", exerciseName: "Romanian deadlift", aliases: ["RDL", "Romanian deadlift"], equipment: "Barbell or dumbbells.", targetMuscles: "Hamstrings, glutes, back extensors.", howTo: ["Stand tall and brace.", "Hinge hips back with soft knees.", "Lower until hamstrings are stretched.", "Drive hips forward to stand tall."], commonMistakes: ["Do not round the back.", "Do not squat the movement.", "Do not let the weight drift far away.", "Stop before form breaks."], trainerNotes: "Use controlled tempo and keep RPE target honest.", source: "Training Plan PDF"),
        ExerciseGuide(id: "hip-thrust", exerciseName: "Hip thrust", aliases: ["Hip thrust"], equipment: "Bench and barbell/machine.", targetMuscles: "Glutes, hamstrings.", howTo: ["Set upper back against bench.", "Keep feet planted.", "Drive hips upward until glutes contract.", "Lower under control without overextending the back."], commonMistakes: ["Do not over-arch at the top.", "Do not push through toes only.", "Do not let knees collapse.", "Keep chin and ribs controlled."], trainerNotes: "Progress load only when lockout stays controlled.", source: "Training Plan PDF"),
        ExerciseGuide(id: "cossack", exerciseName: "Cossack squat with TRX", aliases: ["Cossack squat with TRX", "Cossac squat with TRX"], equipment: "TRX or stable suspension handle.", targetMuscles: "Adductors, quads, glutes, hip mobility.", howTo: ["Hold TRX lightly for balance.", "Shift weight to one side.", "Sit into the working leg while the other leg lengthens.", "Return with control and alternate sides."], commonMistakes: ["Do not drop uncontrolled.", "Do not force painful depth.", "Do not pull hard with arms.", "Keep heel contact where possible."], trainerNotes: "TRX is listed in the plan equipment.", source: "Training Plan PDF"),
        ExerciseGuide(id: "reverse-nordic", exerciseName: "Reverse nordic curl", aliases: ["Reverse nordic curl"], equipment: "Mat; optional plate from plan.", targetMuscles: "Quads and hip flexor control.", howTo: ["Kneel tall and brace glutes.", "Lean back slowly from the knees.", "Keep hips extended.", "Return using quads under control."], commonMistakes: ["Do not bend at hips.", "Do not drop backward.", "Do not force range.", "Avoid knee pain."], trainerNotes: "Some plan sessions add a 5 kg plate.", source: "Training Plan PDF"),
        ExerciseGuide(id: "copenhagen", exerciseName: "Copenhagen adduction", aliases: ["Copenhagen adduction", "Kopenhagen adduction"], equipment: "Bench or stable support.", targetMuscles: "Adductors, obliques, core.", howTo: ["Set top leg on support.", "Lift hips into a side plank.", "Keep body in a straight line.", "Lower with control and repeat each side."], commonMistakes: ["Do not twist hips open.", "Do not let shoulder collapse.", "Do not rush reps.", "Scale range if adductors cramp."], trainerNotes: "Plan uses side-based work; complete both sides.", source: "Training Plan PDF"),
        ExerciseGuide(id: "side-bends", exerciseName: "Side bends with kettlebell", aliases: ["Side bends with kettlebell"], equipment: "Kettlebell.", targetMuscles: "Obliques and lateral core.", howTo: ["Stand tall holding the kettlebell.", "Bend sideways slowly.", "Use obliques to return upright.", "Keep movement small and controlled."], commonMistakes: ["Do not rotate the torso.", "Do not rush side to side.", "Do not use excessive weight.", "Keep shoulders stacked."], trainerNotes: "Plan uses side-based sets.", source: "Training Plan PDF"),
        ExerciseGuide(id: "leg-curl", exerciseName: "Leg flexion on machine", aliases: ["Leg flexion on machine"], equipment: "Seated or lying leg curl machine.", targetMuscles: "Hamstrings.", howTo: ["Set machine pads comfortably.", "Keep hips stable against the pad.", "Curl through a controlled range.", "Return slowly without dropping the stack."], commonMistakes: ["Do not lift hips.", "Do not slam the weight.", "Do not shorten every rep.", "Avoid knee discomfort."], trainerNotes: "Machine variation depends on gym equipment.", source: "General Reference"),
        ExerciseGuide(id: "leg-extension", exerciseName: "Leg extension", aliases: ["Leg extension"], equipment: "Leg extension machine.", targetMuscles: "Quads.", howTo: ["Set pad near lower shin.", "Sit back against the pad.", "Extend knees until quads contract.", "Lower slowly."], commonMistakes: ["Do not swing the weight.", "Do not lock painfully.", "Do not lift hips.", "Use controlled range."], trainerNotes: "Good for quad isolation after main lifts.", source: "General Reference"),
        ExerciseGuide(id: "leg-adduction", exerciseName: "Leg adduction", aliases: ["Leg adduction"], equipment: "Adduction machine.", targetMuscles: "Inner thighs/adductors.", howTo: ["Sit tall on the machine.", "Start from a comfortable open position.", "Bring legs together under control.", "Return slowly."], commonMistakes: ["Do not force painful stretch.", "Do not slam pads together.", "Do not lean excessively.", "Keep pelvis stable."], trainerNotes: "Use strict control over load.", source: "General Reference"),
        ExerciseGuide(id: "leg-abduction", exerciseName: "Leg abduction", aliases: ["Leg abduction"], equipment: "Abduction machine.", targetMuscles: "Glute medius, outer hips.", howTo: ["Sit tall and brace.", "Push legs outward under control.", "Pause briefly at the outside.", "Return slowly."], commonMistakes: ["Do not rock torso.", "Do not bounce.", "Do not chase excessive range.", "Keep reps smooth."], trainerNotes: "Useful for hip stability work.", source: "General Reference"),
        ExerciseGuide(id: "calf-raises", exerciseName: "Standing calf raises", aliases: ["Standing calf raises"], equipment: "Dumbbells or calf raise station.", targetMuscles: "Calves.", howTo: ["Stand tall with stable support if needed.", "Rise onto toes under control.", "Pause briefly at the top.", "Lower slowly to a stretch."], commonMistakes: ["Do not bounce.", "Do not roll ankles outward.", "Do not cut the range short.", "Keep knees controlled."], trainerNotes: "Plan uses dumbbells in each hand.", source: "General Reference"),
        ExerciseGuide(id: "leg-press", exerciseName: "45 Leg Press", aliases: ["45° Leg Press", "45 Leg Press"], equipment: "45-degree leg press machine.", targetMuscles: "Quads, glutes, hamstrings.", howTo: ["Set feet firmly on platform.", "Lower sled under control.", "Keep knees tracking with toes.", "Press without locking knees aggressively."], commonMistakes: ["Do not let hips lift.", "Do not collapse knees inward.", "Do not go deeper than control allows.", "Do not slam the stops."], trainerNotes: "Plan may start with empty platform or light load.", source: "General Reference"),
        ExerciseGuide(id: "core", exerciseName: "Core floor work", aliases: ["Russian twist", "Half-crunches", "Plank"], equipment: "Mat; optional plate for twists/crunches.", targetMuscles: "Abs, obliques, deep core.", howTo: ["Brace before each rep or hold.", "Move slowly and keep breathing.", "Keep spine controlled.", "Stop before form collapses."], commonMistakes: ["Do not yank the neck.", "Do not rush rotations.", "Do not sag in plank.", "Avoid pain in lower back."], trainerNotes: "Plan uses timed core work and controlled RPE.", source: "General Reference")
    ]
}

struct ExerciseExecutionCardView: View {
    let exercise: TrainingExercise
    let progress: ExerciseProgress?
    let state: ExerciseExecutionState
    let isSelected: Bool
    let onSelect: () -> Void
    let onIncrease: () -> Void
    let onUndoLastSet: () -> Void
    let onClose: () -> Void
    let onReopen: () -> Void
    let onShowGuide: () -> Void
    let guide: ExerciseGuide?
    let isAnyGuideExpanded: Bool
    let isGuideExpanded: Bool
    let onCloseGuide: () -> Void

    private var isInteractionSuppressed: Bool { isAnyGuideExpanded && !isGuideExpanded }

    private var actionTitle: String {
        metricSupport.actionTitle
    }

    private var metricSupport: ExerciseMetricInputSupport {
        ProgressionService.metricInputSupport(for: exercise, progress: progress)
    }

    private var canCloseForToday: Bool {
        !state.isClosed && state.completedSets >= exercise.plannedSets
    }

    private var canUndoLastSet: Bool {
        state.completedSets + state.extraSets > 0
    }

    private var executionTint: Color {
        if state.isClosed { return Color.gray }
        if isGuideExpanded { return AppTheme.cyan }
        if state.hasWeightProgression { return AppTheme.warning }
        if state.completedSets >= exercise.plannedSets { return .green }
        return isSelected ? AppTheme.cyan : AppTheme.blue
    }

    var body: some View {
        cardContent
            .contentShape(Rectangle())
            .onTapGesture {
                guard !isInteractionSuppressed, !isGuideExpanded, !state.isClosed else { return }
                onSelect()
            }
            .accessibilityElement(children: .contain)
            .accessibilityHidden(isInteractionSuppressed)
            .accessibilityAction(named: primaryAccessibilityActionName) {
                if isGuideExpanded {
                    onCloseGuide()
                } else if state.isClosed {
                    onReopen()
                } else {
                    onSelect()
                }
            }
            .accessibilityIdentifier("exerciseCard-\(exercise.orderIndex)")
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(exercise.name)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(planLine)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    if let currentLine {
                        Text(currentLine)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.cyan)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 5) {
                    PillView(text: progress?.rankCode ?? "E", tint: state.hasWeightProgression ? AppTheme.warning : AppTheme.blue)
                    executionUtilityButton(
                        icon: isGuideExpanded ? "xmark" : "book.fill",
                        label: isGuideExpanded ? "Close guide for \(exercise.name)" : "Exercise guide for \(exercise.name)",
                        tint: AppTheme.cyan,
                        identifier: "exerciseGuide-\(exercise.orderIndex)"
                    ) {
                        if isGuideExpanded {
                            onCloseGuide()
                        } else {
                            onShowGuide()
                        }
                    }
                }
            }

            if let suggestion = progress?.suggestedNextWeightText {
                SuggestedWeightRow(text: "System suggestion: \(suggestion)")
            }

            ExerciseProgressBar(
                plannedSets: exercise.plannedSets,
                completedSets: state.completedSets,
                extraSets: state.extraSets,
                hasWeightIncrease: state.hasWeightProgression
            )

            if state.isClosed {
                HStack(spacing: 8) {
                    Text("Closed for today")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                    Button(action: onReopen) {
                        Label("Reopen", systemImage: "lock.open.fill")
                            .font(.caption.weight(.black))
                            .foregroundStyle(AppTheme.cyan)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Reopen \(exercise.name) for today")
                    .accessibilityIdentifier("exerciseReopen-\(exercise.orderIndex)")
                }
            } else if isSelected && !isGuideExpanded {
                HStack(spacing: 8) {
                    executionUtilityButton(
                        icon: "slider.horizontal.3",
                        label: "\(actionTitle) for \(exercise.name)",
                        tint: AppTheme.warning,
                        identifier: "exerciseMetricEdit-\(exercise.orderIndex)",
                        action: onIncrease
                    )
                    if canUndoLastSet {
                        executionUtilityButton(
                            icon: "arrow.uturn.backward",
                            label: "Undo last set for \(exercise.name)",
                            tint: AppTheme.purple,
                            identifier: "exerciseUndo-\(exercise.orderIndex)",
                            action: onUndoLastSet
                        )
                    }
                    if canCloseForToday {
                        executionUtilityButton(
                            icon: "lock.fill",
                            label: "Close \(exercise.name) for today",
                            tint: AppTheme.cyan,
                            identifier: "exerciseClose-\(exercise.orderIndex)",
                            action: onClose
                        )
                    }
                    Spacer(minLength: 0)
                }
                if !exercise.notes.isEmpty {
                    Text(exercise.notes)
                        .font(.caption)
                        .foregroundStyle(AppTheme.warning)
                }
            }

            if isGuideExpanded, let guide {
                exerciseGuideContent(guide)
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .opacity
                        )
                    )
            }

        }
        .systemPanel(tint: executionTint, active: isSelected || isGuideExpanded)
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isGuideExpanded ? AppTheme.cyan.opacity(0.95) : (isSelected ? AppTheme.cyan.opacity(0.75) : .clear), lineWidth: isGuideExpanded ? 2 : 1.5)
        )
        .shadow(color: isGuideExpanded ? AppTheme.cyan.opacity(0.34) : completionGlow, radius: isGuideExpanded ? 24 : (state.completedSets >= exercise.plannedSets ? 12 : 0), y: isGuideExpanded ? 10 : 0)
        .opacity(state.isClosed ? 0.72 : 1)
        .animation(.spring(response: 0.30, dampingFraction: 0.88), value: isGuideExpanded)
    }

    private var primaryAccessibilityActionName: String {
        if isGuideExpanded { return "Close exercise guide" }
        if state.isClosed { return "Reopen for today" }
        return "Select exercise"
    }

    private func executionUtilityButton(
        icon: String,
        label: String,
        tint: Color,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
        } label: {
            Image(systemName: icon)
                .font(.subheadline.weight(.black))
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(AppTheme.elevatedSurface.opacity(0.94))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(tint.opacity(0.46), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    private var planLine: String {
        let target = exercise.plannedDurationSeconds.map { "\($0)s" } ?? exercise.plannedRepsText
        let weight = ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress)
        return "Planned: \(weight) • \(target) • \(exercise.plannedSets) sets • RPE \(exercise.plannedRPE)"
    }

    private var currentLine: String? {
        var parts: [String] = []
        if metricSupport.includesWeight {
            let weight = state.actualWeight
                ?? ProgressionService.effectivePlannedWeight(for: exercise, progress: progress)
            if let weight {
                parts.append("\(ProgressionService.formatWeight(weight)) kg")
            }
        }
        if metricSupport.includesDuration, let duration = state.actualDurationSeconds ?? exercise.plannedDurationSeconds {
            parts.append("\(duration)s")
        }
        if metricSupport.includesReps, let reps = state.actualReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin {
            parts.append("\(reps) reps")
        }
        guard !parts.isEmpty else { return nil }
        return "Current: \(parts.joined(separator: " • "))"
    }

    private func exerciseGuideContent(_ guide: ExerciseGuide) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Exercise Intel", systemImage: "info.circle.fill")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.cyan)
                Spacer()
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                guideInfoBlock(title: "Equipment", icon: "figure.strengthtraining.traditional", tint: AppTheme.cyan, text: guide.equipment)
                guideInfoBlock(title: "Muscles", icon: "scope", tint: AppTheme.purple, text: guide.targetMuscles)
            }

            guideSection(title: "How To", icon: "list.bullet", tint: AppTheme.blue, lines: guide.howTo)
            guideSection(title: "Avoid", icon: "exclamationmark.triangle.fill", tint: AppTheme.warning, lines: guide.commonMistakes)
            guideSection(title: "Trainer Note", icon: "info.circle", tint: .green, lines: [guide.trainerNotes])
        }
        .padding(.top, 2)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(AppTheme.surface.opacity(0.78))
                .overlay(AppTheme.glowGradient.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.cyan.opacity(0.22), lineWidth: 1)
        )
    }

    private func guideInfoBlock(title: String, icon: String, tint: Color, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            Text(text)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func guideSection(title: String, icon: String, tint: Color, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines.filter { !$0.isEmpty }, id: \.self) { line in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(tint.opacity(0.9))
                            .frame(width: 4, height: 4)
                            .padding(.top, 5)
                        Text(line)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var completionGlow: Color {
        state.hasWeightProgression ? AppTheme.warning.opacity(0.28) : AppTheme.cyan.opacity(0.18)
    }
}

struct ExerciseProgressBar: View {
    let plannedSets: Int
    let completedSets: Int
    let extraSets: Int
    let hasWeightIncrease: Bool

    private var plannedCompleted: Int { min(completedSets, plannedSets) }
    private var hasExtra: Bool { extraSets > 0 }
    private var plannedColor: AnyShapeStyle {
        hasWeightIncrease ? AnyShapeStyle(AppTheme.warning) : AnyShapeStyle(AppTheme.glowGradient)
    }
    private var extraColor: Color {
        hasWeightIncrease ? .red : AppTheme.warning
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let totalUnits = max(plannedSets + extraSets, 1)
                let plannedSegmentWidth = hasExtra ? width * Double(plannedSets) / Double(totalUnits) : width
                let extraSegmentWidth = hasExtra ? width * Double(extraSets) / Double(totalUnits) : 0
                let plannedFillWidth = hasExtra ? plannedSegmentWidth : plannedSegmentWidth * plannedRatio
                let showPlannedLabel = plannedSegmentWidth >= 34
                let showExtraLabel = extraSegmentWidth >= 38

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.10))

                    HStack(spacing: 0) {
                        ZStack {
                            Rectangle()
                                .fill(plannedColor)
                                .frame(width: plannedFillWidth)
                                .frame(maxWidth: plannedSegmentWidth, alignment: .leading)
                            if showPlannedLabel {
                                Text(plannedLabel)
                                    .font(.caption2.weight(.black))
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                            }
                        }
                        .frame(width: plannedSegmentWidth, alignment: .leading)
                        .clipped()

                        if hasExtra {
                            ZStack {
                                Rectangle()
                                    .fill(extraColor)
                                if showExtraLabel {
                                    Text(extraLabel)
                                        .font(.caption2.weight(.black))
                                        .foregroundStyle(.white)
                                        .minimumScaleFactor(0.72)
                                        .lineLimit(1)
                                        .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                                }
                            }
                            .frame(width: extraSegmentWidth)
                        }
                    }
                    .clipShape(Capsule())

                    if !hasExtra && !showPlannedLabel {
                        Text(plannedLabel)
                            .font(.caption2.weight(.black))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 18)

        }
    }

    private var plannedRatio: Double {
        guard plannedSets > 0 else { return 0 }
        return min(Double(plannedCompleted) / Double(plannedSets), 1)
    }

    private var plannedLabel: String {
        hasExtra ? "\(plannedSets)/\(plannedSets)" : "\(plannedCompleted)/\(plannedSets)"
    }

    private var extraLabel: String {
        "\(extraSets)"
    }
}

struct SuggestedWeightRow: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "sparkles")
            .font(.caption.weight(.bold))
            .foregroundStyle(AppTheme.warning)
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(AppTheme.warning.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct ExerciseMetricEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    let context: ExerciseMetricEditContext
    let onSave: (ExerciseMetricEditResult) -> Void
    @State private var weightText = ""
    @State private var durationText = ""
    @State private var repsText = ""

    private var exercise: TrainingExercise { context.exercise }
    private var support: ExerciseMetricInputSupport { context.support }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "arrow.up.forward")
                                    .font(.title3.weight(.black))
                                    .foregroundStyle(.white)
                                    .frame(width: 44, height: 44)
                                    .background(AppTheme.warning.opacity(0.9))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("[System] Progression Input")
                                        .font(.caption.weight(.black))
                                        .foregroundStyle(AppTheme.warning)
                                    Text(exercise.name)
                                        .font(.title3.weight(.black))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text(currentSummary)
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                            }

                            VStack(spacing: 10) {
                                if support.includesWeight {
                                    metricInput(title: "Current weight", suffix: "kg", text: $weightText, keyboard: .decimalPad, tint: AppTheme.warning)
                                }
                                if support.includesDuration {
                                    metricInput(title: "Current duration", suffix: "sec", text: $durationText, keyboard: .numberPad, tint: AppTheme.cyan)
                                }
                                if support.includesReps {
                                    metricInput(title: "Current reps", suffix: "reps", text: $repsText, keyboard: .numberPad, tint: AppTheme.purple)
                                }
                            }
                        }
                        .floatingSystemCard(tint: AppTheme.warning)

                        Label("Changes are held for this protocol and written to progress when the protocol is completed.", systemImage: "info.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.warning)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppTheme.surface.opacity(0.72))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        PrimaryActionButton(title: "Save Metrics", systemImage: "checkmark") {
                            onSave(ExerciseMetricEditResult(weight: parsedWeight, durationSeconds: parsedDuration, reps: parsedReps))
                            dismiss()
                        }
                        .disabled(!canSave)
                        .opacity(canSave ? 1 : 0.48)
                    }
                    .padding()
                }
            }
            .contentHeaderNavigation()
            .shadowFitBackground()
            .onAppear {
                weightText = context.currentWeight.map { ProgressionService.formatWeight($0) } ?? ""
                durationText = context.currentDurationSeconds.map(String.init) ?? ""
                repsText = context.currentReps.map(String.init) ?? ""
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticFeedback.strongImpact()
                        dismiss()
                    }
                }
            }
        }
    }

    private var currentSummary: String {
        var parts: [String] = []
        if support.includesWeight {
            parts.append(context.currentWeight.map { "\(ProgressionService.formatWeight($0)) kg" } ?? "weight not set")
        }
        if support.includesDuration {
            parts.append(context.currentDurationSeconds.map { "\($0)s" } ?? "duration not set")
        }
        if support.includesReps {
            parts.append(context.currentReps.map { "\($0) reps" } ?? "reps not set")
        }
        return "Current: \(parts.joined(separator: " • "))"
    }

    private var parsedWeight: Double? {
        Double(weightText.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }

    private var parsedDuration: Int? {
        Int(durationText.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private var parsedReps: Int? {
        Int(repsText.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private var canSave: Bool {
        let hasWeightText = !weightText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasDurationText = !durationText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasRepsText = !repsText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let weightIsValid = !support.includesWeight || !hasWeightText || parsedWeight != nil
        let durationIsValid = !support.includesDuration || !hasDurationText || (parsedDuration ?? 0) > 0
        let repsIsValid = !support.includesReps || !hasRepsText || (parsedReps ?? 0) > 0
        let hasValue = (support.includesWeight && parsedWeight != nil)
            || (support.includesDuration && parsedDuration != nil)
            || (support.includesReps && parsedReps != nil)
        return weightIsValid && durationIsValid && repsIsValid && hasValue
    }

    private func metricInput(title: String, suffix: String, text: Binding<String>, keyboard: UIKeyboardType, tint: Color) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textSecondary)
                TextField("0", text: text)
                    .keyboardType(keyboard)
                    .font(.title.weight(.black))
                    .textFieldStyle(.plain)
                    .foregroundStyle(AppTheme.textPrimary)
            }
            Text(suffix)
                .font(.headline.weight(.black))
                .foregroundStyle(tint)
        }
        .padding(12)
        .background(AppTheme.surface.opacity(0.82))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct ExerciseGuideFloatingPanel: View {
    let context: ExerciseGuideContext
    let guideNamespace: Namespace.ID
    let progress: ExerciseProgress?
    let onClose: () -> Void

    private var exercise: TrainingExercise { context.exercise }
    private var guide: ExerciseGuide { context.guide }
    private var planLine: String {
        let weight = ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress)
        let target = exercise.plannedDurationSeconds.map { "\($0)s" } ?? exercise.plannedRepsText
        return "Planned: \(weight) • \(target) • \(exercise.plannedSets) sets • RPE \(exercise.plannedRPE)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(AppTheme.glowGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Expanded Exercise")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.cyan)
                    Text(exercise.name)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(planLine)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .buttonStyle(DashboardStatButtonStyle())
            }

            Rectangle()
                .fill(AppTheme.glowGradient.opacity(0.45))
                .frame(height: 1)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                compactGuideBlock(title: "Equipment", icon: "figure.strengthtraining.traditional", tint: AppTheme.cyan, text: guide.equipment)
                compactGuideBlock(title: "Muscles", icon: "scope", tint: AppTheme.purple, text: guide.targetMuscles)
            }

            guideSection(title: "How To", icon: "list.bullet", tint: AppTheme.blue, lines: guide.howTo)
            guideSection(title: "Avoid", icon: "exclamationmark.triangle.fill", tint: AppTheme.warning, lines: guide.commonMistakes)
            guideSection(title: "Trainer Note", icon: "info.circle", tint: .green, lines: [guide.trainerNotes])
        }
        .frame(maxWidth: 560)
        .floatingSystemCard(tint: AppTheme.cyan)
        .matchedGeometryEffect(id: guideMatchID, in: guideNamespace, isSource: false)
    }

    private func compactGuideBlock(title: String, icon: String, tint: Color, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            Text(text)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func guideSection(title: String, icon: String, tint: Color, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines.filter { !$0.isEmpty }, id: \.self) { line in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(tint.opacity(0.9))
                            .frame(width: 4, height: 4)
                            .padding(.top, 5)
                        Text(line)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var guideMatchID: String {
        "exercise-guide-\(exercise.id.uuidString)"
    }
}

struct RestTimerView: View {
    @Environment(\.scenePhase) private var scenePhase
    let context: RestTimerContext
    let onFinish: () -> Void
    @State private var remainingSeconds = 120

    var body: some View {
        ZStack {
            AppTheme.abyssGradient.ignoresSafeArea()
            HunterSystemBackgroundGrid()
                .opacity(0.54)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                SystemScreenHeader(
                    eyebrow: "Rest gate",
                    title: context.exerciseName,
                    subtitle: "Set \(context.completedSetNumber) complete • recover before the next command.",
                    icon: "timer",
                    tint: AppTheme.cyan
                )

                VStack(spacing: 16) {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.10), lineWidth: 14)
                        Circle()
                            .trim(from: 0, to: timerProgress)
                            .stroke(AppTheme.glowGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .shadow(color: AppTheme.cyan.opacity(0.40), radius: 16, y: 5)
                        VStack(spacing: 4) {
                            Text(timeText)
                                .font(.system(size: 56, weight: .black, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)
                                .monospacedDigit()
                            Text("REST")
                                .font(.caption2.weight(.black))
                                .foregroundStyle(AppTheme.cyan)
                        }
                    }
                    .frame(width: 220, height: 220)

                    GateProgressRail(
                        current: max(0, Int(context.restDuration) - remainingSeconds),
                        required: max(Int(context.restDuration), 1),
                        tint: AppTheme.cyan,
                        label: "Recovery charge"
                    )
                }
                .systemPanel(tint: AppTheme.cyan, active: true)

                PrimaryActionButton(title: "Skip Rest", systemImage: "forward.fill", action: skipRest)
            }
            .padding()
        }
        .onAppear {
            recalculateRemainingSeconds()
            scheduleNotification()
            startLiveActivity()
        }
        .onDisappear {
            if remainingSeconds > 0 {
                RestTimerNotificationService.cancelRestFinishedNotification()
            }
            Task {
                await RestTimerLiveActivityService.endActiveRestTimers()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                recalculateRemainingSeconds()
            }
        }
        .task {
            while remainingSeconds > 0 && !Task.isCancelled {
                recalculateRemainingSeconds()
                do {
                    try await Task.sleep(for: .seconds(1))
                } catch {
                    return
                }
                recalculateRemainingSeconds()
            }
            if !Task.isCancelled {
                completeRest()
            }
        }
    }

    private var timeText: String {
        String(format: "%02d:%02d", remainingSeconds / 60, remainingSeconds % 60)
    }

    private var timerProgress: CGFloat {
        guard context.restDuration > 0 else { return 0 }
        return CGFloat(max(0, min(Double(remainingSeconds) / context.restDuration, 1)))
    }

    private func recalculateRemainingSeconds() {
        let remaining = context.startedAt.addingTimeInterval(context.restDuration).timeIntervalSinceNow
        remainingSeconds = max(0, Int(ceil(remaining)))
    }

    private func scheduleNotification() {
        let remaining = context.startedAt.addingTimeInterval(context.restDuration).timeIntervalSinceNow
        guard remaining > 0 else { return }
        Task {
            await RestTimerNotificationService.scheduleRestFinishedNotification(after: remaining, exerciseName: context.exerciseName)
        }
    }

    private func startLiveActivity() {
        Task {
            await RestTimerLiveActivityService.startRestTimer(
                exerciseName: context.exerciseName,
                completedSetNumber: context.completedSetNumber,
                startedAt: context.startedAt,
                duration: context.restDuration
            )
        }
    }

    private func skipRest() {
        RestTimerNotificationService.cancelRestFinishedNotification()
        Task {
            await RestTimerLiveActivityService.endActiveRestTimers()
        }
        onFinish()
    }

    private func completeRest() {
        Task {
            await RestTimerLiveActivityService.endActiveRestTimers()
        }
        onFinish()
    }
}

struct FloatingSetActionBar: View {
    let title: String
    let subtitle: String
    let tint: Color
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isGlowing = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(subtitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "plus")
                    .font(.headline.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(tint))
                    .shadow(color: tint.opacity(isGlowing ? 0.72 : 0.12), radius: isGlowing ? 28 : 8, y: 8)
                    .shadow(color: tint.opacity(isGlowing ? 0.34 : 0.05), radius: isGlowing ? 10 : 2, y: 2)
            }
        }
        .buttonStyle(DashboardStatButtonStyle())
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.elevatedSurface.opacity(0.98))
        )
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(tint.opacity(0.44), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.42), radius: 22, y: 12)
        .shadow(color: tint.opacity(isGlowing ? 0.58 : 0.08), radius: isGlowing ? 30 : 8, y: 8)
        .shadow(color: tint.opacity(isGlowing ? 0.26 : 0.04), radius: isGlowing ? 12 : 3, y: 3)
        .animation(.easeInOut(duration: 1.55).repeatForever(autoreverses: true), value: isGlowing)
        .onAppear {
            isGlowing = !reduceMotion
        }
        .onDisappear {
            isGlowing = false
        }
    }
}

private struct InteractivePopGestureDisabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(_ viewController: UIViewController, context: Context) {
        DispatchQueue.main.async {
            viewController.navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        }
    }

    static func dismantleUIViewController(_ viewController: UIViewController, coordinator: ()) {
        viewController.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }
}

private extension View {
    func disablesInteractivePopGesture() -> some View {
        background(InteractivePopGestureDisabler().frame(width: 0, height: 0))
    }
}

private struct RaidObjectivePanel: View {
    let completedExercises: Int
    let totalExercises: Int
    let baseXP: Int
    let isRecommended: Bool

    private var tint: Color { isRecommended ? AppTheme.warning : AppTheme.blue }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SystemSectionHeader(
                title: isRecommended ? "Raid Objective" : "Protocol Review",
                subtitle: isRecommended ? "Clear planned sets, then seal the gate." : "This gate is not the active mission.",
                icon: isRecommended ? "scope" : "eye.fill",
                tint: tint
            )

            GateProgressRail(
                current: completedExercises,
                required: max(totalExercises, 1),
                tint: tint,
                label: "Exercise clearance"
            )

            HStack(spacing: 10) {
                objectiveMetric(title: "Base XP", value: "+\(baseXP)", icon: "bolt.fill", tint: AppTheme.warning)
                objectiveMetric(title: "Perfect", value: "+25 XP", icon: "checkmark.seal.fill", tint: AppTheme.cyan)
                objectiveMetric(title: "Token", value: "+1", icon: "hexagon.fill", tint: AppTheme.rankGold)
            }
        }
        .systemPanel(tint: tint, active: isRecommended)
    }

    private func objectiveMetric(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Image(systemName: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            Text(value)
                .font(.caption.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.textMuted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(tint.opacity(0.09))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.20), lineWidth: 1)
        )
    }
}

struct TrainingDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingExercise.orderIndex) private var allExercises: [TrainingExercise]
    @Query(sort: \TrainingProtocol.orderIndex) private var allProtocols: [TrainingProtocol]
    @Query private var progressRecords: [ExerciseProgress]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var completions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query private var dailyQuests: [DailyQuest]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    let training: TrainingProtocol
    @State private var selectedExerciseID: UUID?
    @State private var states: [UUID: ExerciseExecutionState] = [:]
    @State private var restTimerContext: RestTimerContext?
    @State private var metricEditContext: ExerciseMetricEditContext?
    @State private var systemMessage = ""
    @State private var showSystemMessage = false
    @State private var result: ProtocolCompletionResult?
    @State private var guideContext: ExerciseGuideContext?
    @State private var isExerciseScrollLocked = false
    @State private var showCompleteProtocolConfirmation = false
    @State private var showExitWorkoutConfirmation = false

    private var exercises: [TrainingExercise] { allExercises.filter { $0.trainingProtocol?.id == training.id }.sorted { $0.orderIndex < $1.orderIndex } }
    private var isRecommendedProtocol: Bool { training.trainingNumber == profiles.first?.currentTrainingIndex }
    private var completedExerciseCount: Int {
        exercises.filter { (states[$0.id]?.completedSets ?? 0) + (states[$0.id]?.extraSets ?? 0) > 0 }.count
    }
    private var fullyCompletedExerciseCount: Int {
        exercises.filter { (states[$0.id]?.completedSets ?? 0) >= $0.plannedSets }.count
    }
    private var canCompleteProtocol: Bool {
        ProgressionService.canCompleteTrainingProtocol(
            totalExercises: exercises.count,
            exercisesWithCompletedSets: completedExerciseCount
        )
    }
    private var hasWorkoutDraft: Bool {
        states.values.contains {
            $0.completedSets > 0 ||
            $0.extraSets > 0 ||
            !$0.setSnapshots.isEmpty ||
            $0.hasMetricEdits
        }
    }
    private var isCompletedProtocol: Bool {
        completions.contains {
            !$0.isReverted &&
            $0.trainingProtocol?.id == training.id &&
            isInCurrentTrainingCycle($0)
        }
    }
    private var completedProtocolLog: TrainingCompletion? {
        completions.first {
            !$0.isReverted &&
            $0.trainingProtocol?.id == training.id &&
            isInCurrentTrainingCycle($0)
        }
    }
    private var selectedExercise: TrainingExercise? {
        if let exercise = guideContext?.exercise {
            return exercise
        }
        guard let selectedExerciseID else { return nil }
        return exercises.first { $0.id == selectedExerciseID }
    }

    var body: some View {
        ZStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SystemScreenHeader(
                    eyebrow: "Active gate",
                    title: training.title,
                    subtitle: "Rest 1-2 min between sets. Base XP \(training.baseXP), perfect completion +25 XP and +1 token.",
                    icon: "scope",
                    tint: isRecommendedProtocol ? AppTheme.warning : AppTheme.blue
                )
                .blur(radius: guideContext == nil ? 0 : 4)
                .opacity(guideContext == nil ? 1 : 0.42)
                .contentShape(Rectangle())
                .onTapGesture {
                    if guideContext != nil {
                        closeGuide()
                    }
                }

                RaidObjectivePanel(
                    completedExercises: fullyCompletedExerciseCount,
                    totalExercises: exercises.count,
                    baseXP: training.baseXP,
                    isRecommended: isRecommendedProtocol
                )
                .blur(radius: guideContext == nil ? 0 : 4)
                .opacity(guideContext == nil ? 1 : 0.42)
                .contentShape(Rectangle())
                .onTapGesture {
                    if guideContext != nil {
                        closeGuide()
                    }
                }

                if isRecommendedProtocol {
                    ForEach(exercises) { exercise in
                        let isExpandedGuide = guideContext?.exercise.id == exercise.id
                        ExerciseExecutionCardView(
                            exercise: exercise,
                            progress: progress(for: exercise),
                            state: states[exercise.id] ?? initialState(for: exercise),
                            isSelected: selectedExerciseID == exercise.id,
                            onSelect: {
                                selectExercise(exercise.id, scrollProxy: scrollProxy)
                            },
                            onIncrease: {
                                let state = states[exercise.id] ?? initialState(for: exercise)
                                metricEditContext = ExerciseMetricEditContext(
                                    exercise: exercise,
                                    support: ProgressionService.metricInputSupport(for: exercise, progress: progress(for: exercise)),
                                    currentWeight: state.actualWeight
                                        ?? ProgressionService.effectivePlannedWeight(for: exercise, progress: progress(for: exercise)),
                                    currentDurationSeconds: state.actualDurationSeconds ?? exercise.plannedDurationSeconds,
                                    currentReps: state.actualReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin
                                )
                            },
                            onUndoLastSet: { undoLastSet(for: exercise) },
                            onClose: { closeExercise(exercise) },
                            onReopen: { reopenExercise(exercise) },
                            onShowGuide: {
                                openGuide(for: exercise, scrollProxy: scrollProxy)
                            },
                            guide: isExpandedGuide ? guideContext?.guide : nil,
                            isAnyGuideExpanded: guideContext != nil,
                            isGuideExpanded: isExpandedGuide,
                            onCloseGuide: {
                                closeGuide()
                            }
                        )
                        .blur(radius: guideContext != nil && !isExpandedGuide ? 4 : 0)
                        .opacity(guideContext != nil && !isExpandedGuide ? 0.38 : 1)
                        .zIndex(isExpandedGuide ? 40 : 0)
                        .id(exercise.id)
                    }

                    PrimaryActionButton(title: "Complete Protocol", systemImage: "checkmark.seal.fill") {
                        requestProtocolCompletion()
                    }
                        .blur(radius: guideContext == nil ? 0 : 4)
                        .opacity(guideContext == nil ? 1 : 0.38)
                        .disabled(guideContext != nil)

                    if selectedExerciseID != nil {
                        Color.clear.frame(height: 96)
                    }
                } else if isCompletedProtocol {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("[System] Protocol Completed")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("This protocol is available for review only. Continue with Training \(profiles.first?.currentTrainingIndex ?? training.trainingNumber) to log new work.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .shadowFitCard()

                    ForEach(exercises) { exercise in
                        let logs = completedSetLogs(for: exercise)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(exercise.name)
                                        .font(.headline.weight(.black))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text(planDescription(for: exercise))
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                Spacer()
                                PillView(text: "review", tint: .green)
                            }

                            if !exercise.notes.isEmpty {
                                Text(exercise.notes)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.warning)
                            }

                            if logs.isEmpty {
                                Label("No logged sets found for this exercise.", systemImage: "info.circle.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(AppTheme.textSecondary)
                            } else {
                                VStack(spacing: 8) {
                                    ForEach(logs) { log in
                                        completedSetLogRow(log)
                                    }
                                }
                                .padding(.top, 2)
                            }
                        }
                        .shadowFitCard()
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("[System] Protocol Locked")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Complete Training \(profiles.first?.currentTrainingIndex ?? 1) next. Previous or future protocols can be reviewed, but cannot be started out of order.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .shadowFitCard()

                    ForEach(exercises) { exercise in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(exercise.name)
                                .font(.headline.weight(.black))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(planDescription(for: exercise))
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .shadowFitCard()
                        .opacity(0.62)
                    }
                }
            }
            .padding()
        }
        .scrollDisabled(isExerciseScrollLocked)
        .background {
            if guideContext != nil {
                Color.black.opacity(0.28)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.16), value: guideContext?.id)
            }

            if guideContext != nil {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture {
                        closeGuide()
                    }
                    .zIndex(45)
            }

            if showSystemMessage {
                Color.black.opacity(0.52)
                    .ignoresSafeArea()
                    .onTapGesture { showSystemMessage = false }
                    .transition(.opacity)
                SystemNoticeOverlay(title: "[System] Training Notice", message: systemMessage, icon: "sparkles", tint: AppTheme.warning, actionTitle: "OK") {
                    showSystemMessage = false
                }
                .padding(.horizontal, 18)
                .transition(.scale(scale: 0.96).combined(with: .opacity))
                .zIndex(60)
            }

            if let exercise = selectedExercise, let state = states[exercise.id], !state.isClosed {
                FloatingSetActionBar(
                    title: state.completedSets >= exercise.plannedSets ? "Add extra set" : "Complete set",
                    subtitle: state.completedSets >= exercise.plannedSets ? "Extra set \(state.extraSets + 1)" : "Set \(state.completedSets + 1) of \(exercise.plannedSets)",
                    tint: state.completedSets >= exercise.plannedSets ? AppTheme.warning : AppTheme.cyan
                ) {
                    completeSet(for: exercise, isExtra: state.completedSets >= exercise.plannedSets)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 18)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(50)
            }
        }
        .contentHeaderNavigation()
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: requestWorkoutExit) {
                    Label("Back", systemImage: "chevron.left")
                }
                .accessibilityLabel("Exit workout")
            }
        }
        .shadowFitBackground()
        .disablesInteractivePopGesture()
        .onAppear { initializeDrafts() }
        .alert("Complete protocol?", isPresented: $showCompleteProtocolConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Complete", role: .destructive) {
                completeProtocol()
            }
        } message: {
            Text(completeProtocolConfirmationMessage)
        }
        .alert("Exit workout?", isPresented: $showExitWorkoutConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Keep Draft") {
                dismiss()
            }
            Button("Discard", role: .destructive) {
                TrainingDraftStore.remove(for: training.id)
                dismiss()
            }
        } message: {
            Text("Keep this workout to resume later, or discard its logged sets and metric changes.")
        }
        .fullScreenCover(item: $restTimerContext) { context in
            RestTimerView(context: context) { restTimerContext = nil }
        }
        .sheet(item: $metricEditContext) { context in
            ExerciseMetricEditSheet(context: context) { result in
                changeMetrics(for: context.exercise, result: result)
            }
        }
        .sheet(item: $result) { report in
            ProtocolCompletionReportView(result: report) {
                result = nil
                dismiss()
            }
        }
    }

    private func initializeDrafts() {
        if let savedStates = TrainingDraftStore.load(for: training.id) {
            let exerciseIDs = Set(exercises.map(\.id))
            states = savedStates.filter { exerciseIDs.contains($0.key) }
        }
        for exercise in exercises where states[exercise.id] == nil {
            states[exercise.id] = initialState(for: exercise)
        }
    }

    private func requestWorkoutExit() {
        if hasWorkoutDraft {
            showExitWorkoutConfirmation = true
        } else {
            dismiss()
        }
    }

    private func requestProtocolCompletion() {
        guard canCompleteProtocol else {
            systemMessage = "Complete at least one set for every exercise before finishing this protocol. Your current work is saved as a draft."
            showSystemMessage = true
            return
        }
        showCompleteProtocolConfirmation = true
    }

    private func persistWorkoutDraft() {
        if hasWorkoutDraft {
            TrainingDraftStore.save(states, for: training.id)
        } else {
            TrainingDraftStore.remove(for: training.id)
        }
    }

    private var completeProtocolConfirmationMessage: String {
        let totalExercises = exercises.count
        let fullCount = fullyCompletedExerciseCount
        if fullCount < totalExercises {
            return "Every exercise has a logged set, but only \(fullCount) of \(totalExercises) have all planned sets completed. Finish now without the perfect-completion bonus?"
        }
        return "All \(totalExercises) exercises are fully completed. This will write the protocol result to History and advance the training cycle."
    }

    private func selectExercise(_ id: UUID, scrollProxy: ScrollViewProxy) {
        if selectedExerciseID == id {
            withAnimation(.easeOut(duration: 0.18)) {
                selectedExerciseID = nil
                isExerciseScrollLocked = false
            }
            return
        }

        isExerciseScrollLocked = false
        withAnimation(.spring(response: 0.30, dampingFraction: 0.88)) {
            selectedExerciseID = id
        }
        centerExercise(id, scrollProxy: scrollProxy, shouldLockAfterScroll: false)
    }

    private func openGuide(for exercise: TrainingExercise, scrollProxy: ScrollViewProxy) {
        isExerciseScrollLocked = false
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            selectedExerciseID = exercise.id
            guideContext = ExerciseGuideContext(exercise: exercise, guide: ExerciseGuideProvider.guide(for: exercise))
        }
        centerExercise(exercise.id, scrollProxy: scrollProxy, shouldLockAfterScroll: true)
    }

    private func centerExercise(_ id: UUID, scrollProxy: ScrollViewProxy, shouldLockAfterScroll: Bool) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                scrollProxy.scrollTo(id, anchor: .center)
            }
            try? await Task.sleep(for: .milliseconds(260))
            if shouldLockAfterScroll && selectedExerciseID == id {
                isExerciseScrollLocked = true
            }
        }
    }

    private func closeGuide() {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
            guideContext = nil
            isExerciseScrollLocked = false
        }
    }

    private func isInCurrentTrainingCycle(_ completion: TrainingCompletion) -> Bool {
        guard let cycleStart = currentCycleStartedAt else { return true }
        return completion.completedAt > cycleStart
    }

    private var currentCycleStartedAt: Date? {
        completions
            .filter { !$0.isReverted && $0.trainingProtocol?.trainingNumber == 11 }
            .map(\.completedAt)
            .max()
    }

    private func initialState(for exercise: TrainingExercise) -> ExerciseExecutionState {
        let latestLog = latestCompletedSetLog(for: exercise)
        let progress = progress(for: exercise)
        let plannedWeights = ProgressionService.weightValues(from: exercise.plannedWeightText)
        let effectiveWeight = ProgressionService.effectivePlannedWeight(for: exercise, progress: progress)
        let planMaximum = ([exercise.plannedWeightValue].compactMap { $0 } + plannedWeights).max()
        let currentWeightOverridesPlan = progress?.lastUsedWeightValue.map { current in
            guard let planMaximum else { return true }
            return current > planMaximum
        } ?? false
        return ExerciseExecutionState(
            actualWeight: effectiveWeight ?? latestLog?.actualWeightValue,
            actualReps: latestLog?.actualReps ?? progress?.bestReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin,
            actualDurationSeconds: latestLog?.actualDurationSeconds ?? progress?.bestDurationSeconds ?? exercise.plannedDurationSeconds,
            usesPlannedSetWeights: !currentWeightOverridesPlan && exercise.plannedWeightValue == nil && plannedWeights.count > 1
        )
    }

    private func latestCompletedSetLog(for exercise: TrainingExercise) -> ExerciseSetLog? {
        setLogs
            .filter {
                exerciseProgressKey($0.exerciseName) == exerciseProgressKey(exercise.name) &&
                $0.wasCompleted &&
                $0.trainingCompletion?.isReverted != true
            }
            .sorted {
                let lhsDate = $0.trainingCompletion?.completedAt ?? .distantPast
                let rhsDate = $1.trainingCompletion?.completedAt ?? .distantPast
                if lhsDate == rhsDate {
                    return $0.setNumber > $1.setNumber
                }
                return lhsDate > rhsDate
            }
            .first
    }

    private func refreshFutureBaselines(after sourceExercise: TrainingExercise, using sourceState: ExerciseExecutionState) {
        for exercise in exercises where exercise.orderIndex > sourceExercise.orderIndex && exerciseProgressKey(exercise.name) == exerciseProgressKey(sourceExercise.name) {
            let currentState = states[exercise.id] ?? initialState(for: exercise)
            guard currentState.completedSets == 0,
                  currentState.extraSets == 0,
                  !currentState.didIncreaseWeight,
                  !currentState.isClosed
            else { continue }

            var updatedState = currentState
            updatedState.actualWeight = sourceState.actualWeight
            updatedState.actualReps = sourceState.actualReps
            updatedState.actualDurationSeconds = sourceState.actualDurationSeconds
            updatedState.usesPlannedSetWeights = false
            states[exercise.id] = updatedState
        }
    }

    private func exerciseProgressKey(_ name: String) -> String {
        ProgressionService.exerciseProgressKey(for: name)
    }

    private func completedSetLogs(for exercise: TrainingExercise) -> [ExerciseSetLog] {
        guard let completedProtocolLog else { return [] }
        return setLogs
            .filter {
                $0.trainingCompletion?.id == completedProtocolLog.id &&
                exerciseProgressKey($0.exerciseName) == exerciseProgressKey(exercise.name) &&
                $0.wasCompleted
            }
            .sorted { $0.setNumber < $1.setNumber }
    }

    private func completedSetLogRow(_ log: ExerciseSetLog) -> some View {
        HStack(spacing: 10) {
            Text(log.isExtraSet ? "+\(log.setNumber)" : "\(log.setNumber)")
                .font(.caption.weight(.black))
                .foregroundStyle(.white)
                .frame(width: 34, height: 28)
                .background(log.isExtraSet ? AppTheme.warning.opacity(0.86) : AppTheme.blue.opacity(0.86))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(completedSetPrimaryText(log))
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(completedSetSecondaryText(log))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            if log.causedWeightIncrease {
                Image(systemName: "arrow.up.forward")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.warning)
            }

            if log.xpEarned > 0 {
                Text("+\(log.xpEarned) XP")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.warning)
            }
        }
        .padding(10)
        .background(AppTheme.surface.opacity(0.62))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func completedSetPrimaryText(_ log: ExerciseSetLog) -> String {
        let weight = log.actualWeightText.map { "\($0) kg" } ?? "Bodyweight"
        if let reps = log.actualReps {
            return "\(weight) • \(reps) reps"
        }
        if let duration = log.actualDurationSeconds {
            return "\(weight) • \(duration)s"
        }
        return weight
    }

    private func completedSetSecondaryText(_ log: ExerciseSetLog) -> String {
        var parts = [log.isExtraSet ? "Extra set" : "Completed set"]
        if log.pointsEarned > 0 {
            parts.append(String(format: "%.1f pts", log.pointsEarned))
        }
        if log.causedWeightIncrease {
            parts.append("weight increased")
        }
        return parts.joined(separator: " • ")
    }

    private func progress(for exercise: TrainingExercise) -> ExerciseProgress? {
        progressRecords.first { exerciseProgressKey($0.exerciseName) == exerciseProgressKey(exercise.name) }
    }

    private func completeSet(for exercise: TrainingExercise, isExtra: Bool) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard !state.isClosed else { return }
        let setNumber = state.completedSets + state.extraSets + 1
        let willBeExtra = isExtra || state.completedSets >= exercise.plannedSets
        if willBeExtra {
            state.extraSets += 1
        } else {
            state.completedSets += 1
        }
        state.setSnapshots.append(
            ExerciseSetSnapshot(
                setNumber: setNumber,
                weight: snapshotWeight(for: exercise, state: state, setNumber: setNumber),
                reps: state.actualReps,
                durationSeconds: state.actualDurationSeconds,
                isExtraSet: willBeExtra
            )
        )
        states[exercise.id] = state
        refreshFutureBaselines(after: exercise, using: state)
        selectedExerciseID = exercise.id
        persistWorkoutDraft()
        restTimerContext = RestTimerContext(exerciseName: exercise.name, completedSetNumber: state.completedSets + state.extraSets)
    }

    private func undoLastSet(for exercise: TrainingExercise) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard let snapshot = state.setSnapshots.popLast() else { return }
        if snapshot.isExtraSet {
            state.extraSets = max(0, state.extraSets - 1)
        } else {
            state.completedSets = max(0, state.completedSets - 1)
        }
        state.isClosed = false
        states[exercise.id] = state
        selectedExerciseID = exercise.id
        persistWorkoutDraft()
    }

    private func closeExercise(_ exercise: TrainingExercise) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard state.completedSets >= exercise.plannedSets else { return }
        state.isClosed = true
        states[exercise.id] = state
        if selectedExerciseID == exercise.id {
            selectedExerciseID = nil
        }
        persistWorkoutDraft()
    }

    private func reopenExercise(_ exercise: TrainingExercise) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard state.isClosed else { return }
        state.isClosed = false
        states[exercise.id] = state
        selectedExerciseID = exercise.id
        persistWorkoutDraft()
    }

    private func changeMetrics(for exercise: TrainingExercise, result: ExerciseMetricEditResult) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        var messages: [String] = []
        var warning = ""

        if let newWeight = result.weight {
            let oldWeight = state.actualWeight
                ?? ProgressionService.effectivePlannedWeight(for: exercise, progress: progress(for: exercise))
                ?? 0
            let progress = progress(for: exercise)
            let referenceWeight = ProgressionService.weightProgressionReference(for: exercise, progress: progress)
            state.actualWeight = newWeight
            state.didIncreaseWeight = newWeight != oldWeight
            state.hasWeightProgression = ProgressionService.isWeightProgression(newWeight: newWeight, referenceWeight: referenceWeight)
            state.usesPlannedSetWeights = false

            let progressionNote = state.hasWeightProgression ? "progression baseline exceeded" : "no progression bonus"
            messages.append("Weight: \(ProgressionService.formatWeight(oldWeight)) kg → \(ProgressionService.formatWeight(newWeight)) kg (\(progressionNote))")
            warning = ProgressionService.weightMultiplier(newWeight: newWeight, referenceWeight: referenceWeight) >= 2.0 ? "\nLarge increase detected. Make sure form stays controlled." : ""
        }

        if let durationSeconds = result.durationSeconds {
            let oldDuration = state.actualDurationSeconds ?? exercise.plannedDurationSeconds ?? 0
            state.actualDurationSeconds = durationSeconds
            messages.append("Duration: \(oldDuration)s → \(durationSeconds)s")
        }

        if let reps = result.reps {
            let oldReps = state.actualReps ?? exercise.plannedRepsMax ?? exercise.plannedRepsMin ?? 0
            state.actualReps = reps
            messages.append("Reps: \(oldReps) → \(reps)")
        }

        state.hasMetricEdits = true
        states[exercise.id] = state
        refreshFutureBaselines(after: exercise, using: state)
        selectedExerciseID = exercise.id
        persistWorkoutDraft()

        systemMessage = "\(exercise.name)\n\(messages.joined(separator: "\n"))\(warning)"
        showSystemMessage = true
    }

    private func completeProtocol() {
        guard let profile = profiles.first else { return }
        guard canCompleteProtocol else {
            systemMessage = "Complete at least one set for every exercise before finishing this protocol."
            showSystemMessage = true
            return
        }
        guard training.trainingNumber == profile.currentTrainingIndex else {
            systemMessage = "Complete Training \(profile.currentTrainingIndex) next. This protocol is locked."
            showSystemMessage = true
            return
        }
        do {
        let completedExercises = exercises.filter { (states[$0.id]?.completedSets ?? 0) + (states[$0.id]?.extraSets ?? 0) > 0 }
        var exerciseXP = 0
        var progressionBonus = 0
        var messages: [String] = []

        let perfectCompletion = !exercises.isEmpty && exercises.allSatisfy { (states[$0.id]?.completedSets ?? 0) >= $0.plannedSets }
        let completion = TrainingCompletion(trainingProtocol: training, totalXPEarned: 0, baseXPEarned: training.baseXP, exerciseXPEarned: 0, progressionBonusXPEarned: 0, rewardTokensEarned: 0, wasPerfectCompletion: perfectCompletion)
        modelContext.insert(completion)

        for exercise in completedExercises {
            let state = states[exercise.id] ?? initialState(for: exercise)
            let progress = progress(for: exercise) ?? ExerciseProgress(exerciseName: exercise.name)
            if progress.completionsCount == 0 { modelContext.insert(progress) }
            let totalSets = state.completedSets + state.extraSets
            let setSnapshots = completedSnapshots(for: exercise, state: state)
            let scoringWeight = setSnapshots.compactMap(\.weight).max() ?? state.actualWeight
            let scoringReps = setSnapshots.compactMap(\.reps).max() ?? state.actualReps
            let scoringDuration = setSnapshots.compactMap(\.durationSeconds).max() ?? state.actualDurationSeconds
            let totalVolume = volume(for: setSnapshots, exercise: exercise)
            let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: state.completedSets, extraSets: state.extraSets, weight: scoringWeight, reps: scoringReps, durationSeconds: scoringDuration, didIncreaseWeight: state.hasWeightProgression, totalVolume: totalVolume)
            exerciseXP += result.xp
            let baselineExerciseXP = (min(state.completedSets, exercise.plannedSets) * 10) + (min(state.extraSets, 3) * 12) + (state.completedSets >= exercise.plannedSets ? 20 : 0)
            progressionBonus += max(0, result.xp - baselineExerciseXP)
            messages.append(contentsOf: result.messages.map { "\(exercise.name): \($0)" })
            for snapshot in setSnapshots {
                modelContext.insert(ExerciseSetLog(trainingCompletion: completion, exerciseName: exercise.name, setNumber: snapshot.setNumber, actualWeightValue: snapshot.weight, actualWeightText: snapshot.weight.map { ProgressionService.formatWeight($0) }, actualReps: snapshot.reps, actualDurationSeconds: snapshot.durationSeconds, wasCompleted: snapshot.setNumber <= totalSets, isExtraSet: snapshot.isExtraSet, causedWeightIncrease: state.hasWeightProgression && snapshot.weight == scoringWeight, pointsEarned: snapshot.isExtraSet ? 1.5 : 1, xpEarned: snapshot.setNumber == 1 ? result.xp : 0))
            }
        }

        let perfectBonus = perfectCompletion ? 25 : 0
        let rawTokens = 1 + (perfectBonus > 0 ? 1 : 0)
        let rawTotalXP = training.baseXP + exerciseXP + perfectBonus
        let settlement = ProgressionService.settleTrainingRewards(for: profile, rawXP: rawTotalXP, rawTokens: rawTokens, wasPerfectCompletion: perfectCompletion)
        completion.totalXPEarned = settlement.finalXP
        completion.exerciseXPEarned = exerciseXP
        completion.progressionBonusXPEarned = progressionBonus + perfectBonus
        completion.rewardTokensEarned = settlement.finalTokens
        if training.trainingNumber == profile.currentTrainingIndex {
            profile.currentTrainingIndex = ProgressionService.nextTrainingIndex(after: training.trainingNumber)
        }
        if settlement.debtPaid > 0 {
            messages.append("[Penalty] \(settlement.debtPaid) reward token paid discipline debt")
        }
        if settlement.disciplineModifierBefore < 1.0 {
            messages.append("[Penalty] XP adjusted by \(Int((settlement.disciplineModifierBefore * 100).rounded()))% discipline modifier")
        }
        modelContext.insert(ActivityLog(type: "trainingCompleted", title: training.title, details: "Strength protocol completed", sourceType: "training", sourceID: completion.id.uuidString, xpDelta: settlement.finalXP, tokenDelta: settlement.finalTokens))
        let questBonus = completeScheduledTrainingQuestIfReady(trainingCompletions: completions + [completion], cardioSessions: cardioSessions)
        if let questBonus {
            messages.append("[Quest] \(questBonus.title): +\(questBonus.xp) XP" + (questBonus.token > 0 ? ", +\(questBonus.token) token" : ""))
        }
        try modelContext.save()
        TrainingDraftStore.remove(for: training.id)
        result = ProtocolCompletionResult(trainingTitle: training.title, weekNumber: training.weekNumber, totalXP: settlement.finalXP, tokenReward: settlement.finalTokens, baseXP: training.baseXP, exerciseXP: exerciseXP, progressionBonus: progressionBonus, perfectBonus: perfectBonus, questBonusXP: questBonus?.xp ?? 0, questTokenReward: questBonus?.token ?? 0, highlights: messages)
        } catch {
            modelContext.rollback()
            systemMessage = "Training could not be saved. Your workout draft is still available. \(error.localizedDescription)"
            showSystemMessage = true
        }
    }

    private func completeScheduledTrainingQuestIfReady(trainingCompletions updatedTrainingCompletions: [TrainingCompletion], cardioSessions updatedCardioSessions: [CardioSession]) -> QuestCompletionResult? {
        guard let profile = profiles.first else { return nil }
        let quest = dailyQuests.first { $0.title == ProgressionService.scheduledMandatoryTrainingQuestTitle }
        guard ProgressionService.shouldCompleteScheduledTrainingQuest(
            protocols: allProtocols,
            trainingCompletions: updatedTrainingCompletions,
            cardioSessions: updatedCardioSessions,
            quest: quest,
            questCompletions: questCompletions
        ), let quest else { return nil }

        ProgressionService.addXP(to: profile, xp: quest.xpReward, tokens: quest.tokenReward)
        let completion = DailyQuestCompletion(dailyQuest: quest, xpEarned: quest.xpReward, tokenEarned: quest.tokenReward)
        modelContext.insert(completion)
        modelContext.insert(ActivityLog(type: "questCompleted", title: quest.title, details: "Automatic weekly scheduled training quest", sourceType: "quest", sourceID: completion.id.uuidString, xpDelta: quest.xpReward, tokenDelta: quest.tokenReward))
        return QuestCompletionResult(title: quest.title, xp: quest.xpReward, token: quest.tokenReward)
    }

    private func completedSnapshots(for exercise: TrainingExercise, state: ExerciseExecutionState) -> [ExerciseSetSnapshot] {
        let totalSets = state.completedSets + state.extraSets
        let snapshots = state.setSnapshots.filter { $0.setNumber <= totalSets }.sorted { $0.setNumber < $1.setNumber }
        guard snapshots.count == totalSets else {
            return (1...max(totalSets, 1)).map { setNumber in
                ExerciseSetSnapshot(
                    setNumber: setNumber,
                    weight: snapshotWeight(for: exercise, state: state, setNumber: setNumber),
                    reps: state.actualReps,
                    durationSeconds: state.actualDurationSeconds,
                    isExtraSet: setNumber > exercise.plannedSets
                )
            }
        }
        return snapshots
    }

    private func snapshotWeight(for exercise: TrainingExercise, state: ExerciseExecutionState, setNumber: Int) -> Double? {
        if state.usesPlannedSetWeights {
            return plannedWeight(for: exercise, setNumber: setNumber) ?? state.actualWeight
        }
        return state.actualWeight ?? plannedWeight(for: exercise, setNumber: setNumber)
    }

    private func plannedWeight(for exercise: TrainingExercise, setNumber: Int) -> Double? {
        ProgressionService.effectivePlannedWeight(
            for: exercise,
            progress: progress(for: exercise),
            setNumber: setNumber
        )
    }

    private func planDescription(for exercise: TrainingExercise) -> String {
        let weight = ProgressionService.effectivePlannedWeightText(
            for: exercise,
            progress: progress(for: exercise)
        )
        let target = exercise.plannedDurationSeconds.map { "\($0)s" } ?? exercise.plannedRepsText
        return "Planned: \(weight) • \(target) • \(exercise.plannedSets) sets • RPE \(exercise.plannedRPE)"
    }

    private func volume(for snapshots: [ExerciseSetSnapshot], exercise: TrainingExercise) -> Double? {
        if exercise.progressionType == "duration" {
            if ProgressionService.metricInputSupport(for: exercise, progress: progress(for: exercise)).includesWeight {
                let weightedDurations = snapshots.compactMap { snapshot -> Double? in
                    guard let weight = snapshot.weight, let duration = snapshot.durationSeconds else { return nil }
                    return weight * Double(duration)
                }
                if !weightedDurations.isEmpty {
                    return weightedDurations.reduce(0, +)
                }
            }
            let durations = snapshots.compactMap(\.durationSeconds)
            guard !durations.isEmpty else { return nil }
            return Double(durations.reduce(0, +))
        }
        if exercise.progressionType == "bodyweight" {
            let reps = snapshots.compactMap(\.reps)
            guard !reps.isEmpty else { return nil }
            return Double(reps.reduce(0, +))
        }
        let setVolumes = snapshots.compactMap { snapshot -> Double? in
            guard let weight = snapshot.weight, let reps = snapshot.reps else { return nil }
            return weight * Double(reps)
        }
        guard !setVolumes.isEmpty else { return nil }
        return setVolumes.reduce(0, +)
    }
}

struct ProtocolCompletionResult: Identifiable {
    let id = UUID()
    let trainingTitle: String
    let weekNumber: Int
    let totalXP: Int
    let tokenReward: Int
    let baseXP: Int
    let exerciseXP: Int
    let progressionBonus: Int
    let perfectBonus: Int
    let questBonusXP: Int
    let questTokenReward: Int
    let highlights: [String]

    var displayedTotalXP: Int { totalXP + questBonusXP }
    var displayedTokenReward: Int { tokenReward + questTokenReward }
}

struct ResultHeroCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2.weight(.black))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(tint.opacity(0.92))
                        .overlay(AppTheme.manaGradient.opacity(0.24))
                )
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .shadow(color: tint.opacity(appeared ? 0.64 : 0.18), radius: appeared ? 22 : 8, y: 8)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.title2.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .systemPanel(tint: tint, active: true)
        .systemScanline(tint: tint)
        .scaleEffect(reduceMotion ? 1 : (appeared ? 1 : 0.985))
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                    appeared = true
                }
            }
        }
    }
}

struct ResultMetricTile: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.headline.weight(.black))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(value)
                .font(.title3.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .systemPanel(tint: tint)
    }
}

struct ResultSectionCard<Content: View>: View {
    let title: String
    let icon: String
    let tint: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            content
        }
        .systemPanel(tint: tint)
    }
}

struct ProtocolCompletionReportView: View {
    let result: ProtocolCompletionResult
    let onReturn: () -> Void

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ResultHeroCard(
                        title: "[System] Protocol Completed",
                        subtitle: "\(result.trainingTitle) · Week \(result.weekNumber)",
                        icon: "checkmark.seal.fill",
                        tint: AppTheme.cyan
                    )

                    HStack(spacing: 12) {
                        ResultMetricTile(title: "Total XP", value: "+\(result.displayedTotalXP)", icon: "bolt.fill", tint: AppTheme.warning)
                        ResultMetricTile(title: "Tokens", value: "+\(result.displayedTokenReward)", icon: "hexagon.fill", tint: AppTheme.cyan)
                    }

                    ResultSectionCard(title: "Breakdown", icon: "chart.bar.fill", tint: AppTheme.warning) {
                        reportRow("Base Protocol XP", result.baseXP)
                        reportRow("Exercise Completion XP", result.exerciseXP)
                        reportRow("Progression Bonus", result.progressionBonus)
                        reportRow("Perfect Completion", result.perfectBonus)
                        if result.questBonusXP > 0 {
                            reportRow("Scheduled Quest", result.questBonusXP)
                        }
                    }

                    ResultSectionCard(title: "Progression", icon: "sparkles", tint: AppTheme.cyan) {
                        if result.highlights.isEmpty {
                            Text("No new records this time. Consistency still counts.")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        } else {
                            ForEach(result.highlights.prefix(8), id: \.self) { highlight in
                                Label(highlight, systemImage: "sparkles")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(AppTheme.warning)
                            }
                        }
                    }

                    PrimaryActionButton(title: "Return to Training", systemImage: "arrow.backward", action: onReturn)
                }
                .padding()
            }
        }
    }

    private func reportRow(_ title: String, _ value: Int) -> some View {
        HStack {
            Text(title).foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text("+\(value)").fontWeight(.black).foregroundStyle(AppTheme.warning)
        }
    }
}

fileprivate enum CardioInputField: Hashable {
    case distance
    case ascent
    case heartRate
    case incline
    case calories
    case notes
}

private struct CardioContractPreview: View {
    let activity: CardioActivityDefinition
    let durationText: String
    let weeklyCount: Int
    let rpe: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: activity.icon)
                    .font(.title3.weight(.black))
                    .foregroundStyle(AppTheme.abyss)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.cyan)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .shadow(color: AppTheme.cyan.opacity(0.36), radius: 14, y: 6)

                VStack(alignment: .leading, spacing: 4) {
                    Text("CARDIO CONTRACT")
                        .font(.caption2.weight(.black))
                        .foregroundStyle(AppTheme.cyan)
                    Text(activity.title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Duration \(durationText) • RPE \(rpe)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 0)
            }

            GateProgressRail(
                current: min(weeklyCount, 2),
                required: 2,
                tint: AppTheme.cyan,
                label: "Weekly cardio gate before save"
            )
        }
        .systemPanel(tint: AppTheme.cyan, active: weeklyCount < 2)
        .systemScanline(tint: AppTheme.cyan, active: weeklyCount < 2)
    }
}

struct CardioLogView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var sessions: [CardioSession]
    @Query private var progressRecords: [CardioProgress]
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var trainingCompletions: [TrainingCompletion]
    @Query private var dailyQuests: [DailyQuest]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    @State private var cardioType = "running"
    @State private var durationHours = 0
    @State private var durationMinuteComponent = 30
    @State private var distanceText = ""
    @State private var inclineText = ""
    @State private var heartRateText = ""
    @State private var ascentText = ""
    @State private var caloriesText = ""
    @State private var rpe = 7
    @State private var notes = ""
    @State private var cardioResult: CardioCompletionResult?
    @State private var showDiscardConfirmation = false
    @FocusState private var focusedInput: CardioInputField?
    private let types = CardioActivityDefinition.standard

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        reportHeader(title: "[System] Cardio Protocol", subtitle: "Log mandatory weekly cardio. Two sessions complete the weekly target.", icon: "heart.fill", tint: AppTheme.cyan)

                        CardioContractPreview(
                            activity: selectedActivity,
                            durationText: durationText,
                            weeklyCount: weeklyQualifiedCount,
                            rpe: rpe
                        )

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Cardio Type")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(types) { type in
                                Button {
                                    cardioType = type.id
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: type.icon)
                                            .foregroundStyle(type.id == cardioType ? .white : AppTheme.cyan)
                                            .frame(width: 30, height: 30)
                                            .background(type.id == cardioType ? AppTheme.cyan : AppTheme.cyan.opacity(0.15))
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        Text(type.title)
                                            .font(.caption.weight(.black))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        Spacer(minLength: 0)
                                    }
                                    .padding(10)
                                    .background(type.id == cardioType ? AppTheme.cyan.opacity(0.16) : AppTheme.surface.opacity(0.6))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(type.id == cardioType ? AppTheme.cyan.opacity(0.7) : Color.white.opacity(0.06), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(DashboardStatButtonStyle())
                            }
                        }
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Session Load")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        metricLine(title: "Duration", value: durationText, icon: "timer", tint: AppTheme.warning)
                        VStack(spacing: 10) {
                            Stepper(value: $durationHours, in: 0...24) {
                                Text("\(durationHours) hr")
                                    .font(.subheadline.weight(.black))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            Stepper(value: $durationMinuteComponent, in: 0...59) {
                                Text("\(durationMinuteComponent) min")
                                    .font(.subheadline.weight(.black))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        Stepper(value: $rpe, in: 1...10) {
                            metricLine(title: "Effort", value: "RPE \(rpe)", icon: "gauge.with.dots.needle.bottom.100percent", tint: AppTheme.purple)
                        }
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Activity Metrics")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        styledInput(
                            title: selectedActivity.requiresDistance ? "Distance km (required)" : "Distance km (optional)",
                            text: $distanceText,
                            keyboard: .decimalPad,
                            field: .distance
                        )
                        if selectedActivity.supportsAscent {
                            styledInput(title: "Total ascent m", text: $ascentText, keyboard: .decimalPad, field: .ascent)
                        }
                        if selectedActivity.supportsHeartRate {
                            styledInput(title: "Average heart rate BPM", text: $heartRateText, keyboard: .numberPad, field: .heartRate)
                        }
                        if selectedActivity.supportsIncline {
                            styledInput(title: "Average incline %", text: $inclineText, keyboard: .decimalPad, field: .incline)
                        }
                        styledInput(title: "Total calories kcal", text: $caloriesText, keyboard: .decimalPad, field: .calories)
                        styledInput(title: "Notes", text: $notes, keyboard: .default, field: .notes)
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Calculated Output")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        reportRow(icon: "speedometer", title: "Average speed", subtitle: calculatedSpeed.map { "\(String(format: "%.2f", $0)) km/h" } ?? "Add distance to calculate", tint: AppTheme.cyan)
                        reportRow(icon: "clock.fill", title: "Pace", subtitle: calculatedPace.map { "\($0 / 60):\(String(format: "%02d", $0 % 60)) / km" } ?? "Add distance to calculate", tint: AppTheme.warning)
                        if selectedActivity.supportsAscent {
                            reportRow(icon: "mountain.2.fill", title: "Effort distance", subtitle: hikingEffortDistance.map { "\(String(format: "%.2f", $0)) km" } ?? "Add distance to calculate", tint: AppTheme.purple)
                        }
                    }
                    .shadowFitCard()

                        if let validationMessage {
                            Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.red)
                        }

                        PrimaryActionButton(title: "Save Cardio", systemImage: "heart.fill") {
                            save()
                        }
                        .disabled(validationMessage != nil)
                        .opacity(validationMessage == nil ? 1 : 0.48)
                    }
                    .padding()
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .contentHeaderNavigation()
            .shadowFitBackground()
            .sheet(item: $cardioResult) { report in
                CardioCompletionReportView(result: report) {
                    cardioResult = nil
                    dismiss()
                }
                .padding(.horizontal, 18)
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
                .interactiveDismissDisabled()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticFeedback.strongImpact()
                        requestDismissal()
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedInput = nil
                    }
                }
            }
            .alert("Discard cardio entry?", isPresented: $showDiscardConfirmation) {
                Button("Keep Editing", role: .cancel) { }
                Button("Discard", role: .destructive) {
                    dismiss()
                }
            } message: {
                Text("Your unsaved cardio metrics will be lost.")
            }
        }
        .interactiveDismissDisabled(hasUnsavedCardioInput && cardioResult == nil)
    }

    private var hasUnsavedCardioInput: Bool {
        cardioType != "running" ||
        durationHours != 0 ||
        durationMinuteComponent != 30 ||
        !distanceText.isEmpty ||
        !inclineText.isEmpty ||
        !heartRateText.isEmpty ||
        !ascentText.isEmpty ||
        !caloriesText.isEmpty ||
        rpe != 7 ||
        !notes.isEmpty
    }

    private func requestDismissal() {
        if hasUnsavedCardioInput {
            showDiscardConfirmation = true
        } else {
            dismiss()
        }
    }

    private var selectedActivity: CardioActivityDefinition {
        CardioActivityDefinition.definition(for: cardioType)
    }

    private var durationMinutes: Int {
        durationHours * 60 + durationMinuteComponent
    }

    private var durationText: String {
        durationHours > 0 ? "\(durationHours)h \(durationMinuteComponent)m" : "\(durationMinuteComponent) min"
    }
    private var weeklyQualifiedCount: Int {
        ProgressionService.weeklyCardioSessions(from: sessions).filter(\.countedTowardMandatoryWeeklyTarget).count
    }

    private var distance: Double? { Double(distanceText.replacingOccurrences(of: ",", with: ".")) }
    private var incline: Double? { Double(inclineText.replacingOccurrences(of: ",", with: ".")) }
    private var ascent: Double? { Double(ascentText.replacingOccurrences(of: ",", with: ".")) }
    private var calories: Double? { Double(caloriesText.replacingOccurrences(of: ",", with: ".")) }
    private var averageHeartRate: Int? { Int(heartRateText) }
    private var calculatedSpeed: Double? { ProgressionService.cardioSpeed(distanceKm: distance, durationMinutes: durationMinutes) }
    private var calculatedPace: Int? { ProgressionService.cardioPaceSecondsPerKm(distanceKm: distance, durationMinutes: durationMinutes) }
    private var hikingEffortDistance: Double? {
        guard let distance else { return nil }
        return distance + max(0, ascent ?? 0) / 100
    }

    private var validationMessage: String? {
        guard durationMinutes > 0 else { return "Duration must be greater than zero." }
        if invalidNumber(distanceText, parsed: distance) { return "Distance must be a valid number." }
        if invalidNumber(ascentText, parsed: ascent) { return "Ascent must be a valid number." }
        if invalidNumber(inclineText, parsed: incline) { return "Incline must be a valid number." }
        if invalidNumber(caloriesText, parsed: calories) { return "Calories must be a valid number." }
        if !heartRateText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, averageHeartRate == nil {
            return "Average heart rate must be a whole number."
        }
        if selectedActivity.requiresDistance, (distance ?? 0) <= 0 {
            return "Distance is required for \(selectedActivity.title.lowercased())."
        }
        if let distance, distance < 0 { return "Distance cannot be negative." }
        if let distance, distance > 1_000 { return "Distance must be 1,000 km or less." }
        if let ascent, ascent < 0 { return "Ascent cannot be negative." }
        if let ascent, ascent > 10_000 { return "Ascent must be 10,000 m or less." }
        if let incline, incline < 0 { return "Incline cannot be negative." }
        if let incline, incline > 100 { return "Incline must be 100% or less." }
        if let calories, calories < 0 { return "Calories cannot be negative." }
        if let calories, calories > 20_000 { return "Calories must be 20,000 or less." }
        if let averageHeartRate, !(30...240).contains(averageHeartRate) {
            return "Average heart rate must be between 30 and 240 BPM."
        }
        return nil
    }

    private func invalidNumber(_ text: String, parsed: Double?) -> Bool {
        let hasInput = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return hasInput && (parsed == nil || parsed?.isFinite == false)
    }

    private func metricLine(title: String, value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(title)
                .font(.subheadline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
            Text(value)
                .font(.headline.weight(.black))
                .foregroundStyle(tint)
        }
    }

    private func styledInput(title: String, text: Binding<String>, keyboard: UIKeyboardType, field: CardioInputField) -> some View {
        TextField(title, text: text, axis: .vertical)
            .keyboardType(keyboard)
            .focused($focusedInput, equals: field)
            .textFieldStyle(.plain)
            .padding(12)
            .background(AppTheme.surface.opacity(0.82))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .foregroundStyle(AppTheme.textPrimary)
    }

    private func save() {
        guard validationMessage == nil, let profile = profiles.first else { return }
        focusedInput = nil
        let weeklyCount = ProgressionService.weeklyQualifyingCardioCount(from: sessions)
        let progress = progressRecord(for: cardioType)
        let input = CardioScoringInput(
            cardioType: cardioType,
            durationMinutes: durationMinutes,
            distanceKm: distance,
            averageSpeedKmh: calculatedSpeed,
            paceSecondsPerKm: calculatedPace,
            incline: selectedActivity.supportsIncline ? incline : nil,
            calories: calories,
            averageHeartRateBPM: selectedActivity.supportsHeartRate ? averageHeartRate : nil,
            totalAscentMeters: selectedActivity.supportsAscent ? ascent : nil,
            perceivedEffortRPE: rpe
        )
        let result = ProgressionService.evaluateCardioSession(
            progress: progress,
            previousWeeklySessions: weeklyCount,
            input: input
        )
        let totalXP = result.sessionXP + result.progressionBonusXP
        ProgressionService.addXP(to: profile, xp: totalXP, tokens: result.tokenReward)
        let session = CardioSession(
            cardioType: cardioType,
            durationMinutes: durationMinutes,
            distanceKm: distance,
            averageSpeedKmh: calculatedSpeed,
            averagePaceSecondsPerKm: calculatedPace,
            incline: selectedActivity.supportsIncline ? incline : nil,
            calories: calories,
            averageHeartRateBPM: selectedActivity.supportsHeartRate ? averageHeartRate : nil,
            totalAscentMeters: selectedActivity.supportsAscent ? ascent : nil,
            perceivedEffortRPE: rpe,
            notes: notes.isEmpty ? nil : notes,
            xpEarned: result.sessionXP,
            progressionBonusXPEarned: result.progressionBonusXP,
            masteryXPEarned: result.masteryXP,
            scoringVersion: ProgressionService.currentCardioScoringVersion,
            countedTowardMandatoryWeeklyTarget: result.countedTowardMandatoryWeeklyTarget
        )
        modelContext.insert(session)
        modelContext.insert(ActivityLog(type: "cardioCompleted", title: "Cardio logged", details: result.messages.joined(separator: ", "), sourceType: "cardio", sourceID: session.id.uuidString, xpDelta: totalXP, tokenDelta: result.tokenReward))
        let questBonus = completeScheduledTrainingQuestIfReady(cardioSessions: sessions + [session])
        let resultMessages = result.messages + (questBonus.map { ["[Quest] \($0.title): +\($0.xp) XP" + ($0.token > 0 ? ", +\($0.token) token" : "")] } ?? [])
        cardioResult = CardioCompletionResult(
            cardioType: cardioType,
            durationMinutes: durationMinutes,
            distanceKm: distance,
            averageSpeedKmh: calculatedSpeed,
            paceSecondsPerKm: calculatedPace,
            averageHeartRateBPM: session.averageHeartRateBPM,
            totalAscentMeters: session.totalAscentMeters,
            calories: session.calories,
            sessionXP: result.sessionXP,
            progressionBonusXP: result.progressionBonusXP,
            masteryXP: result.masteryXP,
            masteryProgressionXP: result.masteryProgressionXP,
            tokenReward: result.tokenReward,
            questBonusXP: questBonus?.xp ?? 0,
            questTokenReward: questBonus?.token ?? 0,
            countedTowardWeeklyTarget: result.countedTowardMandatoryWeeklyTarget,
            weeklyCountAfter: min(weeklyCount + (result.countedTowardMandatoryWeeklyTarget ? 1 : 0), 2),
            messages: resultMessages
        )
    }

    private func progressRecord(for type: String) -> CardioProgress {
        if let existing = progressRecords.first(where: { normalizedCardioType($0.cardioType) == normalizedCardioType(type) }) {
            return existing
        }

        let progress = CardioProgress(cardioType: type)
        modelContext.insert(progress)
        return progress
    }

    private func normalizedCardioType(_ type: String) -> String {
        type.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func completeScheduledTrainingQuestIfReady(cardioSessions updatedCardioSessions: [CardioSession]) -> QuestCompletionResult? {
        guard let profile = profiles.first else { return nil }
        let quest = dailyQuests.first { $0.title == ProgressionService.scheduledMandatoryTrainingQuestTitle }
        guard ProgressionService.shouldCompleteScheduledTrainingQuest(
            protocols: protocols,
            trainingCompletions: trainingCompletions,
            cardioSessions: updatedCardioSessions,
            quest: quest,
            questCompletions: questCompletions
        ), let quest else { return nil }

        ProgressionService.addXP(to: profile, xp: quest.xpReward, tokens: quest.tokenReward)
        let completion = DailyQuestCompletion(dailyQuest: quest, xpEarned: quest.xpReward, tokenEarned: quest.tokenReward)
        modelContext.insert(completion)
        modelContext.insert(ActivityLog(type: "questCompleted", title: quest.title, details: "Automatic weekly scheduled training quest", sourceType: "quest", sourceID: completion.id.uuidString, xpDelta: quest.xpReward, tokenDelta: quest.tokenReward))
        return QuestCompletionResult(title: quest.title, xp: quest.xpReward, token: quest.tokenReward)
    }
}

struct CardioCompletionResult: Identifiable {
    let id = UUID()
    let cardioType: String
    let durationMinutes: Int
    let distanceKm: Double?
    let averageSpeedKmh: Double?
    let paceSecondsPerKm: Int?
    let averageHeartRateBPM: Int?
    let totalAscentMeters: Double?
    let calories: Double?
    let sessionXP: Int
    let progressionBonusXP: Int
    let masteryXP: Int
    let masteryProgressionXP: Int
    let tokenReward: Int
    let questBonusXP: Int
    let questTokenReward: Int
    let countedTowardWeeklyTarget: Bool
    let weeklyCountAfter: Int
    let messages: [String]

    var totalXP: Int { sessionXP + progressionBonusXP + questBonusXP }
    var totalTokens: Int { tokenReward + questTokenReward }
}

fileprivate struct StrengthSetEditDraft: Identifiable {
    let id: UUID
    let log: ExerciseSetLog
    var weightText: String
    var repsText: String
    var durationText: String

    init(log: ExerciseSetLog) {
        self.id = log.id
        self.log = log
        self.weightText = log.actualWeightValue.map { ProgressionService.formatWeight($0) } ?? ""
        self.repsText = log.actualReps.map(String.init) ?? ""
        self.durationText = log.actualDurationSeconds.map(String.init) ?? ""
    }
}

struct CardioCompletionReportView: View {
    let result: CardioCompletionResult
    let onReturn: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
            ResultHeroCard(
                title: "[System] Cardio Logged",
                subtitle: "\(result.cardioType.capitalized) · \(result.durationMinutes) min · Weekly target \(result.weeklyCountAfter)/2",
                icon: "heart.fill",
                tint: AppTheme.cyan
            )

            HStack(spacing: 12) {
                ResultMetricTile(title: "Account XP", value: "+\(result.totalXP)", icon: "bolt.fill", tint: AppTheme.warning)
                ResultMetricTile(title: "Mastery XP", value: "+\(result.masteryXP)", icon: "chart.line.uptrend.xyaxis", tint: AppTheme.cyan)
            }

            ResultSectionCard(title: "Session", icon: "waveform.path.ecg", tint: AppTheme.cyan) {
                cardioReportRow("Duration", "\(result.durationMinutes) min")
                cardioReportRow("Distance", result.distanceKm.map { String(format: "%.2f km", $0) } ?? "-")
                cardioReportRow("Average speed", result.averageSpeedKmh.map { String(format: "%.2f km/h", $0) } ?? "-")
                cardioReportRow("Pace", result.paceSecondsPerKm.map { "\($0 / 60):\(String(format: "%02d", $0 % 60)) / km" } ?? "-")
                if let ascent = result.totalAscentMeters {
                    cardioReportRow("Total ascent", String(format: "%.0f m", ascent))
                }
                if let heartRate = result.averageHeartRateBPM {
                    cardioReportRow("Average heart rate", "\(heartRate) BPM")
                }
                if let calories = result.calories {
                    cardioReportRow("Calories", String(format: "%.0f kcal", calories))
                }
                cardioReportRow("Weekly target", result.countedTowardWeeklyTarget ? "Counted" : "Optional")
            }

            ResultSectionCard(title: "Breakdown", icon: "chart.bar.fill", tint: AppTheme.warning) {
                cardioReportRow("Session Rank XP", "+\(result.sessionXP)")
                cardioReportRow("Weekly / PR Bonus XP", "+\(result.progressionBonusXP)")
                cardioReportRow("Activity mastery", "+\(result.masteryXP)")
                if result.masteryProgressionXP > 0 {
                    cardioReportRow("Mastery PR bonus", "+\(result.masteryProgressionXP)")
                }
                cardioReportRow("Tokens", "+\(result.totalTokens)")
                if result.questBonusXP > 0 {
                    cardioReportRow("Scheduled Quest", "+\(result.questBonusXP)")
                }
                if result.messages.isEmpty {
                    Text("Cardio session saved. Keep the weekly rhythm.")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    ForEach(result.messages.prefix(5), id: \.self) { message in
                        Label(message, systemImage: "sparkles")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.warning)
                    }
                }
            }

                PrimaryActionButton(title: "Return", systemImage: "checkmark", action: onReturn)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppTheme.background.opacity(0.98))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AppTheme.cyan.opacity(0.42), lineWidth: 1)
            )
            .shadow(color: AppTheme.cyan.opacity(0.26), radius: 28, y: 12)
            .shadow(color: Color.black.opacity(0.48), radius: 24, y: 14)
        }
        .scrollIndicators(.hidden)
    }

    private func cardioReportRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}

struct DailyQuestsView: View {
    private struct QuestGroup: Identifiable {
        let category: String
        let quests: [DailyQuest]

        var id: String { category }
    }

    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query private var quests: [DailyQuest]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var completions: [DailyQuestCompletion]
    @State private var questResult: QuestCompletionResult?

    private var groupedQuests: [QuestGroup] {
        let groups = Dictionary(grouping: quests.filter(\.isActive)) {
            ProgressionService.canonicalQuestCategory($0.category)
        }

        return groups.map { category, quests in
            QuestGroup(
                category: category,
                quests: quests.sorted {
                    if $0.cadence != $1.cadence {
                        return $0.cadence == "daily"
                    }
                    return $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
                }
            )
        }
        .sorted {
            let leftIndex = categoryOrder.firstIndex(of: $0.category) ?? categoryOrder.count
            let rightIndex = categoryOrder.firstIndex(of: $1.category) ?? categoryOrder.count
            return leftIndex == rightIndex
                ? $0.category.localizedCaseInsensitiveCompare($1.category) == .orderedAscending
                : leftIndex < rightIndex
        }
    }

    private var categoryOrder: [String] {
        ["nutrition", "bodyweight", "recovery", "training"]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 24) {
                        SystemScreenHeader(
                            eyebrow: "Daily directives",
                            title: "Quest Board",
                            subtitle: "Claim small wins, protect recovery, and keep the weekly mission chain alive.",
                            icon: "checklist.checked",
                            tint: AppTheme.blue
                        )

                        ForEach(groupedQuests) { group in
                            VStack(alignment: .leading, spacing: 12) {
                                questGroupHeader(group)

                                ForEach(group.quests) { quest in
                                    let completed = isCompletedForCadence(quest)
                                    let isAutomaticScheduledQuest = quest.title == ProgressionService.scheduledMandatoryTrainingQuestTitle
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(quest.title).font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                                                Text(quest.questDescription).font(.caption).foregroundStyle(AppTheme.textSecondary)
                                            }
                                            Spacer()
                                            PillView(text: completed ? "completed" : quest.cadence, tint: completed ? .green : quest.cadence == "weekly" ? AppTheme.warning : AppTheme.blue)
                                        }
                                        Text("Optional • +\(quest.xpReward) XP" + (quest.tokenReward > 0 ? " • +\(quest.tokenReward) token" : ""))
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(AppTheme.textSecondary)

                                        if completed {
                                            SystemStatusStrip(
                                                text: quest.cadence == "weekly" ? "Closed for this week" : "Closed for today",
                                                icon: "checkmark.seal.fill",
                                                tint: .green
                                            )
                                        } else if isAutomaticScheduledQuest {
                                            SystemStatusStrip(
                                                text: "Completes automatically",
                                                icon: "sparkles",
                                                tint: AppTheme.warning
                                            )
                                        } else {
                                            PrimaryActionButton(title: "Complete Quest", systemImage: "checkmark.seal.fill") { complete(quest) }
                                        }
                                    }
                                    .systemPanel(tint: completed ? .green : categoryTint(group.category), active: !completed && !isAutomaticScheduledQuest)
                                    .opacity(completed ? 0.66 : 1)
                                }
                            }
                        }
                    }
                    .padding()
                    .padding(.bottom, 24)
                }
                .tabBarCollisionGuard()

                if let questResult {
                    Color.black.opacity(0.52)
                        .ignoresSafeArea()
                        .onTapGesture { self.questResult = nil }
                        .transition(.opacity)
                    QuestCompletionReportView(result: questResult) {
                        self.questResult = nil
                    }
                    .padding(.horizontal, 18)
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
                }
            }
            .hiddenRootNavigationBar()
            .shadowFitBackground()
        }
    }

    private func questGroupHeader(_ group: QuestGroup) -> some View {
        let completedCount = group.quests.filter(isCompletedForCadence).count

        return HStack(spacing: 10) {
            Image(systemName: categoryIcon(group.category))
                .font(.subheadline.weight(.black))
                .foregroundStyle(categoryTint(group.category))
                .frame(width: 30, height: 30)
                .background(categoryTint(group.category).opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

            Text(categoryTitle(group.category))
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()

            Text("\(completedCount)/\(group.quests.count)")
                .font(.caption.weight(.black))
                .foregroundStyle(completedCount == group.quests.count ? Color.green : AppTheme.textSecondary)
        }
        .padding(10)
        .background(categoryTint(group.category).opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(categoryTint(group.category).opacity(0.18), lineWidth: 1)
        )
    }

    private func categoryTitle(_ category: String) -> String {
        switch category {
        case "bodyweight": "Bodyweight"
        case "nutrition": "Nutrition"
        case "recovery": "Recovery"
        case "training": "Training"
        default: category.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }

    private func categoryIcon(_ category: String) -> String {
        switch category {
        case "bodyweight": "figure.strengthtraining.traditional"
        case "nutrition": "fork.knife"
        case "recovery": "figure.mind.and.body"
        case "training": "calendar.badge.checkmark"
        default: "checklist"
        }
    }

    private func categoryTint(_ category: String) -> Color {
        switch category {
        case "nutrition": .green
        case "bodyweight": .red
        case "recovery": .mint
        case "training": AppTheme.warning
        default: AppTheme.blue
        }
    }

    private func isCompletedForCadence(_ quest: DailyQuest) -> Bool {
        if quest.cadence == "weekly",
           let interval = ProgressionService.mondayFirstCalendar().dateInterval(of: .weekOfYear, for: .now) {
            return completions.contains {
                !$0.isReverted &&
                $0.dailyQuest?.id == quest.id &&
                interval.contains($0.completedAt)
            }
        }

        return completions.contains {
            !$0.isReverted &&
            $0.dailyQuest?.id == quest.id &&
            Calendar.current.isDateInToday($0.completedAt)
        }
    }

    private func complete(_ quest: DailyQuest) {
        guard let profile = profiles.first else { return }
        guard quest.title != ProgressionService.scheduledMandatoryTrainingQuestTitle else { return }
        guard !isCompletedForCadence(quest) else { return }
        let awardedXP = quest.xpReward
        ProgressionService.addXP(to: profile, xp: awardedXP, tokens: quest.tokenReward)
        let completion = DailyQuestCompletion(dailyQuest: quest, xpEarned: awardedXP, tokenEarned: quest.tokenReward)
        modelContext.insert(completion)
        modelContext.insert(ActivityLog(type: "questCompleted", title: quest.title, details: "Optional daily quest", sourceType: "quest", sourceID: completion.id.uuidString, xpDelta: awardedXP, tokenDelta: quest.tokenReward))
        questResult = QuestCompletionResult(title: quest.title, xp: awardedXP, token: quest.tokenReward)
    }
}

struct QuestCompletionResult: Identifiable {
    let id = UUID()
    let title: String
    let xp: Int
    let token: Int
}

struct QuestCompletionReportView: View {
    let result: QuestCompletionResult
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.glowGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("[System] Quest Completed")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.cyan)
                    Text(result.title)
                        .font(.title3.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Optional daily progress logged.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                rewardMetric(title: "XP", value: "+\(result.xp)", icon: "sparkles", tint: AppTheme.warning)
                rewardMetric(title: "Tokens", value: "+\(result.token)", icon: "hexagon.fill", tint: AppTheme.cyan)
            }

            PrimaryActionButton(title: "Claim", systemImage: "checkmark") {
                onClose()
            }
        }
        .floatingSystemCard(tint: AppTheme.cyan)
    }

    private func rewardMetric(title: String, value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
        }
        .padding(10)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct SystemNoticeOverlay: View {
    let title: String
    let message: String
    let icon: String
    let tint: Color
    let actionTitle: String
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon)
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(tint.opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }

            PrimaryActionButton(title: actionTitle, systemImage: "checkmark", action: onClose)
        }
        .floatingSystemCard(tint: tint)
    }
}

struct ResetProgressOverlay: View {
    @Binding var resetText: String
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "trash.fill")
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.red.opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 5) {
                    Text("[Warning] Reset Progress")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("This clears XP, tokens, penalties, completions, cardio logs, quest completions, food logs, rewards history, and exercise mastery. Type RESET to confirm.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            TextField("RESET", text: $resetText)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.characters)
                .padding(12)
                .background(AppTheme.surface.opacity(0.82))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .foregroundStyle(AppTheme.textPrimary)

            HStack(spacing: 10) {
                Button {
                    onCancel()
                } label: {
                    Text("Cancel")
                        .font(.headline.weight(.black))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(DashboardStatButtonStyle())
                .foregroundStyle(AppTheme.textPrimary)

                Button {
                    onConfirm()
                } label: {
                    Text("Reset")
                        .font(.headline.weight(.black))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.red.opacity(resetText == "RESET" ? 0.9 : 0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(DashboardStatButtonStyle())
                .foregroundStyle(.white)
            }
        }
        .floatingSystemCard(tint: .red)
    }
}

struct PenaltyReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @State private var penaltyType = "missedStrengthTraining"
    @State private var reason = "Missed mandatory training"
    private let types: [(id: String, title: String, subtitle: String, icon: String, xp: String)] = [
        ("missedStrengthTraining", "Missed Strength", "Avoidable mandatory protocol miss.", "figure.strengthtraining.traditional", "Scaled XP"),
        ("missedCardioTraining", "Missed Cardio", "Avoidable weekly cardio miss.", "heart.slash.fill", "Scaled XP"),
        ("manual", "Manual Report", "Self-issued discipline penalty.", "exclamationmark.triangle.fill", "Scaled XP")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    reportHeader(title: "[Warning] Penalty Report", subtitle: "Use this for avoidable misses. Urgent recovery should be marked as a rest day.", icon: "exclamationmark.triangle.fill", tint: .red)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Report Type")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        ForEach(types, id: \.id) { type in
                            Button {
                                penaltyType = type.id
                                reason = defaultReason(for: type.id)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: type.icon)
                                        .foregroundStyle(type.id == penaltyType ? .white : .red)
                                        .frame(width: 36, height: 36)
                                        .background(type.id == penaltyType ? Color.red : Color.red.opacity(0.15))
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(type.title)
                                            .font(.subheadline.weight(.black))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        Text(type.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                    PillView(text: type.xp, tint: .red)
                                }
                                .padding(10)
                                .background(type.id == penaltyType ? Color.red.opacity(0.16) : AppTheme.surface.opacity(0.6))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(type.id == penaltyType ? Color.red.opacity(0.7) : Color.white.opacity(0.06), lineWidth: 1)
                                )
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                        }
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Reason")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        TextField("Reason", text: $reason, axis: .vertical)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(AppTheme.surface.opacity(0.82))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .foregroundStyle(AppTheme.textPrimary)
                        Label("Sick, recovery, and valid rest days should not be penalized.", systemImage: "shield.checkered")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.warning)
                    }
                    .shadowFitCard()

                    PrimaryActionButton(title: "Submit Report", systemImage: "exclamationmark.triangle.fill") {
                        save()
                    }
                }
                .padding()
            }
            .contentHeaderNavigation()
            .shadowFitBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticFeedback.strongImpact()
                        dismiss()
                    }
                }
            }
        }
    }

    private func defaultReason(for type: String) -> String {
        switch type {
        case "missedCardioTraining": "Missed mandatory cardio"
        case "manual": "Manual penalty report"
        default: "Missed mandatory strength training"
        }
    }

    private func save() {
        guard let profile = profiles.first else { return }
        let xpPenalty = ProgressionService.applyPenalty(to: profile, type: penaltyType)
        let penalty = PenaltyReport(reason: reason, penaltyType: penaltyType, xpPenalty: xpPenalty, penaltyDebtAdded: 1)
        modelContext.insert(penalty)
        modelContext.insert(ActivityLog(type: "penaltyReported", title: "[Warning] Missed mandatory training reported", details: reason, sourceType: "penalty", sourceID: penalty.id.uuidString, xpDelta: xpPenalty, tokenDelta: 0))
        dismiss()
    }
}

struct RestDayReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var note = "Recovery day"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    reportHeader(title: "[System] Rest Day", subtitle: "Mark today as a valid recovery day. No XP penalty is applied.", icon: "moon.zzz.fill", tint: AppTheme.cyan)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recovery Protocol")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        reportRow(icon: "checkmark.shield.fill", title: "Penalty safe", subtitle: "This is not a missed training report.", tint: .green)
                        reportRow(icon: "figure.walk", title: "Light activity only", subtitle: "Walking or mobility is fine if recovery stays controlled.", tint: AppTheme.warning)
                        reportRow(icon: "heart.fill", title: "Cardio target remains", subtitle: "Weekly cardio still counts unless this is sick/recovery/deload.", tint: AppTheme.cyan)
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Note")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        TextField("Optional note", text: $note, axis: .vertical)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(AppTheme.surface.opacity(0.82))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .shadowFitCard()

                    PrimaryActionButton(title: "Confirm Rest Day", systemImage: "moon.zzz.fill") {
                        save()
                    }
                }
                .padding()
            }
            .contentHeaderNavigation()
            .shadowFitBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticFeedback.strongImpact()
                        dismiss()
                    }
                }
            }
        }
    }

    private func save() {
        modelContext.insert(ActivityLog(type: "restDay", title: "[System] Rest Day", details: note.isEmpty ? "Valid recovery day" : note, xpDelta: 0, tokenDelta: 0))
        dismiss()
    }
}

private func reportHeader(title: String, subtitle: String, icon: String, tint: Color) -> some View {
    SystemScreenHeader(
        eyebrow: title.hasPrefix("[Warning]") ? "Warning" : "System",
        title: title,
        subtitle: subtitle,
        icon: icon,
        tint: tint
    )
}

private func reportRow(icon: String, title: String, subtitle: String, tint: Color) -> some View {
    HStack(spacing: 12) {
        Image(systemName: icon)
            .foregroundStyle(tint)
            .frame(width: 34, height: 34)
            .background(tint.opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.subheadline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}

private enum RewardTokenSection: String, CaseIterable, Identifiable {
    case shop = "Shop"
    case history = "History"

    var id: String { rawValue }
}

struct RewardsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \Reward.costTokens) private var rewards: [Reward]
    @Query(sort: \ActivityLog.date, order: .reverse) private var activityLogs: [ActivityLog]
    @State private var selectedSection: RewardTokenSection = .shop
    @State private var message = ""
    let wrapInNavigation: Bool

    init(wrapInNavigation: Bool = true) {
        self.wrapInNavigation = wrapInNavigation
    }

    private var profile: UserProfile? { profiles.first }
    private var activeRewards: [Reward] { rewards.filter(\.isActive) }
    private var tokenLedgerEntries: [RewardTokenLedgerEntry] {
        RewardTokenLedgerService.entries(from: activityLogs)
    }

    var body: some View {
        if wrapInNavigation {
            NavigationStack {
                rewardsContent
            }
        } else {
            rewardsContent
        }
    }

    private var rewardsContent: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    SystemScreenHeader(
                        eyebrow: "Reward vault",
                        title: "Token Exchange",
                        subtitle: "Convert completed missions into controlled rewards.",
                        icon: "hexagon.fill",
                        tint: AppTheme.warning
                    )
                    tokenHeader
                    sectionPicker

                    selectedRewardsContent
                }
                .padding()
                .padding(.bottom, 24)
            }
            .tabBarCollisionGuard()
            if !message.isEmpty {
                Color.black.opacity(0.52)
                    .ignoresSafeArea()
                    .onTapGesture { message = "" }
                SystemNoticeOverlay(title: "[System] Reward Redeemed", message: message, icon: "gift.fill", tint: AppTheme.warning, actionTitle: "Done") {
                    message = ""
                }
                .padding(.horizontal, 18)
            }
        }
        .contentHeaderNavigation()
        .shadowFitBackground()
    }

    private var tokenHeader: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("CURRENT BALANCE")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.warning)
                Text("\(profile?.rewardTokens ?? 0)")
                    .font(.system(size: 54, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("Spend only from earned discipline.")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
            Image(systemName: "hexagon.fill")
                .font(.system(size: 54, weight: .black))
                .foregroundStyle(AppTheme.warning)
                .shadow(color: AppTheme.warning.opacity(0.58), radius: 18, y: 8)
        }
        .systemPanel(tint: AppTheme.warning, active: true)
    }

    private var sectionPicker: some View {
        Picker("Rewards section", selection: $selectedSection) {
            ForEach(RewardTokenSection.allCases) { section in
                Text(section.rawValue).tag(section)
            }
        }
        .pickerStyle(.segmented)
        .tint(AppTheme.warning)
        .padding(4)
        .background(AppTheme.surface.opacity(0.72))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.warning.opacity(0.24), lineWidth: 1)
        )
        .accessibilityIdentifier("rewardTokenSectionPicker")
    }

    @ViewBuilder
    private var selectedRewardsContent: some View {
        switch selectedSection {
        case .shop:
            ForEach(activeRewards) { reward in
                rewardCard(reward)
            }
        case .history:
            tokenHistoryContent
        }
    }

    @ViewBuilder
    private var tokenHistoryContent: some View {
        if tokenLedgerEntries.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "hexagon")
                    .font(.largeTitle.weight(.black))
                    .foregroundStyle(AppTheme.warning)
                Text("No token history")
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Earned and spent reward tokens will appear here.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .shadowFitCard()
            .accessibilityIdentifier("rewardTokenHistoryEmptyState")
        } else {
            LazyVStack(spacing: 12) {
                ForEach(tokenLedgerEntries) { entry in
                    tokenHistoryRow(entry)
                }
            }
            .accessibilityIdentifier("rewardTokenHistoryList")
        }
    }

    private func rewardCard(_ reward: Reward) -> some View {
        let canRedeem = profile.map { ProgressionService.canRedeem(reward, with: $0) } ?? false
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: rewardIcon(for: reward.category))
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.warning)
                    .frame(width: 38, height: 38)
                    .background(AppTheme.warning.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 5) {
                    Text(reward.title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(reward.rewardDescription)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                PillView(text: reward.category, tint: AppTheme.blue)
            }
            HStack {
                Label("\(reward.costTokens) tokens", systemImage: "hexagon.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.warning)
                Spacer()
                Button("Redeem") {
                    HapticFeedback.strongImpact()
                    redeem(reward)
                }
                    .buttonStyle(.borderedProminent)
                    .tint(canRedeem ? AppTheme.purple : .gray)
                    .redeemButtonShimmer(active: canRedeem)
                    .disabled(!canRedeem)
            }
        }
        .systemPanel(tint: canRedeem ? AppTheme.warning : AppTheme.blue, active: canRedeem)
        .redeemableRewardGlow(active: canRedeem)
    }

    private func tokenHistoryRow(_ entry: RewardTokenLedgerEntry) -> some View {
        let sourceTint = tokenHistoryTint(for: entry)
        let deltaTint: Color = entry.tokenDelta >= 0 ? AppTheme.cyan : .red
        return HStack(spacing: 12) {
            Image(systemName: tokenHistoryIcon(for: entry))
                .font(.headline.weight(.black))
                .foregroundStyle(sourceTint)
                .frame(width: 42, height: 42)
                .background(sourceTint.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text(entry.title)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                Text(tokenHistorySubtitle(for: entry))
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 7) {
                HStack(spacing: 5) {
                    Image(systemName: "hexagon.fill")
                    Text(signed(entry.tokenDelta))
                }
                .font(.caption.weight(.black))
                .foregroundStyle(deltaTint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

                PillView(text: tokenHistoryStatusText(for: entry), tint: entry.isReverted ? .gray : sourceTint)
            }
        }
        .opacity(entry.isReverted ? 0.58 : 1)
        .systemPanel(tint: sourceTint)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("rewardTokenHistoryRow-\(entry.id.uuidString)")
    }

    private func rewardIcon(for category: String) -> String {
        switch category.lowercased() {
        case "food": return "fork.knife"
        case "lifestyle": return "cup.and.saucer.fill"
        case "shopping": return "bag.fill"
        case "travel": return "airplane"
        case "entertainment": return "gamecontroller.fill"
        default: return "gift.fill"
        }
    }

    private func redeem(_ reward: Reward) {
        guard let profile, ProgressionService.redeem(reward, from: profile) else { return }
        let redemption = RewardRedemption(rewardTitle: reward.title, costTokens: reward.costTokens)
        modelContext.insert(redemption)
        modelContext.insert(ActivityLog(
            type: ActivityLogType.rewardRedeemed.rawValue,
            title: reward.title,
            details: "Reward redeemed",
            sourceType: ActivitySourceType.reward.rawValue,
            sourceID: redemption.id.uuidString,
            xpDelta: 0,
            tokenDelta: -reward.costTokens
        ))
        message = "\(reward.title)\n-\(reward.costTokens) tokens"
    }

    private func tokenHistorySubtitle(for entry: RewardTokenLedgerEntry) -> String {
        let date = entry.date.formatted(date: .abbreviated, time: .shortened)
        guard let details = entry.details, !details.isEmpty else { return date }
        return "\(date) • \(details)"
    }

    private func tokenHistoryStatusText(for entry: RewardTokenLedgerEntry) -> String {
        if entry.isReverted { return "reverted" }
        switch entry.type {
        case ActivityLogType.trainingCompleted.rawValue: return "training"
        case ActivityLogType.cardioCompleted.rawValue: return "cardio"
        case ActivityLogType.questCompleted.rawValue: return "quest"
        case ActivityLogType.rewardRedeemed.rawValue: return "redeemed"
        case ActivityLogType.ledgerRolledBack.rawValue: return "rolled back"
        case ActivityLogType.progressImported.rawValue: return "imported"
        case ActivityLogType.progressRecalculated.rawValue: return "recalculated"
        default:
            return entry.sourceType ?? "ledger"
        }
    }

    private func tokenHistoryIcon(for entry: RewardTokenLedgerEntry) -> String {
        switch entry.type {
        case ActivityLogType.trainingCompleted.rawValue: return "figure.strengthtraining.traditional"
        case ActivityLogType.cardioCompleted.rawValue: return "heart.fill"
        case ActivityLogType.questCompleted.rawValue: return "checklist.checked"
        case ActivityLogType.rewardRedeemed.rawValue: return "gift.fill"
        case ActivityLogType.ledgerRolledBack.rawValue: return "arrow.uturn.backward.circle.fill"
        case ActivityLogType.progressImported.rawValue: return "square.and.arrow.down.fill"
        case ActivityLogType.progressRecalculated.rawValue: return "arrow.triangle.2.circlepath"
        default: return "hexagon.fill"
        }
    }

    private func tokenHistoryTint(for entry: RewardTokenLedgerEntry) -> Color {
        if entry.isReverted { return .gray }
        switch entry.type {
        case ActivityLogType.trainingCompleted.rawValue: return AppTheme.purple
        case ActivityLogType.cardioCompleted.rawValue: return AppTheme.cyan
        case ActivityLogType.questCompleted.rawValue: return AppTheme.blue
        case ActivityLogType.rewardRedeemed.rawValue: return AppTheme.warning
        case ActivityLogType.ledgerRolledBack.rawValue: return AppTheme.warning
        case ActivityLogType.progressImported.rawValue: return AppTheme.blue
        case ActivityLogType.progressRecalculated.rawValue: return AppTheme.textSecondary
        default: return AppTheme.textSecondary
        }
    }

    private func signed(_ value: Int) -> String {
        "\(value >= 0 ? "+" : "")\(value)"
    }
}

private enum TrainingHistoryEntry: Identifiable {
    case strength(TrainingCompletion)
    case cardio(CardioSession)
    case system(ActivityLog)

    var id: String {
        switch self {
        case .strength(let completion): "strength-\(completion.id.uuidString)"
        case .cardio(let session): "cardio-\(session.id.uuidString)"
        case .system(let log): "system-\(log.id.uuidString)"
        }
    }

    var date: Date {
        switch self {
        case .strength(let completion): completion.completedAt
        case .cardio(let session): session.completedAt
        case .system(let log): log.date
        }
    }
}

private enum TrainingHistoryRoute: Hashable {
    case strength(UUID)
    case cardio(UUID)
    case system(UUID)
}

private enum RollbackTarget {
    case training(TrainingCompletion)
    case cardio(CardioSession)
    case quest(DailyQuestCompletion)
    case reward(RewardRedemption)
    case penalty(PenaltyReport)
}

fileprivate struct StrengthCorrectionSnapshot: Codable {
    var completionID: UUID
    var completion: StrengthCompletionSnapshot
    var setLogs: [StrengthSetLogSnapshot]
}

fileprivate struct StrengthCompletionSnapshot: Codable {
    var totalXPEarned: Int
    var baseXPEarned: Int
    var exerciseXPEarned: Int
    var progressionBonusXPEarned: Int
    var rewardTokensEarned: Int
    var notes: String?
    var wasPerfectCompletion: Bool

    init(_ completion: TrainingCompletion) {
        totalXPEarned = completion.totalXPEarned
        baseXPEarned = completion.baseXPEarned
        exerciseXPEarned = completion.exerciseXPEarned
        progressionBonusXPEarned = completion.progressionBonusXPEarned
        rewardTokensEarned = completion.rewardTokensEarned
        notes = completion.notes
        wasPerfectCompletion = completion.wasPerfectCompletion
    }
}

fileprivate struct StrengthSetLogSnapshot: Codable {
    var id: UUID
    var actualWeightValue: Double?
    var actualWeightText: String?
    var actualReps: Int?
    var actualDurationSeconds: Int?
    var wasCompleted: Bool
    var isExtraSet: Bool
    var causedWeightIncrease: Bool
    var pointsEarned: Double
    var xpEarned: Int

    init(_ log: ExerciseSetLog) {
        id = log.id
        actualWeightValue = log.actualWeightValue
        actualWeightText = log.actualWeightText
        actualReps = log.actualReps
        actualDurationSeconds = log.actualDurationSeconds
        wasCompleted = log.wasCompleted
        isExtraSet = log.isExtraSet
        causedWeightIncrease = log.causedWeightIncrease
        pointsEarned = log.pointsEarned
        xpEarned = log.xpEarned
    }
}

fileprivate struct HistorySwipeActionRow<Content: View>: View {
    let id: String
    let canReveal: Bool
    let onRevert: () -> Void
    @ViewBuilder let content: Content
    @Binding var activeRevealID: String?
    @State private var dragOffset: CGFloat = 0

    private let actionWidth: CGFloat = 78
    private let revealDistance: CGFloat = 86
    private let revealThreshold: CGFloat = 42
    private var isRevealed: Bool { activeRevealID == id }
    private var isActionVisible: Bool { isRevealed || dragOffset < -1 }
    private var revealProgress: Double {
        guard revealDistance > 0 else { return 0 }
        return min(Double(abs(dragOffset) / revealDistance), 1)
    }

    init(id: String, canReveal: Bool, activeRevealID: Binding<String?>, onRevert: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.id = id
        self.canReveal = canReveal
        self._activeRevealID = activeRevealID
        self.onRevert = onRevert
        self.content = content()
    }

    var body: some View {
        let row = ZStack(alignment: .trailing) {
            if canReveal && isActionVisible {
                rollbackActionButton
                    .frame(width: actionWidth)
                    .opacity(isRevealed ? 1 : max(0.35, revealProgress))
                    .scaleEffect(0.96 + (0.04 * revealProgress), anchor: .trailing)
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .trailing)))
            }

            content
                .contentShape(Rectangle())
                .offset(x: canReveal ? dragOffset : 0)
                .overlay {
                    if isRevealed {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture {
                                resetReveal()
                            }
                    }
                }
        }

        Group {
            if canReveal {
                row
                    .contentShape(Rectangle())
                    .simultaneousGesture(revealGesture)
                    .accessibilityAction(named: "Rollback") {
                        onRevert()
                    }
            } else {
                row
            }
        }
        .clipped()
        .onChange(of: canReveal) { _, newValue in
            if !newValue { resetReveal() }
        }
        .onChange(of: activeRevealID) { _, newValue in
            guard newValue != id else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                dragOffset = 0
            }
        }
    }

    private var revealGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onChanged { value in
                guard canReveal else { return }
                let horizontal = value.translation.width
                let vertical = abs(value.translation.height)
                guard abs(horizontal) > vertical else { return }
                let baseOffset = isRevealed ? -revealDistance : 0
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    dragOffset = min(max(baseOffset + horizontal, -revealDistance), 0)
                }
            }
            .onEnded { value in
                guard canReveal else { return }
                let projectedOffset = (isRevealed ? -revealDistance : 0) + value.predictedEndTranslation.width
                let shouldReveal = projectedOffset < -revealThreshold
                withAnimation(.interactiveSpring(response: 0.24, dampingFraction: 0.86)) {
                    activeRevealID = shouldReveal ? id : nil
                    dragOffset = shouldReveal ? -revealDistance : 0
                }
            }
    }

    private func resetReveal() {
        withAnimation(.interactiveSpring(response: 0.22, dampingFraction: 0.88)) {
            if activeRevealID == id {
                activeRevealID = nil
            }
            dragOffset = 0
        }
    }

    private var rollbackActionButton: some View {
        Button {
            resetReveal()
            onRevert()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.warning)
                    .frame(width: 28, height: 28)
                    .background(AppTheme.warning.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                Text("Rollback")
                    .font(.caption2.weight(.black))
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }
            .foregroundStyle(AppTheme.textPrimary)
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .frame(width: actionWidth)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.elevatedSurface.opacity(0.98), AppTheme.warning.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AppTheme.warning.opacity(0.48), lineWidth: 1)
            )
            .shadow(color: AppTheme.warning.opacity(0.18), radius: 10, y: 5)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(DashboardStatButtonStyle())
    }
}

struct TrainingHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var trainingCompletions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    @Query(sort: \ActivityLog.date, order: .reverse) private var activityLogs: [ActivityLog]
    @Query(sort: \PenaltyReport.reportedDate, order: .reverse) private var penalties: [PenaltyReport]
    @Query(sort: \RewardRedemption.redeemedAt, order: .reverse) private var rewardRedemptions: [RewardRedemption]
    @State private var navigationPath: [TrainingHistoryRoute] = []
    @State private var selectedDate = Date()
    @State private var visibleMonth = Date()
    @State private var activeHistorySwipeID: String?
    @State private var pendingRollbackEntry: TrainingHistoryEntry?
    @State private var rollbackErrorMessage: String?
    private let calendar = ProgressionService.mondayFirstCalendar()

    private var entries: [TrainingHistoryEntry] {
        (
            trainingCompletions.map(TrainingHistoryEntry.strength) +
            cardioSessions.map(TrainingHistoryEntry.cardio) +
            activityLogs
                .filter { !["trainingCompleted", "cardioCompleted"].contains($0.type) }
                .map(TrainingHistoryEntry.system)
        )
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            List {
                SystemScreenHeader(
                    eyebrow: "Activity ledger",
                    title: "History Archive",
                    subtitle: "Review completed missions, corrections, rewards, and rollbacks.",
                    icon: "list.bullet.rectangle.portrait.fill",
                    tint: AppTheme.purple
                )
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 8, trailing: 16))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                compactCalendar
                    .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 8, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                if entries.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.largeTitle.weight(.black))
                            .foregroundStyle(AppTheme.cyan)
                        Text("No training history")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Completed strength and cardio sessions will appear here.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .shadowFitCard()
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 12, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(entries) { entry in
                        HistorySwipeActionRow(id: entry.id, canReveal: canRollback(entry), activeRevealID: $activeHistorySwipeID) {
                            requestRollback(entry)
                        } content: {
                            historyListRow(for: entry)
                        }
                            .listRowInsets(EdgeInsets(top: 7, leading: 16, bottom: 7, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .tabBarCollisionGuard()
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .hiddenRootNavigationBar()
            .navigationDestination(for: TrainingHistoryRoute.self) { route in
                historyDestination(for: route)
            }
            .shadowFitBackground()
            .alert("Rollback history entry?", isPresented: rollbackConfirmationPresented) {
                Button("Cancel", role: .cancel) {
                    pendingRollbackEntry = nil
                }
                Button("Rollback", role: .destructive) {
                    if let pendingRollbackEntry {
                        HapticFeedback.strongImpact()
                        rollback(pendingRollbackEntry)
                    }
                    pendingRollbackEntry = nil
                }
            } message: {
                Text(pendingRollbackEntry.map(rollbackConfirmationMessage(for:)) ?? "This action will be written to the activity ledger.")
            }
            .alert("Rollback failed", isPresented: rollbackErrorPresented) {
                Button("OK", role: .cancel) {
                    rollbackErrorMessage = nil
                }
            } message: {
                Text(rollbackErrorMessage ?? "The history entry was not changed.")
            }
        }
    }

    private var rollbackConfirmationPresented: Binding<Bool> {
        Binding(
            get: { pendingRollbackEntry != nil },
            set: { isPresented in
                if !isPresented {
                    pendingRollbackEntry = nil
                }
            }
        )
    }

    private var rollbackErrorPresented: Binding<Bool> {
        Binding(
            get: { rollbackErrorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    rollbackErrorMessage = nil
                }
            }
        )
    }

    @ViewBuilder
    private func historyListRow(for entry: TrainingHistoryEntry) -> some View {
        switch entry {
        case .strength(let completion):
            historyCard(
                title: completion.trainingProtocol?.title ?? "Strength Training",
                subtitle: completion.completedAt.formatted(date: .abbreviated, time: .shortened),
                meta: completion.isReverted ? "Rolled back" : "XP +\(completion.totalXPEarned) • Tokens +\(completion.rewardTokensEarned)",
                icon: "figure.strengthtraining.traditional",
                tint: completion.isReverted ? Color.gray : AppTheme.purple,
                status: completion.isReverted ? "reverted" : completion.wasPerfectCompletion ? "perfect" : "completed"
            )
            .contentShape(Rectangle())
            .onTapGesture {
                HapticFeedback.strongImpact()
                navigationPath.append(.strength(completion.id))
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                navigationPath.append(.strength(completion.id))
            }
        case .cardio(let session):
            historyCard(
                title: "\(session.cardioType.capitalized) Cardio",
                subtitle: session.completedAt.formatted(date: .abbreviated, time: .shortened),
                meta: session.isReverted ? "Rolled back" : "XP +\(session.xpEarned + session.progressionBonusXPEarned) • \(session.durationMinutes) min",
                icon: "heart.fill",
                tint: session.isReverted ? Color.gray : AppTheme.cyan,
                status: session.isReverted ? "reverted" : session.countedTowardMandatoryWeeklyTarget ? "counted" : "optional"
            )
            .contentShape(Rectangle())
            .onTapGesture {
                HapticFeedback.strongImpact()
                navigationPath.append(.cardio(session.id))
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                navigationPath.append(.cardio(session.id))
            }
        case .system(let log):
            historyCard(
                title: log.title,
                subtitle: log.date.formatted(date: .abbreviated, time: .shortened),
                meta: log.isReverted ? "Rolled back" : systemLogMeta(for: log),
                icon: systemLogIcon(for: log.type),
                tint: log.isReverted ? Color.gray : systemLogTint(for: log),
                status: log.isReverted ? "reverted" : log.type
            )
            .contentShape(Rectangle())
            .onTapGesture {
                HapticFeedback.strongImpact()
                navigationPath.append(.system(log.id))
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                navigationPath.append(.system(log.id))
            }
        }
    }

    @ViewBuilder
    private func historyDestination(for route: TrainingHistoryRoute) -> some View {
        switch route {
        case .strength(let id):
            if let completion = trainingCompletions.first(where: { $0.id == id }) {
                StrengthHistoryDetailView(completion: completion, setLogs: logs(for: completion))
            } else {
                missingHistoryEntryView
            }
        case .cardio(let id):
            if let session = cardioSessions.first(where: { $0.id == id }) {
                CardioHistoryDetailView(session: session)
            } else {
                missingHistoryEntryView
            }
        case .system(let id):
            if let log = activityLogs.first(where: { $0.id == id }) {
                SystemHistoryDetailView(log: log)
            } else {
                missingHistoryEntryView
            }
        }
    }

    private var missingHistoryEntryView: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle.weight(.black))
                .foregroundStyle(AppTheme.warning)
            Text("History entry unavailable")
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .shadowFitBackground()
    }

    private var compactCalendar: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button {
                    HapticFeedback.strongImpact()
                    visibleMonth = calendar.date(byAdding: .month, value: -1, to: visibleMonth) ?? visibleMonth
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline.weight(.black))
                }
                .buttonStyle(DashboardStatButtonStyle())

                Spacer()

                Text(visibleMonth.formatted(.dateTime.month(.wide).year()))
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                Button {
                    HapticFeedback.strongImpact()
                    visibleMonth = calendar.date(byAdding: .month, value: 1, to: visibleMonth) ?? visibleMonth
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.headline.weight(.black))
                }
                .buttonStyle(DashboardStatButtonStyle())
            }

            weekdayHeader
            monthGrid
            selectedDaySummary
        }
        .systemPanel(tint: AppTheme.purple)
    }

    private var weekdayHeader: some View {
        let symbols = Array(calendar.shortStandaloneWeekdaySymbols.dropFirst()) + [calendar.shortStandaloneWeekdaySymbols[0]]
        return HStack {
            ForEach(symbols, id: \.self) { symbol in
                Text(symbol.prefix(2))
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var monthGrid: some View {
        VStack(spacing: 8) {
            ForEach(Array(monthRows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 8) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, date in
                        if let date {
                            calendarDayButton(for: date)
                        } else {
                            calendarBlankCell
                        }
                    }
                }
            }
        }
    }

    private func calendarDayButton(for date: Date) -> some View {
        Button {
            HapticFeedback.strongImpact()
            selectedDate = date
        } label: {
            VStack(spacing: 5) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.caption.weight(.black))
                    .foregroundStyle(calendar.isDate(date, inSameDayAs: selectedDate) ? .black : AppTheme.textPrimary)
                dayDots(for: date)
            }
            .frame(height: 42)
            .frame(maxWidth: .infinity)
            .background(calendar.isDate(date, inSameDayAs: selectedDate) ? AppTheme.cyan : AppTheme.surface.opacity(0.66))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(DashboardStatButtonStyle())
    }

    private var calendarBlankCell: some View {
        Rectangle()
            .fill(Color.clear)
            .frame(height: 42)
            .frame(maxWidth: .infinity)
    }

    private var selectedDaySummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            if dayTrainingCompletions.isEmpty && dayCardioSessions.isEmpty && dayQuestCompletions.isEmpty && dayPenalties.isEmpty && !hasRestDay {
                Text("No logs for this day.")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ForEach(dayTrainingCompletions) { completion in
                    calendarSummaryRow(icon: "figure.strengthtraining.traditional", title: completion.trainingProtocol?.title ?? "Strength training", detail: "+\(completion.totalXPEarned) XP • +\(completion.rewardTokensEarned) tokens", tint: AppTheme.purple)
                }
                ForEach(dayCardioSessions) { session in
                    calendarSummaryRow(icon: "heart.fill", title: "\(session.cardioType.capitalized) cardio", detail: "\(session.durationMinutes) min • +\(session.xpEarned + session.progressionBonusXPEarned) XP", tint: AppTheme.cyan)
                }
                ForEach(dayQuestCompletions) { completion in
                    calendarSummaryRow(icon: "checkmark.seal.fill", title: completion.dailyQuest?.title ?? "Quest completed", detail: "+\(completion.xpEarned) XP" + (completion.tokenEarned > 0 ? " • +\(completion.tokenEarned) token" : ""), tint: AppTheme.blue)
                }
                if hasRestDay {
                    calendarSummaryRow(icon: "moon.zzz.fill", title: "Rest day", detail: "Recovery logged", tint: AppTheme.warning)
                }
                ForEach(dayPenalties) { penalty in
                    calendarSummaryRow(icon: "exclamationmark.triangle.fill", title: "Penalty", detail: "\(penalty.reason) • \(penalty.xpPenalty) XP", tint: .red)
                }
            }
        }
        .padding(10)
        .background(AppTheme.surface.opacity(0.58))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func calendarSummaryRow(icon: String, title: String, detail: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
                .frame(width: 26, height: 26)
                .background(tint.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(detail)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer(minLength: 0)
        }
    }

    private func dayDots(for date: Date) -> some View {
        HStack(spacing: 2) {
            if trainingCompletions.contains(where: { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: date) }) { Circle().fill(AppTheme.purple).frame(width: 4, height: 4) }
            if cardioSessions.contains(where: { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: date) }) { Circle().fill(AppTheme.cyan).frame(width: 4, height: 4) }
            if questCompletions.contains(where: { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: date) }) { Circle().fill(AppTheme.blue).frame(width: 4, height: 4) }
            if activityLogs.contains(where: { calendar.isDate($0.date, inSameDayAs: date) && $0.type == "restDay" }) { Circle().fill(AppTheme.warning).frame(width: 4, height: 4) }
            if penalties.contains(where: { !$0.isReverted && calendar.isDate($0.reportedDate, inSameDayAs: date) }) { Circle().fill(Color.red).frame(width: 4, height: 4) }
        }
        .frame(height: 5)
    }

    private var monthCells: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: visibleMonth),
              let days = calendar.range(of: .day, in: .month, for: visibleMonth) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: interval.start)
        let blanks = Array<Date?>(repeating: nil, count: (firstWeekday + 5) % 7)
        let dates = days.compactMap { day -> Date? in
            calendar.date(byAdding: .day, value: day - 1, to: interval.start)
        }.map(Optional.some)
        return blanks + dates
    }

    private var monthRows: [[Date?]] {
        var cells = monthCells
        let remainder = cells.count % 7
        if remainder != 0 {
            cells.append(contentsOf: Array<Date?>(repeating: nil, count: 7 - remainder))
        }

        return stride(from: 0, to: cells.count, by: 7).map { startIndex in
            Array(cells[startIndex..<min(startIndex + 7, cells.count)])
        }
    }

    private var dayTrainingCompletions: [TrainingCompletion] {
        trainingCompletions.filter { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
    }

    private var dayCardioSessions: [CardioSession] {
        cardioSessions.filter { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
    }

    private var dayQuestCompletions: [DailyQuestCompletion] {
        questCompletions.filter { !$0.isReverted && calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
    }

    private var dayPenalties: [PenaltyReport] {
        penalties.filter { !$0.isReverted && calendar.isDate($0.reportedDate, inSameDayAs: selectedDate) }
    }

    private var hasRestDay: Bool {
        activityLogs.contains { calendar.isDate($0.date, inSameDayAs: selectedDate) && $0.type == "restDay" }
    }

    private func historyCard(title: String, subtitle: String, meta: String, icon: String, tint: Color, status: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline.weight(.black))
                .foregroundStyle(tint)
                .frame(width: 42, height: 42)
                .background(tint.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Text(meta)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(tint)
            }

            Spacer(minLength: 0)
            PillView(text: historyStatusText(status), tint: tint)
        }
        .systemPanel(tint: tint, active: status == "completed" || status == "counted" || status == "perfect")
    }

    private func requestRollback(_ entry: TrainingHistoryEntry) {
        activeHistorySwipeID = nil
        pendingRollbackEntry = entry
    }

    private func rollbackConfirmationMessage(for entry: TrainingHistoryEntry) -> String {
        switch entry {
        case .strength(let completion):
            let title = completion.trainingProtocol?.title ?? "this strength training entry"
            return "Rollback \(title)? XP, tokens, exercise progress, and related ledger values will be recalculated."
        case .cardio(let session):
            return "Rollback \(session.cardioType.capitalized) cardio from \(session.completedAt.formatted(date: .abbreviated, time: .shortened))? XP, tokens, cardio progress, and related ledger values will be recalculated."
        case .system(let log):
            if revertableCorrectionTarget(for: log) != nil {
                return "Revert this correction entry? The previous strength log values will be restored and the ledger will be recalculated."
            }
            return "Rollback \(log.title)? This will revert the linked history record and recalculate the activity ledger."
        }
    }

    private func canRollback(_ entry: TrainingHistoryEntry) -> Bool {
        switch entry {
        case .strength(let completion):
            return canRollbackTraining(completion)
        case .cardio(let session):
            return !session.isReverted
        case .system(let log):
            if revertableCorrectionTarget(for: log) != nil {
                return true
            }
            guard let target = rollbackTarget(for: log) else { return false }
            if case .training(let completion) = target {
                return canRollbackTraining(completion)
            }
            return true
        }
    }

    private func canRollbackTraining(_ completion: TrainingCompletion) -> Bool {
        guard !completion.isReverted else { return false }
        return trainingCompletions.first(where: { !$0.isReverted })?.id == completion.id
    }

    @MainActor
    private func rollback(_ entry: TrainingHistoryEntry) {
        switch entry {
        case .strength(let completion):
            rollbackTraining(completion)
        case .cardio(let session):
            rollbackCardio(session)
        case .system(let log):
            if let correctionTarget = revertableCorrectionTarget(for: log) {
                revertCorrection(from: log, for: correctionTarget)
            } else {
                rollbackSystemLog(log)
            }
        }
    }

    private func sourceLog(sourceType: String, sourceID: UUID) -> ActivityLog? {
        activityLogs.first { $0.sourceType == sourceType && $0.sourceID == sourceID.uuidString && !$0.isReverted }
    }

    private func rollbackTarget(for log: ActivityLog) -> RollbackTarget? {
        guard !log.isReverted else { return nil }
        guard let sourceType = log.sourceType, let sourceID = log.sourceID, let id = UUID(uuidString: sourceID) else {
            return legacyRollbackTarget(for: log)
        }
        switch sourceType {
        case "training":
            return trainingCompletions.first(where: { $0.id == id && !$0.isReverted }).map { .training($0) }
        case "cardio":
            return cardioSessions.first(where: { $0.id == id && !$0.isReverted }).map { .cardio($0) }
        case "quest":
            return questCompletions.first(where: { $0.id == id && !$0.isReverted }).map { .quest($0) }
        case "reward":
            return rewardRedemptions.first(where: { $0.id == id && !$0.isReverted }).map { .reward($0) }
        case "penalty":
            return penalties.first(where: { $0.id == id && !$0.isReverted }).map { .penalty($0) }
        default:
            return nil
        }
    }

    private func legacyRollbackTarget(for log: ActivityLog) -> RollbackTarget? {
        switch log.type {
        case "questCompleted":
            return questCompletions.first {
                !$0.isReverted &&
                $0.dailyQuest?.title == log.title &&
                calendar.isDate($0.completedAt, inSameDayAs: log.date) &&
                $0.xpEarned == log.xpDelta &&
                $0.tokenEarned == log.tokenDelta
            }.map { .quest($0) }
        case "rewardRedeemed":
            return rewardRedemptions.first {
                !$0.isReverted &&
                $0.rewardTitle == log.title &&
                calendar.isDate($0.redeemedAt, inSameDayAs: log.date) &&
                -$0.costTokens == log.tokenDelta
            }.map { .reward($0) }
        case "penaltyReported":
            return penalties.first {
                !$0.isReverted &&
                calendar.isDate($0.reportedDate, inSameDayAs: log.date) &&
                $0.xpPenalty == log.xpDelta
            }.map { .penalty($0) }
        default:
            return nil
        }
    }

    @MainActor
    private func rollbackSystemLog(_ log: ActivityLog) {
        guard let target = rollbackTarget(for: log) else { return }
        switch target {
        case .training(let completion):
            rollbackTraining(completion, linkedLog: log)
        case .cardio(let session):
            rollbackCardio(session, linkedLog: log)
        case .quest(let completion):
            completion.isReverted = true
            completion.revertedAt = .now
            finalizeRollback(sourceLog: log, title: completion.dailyQuest?.title ?? log.title, sourceType: "quest", sourceID: completion.id, xpDelta: -completion.xpEarned, tokenDelta: -completion.tokenEarned)
        case .reward(let redemption):
            redemption.isReverted = true
            redemption.revertedAt = .now
            finalizeRollback(sourceLog: log, title: redemption.rewardTitle, sourceType: "reward", sourceID: redemption.id, xpDelta: 0, tokenDelta: redemption.costTokens)
        case .penalty(let penalty):
            penalty.isReverted = true
            penalty.revertedAt = .now
            finalizeRollback(sourceLog: log, title: penalty.reason, sourceType: "penalty", sourceID: penalty.id, xpDelta: -penalty.xpPenalty, tokenDelta: 0)
        }
    }

    @MainActor
    private func rollbackTraining(_ completion: TrainingCompletion, linkedLog: ActivityLog? = nil) {
        guard canRollbackTraining(completion) else { return }
        completion.isReverted = true
        completion.revertedAt = .now
        let log = linkedLog ?? sourceLog(sourceType: "training", sourceID: completion.id)
        finalizeRollback(sourceLog: log, title: completion.trainingProtocol?.title ?? "Strength training", sourceType: "training", sourceID: completion.id, xpDelta: -completion.totalXPEarned, tokenDelta: -completion.rewardTokensEarned)
    }

    @MainActor
    private func rollbackCardio(_ session: CardioSession, linkedLog: ActivityLog? = nil) {
        guard !session.isReverted else { return }
        session.isReverted = true
        session.revertedAt = .now
        let log = linkedLog ?? sourceLog(sourceType: "cardio", sourceID: session.id)
        finalizeRollback(sourceLog: log, title: "\(session.cardioType.capitalized) cardio", sourceType: "cardio", sourceID: session.id, xpDelta: -(session.xpEarned + session.progressionBonusXPEarned), tokenDelta: -(log?.tokenDelta ?? 0))
    }

    @MainActor
    private func finalizeRollback(sourceLog: ActivityLog?, title: String, sourceType: String, sourceID: UUID, xpDelta: Int, tokenDelta: Int) {
        sourceLog?.isReverted = true
        sourceLog?.revertedAt = .now
        modelContext.insert(ActivityLog(type: "ledgerRolledBack", title: title, details: "History record rolled back.", sourceType: sourceType, sourceID: sourceID.uuidString, reversalOfLogID: sourceLog?.id, xpDelta: xpDelta, tokenDelta: tokenDelta))
        do {
            _ = try ProfileReconciliationService.recalculateLedger(
                modelContext: modelContext,
                recordsAuditEvent: false
            )
        } catch {
            rollbackErrorMessage = error.localizedDescription
        }
    }

    private func historyStatusText(_ status: String) -> String {
        switch status {
        case "reverted": "reverted"
        case "perfect": "perfect"
        case "completed": "completed"
        case "counted": "counted"
        case "optional": "optional"
        case "trainingCompleted": "training completed"
        case "cardioCompleted": "cardio completed"
        case "questCompleted": "quest completed"
        case "penaltyReported": "penalty reported"
        case "restDay": "rest day"
        case "rewardRedeemed": "reward redeemed"
        case "trainingCorrected": "training corrected"
        case "trainingCorrectionReverted": "correction reverted"
        case "ledgerRolledBack": "rolled back"
        case "progressImported": "progress imported"
        case "progressReset": "progress reset"
        case "progressRecalculated": "progress recalculated"
        default:
            readableHistoryStatus(status)
        }
    }

    private func readableHistoryStatus(_ status: String) -> String {
        status.reduce(into: "") { result, character in
            if character.isUppercase && !result.isEmpty {
                result.append(" ")
            }
            result.append(character.lowercased())
        }
    }

    private func logs(for completion: TrainingCompletion) -> [ExerciseSetLog] {
        setLogs
            .filter { $0.trainingCompletion?.id == completion.id && $0.wasCompleted }
            .sorted {
                if $0.exerciseName == $1.exerciseName {
                    return $0.setNumber < $1.setNumber
                }
                return $0.exerciseName < $1.exerciseName
            }
    }

    private func systemLogMeta(for log: ActivityLog) -> String {
        var parts: [String] = []
        if log.xpDelta != 0 {
            parts.append("XP \(log.xpDelta >= 0 ? "+" : "")\(log.xpDelta)")
        }
        if log.tokenDelta != 0 {
            parts.append("Tokens \(log.tokenDelta >= 0 ? "+" : "")\(log.tokenDelta)")
        }
        return parts.isEmpty ? (log.details ?? "System event") : parts.joined(separator: " • ")
    }

    private func latestRevertableCorrectionLog(for completion: TrainingCompletion) -> ActivityLog? {
        activityLogs.first { log in
            guard log.type == "trainingCorrected",
                  let snapshot = decodeCorrectionSnapshot(from: log),
                  snapshot.completionID == completion.id else {
                return false
            }
            return true
        }
    }

    private func revertableCorrectionTarget(for log: ActivityLog) -> TrainingCompletion? {
        guard let snapshot = decodeCorrectionSnapshot(from: log) else { return nil }
        return trainingCompletions.first { $0.id == snapshot.completionID }
    }

    private func decodeCorrectionSnapshot(from log: ActivityLog) -> StrengthCorrectionSnapshot? {
        guard let metadata = log.metadata,
              let data = metadata.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(StrengthCorrectionSnapshot.self, from: data)
    }

    @MainActor
    private func revertCorrection(from log: ActivityLog, for completion: TrainingCompletion) {
        guard let snapshot = decodeCorrectionSnapshot(from: log),
              snapshot.completionID == completion.id else {
            return
        }

        let oldXP = completion.totalXPEarned
        let oldTokens = completion.rewardTokensEarned
        completion.totalXPEarned = snapshot.completion.totalXPEarned
        completion.baseXPEarned = snapshot.completion.baseXPEarned
        completion.exerciseXPEarned = snapshot.completion.exerciseXPEarned
        completion.progressionBonusXPEarned = snapshot.completion.progressionBonusXPEarned
        completion.rewardTokensEarned = snapshot.completion.rewardTokensEarned
        completion.notes = snapshot.completion.notes
        completion.wasPerfectCompletion = snapshot.completion.wasPerfectCompletion

        for snapshotLog in snapshot.setLogs {
            guard let setLog = setLogs.first(where: { $0.id == snapshotLog.id }) else { continue }
            setLog.actualWeightValue = snapshotLog.actualWeightValue
            setLog.actualWeightText = snapshotLog.actualWeightText
            setLog.actualReps = snapshotLog.actualReps
            setLog.actualDurationSeconds = snapshotLog.actualDurationSeconds
            setLog.wasCompleted = snapshotLog.wasCompleted
            setLog.isExtraSet = snapshotLog.isExtraSet
            setLog.causedWeightIncrease = snapshotLog.causedWeightIncrease
            setLog.pointsEarned = snapshotLog.pointsEarned
            setLog.xpEarned = snapshotLog.xpEarned
        }

        let xpDelta = completion.totalXPEarned - oldXP
        let tokenDelta = completion.rewardTokensEarned - oldTokens
        log.isReverted = true
        log.revertedAt = .now
        log.metadata = nil
        modelContext.insert(ActivityLog(type: "trainingCorrectionReverted", title: completion.trainingProtocol?.title ?? "Strength correction reverted", details: "History correction reverted. XP \(signed(xpDelta)), tokens \(signed(tokenDelta)).", sourceType: "correction", sourceID: completion.id.uuidString, reversalOfLogID: log.id, xpDelta: xpDelta, tokenDelta: tokenDelta))
        do {
            _ = try ProfileReconciliationService.recalculateLedger(
                modelContext: modelContext,
                recordsAuditEvent: false
            )
        } catch {
            rollbackErrorMessage = error.localizedDescription
        }
    }

    private func signed(_ value: Int) -> String {
        "\(value >= 0 ? "+" : "")\(value)"
    }

    private func systemLogIcon(for type: String) -> String {
        switch type {
        case "trainingCompleted": "checkmark.seal.fill"
        case "cardioCompleted": "heart.fill"
        case "questCompleted": "checklist.checked"
        case "penaltyReported": "exclamationmark.triangle.fill"
        case "rewardRedeemed": "gift.fill"
        case "restDay": "moon.zzz.fill"
        case "trainingCorrectionReverted": "arrow.uturn.backward"
        case "ledgerRolledBack": "arrow.uturn.backward.circle.fill"
        default: "doc.text.fill"
        }
    }

    private func systemLogTint(for log: ActivityLog) -> Color {
        if log.xpDelta < 0 || log.type == "penaltyReported" { return .red }
        switch log.type {
        case "trainingCompleted": return AppTheme.purple
        case "cardioCompleted": return AppTheme.cyan
        case "questCompleted": return AppTheme.blue
        case "rewardRedeemed": return AppTheme.warning
        case "restDay": return AppTheme.warning
        case "trainingCorrectionReverted": return AppTheme.warning
        case "ledgerRolledBack": return AppTheme.warning
        default: return AppTheme.textSecondary
        }
    }
}

struct StrengthHistoryDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TrainingExercise.orderIndex) private var allExercises: [TrainingExercise]
    @Query private var allSetLogs: [ExerciseSetLog]
    let completion: TrainingCompletion
    let setLogs: [ExerciseSetLog]
    @State private var editDrafts: [StrengthSetEditDraft] = []
    @State private var showEditSheet = false
    @State private var correctionMessage: String?
    @State private var correctionFailed = false

    private var groupedLogs: [(name: String, logs: [ExerciseSetLog])] {
        Dictionary(grouping: setLogs, by: \.exerciseName)
            .map { (name: $0.key, logs: $0.value.sorted { $0.setNumber < $1.setNumber }) }
            .sorted { $0.name < $1.name }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ResultHeroCard(
                    title: completion.trainingProtocol?.title ?? "Strength Training",
                    subtitle: completion.completedAt.formatted(date: .abbreviated, time: .shortened),
                    icon: "figure.strengthtraining.traditional",
                    tint: AppTheme.purple
                )

                HStack(spacing: 12) {
                    ResultMetricTile(title: "Total XP", value: "+\(completion.totalXPEarned)", icon: "bolt.fill", tint: AppTheme.warning)
                    ResultMetricTile(title: "Tokens", value: "+\(completion.rewardTokensEarned)", icon: "hexagon.fill", tint: AppTheme.cyan)
                }

                PrimaryActionButton(title: "Edit Logged Sets", systemImage: "slider.horizontal.3") {
                    Task { @MainActor in
                        editDrafts = setLogs.sorted { $0.setNumber < $1.setNumber }.map(StrengthSetEditDraft.init)
                        showEditSheet = true
                    }
                }

                if let correctionMessage {
                    Label(
                        correctionMessage,
                        systemImage: correctionFailed ? "exclamationmark.triangle.fill" : "checkmark.seal.fill"
                    )
                        .font(.caption.weight(.bold))
                        .foregroundStyle(correctionFailed ? Color.red : Color.green)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background((correctionFailed ? Color.red : Color.green).opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                ResultSectionCard(title: "Ledger Breakdown", icon: "chart.bar.fill", tint: AppTheme.warning) {
                    historyRow("Base XP", "+\(completion.baseXPEarned)", tint: AppTheme.warning)
                    historyRow("Exercise XP", "+\(completion.exerciseXPEarned)", tint: AppTheme.warning)
                    historyRow("Progression XP", "+\(completion.progressionBonusXPEarned)", tint: AppTheme.warning)
                    historyRow("Completion", completion.wasPerfectCompletion ? "Perfect" : "Partial", tint: completion.wasPerfectCompletion ? .green : AppTheme.textSecondary)
                }

                ResultSectionCard(title: "Set Log", icon: "list.number", tint: AppTheme.cyan) {
                    if groupedLogs.isEmpty {
                        Text("No set logs stored for this completion.")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                    } else {
                        ForEach(groupedLogs, id: \.name) { group in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(group.name)
                                    .font(.subheadline.weight(.black))
                                    .foregroundStyle(AppTheme.textPrimary)
                                ForEach(group.logs) { log in
                                    setLogRow(log)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .padding()
        }
        .contentHeaderNavigation()
        .shadowFitBackground()
        .sheet(isPresented: $showEditSheet) {
            StrengthTrainingCorrectionView(drafts: $editDrafts) {
                applyCorrection()
                showEditSheet = false
            }
        }
    }

    private func setLogRow(_ log: ExerciseSetLog) -> some View {
        HStack(spacing: 10) {
            Text(log.isExtraSet ? "+\(log.setNumber)" : "\(log.setNumber)")
                .font(.caption.weight(.black))
                .foregroundStyle(.white)
                .frame(width: 34, height: 28)
                .background(log.isExtraSet ? AppTheme.warning.opacity(0.86) : AppTheme.purple.opacity(0.86))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(setPrimaryText(log))
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(setSecondaryText(log))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()
            if log.xpEarned > 0 {
                Text("+\(log.xpEarned) XP")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.warning)
            }
        }
        .padding(10)
        .background(AppTheme.surface.opacity(0.64))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func setPrimaryText(_ log: ExerciseSetLog) -> String {
        let weight = log.actualWeightText.map { "\($0) kg" } ?? "Bodyweight"
        if let reps = log.actualReps {
            return "\(weight) • \(reps) reps"
        }
        if let duration = log.actualDurationSeconds {
            return "\(weight) • \(duration)s"
        }
        return weight
    }

    private func setSecondaryText(_ log: ExerciseSetLog) -> String {
        var parts = [log.isExtraSet ? "Extra set" : "Planned set"]
        if log.causedWeightIncrease {
            parts.append("weight increase")
        }
        if log.pointsEarned > 0 {
            parts.append(String(format: "%.1f pts", log.pointsEarned))
        }
        return parts.joined(separator: " • ")
    }

    private func historyRow(_ title: String, _ value: String, tint: Color) -> some View {
        HStack {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
        }
    }

    private var protocolExercises: [TrainingExercise] {
        guard let trainingID = completion.trainingProtocol?.id else { return [] }
        return allExercises.filter { $0.trainingProtocol?.id == trainingID }
    }

    private var editableLogs: [ExerciseSetLog] {
        setLogs.filter(\.wasCompleted)
    }

    private var oldRawTokenEstimate: Int {
        1 + (completion.wasPerfectCompletion ? 1 : 0)
    }

    private var oldRawXPEstimate: Int {
        let perfectBonus = completion.wasPerfectCompletion ? 25 : 0
        return completion.baseXPEarned + completion.exerciseXPEarned + perfectBonus
    }

    private var settlementRatio: Double {
        guard oldRawXPEstimate > 0 else { return 1 }
        return Double(completion.totalXPEarned) / Double(oldRawXPEstimate)
    }

    @MainActor
    private func applyCorrection() {
        guard !editDrafts.isEmpty else { return }
        let correctionSnapshot = makeCorrectionSnapshot()
        guard let correctionMetadata = encodeCorrectionSnapshot(correctionSnapshot) else {
            correctionFailed = true
            correctionMessage = "Correction could not be saved safely. No values were changed."
            return
        }
        for draft in editDrafts {
            let weight = decimalValue(draft.weightText)
            draft.log.actualWeightValue = weight
            draft.log.actualWeightText = weight.map { ProgressionService.formatWeight($0) }
            draft.log.actualReps = Int(draft.repsText.trimmingCharacters(in: .whitespacesAndNewlines))
            draft.log.actualDurationSeconds = Int(draft.durationText.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        let recalculation = recalculateCompletion()
        let oldXP = completion.totalXPEarned
        let oldTokens = completion.rewardTokensEarned
        let xpDelta = recalculation.totalXP - oldXP
        let tokenDelta = recalculation.tokens - oldTokens

        completion.totalXPEarned = recalculation.totalXP
        completion.exerciseXPEarned = recalculation.exerciseXP
        completion.progressionBonusXPEarned = recalculation.progressionXP
        completion.rewardTokensEarned = recalculation.tokens
        completion.wasPerfectCompletion = recalculation.wasPerfect
        completion.notes = [completion.notes, "Corrected \(Date.now.formatted(date: .abbreviated, time: .shortened))"]
            .compactMap { $0 }
            .joined(separator: "\n")

        modelContext.insert(ActivityLog(type: "trainingCorrected", title: completion.trainingProtocol?.title ?? "Strength training corrected", details: "History edit applied. XP \(signed(xpDelta)), tokens \(signed(tokenDelta)).", metadata: correctionMetadata, sourceType: "correction", sourceID: completion.id.uuidString, xpDelta: xpDelta, tokenDelta: tokenDelta))
        do {
            _ = try ProfileReconciliationService.recalculateLedger(
                modelContext: modelContext,
                recordsAuditEvent: false
            )
            correctionFailed = false
            correctionMessage = "Correction applied: XP \(signed(xpDelta)), tokens \(signed(tokenDelta))"
        } catch {
            correctionFailed = true
            correctionMessage = "Correction failed: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func makeCorrectionSnapshot() -> StrengthCorrectionSnapshot {
        StrengthCorrectionSnapshot(
            completionID: completion.id,
            completion: StrengthCompletionSnapshot(completion),
            setLogs: editableLogs.map(StrengthSetLogSnapshot.init)
        )
    }

    private func encodeCorrectionSnapshot(_ snapshot: StrengthCorrectionSnapshot) -> String? {
        guard let data = try? JSONEncoder().encode(snapshot) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func recalculateCompletion() -> (exerciseXP: Int, progressionXP: Int, totalXP: Int, tokens: Int, wasPerfect: Bool) {
        let grouped = Dictionary(grouping: editableLogs) {
            ProgressionService.exerciseProgressKey(for: $0.exerciseName)
        }
        var exerciseXP = 0
        var progressionXP = 0

        for (exerciseKey, logs) in grouped {
            guard let exercise = protocolExercises.first(where: { ProgressionService.exerciseProgressKey(for: $0.name) == exerciseKey }) else { continue }
            let regularSets = logs.filter { !$0.isExtraSet }.count
            let extraSets = logs.filter(\.isExtraSet).count
            let sortedLogs = logs.sorted { $0.setNumber < $1.setNumber }
            let scoringWeight = sortedLogs.compactMap(\.actualWeightValue).max()
            let scoringReps = sortedLogs.compactMap(\.actualReps).max()
            let scoringDuration = sortedLogs.compactMap(\.actualDurationSeconds).max()
            let totalVolume = volume(for: sortedLogs, exercise: exercise)
            let progress = priorProgress(for: exercise)
            let result = ProgressionService.scoreExerciseCompletion(
                progress: progress,
                exercise: exercise,
                completedSets: regularSets,
                extraSets: extraSets,
                weight: scoringWeight,
                reps: scoringReps,
                durationSeconds: scoringDuration,
                didIncreaseWeight: logs.contains { $0.causedWeightIncrease },
                totalVolume: totalVolume
            )
            exerciseXP += result.xp
            let baselineExerciseXP = (min(regularSets, exercise.plannedSets) * 10) + (min(extraSets, 3) * 12) + (regularSets >= exercise.plannedSets ? 20 : 0)
            progressionXP += max(0, result.xp - baselineExerciseXP)
            for (index, log) in sortedLogs.enumerated() {
                log.xpEarned = index == 0 ? result.xp : 0
                log.pointsEarned = log.isExtraSet ? 1.5 : 1
            }
        }

        let wasPerfect = !protocolExercises.isEmpty && protocolExercises.allSatisfy { exercise in
            (grouped[ProgressionService.exerciseProgressKey(for: exercise.name)] ?? []).filter { !$0.isExtraSet }.count >= exercise.plannedSets
        }
        let perfectBonus = wasPerfect ? 25 : 0
        let rawXP = completion.baseXPEarned + exerciseXP + perfectBonus
        let totalXP = max(0, Int((Double(rawXP) * settlementRatio).rounded()))
        let tokenDeltaFromPerfectChange = (wasPerfect ? 1 : 0) - (completion.wasPerfectCompletion ? 1 : 0)
        let tokens = max(0, completion.rewardTokensEarned + tokenDeltaFromPerfectChange)
        return (exerciseXP, progressionXP + perfectBonus, totalXP, tokens, wasPerfect)
    }

    private func priorProgress(for exercise: TrainingExercise) -> ExerciseProgress {
        let logs = allSetLogs
            .filter {
                ProgressionService.exerciseProgressKey(for: $0.exerciseName) == ProgressionService.exerciseProgressKey(for: exercise.name) &&
                ($0.trainingCompletion?.completedAt ?? .distantFuture) < completion.completedAt &&
                $0.wasCompleted &&
                $0.trainingCompletion?.isReverted != true
            }
        let latestLog = logs.sorted { ($0.trainingCompletion?.completedAt ?? .distantPast) > ($1.trainingCompletion?.completedAt ?? .distantPast) }.first
        let exerciseXP = logs.reduce(0) { $0 + $1.xpEarned }
        let progress = ExerciseProgress(
            exerciseName: exercise.name,
            rankCode: ProgressionService.masteryRank(for: exerciseXP),
            exerciseXP: exerciseXP,
            bestWeightValue: logs.compactMap(\.actualWeightValue).max(),
            bestReps: logs.compactMap(\.actualReps).max(),
            bestDurationSeconds: logs.compactMap(\.actualDurationSeconds).max(),
            bestVolume: bestVolume(from: logs, exercise: exercise),
            lastUsedWeightValue: latestLog?.actualWeightValue,
            lastCompletedSets: 0,
            bestCompletedSets: 0,
            extraSetStreak: 0,
            completionsCount: Set(logs.compactMap { $0.trainingCompletion?.id }).count,
            lastCompletedAt: latestLog?.trainingCompletion?.completedAt
        )
        return progress
    }

    private func volume(for logs: [ExerciseSetLog], exercise: TrainingExercise) -> Double? {
        if exercise.progressionType == "duration" {
            let durations = logs.compactMap(\.actualDurationSeconds)
            return durations.isEmpty ? nil : Double(durations.reduce(0, +))
        }
        if exercise.progressionType == "bodyweight" {
            let reps = logs.compactMap(\.actualReps)
            return reps.isEmpty ? nil : Double(reps.reduce(0, +))
        }
        let setVolumes = logs.compactMap { log -> Double? in
            guard let weight = log.actualWeightValue, let reps = log.actualReps else { return nil }
            return weight * Double(reps)
        }
        return setVolumes.isEmpty ? nil : setVolumes.reduce(0, +)
    }

    private func bestVolume(from logs: [ExerciseSetLog], exercise: TrainingExercise) -> Double? {
        let grouped = Dictionary(grouping: logs, by: { $0.trainingCompletion?.id ?? UUID() })
        return grouped.values.compactMap { volume(for: $0, exercise: exercise) }.max()
    }

    private func decimalValue(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }

    private func signed(_ value: Int) -> String {
        "\(value >= 0 ? "+" : "")\(value)"
    }
}

fileprivate struct StrengthTrainingCorrectionView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var drafts: [StrengthSetEditDraft]
    let onApply: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ResultHeroCard(
                            title: "Correct Training Log",
                            subtitle: "Edit logged set values, then recalculate this completion.",
                            icon: "slider.horizontal.3",
                            tint: AppTheme.warning
                        )

                        ForEach(groupedDraftIDs, id: \.name) { group in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(group.name)
                                    .font(.subheadline.weight(.black))
                                    .foregroundStyle(AppTheme.textPrimary)

                                ForEach(group.ids, id: \.self) { draftID in
                                    if let binding = binding(for: draftID) {
                                        VStack(alignment: .leading, spacing: 8) {
                                            HStack {
                                                PillView(text: binding.wrappedValue.log.isExtraSet ? "extra \(binding.wrappedValue.log.setNumber)" : "set \(binding.wrappedValue.log.setNumber)", tint: binding.wrappedValue.log.isExtraSet ? AppTheme.warning : AppTheme.purple)
                                                Spacer()
                                            }

                                            HStack(spacing: 10) {
                                                correctionField(title: "Weight", suffix: "kg", text: binding.weightText, keyboard: .decimalPad)
                                                correctionField(title: "Reps", suffix: "reps", text: binding.repsText, keyboard: .numberPad)
                                                correctionField(title: "Time", suffix: "sec", text: binding.durationText, keyboard: .numberPad)
                                            }
                                        }
                                        .padding(.top, 4)
                                    }
                                }
                            }
                            .shadowFitCard()
                        }

                        PrimaryActionButton(title: "Apply Correction", systemImage: "checkmark.seal.fill") {
                            onApply()
                            dismiss()
                        }
                    }
                    .padding()
                }
            }
            .contentHeaderNavigation()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticFeedback.strongImpact()
                        dismiss()
                    }
                }
            }
        }
    }

    private var groupedDraftIDs: [(name: String, ids: [UUID])] {
        Dictionary(grouping: drafts, by: { $0.log.exerciseName })
            .map { group in
                (
                    name: group.key,
                    ids: group.value
                        .sorted {
                            if $0.log.setNumber == $1.log.setNumber {
                                return !$0.log.isExtraSet && $1.log.isExtraSet
                            }
                            return $0.log.setNumber < $1.log.setNumber
                        }
                        .map(\.id)
                )
            }
            .sorted { $0.name < $1.name }
    }

    private func binding(for id: UUID) -> Binding<StrengthSetEditDraft>? {
        guard let index = drafts.firstIndex(where: { $0.id == id }) else { return nil }
        return $drafts[index]
    }

    private func correctionField(title: String, suffix: String, text: Binding<String>, keyboard: UIKeyboardType) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption2.weight(.black))
                .foregroundStyle(AppTheme.textSecondary)
            TextField("-", text: text)
                .keyboardType(keyboard)
                .font(.subheadline.weight(.black))
                .textFieldStyle(.plain)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(10)
                .background(AppTheme.surface.opacity(0.82))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(suffix)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct CardioHistoryDetailView: View {
    let session: CardioSession

    private var totalXP: Int { session.xpEarned + session.progressionBonusXPEarned }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ResultHeroCard(
                    title: "\(session.cardioType.capitalized) Cardio",
                    subtitle: session.completedAt.formatted(date: .abbreviated, time: .shortened),
                    icon: "heart.fill",
                    tint: AppTheme.cyan
                )

                HStack(spacing: 12) {
                    ResultMetricTile(title: "Account XP", value: "+\(totalXP)", icon: "bolt.fill", tint: AppTheme.warning)
                    ResultMetricTile(title: "Mastery XP", value: "+\(session.masteryXPEarned)", icon: "chart.line.uptrend.xyaxis", tint: AppTheme.cyan)
                }

                ResultSectionCard(title: "Session Metrics", icon: "waveform.path.ecg", tint: AppTheme.cyan) {
                    historyRow("Duration", "\(session.durationMinutes) min", tint: AppTheme.textPrimary)
                    historyRow("Distance", session.distanceKm.map { String(format: "%.2f km", $0) } ?? "-", tint: AppTheme.textPrimary)
                    historyRow("Average speed", session.averageSpeedKmh.map { String(format: "%.2f km/h", $0) } ?? "-", tint: AppTheme.textPrimary)
                    historyRow("Pace", session.averagePaceSecondsPerKm.map { "\($0 / 60):\(String(format: "%02d", $0 % 60)) / km" } ?? "-", tint: AppTheme.textPrimary)
                    if let ascent = session.totalAscentMeters {
                        historyRow("Total ascent", String(format: "%.0f m", ascent), tint: AppTheme.textPrimary)
                    }
                    if let heartRate = session.averageHeartRateBPM {
                        historyRow("Average heart rate", "\(heartRate) BPM", tint: AppTheme.textPrimary)
                    }
                    if let calories = session.calories {
                        historyRow("Calories", String(format: "%.0f kcal", calories), tint: AppTheme.textPrimary)
                    }
                    if let incline = session.incline {
                        historyRow("Incline", String(format: "%.1f%%", incline), tint: AppTheme.textPrimary)
                    }
                    historyRow("RPE", session.perceivedEffortRPE.map { "\($0)" } ?? "-", tint: AppTheme.textPrimary)
                    historyRow("Weekly target", session.countedTowardMandatoryWeeklyTarget ? "Counted" : "Optional", tint: AppTheme.textPrimary)
                }

                ResultSectionCard(title: "XP Ledger", icon: "chart.bar.fill", tint: AppTheme.warning) {
                    historyRow("Session Rank XP", "+\(session.xpEarned)", tint: AppTheme.warning)
                    historyRow("Weekly / PR Bonus XP", "+\(session.progressionBonusXPEarned)", tint: AppTheme.warning)
                    historyRow("Activity mastery", "+\(session.masteryXPEarned)", tint: AppTheme.cyan)
                    if let notes = session.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.top, 4)
                    }
                }
            }
            .padding()
        }
        .contentHeaderNavigation()
        .shadowFitBackground()
    }

    private func historyRow(_ title: String, _ value: String, tint: Color) -> some View {
        HStack {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
        }
    }
}

struct SystemHistoryDetailView: View {
    let log: ActivityLog

    private var tint: Color {
        if log.xpDelta < 0 || log.type == "penaltyReported" { return .red }
        switch log.type {
        case "trainingCompleted": return AppTheme.purple
        case "cardioCompleted": return AppTheme.cyan
        case "questCompleted": return AppTheme.blue
        case "rewardRedeemed": return AppTheme.warning
        case "restDay": return AppTheme.warning
        default: return AppTheme.textSecondary
        }
    }

    private var icon: String {
        switch log.type {
        case "trainingCompleted": "checkmark.seal.fill"
        case "cardioCompleted": "heart.fill"
        case "questCompleted": "checklist.checked"
        case "penaltyReported": "exclamationmark.triangle.fill"
        case "rewardRedeemed": "gift.fill"
        case "restDay": "moon.zzz.fill"
        default: "doc.text.fill"
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ResultHeroCard(
                    title: log.title,
                    subtitle: log.date.formatted(date: .abbreviated, time: .shortened),
                    icon: icon,
                    tint: tint
                )

                HStack(spacing: 12) {
                    ResultMetricTile(title: "XP Delta", value: "\(log.xpDelta >= 0 ? "+" : "")\(log.xpDelta)", icon: "bolt.fill", tint: log.xpDelta < 0 ? .red : AppTheme.warning)
                    ResultMetricTile(title: "Tokens", value: "\(log.tokenDelta >= 0 ? "+" : "")\(log.tokenDelta)", icon: "hexagon.fill", tint: AppTheme.cyan)
                }

                ResultSectionCard(title: "Ledger Detail", icon: "doc.text.fill", tint: tint) {
                    historyRow("Type", log.type, tint: AppTheme.textPrimary)
                    historyRow("Date", log.date.formatted(date: .abbreviated, time: .shortened), tint: AppTheme.textPrimary)
                    if let details = log.details, !details.isEmpty {
                        Text(details)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding()
        }
        .contentHeaderNavigation()
        .shadowFitBackground()
    }

    private func historyRow(_ title: String, _ value: String, tint: Color) -> some View {
        HStack {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
        }
    }
}

struct CalendarLogView: View {
    @Query(sort: \ActivityLog.date, order: .reverse) private var logs: [ActivityLog]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var trainingCompletions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    @Query(sort: \PenaltyReport.reportedDate, order: .reverse) private var penalties: [PenaltyReport]
    @State private var selectedDate = Date()
    @State private var visibleMonth = Date()
    private let calendar = ProgressionService.mondayFirstCalendar()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    monthHeader
                    weekdayHeader
                    monthGrid
                    dayDetails
                }
                .padding()
            }
            .hiddenRootNavigationBar()
            .shadowFitBackground()
        }
    }

    private var monthHeader: some View {
        HStack {
            Button {
                HapticFeedback.strongImpact()
                visibleMonth = calendar.date(byAdding: .month, value: -1, to: visibleMonth) ?? visibleMonth
            } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            Text(visibleMonth.formatted(.dateTime.month(.wide).year()))
                .font(.title2.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
            Button {
                HapticFeedback.strongImpact()
                visibleMonth = calendar.date(byAdding: .month, value: 1, to: visibleMonth) ?? visibleMonth
            } label: {
                Image(systemName: "chevron.right")
            }
        }
        .buttonStyle(.bordered)
    }

    private var weekdayHeader: some View {
        let days = Array(calendar.shortStandaloneWeekdaySymbols.dropFirst()) + [calendar.shortStandaloneWeekdaySymbols[0]]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            ForEach(days, id: \.self) { day in
                Text(day)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private var monthGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            ForEach(Array(monthCells.enumerated()), id: \.offset) { _, date in
                if let date {
                    Button {
                        selectedDate = date
                    } label: {
                        VStack(spacing: 5) {
                            Text("\(calendar.component(.day, from: date))")
                                .font(.subheadline.weight(.black))
                                .foregroundStyle(calendar.isDate(date, inSameDayAs: selectedDate) ? .white : AppTheme.textPrimary)
                            indicatorRow(for: date)
                        }
                        .frame(height: 46)
                        .frame(maxWidth: .infinity)
                        .background(dayBackground(date))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(DashboardStatButtonStyle())
                } else {
                    Color.clear.frame(height: 46)
                }
            }
        }
    }

    private var dayDetails: some View {
        let dayLogs = logs.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
        let dayTraining = trainingCompletions.filter { calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
        let dayCardio = cardioSessions.filter { calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
        let dayQuests = questCompletions.filter { calendar.isDate($0.completedAt, inSameDayAs: selectedDate) }
        let dayPenalties = penalties.filter { calendar.isDate($0.reportedDate, inSameDayAs: selectedDate) }
        let xp = dayLogs.reduce(0) { $0 + $1.xpDelta }
        let tokens = dayLogs.reduce(0) { $0 + $1.tokenDelta }

        return VStack(alignment: .leading, spacing: 14) {
            Text(selectedDate.formatted(date: .abbreviated, time: .omitted))
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Text("XP: \(xp >= 0 ? "+" : "")\(xp) • Tokens: \(tokens >= 0 ? "+" : "")\(tokens)")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.warning)

            ForEach(dayTraining) { completion in
                VStack(alignment: .leading, spacing: 8) {
                    Text("Strength: \(completion.trainingProtocol?.title ?? "Training completed")")
                        .font(.subheadline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    ForEach(setSummary(for: completion), id: \.self) { line in
                        Text(line)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }

            ForEach(dayCardio) { session in
                Text("Cardio: \(session.cardioType.capitalized) • \(session.durationMinutes) min" + (session.distanceKm.map { " • \(String(format: "%.1f", $0)) km" } ?? ""))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.cyan)
            }

            ForEach(dayQuests) { quest in
                Text("Quest: \(quest.dailyQuest?.title ?? "Daily Quest")")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.blue)
            }

            ForEach(dayPenalties) { penalty in
                Text("Penalty: \(penalty.reason)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.red)
            }

            if dayLogs.contains(where: { $0.type == "restDay" }) {
                Text("Rest Day")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.warning)
            }

            if dayLogs.isEmpty {
                Text("No activity logged for this day.")
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .shadowFitCard()
    }

    private var monthCells: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: visibleMonth),
              let range = calendar.range(of: .day, in: .month, for: visibleMonth) else { return [] }
        let firstWeekday = (calendar.component(.weekday, from: interval.start) + 5) % 7
        let dates = range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: interval.start) }
        return Array(repeating: nil, count: firstWeekday) + dates
    }

    private func dayBackground(_ date: Date) -> Color {
        if calendar.isDate(date, inSameDayAs: selectedDate) { return AppTheme.purple.opacity(0.75) }
        if calendar.isDateInToday(date) { return AppTheme.blue.opacity(0.24) }
        return AppTheme.surface.opacity(0.9)
    }

    private func indicatorRow(for date: Date) -> some View {
        HStack(spacing: 3) {
            if logs.contains(where: { calendar.isDate($0.date, inSameDayAs: date) && $0.type == "trainingCompleted" }) { Circle().fill(AppTheme.purple).frame(width: 5, height: 5) }
            if logs.contains(where: { calendar.isDate($0.date, inSameDayAs: date) && $0.type == "cardioCompleted" }) { Circle().fill(AppTheme.cyan).frame(width: 5, height: 5) }
            if logs.contains(where: { calendar.isDate($0.date, inSameDayAs: date) && $0.type == "questCompleted" }) { Circle().fill(AppTheme.blue).frame(width: 5, height: 5) }
            if logs.contains(where: { calendar.isDate($0.date, inSameDayAs: date) && $0.type == "penaltyReported" }) { Circle().fill(Color.red).frame(width: 5, height: 5) }
            if logs.contains(where: { calendar.isDate($0.date, inSameDayAs: date) && $0.type == "restDay" }) { Circle().fill(AppTheme.warning).frame(width: 5, height: 5) }
        }
    }

    private func setSummary(for completion: TrainingCompletion) -> [String] {
        let logs = setLogs.filter { $0.trainingCompletion?.id == completion.id }
        let grouped = Dictionary(grouping: logs, by: \.exerciseName)
        return grouped.keys.sorted().map { name in
            let rows = grouped[name] ?? []
            let regular = rows.filter { !$0.isExtraSet }.count
            let extra = rows.filter(\.isExtraSet).count
            let first = rows.first
            let weight = first?.actualWeightText ?? first?.actualWeightValue.map { ProgressionService.formatWeight($0) } ?? "-"
            let effort = first?.actualReps.map { "\($0) reps" } ?? first?.actualDurationSeconds.map { "\($0)s" } ?? ""
            return "- \(name): \(weight) kg, \(regular) sets" + (extra > 0 ? ", +\(extra) extra" : "") + (effort.isEmpty ? "" : ", \(effort)")
        }
    }
}

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @AppStorage("dailyReminderEnabled") private var dailyReminderEnabled = false
    @AppStorage("dailyReminderHour") private var dailyReminderHour = 23
    @AppStorage("dailyReminderMinute") private var dailyReminderMinute = 0
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var completions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query private var cardioSessions: [CardioSession]
    @Query private var questCompletions: [DailyQuestCompletion]
    @Query private var penalties: [PenaltyReport]
    @Query private var rewardRedemptions: [RewardRedemption]
    @Query private var foodEntries: [FoodEntry]
    @Query(sort: \CardioProgress.cardioXP, order: .reverse) private var cardioProgress: [CardioProgress]
    @Query(sort: \ExerciseProgress.exerciseXP, order: .reverse) private var exerciseProgress: [ExerciseProgress]
    @Query(sort: \ActivityLog.createdAt, order: .reverse) private var activityLogs: [ActivityLog]
    @State private var exportDocument = ProgressExportDocument()
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var showResetDialog = false
    @State private var resetConfirmationText = ""
    @State private var systemMessage = ""
    @State private var showSystemMessage = false
    @State private var dailyReminderAuthorizationState: DailyReminderAuthorizationState = .notDetermined

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        SystemScreenHeader(
                            eyebrow: "Data vault",
                            title: "Hunter Profile",
                            subtitle: "Manage progress files, reminders, and mastery summaries.",
                            icon: "person.crop.circle.fill",
                            tint: AppTheme.cyan
                        )

                        PrimaryActionButton(title: "Export Progress", systemImage: "square.and.arrow.up") {
                            exportProgress()
                        }

                        PrimaryActionButton(title: "Recalculate Progress", systemImage: "arrow.triangle.2.circlepath") {
                            recalculateProgress()
                        }

                        HStack(spacing: 12) {
                            Button {
                                showImporter = true
                            } label: {
                                Label("Import Progress", systemImage: "square.and.arrow.down")
                                    .font(.subheadline.weight(.black))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(AppTheme.elevatedSurface.opacity(0.92))
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                            .foregroundStyle(AppTheme.textPrimary)

                            Button(role: .destructive) {
                                resetConfirmationText = ""
                                showResetDialog = true
                            } label: {
                                Label("Reset Progress", systemImage: "trash")
                                    .font(.subheadline.weight(.black))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.red.opacity(0.18))
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                            .foregroundStyle(Color.red.opacity(0.95))
                        }

                        dailyReminderSettingsCard

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Cardio Progress").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                            if let cardio = cardioProgress.first {
                                Text("Rank \(cardio.rankCode) • \(cardio.cardioXP) XP • \(cardio.completionsCount) sessions")
                                    .foregroundStyle(AppTheme.textSecondary)
                            } else {
                                Text("No cardio logged yet.").foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .shadowFitCard()

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Exercise Mastery").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                            ForEach(exerciseProgress.prefix(12)) { progress in
                                HStack {
                                    Text(progress.exerciseName).font(.subheadline.weight(.bold)).foregroundStyle(AppTheme.textPrimary)
                                    Spacer()
                                    Text("\(progress.rankCode) • \(progress.exerciseXP) XP").font(.caption.weight(.black)).foregroundStyle(AppTheme.warning)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .shadowFitCard()
                    }
                    .padding()
                    .padding(.bottom, 24)
                }
                .tabBarCollisionGuard()

                if showResetDialog {
                    Color.black.opacity(0.52).ignoresSafeArea()
                    ResetProgressOverlay(resetText: $resetConfirmationText, onCancel: { showResetDialog = false }) {
                        if resetConfirmationText == "RESET" {
                            showResetDialog = false
                            resetAllProgress()
                        } else {
                            showResetDialog = false
                            showMessage("[Warning] Reset cancelled. Confirmation text did not match.")
                        }
                    }
                    .padding(.horizontal, 18)
                }

                if showSystemMessage {
                    Color.black.opacity(0.52)
                        .ignoresSafeArea()
                        .onTapGesture { showSystemMessage = false }
                    SystemNoticeOverlay(title: systemMessage.hasPrefix("[Warning]") ? "[Warning]" : "[System]", message: systemMessage, icon: systemMessage.hasPrefix("[Warning]") ? "exclamationmark.triangle.fill" : "checkmark.seal.fill", tint: systemMessage.hasPrefix("[Warning]") ? .red : AppTheme.cyan, actionTitle: "OK") {
                        showSystemMessage = false
                    }
                    .padding(.horizontal, 18)
                }
            }
            .hiddenRootNavigationBar()
            .shadowFitBackground()
            .fileExporter(
                isPresented: $showExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: exportFilename
            ) { result in
                switch result {
                case .success:
                    showMessage("[System] Progress exported")
                case .failure(let error):
                    showMessage("[Warning] Export failed: \(error.localizedDescription)")
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in
                importProgress(result)
            }
            .task {
                dailyReminderAuthorizationState = await DailyReminderNotificationService.authorizationState()
            }
            .task(id: reminderConfigurationID) {
                await syncDailyReminder(enabled: dailyReminderEnabled)
            }
        }
    }

    private var dailyReminderSettingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "bell.badge.fill")
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.cyan)
                    .frame(width: 34, height: 34)
                    .background(AppTheme.cyan.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily Reminder")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(dailyReminderStatusText)
                        .font(.caption)
                        .foregroundStyle(dailyReminderStatusTint)
                }

                Spacer(minLength: 0)
            }

            Toggle(isOn: $dailyReminderEnabled) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(formattedReminderTime) check-in")
                        .font(.subheadline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Quests, training, nutrition, recovery")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .tint(AppTheme.cyan)

            DatePicker(
                "Reminder time",
                selection: reminderTimeBinding,
                displayedComponents: .hourAndMinute
            )
            .datePickerStyle(.compact)
            .foregroundStyle(AppTheme.textPrimary)

            if dailyReminderEnabled && dailyReminderAuthorizationState == .denied {
                Button {
                    guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(settingsURL)
                } label: {
                    Label("Open notification settings", systemImage: "gear")
                        .font(.caption.weight(.black))
                        .foregroundStyle(.red)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(Color.red.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(DashboardStatButtonStyle())
            }
        }
        .shadowFitCard()
    }

    private var dailyReminderStatusText: String {
        if dailyReminderEnabled {
            switch dailyReminderAuthorizationState {
            case .authorized:
                return "Scheduled daily at \(formattedReminderTime)."
            case .denied:
                return "Enabled, but iOS notification permission is denied."
            case .notDetermined:
                return "Enable to allow notification permission."
            }
        }
        return "Disabled. Enable to get a daily \(formattedReminderTime) local reminder."
    }

    private var reminderConfigurationID: String {
        "\(dailyReminderEnabled)-\(dailyReminderHour)-\(dailyReminderMinute)"
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    bySettingHour: dailyReminderHour,
                    minute: dailyReminderMinute,
                    second: 0,
                    of: .now
                ) ?? .now
            },
            set: { value in
                let components = Calendar.current.dateComponents([.hour, .minute], from: value)
                dailyReminderHour = components.hour ?? 23
                dailyReminderMinute = components.minute ?? 0
            }
        )
    }

    private var formattedReminderTime: String {
        reminderTimeBinding.wrappedValue.formatted(date: .omitted, time: .shortened)
    }

    private var dailyReminderStatusTint: Color {
        if dailyReminderEnabled && dailyReminderAuthorizationState == .denied {
            return .red
        }
        if dailyReminderEnabled && dailyReminderAuthorizationState == .authorized {
            return .green
        }
        return AppTheme.textSecondary
    }

    private func syncDailyReminder(enabled: Bool) async {
        let state = await DailyReminderNotificationService.sync(
            enabled: enabled,
            hour: dailyReminderHour,
            minute: dailyReminderMinute
        )
        await MainActor.run {
            dailyReminderAuthorizationState = state
            if enabled && state == .denied {
                showMessage("[Warning] Notifications are disabled in iOS Settings.")
            }
        }
    }

    private var exportFilename: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return "shadowfit-progress-\(formatter.string(from: .now)).json"
    }

    private func exportProgress() {
        do {
            exportDocument = try ProgressExportService.document(modelContext: modelContext)
            showExporter = true
        } catch {
            showMessage("[Warning] Export failed: \(error.localizedDescription)")
        }
    }

    private func recalculateProgress() {
        do {
            let summary = try ProfileReconciliationService.recalculateLedger(modelContext: modelContext)
            showMessage("[System] Progress recalculated. Updated \(summary.updatedRecords) records. XP \(signed(summary.xpDelta)), tokens \(signed(summary.tokenDelta)).")
        } catch {
            showMessage("[Warning] Recalculation failed: \(error.localizedDescription)")
        }
    }

    private func importProgress(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer {
                if hasAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            let data = try Data(contentsOf: url)
            let payload = try ProgressExportService.payload(from: data)
            let summary = try ProgressExportService.applyImportedProgress(payload, modelContext: modelContext)
            showMessage("[System] Progress imported. \(summary.totalRecords) records updated.")
        } catch {
            showMessage("[Warning] Import failed: \(error.localizedDescription)")
        }
    }

    private func resetAllProgress() {
        for profile in profiles {
            profile.level = 1
            profile.currentXP = 0
            profile.totalXP = 0
            profile.rankCode = "E"
            profile.rewardTokens = 0
            profile.penaltyDebt = 0
            profile.disciplineModifier = 1.0
            profile.currentTrainingIndex = 1
        }

        delete(completions)
        delete(setLogs)
        delete(cardioSessions)
        delete(cardioProgress)
        delete(questCompletions)
        delete(penalties)
        delete(rewardRedemptions)
        delete(foodEntries)
        delete(exerciseProgress)
        delete(activityLogs)
        modelContext.insert(ActivityLog(type: "progressReset", title: "[System] Progress reset", details: "All local progression data was reset."))

        do {
            try modelContext.save()
            TrainingDraftStore.removeAll()
            showMessage("[System] Progress reset complete")
        } catch {
            modelContext.rollback()
            showMessage("[Warning] Reset failed: \(error.localizedDescription)")
        }
    }

    private func delete<T: PersistentModel>(_ items: [T]) {
        for item in items {
            modelContext.delete(item)
        }
    }

    private func showMessage(_ message: String) {
        systemMessage = message
        showSystemMessage = true
    }

    private func signed(_ value: Int) -> String {
        "\(value >= 0 ? "+" : "")\(value)"
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [UserProfile.self, TrainingProtocol.self, TrainingExercise.self, ExerciseProgress.self, TrainingCompletion.self, ExerciseSetLog.self, CardioProtocol.self, CardioSession.self, CardioProgress.self, DailyQuest.self, DailyQuestCompletion.self, PenaltyReport.self, ActivityLog.self, Reward.self, RewardRedemption.self, FoodEntry.self, NutritionGoal.self], inMemory: true)
}
