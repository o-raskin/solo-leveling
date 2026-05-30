import Foundation
import Testing
@testable import solo_leveling

struct solo_levelingTests {
    @Test func levelUpLogicUsesModerateRPGCurve() {
        let profile = UserProfile()

        ProgressionService.addXP(to: profile, xp: 650)

        #expect(ProgressionService.xpNeeded(for: 1) == 120)
        #expect(profile.level == 3)
        #expect(profile.currentXP == 264)
        #expect(profile.rankCode == "E")
    }

    @Test func userRankMappingUsesConfiguredBands() {
        #expect(ProgressionService.rankCode(for: 1) == "E")
        #expect(ProgressionService.rankCode(for: 10) == "D")
        #expect(ProgressionService.rankCode(for: 20) == "C")
        #expect(ProgressionService.rankCode(for: 35) == "B")
        #expect(ProgressionService.rankCode(for: 50) == "A")
        #expect(ProgressionService.rankCode(for: 75) == "S")
    }

    @Test func exerciseRankMappingUsesMasteryXP() {
        #expect(ProgressionService.masteryRank(for: 0) == "E")
        #expect(ProgressionService.masteryRank(for: 100) == "D")
        #expect(ProgressionService.masteryRank(for: 250) == "C")
        #expect(ProgressionService.masteryRank(for: 500) == "B")
        #expect(ProgressionService.masteryRank(for: 900) == "A")
        #expect(ProgressionService.masteryRank(for: 1500) == "S")
    }

    @Test func exerciseProgressDetectsWeightRepsAndVolumePRs() {
        let progress = ExerciseProgress(exerciseName: "Back squat", bestWeightValue: 30, bestReps: 8, bestVolume: 720, completionsCount: 1)

        let result = ProgressionService.applyExerciseLog(progress: progress, input: ExerciseLogInput(weight: 35, reps: 10, durationSeconds: nil, sets: 3))

        #expect(result.bonusXP >= 45)
        #expect(progress.bestWeightValue == 35)
        #expect(progress.bestReps == 10)
        #expect(progress.bestVolume == 1050)
    }

    @Test func cardioCalculatesSpeedAndPace() throws {
        let speed = try #require(ProgressionService.cardioSpeed(distanceKm: 5, durationMinutes: 30))
        let pace = try #require(ProgressionService.cardioPaceSecondsPerKm(distanceKm: 5, durationMinutes: 30))

        #expect(abs(speed - 10) < 0.001)
        #expect(pace == 360)
    }

    @Test func weeklyCardioRequirementCompletesAfterTwoCountedSessions() {
        let now = Date.now
        let sessions = [
            CardioSession(completedAt: now, cardioType: "running", durationMinutes: 30, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true),
            CardioSession(completedAt: now, cardioType: "cycling", durationMinutes: 25, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true)
        ]

        #expect(ProgressionService.weeklyCardioRequirementComplete(from: sessions, date: now) == true)
    }

    @Test func oneCardioSessionDoesNotCompleteWeeklyRequirement() {
        let now = Date.now
        let sessions = [CardioSession(completedAt: now, cardioType: "running", durationMinutes: 30, xpEarned: 50, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true)]

        #expect(ProgressionService.weeklyCardioRequirementComplete(from: sessions, date: now) == false)
    }

    @Test func thirdCardioSessionGivesSmallOptionalBonus() {
        let progress = CardioProgress(cardioType: "running", bestDistanceKm: 5, bestDurationMinutes: 30, bestAverageSpeedKmh: 10, bestPaceSecondsPerKm: 360, completionsCount: 2)

        let result = ProgressionService.evaluateCardioSession(progress: progress, previousWeeklySessions: 2, durationMinutes: 25, distanceKm: 4, averageSpeedKmh: 9.6, paceSecondsPerKm: 375)

        #expect(result.sessionXP == 20)
        #expect(result.countedTowardMandatoryWeeklyTarget == false)
    }

    @Test func fourthCardioSessionGivesNoWeeklyBonusByDefault() {
        let progress = CardioProgress(cardioType: "running", bestDistanceKm: 5, bestDurationMinutes: 30, bestAverageSpeedKmh: 10, bestPaceSecondsPerKm: 360, completionsCount: 3)

        let result = ProgressionService.evaluateCardioSession(progress: progress, previousWeeklySessions: 3, durationMinutes: 25, distanceKm: 4, averageSpeedKmh: 9.6, paceSecondsPerKm: 375)

        #expect(result.sessionXP == 0)
        #expect(result.tokenReward == 0)
    }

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

