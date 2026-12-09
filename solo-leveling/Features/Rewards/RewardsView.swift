import SwiftData
import SwiftUI

private enum RewardTokenSection: String, CaseIterable, Identifiable {
    case shop = "Shop"
    case history = "History"

    var id: String {
        rawValue
    }
}

struct RewardsView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \Reward.costTokens) private var rewards: [Reward]
    @Query(sort: \ActivityLog.date, order: .reverse) private var activityLogs: [ActivityLog]
    @State private var selectedSection: RewardTokenSection = .shop
    @State private var pendingReward: Reward?
    @State private var showRedeemConfirmation = false
    let wrapInNavigation: Bool

    init(wrapInNavigation: Bool = true) {
        self.wrapInNavigation = wrapInNavigation
    }

    private var profile: UserProfile? {
        profiles.first
    }

    private var activeRewards: [Reward] {
        rewards.filter(\.isActive)
    }

    private var tokenLedgerEntries: [RewardTokenLedgerEntry] {
        RewardTokenLedgerService.entries(from: activityLogs)
    }

    var body: some View {
        if wrapInNavigation {
            NavigationStack {
                rewardsContent
                    .hunterRootScreen(title: "Token Exchange")
            }
        } else {
            rewardsContent
                .hunterDetailScreen(title: "Token Exchange")
        }
    }

    private var rewardsContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                tokenHeader
                if dynamicTypeSize.isAccessibilitySize {
                    sectionPicker.pickerStyle(.menu)
                } else {
                    sectionPicker.pickerStyle(.segmented)
                }
                selectedRewardsContent
            }
            .hunterScreenPadding()
        }
        .confirmationDialog(
            pendingReward.map { "Redeem \($0.title)?" } ?? "Redeem reward?",
            isPresented: $showRedeemConfirmation,
            titleVisibility: .visible,
            presenting: pendingReward
        ) { reward in
            Button("Redeem for \(reward.costTokens.formatted()) tokens") {
                redeem(reward)
            }
            Button("Cancel", role: .cancel) {}
        } message: { reward in
            if let balance = profile?.rewardTokens {
                let remaining = max(balance - reward.costTokens, 0).formatted()
                Text("\(remaining) tokens will remain. You can undo a redemption in the History tab.")
            }
        }
    }

    private var tokenHeader: some View {
        HStack(spacing: AppTheme.Spacing.m) {
            IconBadge(systemImage: "hexagon.fill", tint: AppTheme.rankGold, size: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(profile.map { tokenCount($0.rewardTokens) } ?? "Balance unavailable")
                    .font(.metric(.title2, weight: .bold))
                    .foregroundStyle(AppTheme.rankGold)
                if profile != nil {
                    Text("Available to spend")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.rankGold, emphasis: .active)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("rewardTokenBalance")
    }

    private var sectionPicker: some View {
        Picker("Rewards section", selection: $selectedSection) {
            ForEach(RewardTokenSection.allCases) { section in
                Text(section.rawValue).tag(section)
            }
        }
        .accessibilityIdentifier("rewardTokenSectionPicker")
    }

    @ViewBuilder
    private var selectedRewardsContent: some View {
        switch selectedSection {
        case .shop:
            if activeRewards.isEmpty {
                HunterEmptyState(
                    systemImage: "gift",
                    title: "No rewards available",
                    message: "Rewards will appear here when they are available.",
                    tint: AppTheme.rankGold
                )
            } else {
                let available = activeRewards.filter(canRedeem)
                let pending = activeRewards.filter { !canRedeem($0) }
                if !available.isEmpty {
                    shopSection("Available to redeem", rewards: available)
                }
                if !pending.isEmpty {
                    shopSection("Keep earning", rewards: pending)
                }
            }
        case .history:
            tokenHistoryContent(entries: tokenLedgerEntries)
        }
    }

    @ViewBuilder
    private func tokenHistoryContent(entries: [RewardTokenLedgerEntry]) -> some View {
        if entries.isEmpty {
            HunterEmptyState(
                systemImage: "hexagon",
                title: "No token history",
                message: "Earned and spent reward tokens will appear here.",
                tint: AppTheme.rankGold
            )
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("rewardTokenHistoryEmptyState")
        } else {
            tokenHistorySummary(entries)
            LazyVStack(spacing: AppTheme.Spacing.s) {
                ForEach(entries) { entry in
                    tokenHistoryRow(entry)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("rewardTokenHistoryList")
        }
    }

    private func tokenHistorySummary(_ entries: [RewardTokenLedgerEntry]) -> some View {
        let applied = entries.filter { !$0.isReverted }
        let earned = applied.reduce(0) { $0 + max($1.tokenDelta, 0) }
        let spent = applied.reduce(0) { $0 - min($1.tokenDelta, 0) }
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.m))
            : AnyLayout(HStackLayout(spacing: AppTheme.Spacing.xl))
        return layout {
            InlineMetric(value: earned.formatted(), label: "Tokens earned", tint: AppTheme.rankGold)
            InlineMetric(value: spent.formatted(), label: "Tokens spent")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: AppTheme.rankGold)
    }

    private func canRedeem(_ reward: Reward) -> Bool {
        profile.map { ProgressionService.canRedeem(reward, with: $0) } ?? false
    }

    private func tokenCount(_ count: Int) -> String {
        count == 1 ? "1 token" : "\(count.formatted()) tokens"
    }

    private func shopSection(_ title: String, rewards: [Reward]) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
            SectionHeader(title: title, tint: AppTheme.rankGold)
            VStack(spacing: AppTheme.Spacing.m) {
                ForEach(rewards) { reward in
                    if reward.id != rewards.first?.id {
                        Divider()
                    }
                    rewardRow(reward)
                }
            }
            .hunterPanel(tint: AppTheme.rankGold)
        }
    }

    private func rewardRow(_ reward: Reward) -> some View {
        let isAvailable = canRedeem(reward)
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            HStack(alignment: .top, spacing: AppTheme.Spacing.m) {
                IconBadge(systemImage: rewardIcon(for: reward.category), tint: AppTheme.rankGold, size: 38)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text(reward.title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(reward.rewardDescription)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(tokenCount(reward.costTokens))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AppTheme.rankGold)
                    if !isAvailable, let balance = profile?.rewardTokens {
                        Text("Earn \((reward.costTokens - balance).formatted()) more to redeem")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if isAvailable {
                SecondaryActionButton(title: "Redeem", systemImage: "gift", tint: AppTheme.rankGold) {
                    HapticFeedback.lightImpact()
                    pendingReward = reward
                    showRedeemConfirmation = true
                }
                .accessibilityLabel("Redeem \(reward.title) for \(tokenCount(reward.costTokens))")
            }
        }
    }

    private func tokenHistoryRow(_ entry: RewardTokenLedgerEntry) -> some View {
        let sourceTint = tokenHistoryTint(for: entry)
        let deltaTint = entry.tokenDelta > 0 && !entry.isReverted ? AppTheme.rankGold : AppTheme.textSecondary
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(spacing: AppTheme.Spacing.m))
        return HStack(alignment: .top, spacing: AppTheme.Spacing.m) {
            IconBadge(systemImage: tokenHistoryIcon(for: entry), tint: sourceTint, size: 38)
                .accessibilityHidden(true)
            layout {
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(tokenHistorySubtitle(for: entry))
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 4) {
                    Text("\(entry.tokenDelta.formatted(.number.sign(strategy: .always()))) tokens")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(deltaTint)
                    Text(tokenHistoryStatusText(for: entry).capitalized)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .hunterPanel(tint: sourceTint, padding: 12)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("rewardTokenHistoryRow-\(entry.id.uuidString)")
    }

    private func rewardIcon(for category: String) -> String {
        switch category.lowercased() {
        case "food": "fork.knife"
        case "lifestyle": "cup.and.saucer.fill"
        case "shopping": "bag.fill"
        case "travel": "airplane"
        case "entertainment": "gamecontroller.fill"
        default: "gift.fill"
        }
    }

    private func redeem(_ reward: Reward) {
        guard let profile, ProgressionService.redeem(reward, from: profile) else {
            SystemToastCenter.shared.show(
                SystemToast(
                    title: "Reward couldn't be redeemed",
                    message: "Check your available token balance and try again.",
                    icon: "exclamationmark.circle",
                    tint: AppTheme.warning
                )
            )
            return
        }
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
        HapticFeedback.success()
        SystemToastCenter.shared.show(
            SystemToast(title: "Reward redeemed", message: reward.title, icon: "gift.fill", tint: AppTheme.rankGold, tokens: -reward.costTokens)
        )
    }

    private func tokenHistorySubtitle(for entry: RewardTokenLedgerEntry) -> String {
        let date = entry.date.formatted(date: .abbreviated, time: .shortened)
        guard let details = entry.details, !details.isEmpty else { return date }
        return "\(date) · \(details)"
    }

    private func tokenHistoryStatusText(for entry: RewardTokenLedgerEntry) -> String {
        if entry.isReverted {
            return "reverted"
        }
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
        case ActivityLogType.trainingCompleted.rawValue: "figure.strengthtraining.traditional"
        case ActivityLogType.cardioCompleted.rawValue: "heart.fill"
        case ActivityLogType.questCompleted.rawValue: "checklist.checked"
        case ActivityLogType.rewardRedeemed.rawValue: "gift.fill"
        case ActivityLogType.ledgerRolledBack.rawValue: "arrow.uturn.backward.circle.fill"
        case ActivityLogType.progressImported.rawValue: "square.and.arrow.down.fill"
        case ActivityLogType.progressRecalculated.rawValue: "arrow.triangle.2.circlepath"
        default: "hexagon.fill"
        }
    }

    private func tokenHistoryTint(for entry: RewardTokenLedgerEntry) -> Color {
        if entry.isReverted {
            return AppTheme.locked
        }
        switch entry.type {
        case ActivityLogType.trainingCompleted.rawValue: return AppTheme.strength
        case ActivityLogType.cardioCompleted.rawValue: return AppTheme.cardio
        case ActivityLogType.questCompleted.rawValue: return AppTheme.quest
        case ActivityLogType.rewardRedeemed.rawValue: return AppTheme.rankGold
        case ActivityLogType.ledgerRolledBack.rawValue: return AppTheme.warning
        case ActivityLogType.progressImported.rawValue: return AppTheme.blue
        case ActivityLogType.progressRecalculated.rawValue: return AppTheme.textSecondary
        default: return AppTheme.textSecondary
        }
    }
}
