import SwiftUI

struct RankProgressionView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let profile: UserProfile

    private var currentRankCode: String {
        ProgressionService.rankCode(for: profile.level)
    }

    private var xpNeeded: Int {
        ProgressionService.xpNeeded(for: profile.level)
    }

    /// Lifetime XP includes XP later lost to penalties. The level and its balance describe actual progress.
    private var effectiveXP: Int {
        ProgressionService.totalXPRequired(toReach: profile.level) + profile.currentXP
    }

    var body: some View {
        let summaries = ProgressionService.rankProgress(fromTotalXP: effectiveXP)
        let nextRank = summaries.first { $0.startLevel > profile.level }

        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.xl) {
                progressionHeader(nextRank: nextRank)

                VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
                    SectionHeader(title: "All ranks", tint: AppTheme.rankTint(currentRankCode))

                    VStack(spacing: 0) {
                        ForEach(summaries) { summary in
                            if summary.code != summaries.first?.code {
                                Divider()
                            }
                            RankProgressRow(summary: summary)
                        }
                    }
                    .hunterPanel(padding: AppTheme.Spacing.s)
                }
            }
            .hunterScreenPadding()
        }
        .hunterDetailScreen(title: "Rank Ladder")
    }

    private func progressionHeader(nextRank: RankProgressSummary?) -> some View {
        let tint = AppTheme.rankTint(currentRankCode)

        return VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
            HStack(spacing: AppTheme.Spacing.m) {
                if !dynamicTypeSize.isAccessibilitySize {
                    RankEmblem(rankCode: currentRankCode, size: 70, animated: false)
                        .accessibilityHidden(true)
                }

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text("\(currentRankCode) rank")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(HunterTitles.title(for: currentRankCode))
                        .font(.subheadline)
                        .foregroundStyle(tint)
                }
            }

            VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
                DetailRow(title: "Level \(profile.level.formatted())", value: "\(profile.currentXP.formatted()) / \(xpNeeded.formatted()) XP", tint: tint)
                HunterProgressBar(progress: Double(profile.currentXP) / Double(xpNeeded), tint: tint, height: 6)
                    .accessibilityHidden(true)
                Text("\((xpNeeded - profile.currentXP).formatted()) XP to level \((profile.level + 1).formatted())")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if let nextRank {
                let xpRemaining = ProgressionService.totalXPRequired(toReach: nextRank.startLevel) - effectiveXP
                DetailRow(title: "Next rank", value: "\(nextRank.code) · \(xpRemaining.formatted()) XP to go", tint: tint)
            }

            Text("\(profile.totalXP.formatted()) lifetime XP")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hunterPanel(tint: tint, emphasis: .hero)
    }
}

private struct RankProgressRow: View {
    let summary: RankProgressSummary

    private var tint: Color {
        AppTheme.rankTint(summary.code)
    }

    private var status: String {
        if summary.isActive {
            return "Current"
        }
        return summary.isCompleted ? "Reached" : "Locked"
    }

    private var levelText: String {
        summary.isOpenEnded
            ? "Level \(summary.startLevel.formatted()) and up"
            : "Levels \(summary.startLevel.formatted())–\(summary.endLevel.formatted())"
    }

    var body: some View {
        HStack(alignment: .top, spacing: AppTheme.Spacing.m) {
            RankChip(rankCode: summary.code, size: 32)
                .accessibilityHidden(true)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: AppTheme.Spacing.m) {
                    rankText.fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 0)
                    statusText.fixedSize(horizontal: true, vertical: false)
                }

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    rankText
                    statusText
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(AppTheme.Spacing.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(summary.isActive ? tint.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: AppTheme.Radius.tile))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Rank \(summary.code), \(HunterTitles.title(for: summary.code)), \(levelText), \(status)")
    }

    private var rankText: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text(HunterTitles.title(for: summary.code))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
            Text(levelText)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private var statusText: some View {
        Text(status)
            .font(.caption.weight(.semibold))
            .foregroundStyle(summary.isActive ? tint : AppTheme.textSecondary)
    }
}
