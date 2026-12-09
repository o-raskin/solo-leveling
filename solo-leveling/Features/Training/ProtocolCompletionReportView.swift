import SwiftUI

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
    var improvements: [String] = []
    var levelBefore: Int?
    var levelAfter: Int?
    var rankBefore: String?
    var rankAfter: String?
    var currentXP: Int?
    var xpNeeded: Int?
    var sessionDuration: TimeInterval?
    var totalVolume: Double?
    var totalSets = 0
    var wasPerfect = false

    var displayedTotalXP: Int {
        totalXP + questBonusXP
    }

    var displayedTokenReward: Int {
        tokenReward + questTokenReward
    }

    var didLevelUp: Bool {
        guard let levelBefore, let levelAfter else { return false }
        return levelAfter > levelBefore
    }

    var didRankUp: Bool {
        guard let rankBefore, let rankAfter else { return false }
        return rankAfter != rankBefore
    }
}

struct ProtocolCompletionReportView: View {
    let result: ProtocolCompletionResult
    let onReturn: () -> Void
    @State private var showXPDetails = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                completionHeader

                if result.didLevelUp, let levelBefore = result.levelBefore, let levelAfter = result.levelAfter {
                    LevelUpBanner(
                        levelBefore: levelBefore,
                        levelAfter: levelAfter,
                        rankBefore: result.rankBefore,
                        rankAfter: result.rankAfter
                    )
                }

                rewards
                details
            }
            .hunterScreenPadding(vertical: AppTheme.Spacing.l)
        }
        .safeAreaInset(edge: .bottom) {
            PrimaryActionButton(title: "Done", systemImage: "checkmark", action: onReturn)
                .accessibilityIdentifier("returnToTrainingButton")
                .frame(maxWidth: 720)
                .padding(.horizontal, AppTheme.Spacing.l)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(AppTheme.abyss)
        }
        .shadowFitBackground()
        .presentationBackground(AppTheme.abyss)
    }

    private var completionHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            SystemLabel(text: "Gate cleared", tint: AppTheme.cyan, icon: "diamond")
            Text("Workout saved")
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text(result.trainingTitle)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(AppTheme.textSecondary)

            let sets = result.totalSets == 1 ? "1 set logged" : "\(result.totalSets) sets logged"
            let elapsed = result.sessionDuration.flatMap { $0 > 0 ? durationText($0) : nil }
            Text([sets, elapsed].compactMap { $0 }.joined(separator: " · "))
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)

            if !result.improvements.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(result.improvements.enumerated()), id: \.offset) { _, improvement in
                        Label(improvement, systemImage: "arrow.up.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } else if result.wasPerfect {
                Label("All planned sets completed", systemImage: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.cyan, emphasis: .hero, padding: 18)
    }

    private var rewards: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Progress earned")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            DetailRow(title: "XP", value: "+\(result.displayedTotalXP)", tint: AppTheme.cyan)
            DetailRow(title: "Reward tokens", value: "+\(result.displayedTokenReward)", tint: AppTheme.rankGold)

            if let level = result.levelAfter, let currentXP = result.currentXP, let xpNeeded = result.xpNeeded {
                Divider().overlay(AppTheme.hairline)
                Text("Level \(level) · \(max(0, xpNeeded - currentXP)) XP to next level")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
                ProgressView(value: Double(currentXP), total: Double(max(xpNeeded, 1)))
                    .tint(AppTheme.cyan)
                    .accessibilityLabel("Progress to the next level")
            }
        }
        .hunterPanel(tint: AppTheme.cyan, padding: 16)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let volume = result.totalVolume, volume > 0 {
                DetailRow(title: "Training volume", value: WeightDisplay.volume(volume))
            }

            DisclosureGroup(isExpanded: $showXPDetails) {
                VStack(alignment: .leading, spacing: 10) {
                    DetailRow(title: "Base workout", value: "+\(result.baseXP)")
                    DetailRow(title: "Exercise work", value: "+\(result.exerciseXP - result.progressionBonus)")
                    if result.progressionBonus > 0 {
                        DetailRow(title: "Progression bonus", value: "+\(result.progressionBonus)")
                    }
                    if result.perfectBonus > 0 {
                        DetailRow(title: "All planned sets", value: "+\(result.perfectBonus)")
                    }
                    let adjustedXP = result.totalXP - (result.baseXP + result.exerciseXP + result.perfectBonus)
                    if adjustedXP != 0 {
                        DetailRow(title: "Discipline adjustment", value: adjustedXP.formatted(.number.sign(strategy: .always())))
                    }
                    if result.questBonusXP > 0 {
                        DetailRow(title: "Scheduled quest", value: "+\(result.questBonusXP)")
                    }

                    ForEach(Array(result.highlights.enumerated()), id: \.offset) { _, highlight in
                        Text(highlight)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 8)
            } label: {
                Text("XP breakdown")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(minHeight: 44, alignment: .leading)
            }
            .tint(AppTheme.cyan)
        }
        .padding(.horizontal, 2)
    }

    private func durationText(_ duration: TimeInterval) -> String {
        let minutes = Int(duration / 60)
        if minutes == 0 {
            return "Under 1 min"
        }
        return minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }
}

// MARK: - Shared result pieces

struct LevelUpBanner: View {
    let levelBefore: Int
    let levelAfter: Int
    let rankBefore: String?
    let rankAfter: String?
    @State private var shimmer = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private var didRankUp: Bool {
        guard let rankBefore, let rankAfter else { return false }
        return rankBefore != rankAfter
    }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 14))
        layout {
            RankEmblem(rankCode: rankAfter ?? "E", level: levelAfter, size: 58, animated: true)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(didRankUp ? "Rank up" : "Level up")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(AppTheme.rewardGradient)
                Text(didRankUp ? "\(rankBefore ?? "?")-Rank → \(rankAfter ?? "?")-Rank · Level \(levelAfter)" : "Level \(levelBefore) → Level \(levelAfter)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.rankGold, emphasis: .hero, padding: 16)
        .overlay {
            GeometryReader { proxy in
                LinearGradient(colors: [.clear, Color.white.opacity(0.18), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: proxy.size.width * 0.4)
                    .offset(x: shimmer ? proxy.size.width : -proxy.size.width * 0.4)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.hero, style: .continuous))
        }
        .onAppear {
            HapticFeedback.success()
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.85).delay(0.2)) {
                shimmer = true
            }
        }
        .accessibilityElement(children: .combine)
    }
}
