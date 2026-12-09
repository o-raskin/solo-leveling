import Foundation
@testable import solo_leveling
import SwiftData
import Testing

struct CardioScoringTests {
    @Test func legacyCardioReplayPreservesStoredRewards() {
        let session = CardioSession(
            completedAt: .now,
            cardioType: "running",
            durationMinutes: 10,
            distanceKm: 2,
            xpEarned: 50,
            progressionBonusXPEarned: 20,
            countedTowardMandatoryWeeklyTarget: true
        )
        let progress = CardioProgress(cardioType: "running")

        let tokenReward = ProgressionService.applyLegacyCardioSessionToProgress(
            session,
            progress: progress,
            previousWeeklySessions: 1
        )

        #expect(progress.cardioXP == 70)
        #expect(progress.completionsCount == 1)
        #expect(tokenReward == 1)
    }

    @Test func runningSessionUsesLoadForRankAndMasteryXP() {
        let running = CardioProgress(cardioType: "running")
        let input = CardioScoringInput(cardioType: "running", durationMinutes: 30, distanceKm: 5, averageSpeedKmh: 10, paceSecondsPerKm: 360, calories: 300, totalAscentMeters: nil, perceivedEffortRPE: 7)

        let result = ProgressionService.evaluateCardioSession(progress: running, previousWeeklySessions: 0, input: input)

        #expect(result.sessionXP == 165)
        #expect(result.progressionBonusXP == 0)
        #expect(result.masteryXP == 68)
        #expect(result.masteryProgressionXP == 0)
        #expect(running.cardioXP == 68)
    }

    @Test func hikingMaintainsAscentAndEffortProgress() {
        let hiking = CardioProgress(cardioType: "hiking")
        let input = CardioScoringInput(cardioType: "hiking", durationMinutes: 90, distanceKm: 8, averageSpeedKmh: 5.33, paceSecondsPerKm: 675, totalAscentMeters: 500, perceivedEffortRPE: 7)
        let result = ProgressionService.evaluateCardioSession(progress: hiking, previousWeeklySessions: 0, input: input)

        #expect(result.sessionXP == 185)
        #expect(result.masteryXP == 81)
        #expect(hiking.cardioType == "hiking")
        #expect(hiking.bestDistanceKm == 8)
        #expect(hiking.bestDurationMinutes == 90)
        #expect(hiking.bestAscentMeters == 500)
        #expect(hiking.bestEffortDistanceKm == 13)
        #expect(hiking.completionsCount == 1)
    }

    @Test func ellipticalMasteryUsesDurationAndRPE() {
        let elliptical = CardioProgress(cardioType: "elliptical")
        let input = CardioScoringInput(cardioType: "elliptical", durationMinutes: 30, distanceKm: nil, averageSpeedKmh: nil, paceSecondsPerKm: nil, totalAscentMeters: nil, perceivedEffortRPE: 7)

        let result = ProgressionService.evaluateCardioSession(progress: elliptical, previousWeeklySessions: 0, input: input)

        #expect(result.sessionXP == 139)
        #expect(result.masteryXP == 51)
    }

    @Test func shortCardioEarnsReducedMasteryWithoutWeeklyCredit() {
        let running = CardioProgress(cardioType: "running")
        let input = CardioScoringInput(cardioType: "running", durationMinutes: 10, distanceKm: 2, averageSpeedKmh: 12, paceSecondsPerKm: 300, totalAscentMeters: nil, perceivedEffortRPE: 8)

        let result = ProgressionService.evaluateCardioSession(progress: running, previousWeeklySessions: 0, input: input)

        #expect(result.sessionXP == 15)
        #expect(result.progressionBonusXP == 0)
        #expect(result.masteryXP == 15)
        #expect(!result.countedTowardMandatoryWeeklyTarget)
        #expect(running.bestDistanceKm == 2)
    }

    @Test func cardioPersonalRecordBonusRequiresMeaningfulImprovement() {
        let running = CardioProgress(cardioType: "running", bestDistanceKm: 5, bestDurationMinutes: 30, bestAverageSpeedKmh: 10, bestPaceSecondsPerKm: 360, completionsCount: 1)
        let input = CardioScoringInput(cardioType: "running", durationMinutes: 30, distanceKm: 5.2, averageSpeedKmh: 10.4, paceSecondsPerKm: 350, totalAscentMeters: nil, perceivedEffortRPE: 7)

        let result = ProgressionService.evaluateCardioSession(progress: running, previousWeeklySessions: 0, input: input)

        #expect(result.sessionXP == 152)
        #expect(result.progressionBonusXP == 35)
        #expect(result.masteryProgressionXP == 35)
        #expect(result.masteryXP == 95)
    }