    @Test func optionalDailyQuestRewardsDoNotChangeTrainingIndex() {
        let profile = UserProfile(currentTrainingIndex: 3)
        let quest = DailyQuest(title: "Drink 2L water", description: "Hydration", category: "hydration", xpReward: 10, tokenReward: 0)

        ProgressionService.addXP(to: profile, xp: quest.xpReward, tokens: quest.tokenReward)

        #expect(profile.currentTrainingIndex == 3)
        #expect(profile.currentXP == 10)
    }

    @Test func dailyQuestXPCapLimitsOptionalProgression() {
        let quest = DailyQuest(title: "Sleep 8 hours", description: "Recovery", category: "sleep", xpReward: 15, tokenReward: 0)
        let completions = [
            DailyQuestCompletion(dailyQuest: quest, xpEarned: 60, tokenEarned: 0),
            DailyQuestCompletion(dailyQuest: quest, xpEarned: 15, tokenEarned: 0)
        ]

        let available = ProgressionService.availableDailyQuestXP(existingQuestCompletions: completions, requestedXP: 20)

        #expect(available == 5)
    }

    @Test func exerciseScoringCapsExtraSetsAndUsesProgressionBonuses() {
        let protocolModel = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 100)
        let exercise = TrainingExercise(trainingProtocol: protocolModel, name: "Chest press on machine", orderIndex: 1, plannedWeightText: "30", plannedWeightValue: 30, plannedRepsText: "8-10", plannedRepsMin: 8, plannedRepsMax: 10, plannedSets: 3, plannedRPE: 9, progressionType: "machine")
        let progress = ExerciseProgress(exerciseName: exercise.name, bestWeightValue: 30, bestReps: 10, bestVolume: 900)

        let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: 3, extraSets: 4, weight: 33, reps: 10, durationSeconds: nil, didIncreaseWeight: true, totalVolume: 990)

        #expect(result.multiplier == 1.0)
        #expect(result.xp >= 100)
        #expect(progress.suggestedNextWeightValue != nil)
        #expect(progress.bestVolume == 990)
    }

    @Test func bodyweightScoringUsesTotalRepsAsVolume() {
        let protocolModel = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 100)
        let exercise = TrainingExercise(trainingProtocol: protocolModel, name: "Push-up", orderIndex: 1, plannedWeightText: "bodyweight", plannedRepsText: "8-10", plannedRepsMin: 8, plannedRepsMax: 10, plannedSets: 3, plannedRPE: 8, progressionType: "bodyweight")
        let progress = ExerciseProgress(exerciseName: exercise.name, bestReps: 10, bestVolume: 30)

        let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: 3, extraSets: 0, weight: nil, reps: 12, durationSeconds: nil, didIncreaseWeight: false, totalVolume: 36)

        #expect(result.messages.contains("New reps PR"))
        #expect(result.messages.contains("New volume PR"))
        #expect(progress.bestVolume == 36)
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

    @Test func setActionModeSwitchesAfterPlannedSets() {
        #expect(ProgressionService.actionMode(completedSets: 0, plannedSets: 3) == "planned")
        #expect(ProgressionService.actionMode(completedSets: 2, plannedSets: 3) == "planned")
        #expect(ProgressionService.actionMode(completedSets: 3, plannedSets: 3) == "extra")
    }

    @Test func trainingOrderAdvancesAndCycles() {
        #expect(ProgressionService.nextTrainingIndex(after: 1) == 2)
        #expect(ProgressionService.nextTrainingIndex(after: 10) == 11)
        #expect(ProgressionService.nextTrainingIndex(after: 11) == 1)
    }

    @Test func rewardRedemptionSubtractsTokens() {
        let profile = UserProfile(rewardTokens: 5)
        let reward = Reward(title: "Coffee Shop Session", description: "Cafe", costTokens: 3, category: "Lifestyle")

        let redeemed = ProgressionService.redeem(reward, from: profile)

        #expect(redeemed == true)
        #expect(profile.rewardTokens == 2)
    }

    @Test func exportPayloadEncodesWithoutCrashing() throws {
        let profile = UserProfile(level: 3, currentXP: 20, totalXP: 500, rewardTokens: 2)
        let exercise = ExerciseProgress(exerciseName: "Back squat", exerciseXP: 120, bestWeightValue: 35, bestReps: 10)
        let cardio = CardioProgress(cardioType: "running", cardioXP: 80, bestDistanceKm: 5, completionsCount: 2)
        let log = ActivityLog(type: "trainingCompleted", title: "Training 1", xpDelta: 200, tokenDelta: 1)

        let document = try ProgressExportService.document(profile: profile, exercises: [exercise], cardio: [cardio], activities: [log])

        #expect(document.data.isEmpty == false)
    }
}
