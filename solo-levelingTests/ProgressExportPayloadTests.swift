import Foundation
@testable import solo_leveling
import SwiftData
import Testing

struct ProgressExportPayloadTests {
    @Test
    @MainActor
    func exportPayloadEncodesWithoutCrashing() throws {
        let profile = UserProfile(level: 3, currentXP: 20, totalXP: 500, rewardTokens: 2)
        let exercise = ExerciseProgress(exerciseName: "Back squat", exerciseXP: 120, bestWeightValue: 35, bestReps: 10)
        let cardio = CardioProgress(cardioType: "running", cardioXP: 80, bestDistanceKm: 5, completionsCount: 2)
        let log = ActivityLog(type: "trainingCompleted", title: "Training 1", xpDelta: 200, tokenDelta: 1)

        let document = try ProgressExportService.document(profile: profile, exercises: [exercise], cardio: [cardio], activities: [log])

        #expect(document.data.isEmpty == false)
    }

    @Test
    @MainActor
    func fullExportPayloadIncludesReplayRecordsAndNutritionState() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let training = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 80)
        let completion = TrainingCompletion(
            trainingProtocol: training,
            totalXPEarned: 120,
            baseXPEarned: 80,
            exerciseXPEarned: 30,
            progressionBonusXPEarned: 10,
            rewardTokensEarned: 1,
            wasPerfectCompletion: true
        )
        let setLog = ExerciseSetLog(
            trainingCompletion: completion,
            exerciseName: "Back squat",
            setNumber: 1,
            actualWeightValue: 42.5,
            actualWeightText: "42.5 kg",
            actualReps: 10,
            wasCompleted: true,
            causedWeightIncrease: true,
            pointsEarned: 1,
            xpEarned: 20
        )
        let exerciseProgress = ExerciseProgress(
            exerciseName: "Back squat",
            exerciseXP: 90,
            lastCompletedSets: 3,
            bestCompletedSets: 3,
            completionsCount: 2,
            lastCompletedAt: .now
        )
        let cardioProgress = CardioProgress(
            cardioType: "hiking",
            cardioXP: 70,
            bestDistanceKm: 8,
            bestAscentMeters: 400,
            bestWeeklySessions: 4,
            completionsCount: 2,
            lastCompletedAt: .now
        )
        let cardioSession = CardioSession(
            cardioType: "hiking",
            durationMinutes: 90,
            distanceKm: 8,
            totalAscentMeters: 400,
            xpEarned: 50,
            progressionBonusXPEarned: 10,
            masteryXPEarned: 55,
            scoringVersion: 2,
            countedTowardMandatoryWeeklyTarget: true
        )
        let quest = DailyQuest(title: "Sleep 8h", description: "Recovery", category: "recovery", xpReward: 20, tokenReward: 0)
        let questCompletion = DailyQuestCompletion(dailyQuest: quest, actualValue: 8, xpEarned: 20, tokenEarned: 0)
        let penalty = PenaltyReport(reason: "Missed strength", penaltyType: "missedStrengthTraining", xpPenalty: -60)
        let rewardRedemption = RewardRedemption(rewardTitle: "Coffee", costTokens: 2)
        let foodEntry = FoodEntry(title: "Dinner", calories: 650, protein: 45, fat: 20, carbs: 70)
        let nutritionGoal = NutritionGoal(dailyCalories: 2400, dailyProtein: 170, dailyFat: 80, dailyCarbs: 260)
        let activityLog = ActivityLog(type: "trainingCompleted", title: "Training 1", xpDelta: 120, tokenDelta: 1)

        context.insert(UserProfile(level: 4, currentXP: 30, totalXP: 720, rewardTokens: 3, disciplineModifier: 0.8))
        context.insert(training)
        context.insert(completion)
        context.insert(setLog)
        context.insert(exerciseProgress)
        context.insert(cardioProgress)
        context.insert(cardioSession)
        context.insert(quest)
        context.insert(questCompletion)
        context.insert(penalty)
        context.insert(rewardRedemption)
        context.insert(foodEntry)
        context.insert(nutritionGoal)
        context.insert(activityLog)
        try context.save()

        let payload = try ProgressExportService.payload(from: ProgressExportService.data(modelContext: context))

        #expect(payload.exportVersion == ProgressExportService.currentExportVersion)
        #expect(payload.profile?.level == 4)
        #expect(payload.profile?.disciplineModifier == 0.8)
        #expect(payload.exercises.first?.lastCompletedSets == 3)
        #expect(payload.exercises.first?.completionsCount == 2)
        #expect(payload.cardio.first?.cardioType == "hiking")
        #expect(payload.cardio.first?.bestWeeklySessions == 4)
        #expect(payload.cardio.first?.lastCompletedAt != nil)
        #expect(payload.trainingCompletions.count == 1)
        #expect(payload.exerciseSetLogs.count == 1)
        #expect(payload.cardioSessions.count == 1)
        #expect(payload.questCompletions.count == 1)
        #expect(payload.penalties.count == 1)
        #expect(payload.rewardRedemptions.count == 1)
        #expect(payload.foodEntries.count == 1)
        #expect(payload.nutritionGoals.count == 1)
    }
}
