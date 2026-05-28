import Foundation
import SwiftData

@Model
final class RewardRedemption {
    var id: UUID
    var reward: Reward?
    var rewardTitle: String
    var redeemedAt: Date
    var costTokens: Int

    init(
        id: UUID = UUID(),
        reward: Reward? = nil,
        rewardTitle: String,
        redeemedAt: Date = .now,
        costTokens: Int
    ) {
        self.id = id
        self.reward = reward
        self.rewardTitle = rewardTitle
        self.redeemedAt = redeemedAt
        self.costTokens = costTokens
    }
}
