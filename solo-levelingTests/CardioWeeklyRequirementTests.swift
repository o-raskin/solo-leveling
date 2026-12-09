import Foundation
@testable import solo_leveling
import Testing

struct CardioWeeklyRequirementTests {
    @Test func weeklyCardioRequirementCompletesAfterTwoCountedSessions() {
        let now = Date.now
        let sessions = [
            CardioSession(completedAt: now, cardioType: "running", durationMinutes: 30, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true),
            CardioSession(completedAt: now, cardioType: "cycling", durationMinutes: 25, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true),
        ]

        #expect(ProgressionService.weeklyCardioRequirementComplete(from: sessions, date: now) == true)
    }

    @Test func oneCardioSessionDoesNotCompleteWeeklyRequirement() {
        let now = Date.now
        let sessions = [CardioSession(completedAt: now, cardioType: "running", durationMinutes: 30, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true)]

        #expect(ProgressionService.weeklyCardioRequirementComplete(from: sessions, date: now) == false)
    }

    @Test func revertedCardioDoesNotCountTowardWeeklyRequirement() {
        let now = Date.now
        let sessions = [
            CardioSession(completedAt: now, cardioType: "running", durationMinutes: 30, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true),
            CardioSession(completedAt: now, cardioType: "hiking", durationMinutes: 60, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true, isReverted: true),
        ]

        #expect(ProgressionService.weeklyCardioSessions(from: sessions, date: now).count == 1)
        #expect(ProgressionService.weeklyCardioRequirementComplete(from: sessions, date: now) == false)
    }

    @Test func weeklyQualificationPreservesLegacySessionsButExcludesShortV2Sessions() {
        let now = Date.now
        let legacy = CardioSession(completedAt: now, cardioType: "running", durationMinutes: 10, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true)
        let shortV2 = CardioSession(completedAt: now, cardioType: "treadmill", durationMinutes: 10, xpEarned: 0, progressionBonusXPEarned: 0, masteryXPEarned: 7, scoringVersion: 2, countedTowardMandatoryWeeklyTarget: false)

        #expect(ProgressionService.weeklyQualifyingCardioCount(from: [legacy, shortV2], date: now) == 1)
    }

    @Test func thirdCardioSessionGivesSmallOptionalBonus() {
        let progress = CardioProgress(cardioType: "running", bestDistanceKm: 5, bestDurationMinutes: 30, bestAverageSpeedKmh: 10, bestPaceSecondsPerKm: 360, completionsCount: 2)
        let input = CardioScoringInput(cardioType: "running", durationMinutes: 25, distanceKm: 4, averageSpeedKmh: 9.6, paceSecondsPerKm: 375, totalAscentMeters: nil, perceivedEffortRPE: 7)
        let result = ProgressionService.evaluateCardioSession(progress: progress, previousWeeklySessions: 2, input: input)

        #expect(result.sessionXP == 101)
        #expect(result.progressionBonusXP == 0)
        #expect(result.countedTowardMandatoryWeeklyTarget == false)
    }

    @Test func fourthCardioSessionKeepsLoadXPWithoutWeeklyBonus() {
        let progress = CardioProgress(cardioType: "running", bestDistanceKm: 5, bestDurationMinutes: 30, bestAverageSpeedKmh: 10, bestPaceSecondsPerKm: 360, completionsCount: 3)
        let input = CardioScoringInput(cardioType: "running", durationMinutes: 25, distanceKm: 4, averageSpeedKmh: 9.6, paceSecondsPerKm: 375, totalAscentMeters: nil, perceivedEffortRPE: 7)
        let result = ProgressionService.evaluateCardioSession(progress: progress, previousWeeklySessions: 3, input: input)

        #expect(result.sessionXP == 76)
        #expect(result.progressionBonusXP == 0)
        #expect(result.tokenReward == 0)
    }
}
