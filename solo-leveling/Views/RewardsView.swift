import SwiftUI
import SwiftData

struct RewardsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \Reward.costTokens) private var rewards: [Reward]

    @State private var redeemedTitle = ""
    @State private var showRedeemedAlert = false

    private var profile: UserProfile? { profiles.first }
    private var activeRewards: [Reward] { rewards.filter(\.isActive) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    tokenHeader
                    LazyVStack(spacing: 14) {
                        ForEach(activeRewards) { reward in
                            RewardCardView(reward: reward, tokenBalance: profile?.bonusTokens ?? 0) {
                                redeem(reward)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Reward Shop")
            .shadowFitBackground()
            .alert("Reward Redeemed", isPresented: $showRedeemedAlert) {
                Button("Done", role: .cancel) {
                    HapticFeedback.strongImpact()
                }
            } message: {
                Text(redeemedTitle)
            }
        }
    }

    private var tokenHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Token Balance")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
                Text("\(profile?.bonusTokens ?? 0)")
                    .font(.largeTitle.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            Spacer()
            Image(systemName: "hexagon.fill")
                .font(.system(size: 44))
                .foregroundStyle(AppTheme.warning)
        }
        .shadowFitCard()
    }

    private func redeem(_ reward: Reward) {
        guard let profile, ProgressionService.redeem(reward, from: profile) else { return }
        modelContext.insert(RewardRedemption(reward: reward, rewardTitle: reward.title, costTokens: reward.costTokens))
        redeemedTitle = reward.title
        showRedeemedAlert = true
    }
}
