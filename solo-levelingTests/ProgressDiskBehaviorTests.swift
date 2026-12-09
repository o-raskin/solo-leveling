import Foundation
@testable import solo_leveling
import SwiftData
import Testing

@MainActor
struct ProgressDiskBehaviorTests {
    @Test func backupFileRestoresSavedProgressAndCanBeImportedAgain() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let sourceURL = directory.appendingPathComponent("original.store")
        let restoredURL = directory.appendingPathComponent("restored.store")
        let backupURL = directory.appendingPathComponent("progress.json")
        let questID = try writeBackup(from: sourceURL, to: backupURL)

        do {
            let container = try diskContainer(at: restoredURL)
            let context = container.mainContext
            SeedDataService.seedIfNeeded(modelContext: context)
            let data = try Data(contentsOf: backupURL)
            let backup = try ProgressExportService.payload(from: data)
            _ = try ProgressExportService.applyImportedProgress(backup, modelContext: context)
            _ = try ProgressExportService.applyImportedProgress(backup, modelContext: context)
        }

        let reopened = try diskContainer(at: restoredURL)
        let context = reopened.mainContext
        let profile = try #require(context.fetch(FetchDescriptor<UserProfile>()).first)
        let completions = try context.fetch(FetchDescriptor<DailyQuestCompletion>())
        #expect(profile.totalXP == 10)
        #expect(completions.count == 1)
        #expect(completions.first?.id == questID)
        #expect(completions.first?.dailyQuest?.title == "Drink 2L water")
    }

    @Test func resetClearsPersistedActivityAndDraftButKeepsTheTrainingCatalog() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appendingPathComponent("original.store")
        let suiteName = "ProgressResetTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let draftID = UUID()
        TrainingDraftStore.save([UUID(): ExerciseExecutionState(completedSets: 1)], for: draftID, defaults: defaults)
        TrainingDraftStore.markSessionStarted(for: draftID, defaults: defaults)

        let catalogCounts: [String: Int]
        do {
            let container = try diskContainer(at: storeURL)
            let context = container.mainContext
            SeedDataService.seedIfNeeded(modelContext: context)
            let profile = try #require(context.fetch(FetchDescriptor<UserProfile>()).first)
            profile.totalXP = 100
            profile.currentXP = 42
            profile.rewardTokens = 4
            profile.penaltyDebt = 2
            profile.currentTrainingIndex = 2
            let plan = try #require(context.fetch(FetchDescriptor<TrainingProtocol>()).first)
            let completion = TrainingCompletion(
                trainingProtocol: plan, totalXPEarned: 100, baseXPEarned: 50, exerciseXPEarned: 50,
                progressionBonusXPEarned: 0, rewardTokensEarned: 1, wasPerfectCompletion: false
            )
            context.insert(completion)
            context.insert(ExerciseSetLog(trainingCompletion: completion, exerciseName: "Squat", setNumber: 1, wasCompleted: true))
            context.insert(CardioSession(
                cardioType: "running", durationMinutes: 30, xpEarned: 50, progressionBonusXPEarned: 0,
                countedTowardMandatoryWeeklyTarget: true
            ))
            context.insert(CardioProgress(cardioType: "running"))
            context.insert(DailyQuestCompletion(xpEarned: 10, tokenEarned: 0))
            context.insert(PenaltyReport(reason: "Missed workout", penaltyType: "missedStrengthTraining", xpPenalty: -20))
            context.insert(RewardRedemption(rewardTitle: "Coffee", costTokens: 3))
            context.insert(ExerciseProgress(exerciseName: "Squat"))
            context.insert(FoodEntry(title: "Lunch", calories: 500, protein: 30, fat: 20, carbs: 50))
            context.insert(ActivityLog(type: ActivityLogType.restDay.rawValue, title: "Rest day"))
            try context.save()
            catalogCounts = try ShadowFitTestSupport.seedCounts(in: context)

            try ProgressResetService.reset(modelContext: context, draftDefaults: defaults)
        }

        let reopened = try diskContainer(at: storeURL)
        let context = reopened.mainContext
        let profile = try #require(context.fetch(FetchDescriptor<UserProfile>()).first)
        #expect(profile.level == 1 && profile.rankCode == "E")
        #expect(profile.totalXP == 0 && profile.currentXP == 0 && profile.rewardTokens == 0)
        #expect(profile.currentTrainingIndex == 1 && profile.penaltyDebt == 0 && profile.disciplineModifier == 1)
        #expect(try ShadowFitTestSupport.seedCounts(in: context) == catalogCounts)
        #expect(try context.fetchCount(FetchDescriptor<TrainingCompletion>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseSetLog>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<CardioSession>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<CardioProgress>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<DailyQuestCompletion>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<PenaltyReport>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<RewardRedemption>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseProgress>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<FoodEntry>()) == 0)
        #expect(try context.fetch(FetchDescriptor<ActivityLog>()).map(\.type) == [ActivityLogType.progressReset.rawValue])
        #expect(TrainingDraftStore.load(for: draftID, defaults: defaults) == nil)
        #expect(TrainingDraftStore.sessionStartDate(for: draftID, defaults: defaults) == nil)
    }

    private func writeBackup(from storeURL: URL, to backupURL: URL) throws -> UUID {
        let store = try diskContainer(at: storeURL)
        let context = store.mainContext
        SeedDataService.seedIfNeeded(modelContext: context)
        let profile = try #require(context.fetch(FetchDescriptor<UserProfile>()).first)
        let quest = try #require(context.fetch(FetchDescriptor<DailyQuest>()).first { $0.title == "Drink 2L water" })
        _ = try #require(DailyQuestService.complete(quest, profile: profile, completions: [], modelContext: context))
        let completion = try #require(context.fetch(FetchDescriptor<DailyQuestCompletion>()).first)
        let document = try ProgressExportService.document(modelContext: context)
        try document.data.write(to: backupURL, options: .atomic)
        return completion.id
    }

    private func diskContainer(at url: URL) throws -> ModelContainer {
        let schema = ShadowFitModelContainerFactory.schema
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    private func temporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