    @Test func secondWeeklyCardioCompletesTargetAndRewardsToken() {
        let running = CardioProgress(cardioType: "running")
        let input = CardioScoringInput(cardioType: "running", durationMinutes: 30, distanceKm: 5, averageSpeedKmh: 10, paceSecondsPerKm: 360, calories: 300, totalAscentMeters: nil, perceivedEffortRPE: 7)

        let result = ProgressionService.evaluateCardioSession(progress: running, previousWeeklySessions: 1, input: input)

        #expect(result.sessionXP == 165)
        #expect(result.progressionBonusXP == 40)
        #expect(result.tokenReward == 1)
        #expect(result.countedTowardMandatoryWeeklyTarget)
    }

    @Test func runningAndTreadmillKeepSeparateMastery() {
        let running = CardioProgress(cardioType: "running")
        let treadmill = CardioProgress(cardioType: "treadmill")
        let runningInput = CardioScoringInput(cardioType: "running", durationMinutes: 30, distanceKm: 5, averageSpeedKmh: 10, paceSecondsPerKm: 360, totalAscentMeters: nil, perceivedEffortRPE: 7)
        let treadmillInput = CardioScoringInput(cardioType: "treadmill", durationMinutes: 20, distanceKm: 3, averageSpeedKmh: 9, paceSecondsPerKm: 400, totalAscentMeters: nil, perceivedEffortRPE: 7)

        _ = ProgressionService.evaluateCardioSession(progress: running, previousWeeklySessions: 0, input: runningInput)
        _ = ProgressionService.evaluateCardioSession(progress: treadmill, previousWeeklySessions: 1, input: treadmillInput)

        #expect(running.cardioXP == 59)
        #expect(treadmill.cardioXP == 40)
    }

    @MainActor
    @Test func recalculationPreservesLegacyCardioSettlementAndVersion() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile()
        let progress = CardioProgress(cardioType: "running")
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let firstSession = CardioSession(
            completedAt: start,
            cardioType: "running",
            durationMinutes: 30,
            distanceKm: 5,
            calories: 300,
            perceivedEffortRPE: 7,
            xpEarned: 50,
            progressionBonusXPEarned: 0,
            masteryXPEarned: 38,
            scoringVersion: 2,
            countedTowardMandatoryWeeklyTarget: true
        )
        let secondSession = CardioSession(
            completedAt: start.addingTimeInterval(3600),
            cardioType: "running",
            durationMinutes: 30,
            distanceKm: 5,
            calories: 300,
            perceivedEffortRPE: 7,
            xpEarned: 50,
            progressionBonusXPEarned: 0,
            masteryXPEarned: 38,
            scoringVersion: 1,
            countedTowardMandatoryWeeklyTarget: true
        )
        let revertedSession = CardioSession(
            completedAt: start.addingTimeInterval(7200),
            cardioType: "running",
            durationMinutes: 90,
            distanceKm: 20,
            xpEarned: 999,
            progressionBonusXPEarned: 999,
            countedTowardMandatoryWeeklyTarget: true,
            isReverted: true
        )
        let firstLog = ActivityLog(type: "cardioCompleted", title: "Cardio logged", sourceType: "cardio", sourceID: firstSession.id.uuidString, xpDelta: 50, tokenDelta: 0)
        let secondLog = ActivityLog(type: "cardioCompleted", title: "Cardio logged", sourceType: "cardio", sourceID: secondSession.id.uuidString, xpDelta: 50, tokenDelta: 1)
        context.insert(profile)
        context.insert(progress)
        context.insert(firstSession)
        context.insert(secondSession)
        context.insert(revertedSession)
        context.insert(firstLog)
        context.insert(secondLog)

        let summary = try ProfileReconciliationService.recalculateLedger(modelContext: context)

        #expect(summary.newTotalXP == 215)
        #expect(profile.totalXP == 215)
        #expect(profile.rewardTokens == 1)
        #expect(progress.cardioXP == 118)
        #expect(firstSession.xpEarned == 165)
        #expect(firstSession.progressionBonusXPEarned == 0)
        #expect(firstSession.masteryXPEarned == 68)
        #expect(firstSession.scoringVersion == ProgressionService.currentCardioScoringVersion)
        #expect(secondSession.xpEarned == 50)
        #expect(secondSession.progressionBonusXPEarned == 0)
        #expect(secondSession.masteryXPEarned == 38)
        #expect(secondSession.scoringVersion == 1)
        #expect(revertedSession.xpEarned == 999)
        #expect(firstLog.xpDelta == 165)
        #expect(firstLog.tokenDelta == 0)
        #expect(secondLog.xpDelta == 50)
        #expect(secondLog.tokenDelta == 1)

        let secondPass = try ProfileReconciliationService.recalculateLedger(modelContext: context)

        #expect(secondPass.xpDelta == 0)
        #expect(profile.totalXP == 215)
    }
}
