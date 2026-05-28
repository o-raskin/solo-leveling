import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query private var profiles: [UserProfile]
    @Query(sort: \WorkoutCompletion.completedAt, order: .reverse) private var completions: [WorkoutCompletion]
    @Query(sort: \RewardRedemption.redeemedAt, order: .reverse) private var redemptions: [RewardRedemption]

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let profile {
                        profileCard(profile)
                    }
                    completionsSection
                    redemptionsSection
                }
                .padding()
            }
            .navigationTitle("Hunter Log")
            .shadowFitBackground()
        }
    }

    private func profileCard(_ profile: UserProfile) -> some View {
        HStack(spacing: 16) {
            LevelBadgeView(level: profile.level)
            VStack(alignment: .leading, spacing: 8) {
                Text(profile.displayName)
                    .font(.title2.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Total XP: \(profile.totalXP)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                Text("Tokens: \(profile.bonusTokens) • Streak: \(profile.streakDays)d")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
        }
        .shadowFitCard()
    }

    private var completionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Completed Quests")
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            if completions.isEmpty {
                EmptyStateView(title: "No Quest History", message: "Completed workouts will appear here.", icon: "list.bullet.clipboard")
            } else {
                ForEach(completions) { completion in
                    timelineRow(
                        icon: "checkmark.seal.fill",
                        title: completion.workoutTitle,
                        subtitle: completion.completedAt.formatted(date: .abbreviated, time: .shortened),
                        trailing: "+\(completion.xpEarned) XP"
                    )
                }
            }
        }
    }

    private var redemptionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Redeemed Rewards")
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            if redemptions.isEmpty {
                EmptyStateView(title: "No Rewards Redeemed", message: "Reward claims will appear in this log.", icon: "gift")
            } else {
                ForEach(redemptions) { redemption in
                    timelineRow(
                        icon: "gift.fill",
                        title: redemption.rewardTitle,
                        subtitle: redemption.redeemedAt.formatted(date: .abbreviated, time: .shortened),
                        trailing: "-\(redemption.costTokens)"
                    )
                }
            }
        }
    }

    private func timelineRow(icon: String, title: String, subtitle: String, trailing: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(AppTheme.cyan)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
            Text(trailing)
                .font(.caption.weight(.black))
                .foregroundStyle(AppTheme.warning)
        }
        .shadowFitCard()
    }
}
