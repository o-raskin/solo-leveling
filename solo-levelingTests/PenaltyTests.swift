@testable import solo_leveling
import Testing

struct PenaltyTests {
    @Test func missedStrengthTrainingAddsPenaltyDebtAndXPpenalty() {
        let profile = UserProfile(currentXP: 50)

        let penalty = ProgressionService.applyPenalty(to: profile, type: "missedStrengthTraining")

        #expect(penalty == -60)
        #expect(profile.penaltyDebt == 1)
        #expect(abs(profile.disciplineModifier - 0.85) < 0.001)
        #expect(profile.currentXP == 0)
    }

    @Test func missedCardioAddsPenaltyDebtAndXPpenalty() {
        let profile = UserProfile(currentXP: 50)

        let penalty = ProgressionService.applyPenalty(to: profile, type: "missedCardioTraining")

        #expect(penalty == -40)
        #expect(profile.penaltyDebt == 1)
        #expect(abs(profile.disciplineModifier - 0.85) < 0.001)
        #expect(profile.currentXP == 10)
    }

    @Test func missedTrainingPenaltyScalesWithLevelRequirement() {
        let strengthProfile = UserProfile(level: 20, currentXP: 500)
        let cardioProfile = UserProfile(level: 20, currentXP: 500)

        let strengthPenalty = ProgressionService.applyPenalty(to: strengthProfile, type: "missedStrengthTraining")
        let cardioPenalty = ProgressionService.applyPenalty(to: cardioProfile, type: "missedCardioTraining")

        #expect(strengthPenalty == -Int((Double(ProgressionService.xpNeeded(for: 20)) * 0.15).rounded()))
        #expect(cardioPenalty == -Int((Double(ProgressionService.xpNeeded(for: 20)) * 0.10).rounded()))
        #expect(abs(strengthProfile.disciplineModifier - 0.85) < 0.001)
        #expect(abs(cardioProfile.disciplineModifier - 0.85) < 0.001)
    }

    @Test func repeatedMissesIncreasePenaltyByDebtSeries() {
        let profile = UserProfile(currentXP: 500)

        let firstPenalty = ProgressionService.applyPenalty(to: profile, type: "missedStrengthTraining")
        let secondPenalty = ProgressionService.applyPenalty(to: profile, type: "missedStrengthTraining")

        #expect(firstPenalty == -60)
        #expect(secondPenalty == -75)
        #expect(profile.penaltyDebt == 2)
    }

    @Test func penaltySeriesMultiplierCapsAtDoublePenalty() {
        #expect(ProgressionService.penaltySeriesMultiplier(forDebt: 0) == 1.0)
        #expect(ProgressionService.penaltySeriesMultiplier(forDebt: 2) == 1.5)
        #expect(ProgressionService.penaltySeriesMultiplier(forDebt: 8) == 2.0)
    }

    @Test func penaltyDebtReducesTrainingXPAndConsumesTokensFirst() {
        let profile = UserProfile(currentXP: 0, penaltyDebt: 1, disciplineModifier: 0.9)

        let settlement = ProgressionService.settleTrainingRewards(for: profile, rawXP: 200, rawTokens: 2, wasPerfectCompletion: true)

        #expect(settlement.finalXP == 180)
        #expect(settlement.debtPaid == 1)
        #expect(settlement.finalTokens == 1)
        #expect(profile.penaltyDebt == 0)
        #expect(profile.rewardTokens == 1)
        #expect(abs(profile.disciplineModifier - 0.95) < 0.001)
    }
}
