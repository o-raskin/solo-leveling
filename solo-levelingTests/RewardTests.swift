import Foundation
@testable import solo_leveling
import Testing

struct RewardTests {
    @Test func rewardRedemptionSubtractsTokens() {
        let profile = UserProfile(rewardTokens: 5)
        let reward = Reward(title: "Coffee Shop Session", description: "Cafe", costTokens: 3, category: "Lifestyle")

        let redeemed = ProgressionService.redeem(reward, from: profile)

        #expect(redeemed == true)
        #expect(profile.rewardTokens == 2)
    }

    @Test func tokenLedgerFiltersZeroTokenLogsAndSortsNewestFirst() {
        let olderDate = Date(timeIntervalSince1970: 1_720_000_000)
        let newerDate = olderDate.addingTimeInterval(3600)
        let logs = [
            ActivityLog(date: olderDate, type: ActivityLogType.trainingCompleted.rawValue, title: "Training 1", tokenDelta: 1, createdAt: olderDate),
            ActivityLog(date: newerDate, type: ActivityLogType.rewardRedeemed.rawValue, title: "Coffee", tokenDelta: -3, createdAt: newerDate),
            ActivityLog(date: newerDate.addingTimeInterval(60), type: ActivityLogType.restDay.rawValue, title: "Rest Day", tokenDelta: 0),
        ]

        let entries = RewardTokenLedgerService.entries(from: logs)

        #expect(entries.map(\.title) == ["Coffee", "Training 1"])
        #expect(entries.map(\.tokenDelta) == [-3, 1])
    }

    @Test func tokenLedgerKeepsRevertedAndRollbackEventsVisible() {
        let redeemedDate = Date(timeIntervalSince1970: 1_720_000_000)
        let rollbackDate = redeemedDate.addingTimeInterval(3600)
        let logs = [
            ActivityLog(
                date: redeemedDate,
                type: ActivityLogType.rewardRedeemed.rawValue,
                title: "Coffee",
                sourceType: ActivitySourceType.reward.rawValue,
                isReverted: true,
                tokenDelta: -3,
                createdAt: redeemedDate
            ),
            ActivityLog(
                date: rollbackDate,
                type: ActivityLogType.ledgerRolledBack.rawValue,
                title: "Coffee",
                sourceType: ActivitySourceType.reward.rawValue,
                tokenDelta: 3,
                createdAt: rollbackDate
            ),
        ]

        let entries = RewardTokenLedgerService.entries(from: logs)

        #expect(entries.count == 2)
        #expect(entries[0].type == ActivityLogType.ledgerRolledBack.rawValue)
        #expect(entries[0].tokenDelta == 3)
        #expect(entries[1].isReverted)
        #expect(entries[1].tokenDelta == -3)
    }
}
