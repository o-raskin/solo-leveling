import SwiftUI

struct RewardCardView: View {
    let reward: Reward
    let tokenBalance: Int
    let redeemAction: () -> Void

    private var canRedeem: Bool { tokenBalance >= reward.costTokens }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(reward.title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(reward.rewardDescription)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text(reward.category)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.cyan)
            }

            HStack {
                Label("\(reward.costTokens) Tokens", systemImage: "hexagon.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.warning)
                Spacer()
                Button {
                    HapticFeedback.strongImpact()
                    redeemAction()
                } label: {
                    Label("Redeem", systemImage: "sparkles")
                        .font(.caption.weight(.black))
                }
                .buttonStyle(.borderedProminent)
                .tint(canRedeem ? AppTheme.purple : .gray)
                .redeemButtonShimmer(active: canRedeem)
                .disabled(!canRedeem)
            }
        }
        .shadowFitCard()
        .redeemableRewardGlow(active: canRedeem)
        .opacity(reward.isActive ? 1 : 0.45)
    }
}
