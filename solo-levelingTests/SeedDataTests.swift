import SwiftData
import Testing
@testable import solo_leveling

struct SeedDataTests {
    @Test
    @MainActor
    func modelContainerFactoryBuildsInMemoryProductionSchema() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext

        context.insert(UserProfile(displayName: "Schema Probe"))
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 1)
    }

    @Test
    @MainActor
    func seedDataServiceIsIdempotentForCoreCatalogs() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext

        SeedDataService.seedIfNeeded(modelContext: context)
        try context.save()
        let initialCounts = try ShadowFitTestSupport.seedCounts(in: context)

        SeedDataService.seedIfNeeded(modelContext: context)
        try context.save()
        let repeatedCounts = try ShadowFitTestSupport.seedCounts(in: context)

        #expect(repeatedCounts == initialCounts)
        #expect(repeatedCounts["profiles"] == 1)
        #expect(repeatedCounts["nutritionGoals"] == 1)
        #expect(repeatedCounts["trainingProtocols"] == 11)
        #expect(repeatedCounts["cardioProtocols"] == 1)
        #expect(repeatedCounts["dailyQuests"] == 12)
        #expect(repeatedCounts["rewards"] == 5)
    }

    @Test
    @MainActor
    func seedDataServiceNormalizesLegacyExerciseNames() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let training = TrainingProtocol(title: "Legacy", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 80)
        let exercise = TrainingExercise(
            trainingProtocol: training,
            name: "RDL",
            orderIndex: 1,
            plannedWeightText: "30",
            plannedSets: 3,
            plannedRPE: 8,
            progressionType: "weighted"
        )
        let progress = ExerciseProgress(exerciseName: "Kopenhagen adduction")
        let completion = TrainingCompletion(
            trainingProtocol: training,
            totalXPEarned: 0,
            baseXPEarned: 0,
            exerciseXPEarned: 0,
            progressionBonusXPEarned: 0,
            rewardTokensEarned: 0,
            wasPerfectCompletion: false
        )
        let setLog = ExerciseSetLog(
            trainingCompletion: completion,
            exerciseName: "Cable row with semi wide handle",
            setNumber: 1,
            wasCompleted: true
        )

        context.insert(training)
        context.insert(exercise)
        context.insert(progress)
        context.insert(completion)
        context.insert(setLog)
        SeedDataService.seedIfNeeded(modelContext: context)
        try context.save()

        #expect(exercise.name == "Romanian deadlift")
        #expect(progress.exerciseName == "Copenhagen adduction")
        #expect(setLog.exerciseName == "Cable row with semi-wide handle")
    }
}
