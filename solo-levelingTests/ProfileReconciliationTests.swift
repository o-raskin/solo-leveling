import Foundation
@testable import solo_leveling
import SwiftData
import Testing

struct ProfileReconciliationTests {
    @MainActor
    @Test func rollbackReplayRestoresTrainingIndexAndClearsStaleMastery() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile(totalXP: 250, rewardTokens: 2, currentTrainingIndex: 2)
        let protocolModel = TrainingProtocol(
            title: "Training 1",
            weekNumber: 1,
            trainingNumber: 1,
            orderIndex: 7,
            baseXP: 100
        )
        let exercise = ShadowFitTestSupport.weightedExercise(trainingProtocol: protocolModel)
        let completion = TrainingCompletion(
            trainingProtocol: protocolModel,
            totalXPEarned: 250,
            baseXPEarned: 100,
            exerciseXPEarned: 150,
            progressionBonusXPEarned: 50,
            rewardTokensEarned: 2,
            wasPerfectCompletion: true,
            isReverted: true
        )
        let setLog = ExerciseSetLog(
            trainingCompletion: completion,
            exerciseName: exercise.name,
            setNumber: 1,
            actualWeightValue: 50,
            actualReps: 10,
            wasCompleted: true,
            pointsEarned: 1,
            xpEarned: 150
        )
        let staleProgress = ExerciseProgress(
            exerciseName: exercise.name,
            rankCode: "D",
            exerciseXP: 150,
            bestWeightValue: 50,
            bestReps: 10,
            bestVolume: 500,
            lastCompletedSets: 1,
            bestCompletedSets: 1,
            completionsCount: 1,
            lastCompletedAt: .now
        )
        context.insert(profile)
        context.insert(protocolModel)
        context.insert(exercise)
        context.insert(completion)
        context.insert(setLog)
        context.insert(staleProgress)
        try context.save()

        _ = try ProfileReconciliationService.recalculateLedger(
            modelContext: context,
            recordsAuditEvent: false
        )

        #expect(profile.currentTrainingIndex == 1)
        #expect(profile.totalXP == 0)
        #expect(profile.rewardTokens == 0)
        #expect(staleProgress.rankCode == "E")
        #expect(staleProgress.exerciseXP == 0)
        #expect(staleProgress.bestWeightValue == nil)
        #expect(staleProgress.completionsCount == 0)
        #expect(try context.fetchCount(FetchDescriptor<ActivityLog>()) == 0)
    }

    @MainActor
    @Test func replayCreatesMissingExerciseProgressAndAdvancesTraining() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile()
        let protocolModel = TrainingProtocol(
            title: "Training 1",
            weekNumber: 1,
            trainingNumber: 1,
            orderIndex: 7,
            baseXP: 100
        )
        let exercise = ShadowFitTestSupport.weightedExercise(
            plannedSets: 1,
            trainingProtocol: protocolModel
        )
        let completion = TrainingCompletion(
            trainingProtocol: protocolModel,
            totalXPEarned: 0,
            baseXPEarned: 100,
            exerciseXPEarned: 0,
            progressionBonusXPEarned: 0,
            rewardTokensEarned: 0,
            wasPerfectCompletion: false
        )
        let setLog = ExerciseSetLog(
            trainingCompletion: completion,
            exerciseName: exercise.name,
            setNumber: 1,
            actualWeightValue: 40,
            actualReps: 10,
            wasCompleted: true
        )
        context.insert(profile)
        context.insert(protocolModel)
        context.insert(exercise)
        context.insert(completion)
        context.insert(setLog)
        try context.save()

        _ = try ProfileReconciliationService.recalculateLedger(
            modelContext: context,
            recordsAuditEvent: false
        )

        let progress = try #require(context.fetch(FetchDescriptor<ExerciseProgress>()).first)
        #expect(progress.exerciseName == exercise.name)
        #expect(progress.completionsCount == 1)
        #expect(progress.exerciseXP > 0)
        #expect(profile.currentTrainingIndex == 2)
        #expect(profile.totalXP == completion.totalXPEarned)
    }

    @MainActor
    @Test func replayPreservesStoredQuestAwardsWhenSeedRewardsChange() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile()
        let quest = DailyQuest(
            title: "Hydration",
            description: "Drink water",
            category: "nutrition",
            xpReward: 999,
            tokenReward: 99
        )
        let completion = DailyQuestCompletion(
            dailyQuest: quest,
            xpEarned: 10,
            tokenEarned: 1
        )
        context.insert(profile)
        context.insert(quest)
        context.insert(completion)
        try context.save()

        _ = try ProfileReconciliationService.recalculateLedger(
            modelContext: context,
            recordsAuditEvent: false
        )

        #expect(completion.xpEarned == 10)
        #expect(completion.tokenEarned == 1)
        #expect(profile.totalXP == 10)
        #expect(profile.rewardTokens == 1)
    }

    @MainActor
    @Test func replayInvalidatesScheduledQuestWhenCardioPrerequisiteIsRolledBack() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let profile = UserProfile()
        let protocolModel = TrainingProtocol(
            title: "Training 1",
            weekNumber: 1,
            trainingNumber: 1,
            orderIndex: 1,
            baseXP: 100
        )
        let training = TrainingCompletion(
            trainingProtocol: protocolModel,
            completedAt: date,
            totalXPEarned: 100,
            baseXPEarned: 100,
            exerciseXPEarned: 0,
            progressionBonusXPEarned: 0,
            rewardTokensEarned: 1,
            wasPerfectCompletion: false
        )
        let activeCardio = CardioSession(
            completedAt: date.addingTimeInterval(60),
            cardioType: "running",
            durationMinutes: 20,
            xpEarned: 10,
            progressionBonusXPEarned: 0,
            scoringVersion: 1,
            countedTowardMandatoryWeeklyTarget: true
        )
        let revertedCardio = CardioSession(
            completedAt: date.addingTimeInterval(120),
            cardioType: "running",
            durationMinutes: 20,
            xpEarned: 10,
            progressionBonusXPEarned: 0,
            scoringVersion: 1,
            countedTowardMandatoryWeeklyTarget: true,
            isReverted: true,
            revertedAt: date.addingTimeInterval(180)
        )
        let quest = DailyQuest(
            title: ProgressionService.scheduledMandatoryTrainingQuestTitle,
            description: "Complete the weekly plan",
            category: "training",
            cadence: "weekly",
            xpReward: 50,
            tokenReward: 1,
            isOptional: false
        )
        let questCompletion = DailyQuestCompletion(
            dailyQuest: quest,
            completedAt: date.addingTimeInterval(150),
            xpEarned: 50,
            tokenEarned: 1
        )
        let questLog = ActivityLog(
            date: questCompletion.completedAt,
            type: ActivityLogType.questCompleted.rawValue,
            title: quest.title,
            sourceType: ActivitySourceType.quest.rawValue,
            sourceID: questCompletion.id.uuidString,
            xpDelta: 50,
            tokenDelta: 1
        )
        context.insert(profile)
        context.insert(protocolModel)
        context.insert(training)
        context.insert(activeCardio)
        context.insert(revertedCardio)
        context.insert(quest)
        context.insert(questCompletion)
        context.insert(questLog)
        try context.save()

        let firstReplay = try ProfileReconciliationService.recalculateLedger(
            modelContext: context,
            recordsAuditEvent: false
        )
        let rollbackLogsAfterFirstReplay = try context.fetch(FetchDescriptor<ActivityLog>()).filter {
            $0.type == ActivityLogType.ledgerRolledBack.rawValue
                && $0.sourceID == questCompletion.id.uuidString
        }

        #expect(firstReplay.updatedQuestRecords == 1)
        #expect(questCompletion.isReverted)
        #expect(questLog.isReverted)
        #expect(rollbackLogsAfterFirstReplay.count == 1)
        #expect(profile.totalXP == 110)
        #expect(profile.rewardTokens == 1)

        let secondReplay = try ProfileReconciliationService.recalculateLedger(
            modelContext: context,
            recordsAuditEvent: false
        )
        let rollbackLogsAfterSecondReplay = try context.fetch(FetchDescriptor<ActivityLog>()).filter {
            $0.type == ActivityLogType.ledgerRolledBack.rawValue
                && $0.sourceID == questCompletion.id.uuidString
        }

        #expect(secondReplay.xpDelta == 0)
        #expect(secondReplay.tokenDelta == 0)
        #expect(rollbackLogsAfterSecondReplay.count == 1)
    }

    @MainActor
    @Test func replayDeletesPersistedExerciseAliasDuplicates() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        context.insert(UserProfile())
        context.insert(ExerciseProgress(exerciseName: "RDL", exerciseXP: 100))
        context.insert(ExerciseProgress(exerciseName: "Romanian deadlift", exerciseXP: 100))
        try context.save()

        _ = try ProfileReconciliationService.recalculateLedger(
            modelContext: context,
            recordsAuditEvent: false
        )
        let records = try context.fetch(FetchDescriptor<ExerciseProgress>())

        #expect(records.count == 1)
        #expect(records.first?.exerciseName == "Romanian deadlift")
        #expect(records.first?.exerciseXP == 0)
    }

    @MainActor
    @Test func replayInvalidatesScheduledQuestWhenStrengthPrerequisiteIsRolledBack() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let profile = UserProfile()
        let protocolModel = TrainingProtocol(
            title: "Training 1",
            weekNumber: 1,
            trainingNumber: 1,
            orderIndex: 1,
            baseXP: 100
        )
        let revertedTraining = TrainingCompletion(
            trainingProtocol: protocolModel,
            completedAt: date,
            totalXPEarned: 100,
            baseXPEarned: 100,
            exerciseXPEarned: 0,
            progressionBonusXPEarned: 0,
            rewardTokensEarned: 1,
            wasPerfectCompletion: false,
            isReverted: true,
            revertedAt: date.addingTimeInterval(180)
        )
        let firstCardio = CardioSession(
            completedAt: date.addingTimeInterval(60),
            cardioType: "running",
            durationMinutes: 20,
            xpEarned: 10,
            progressionBonusXPEarned: 0,
            scoringVersion: 1,
            countedTowardMandatoryWeeklyTarget: true
        )
        let secondCardio = CardioSession(
            completedAt: date.addingTimeInterval(120),
            cardioType: "running",
            durationMinutes: 20,
            xpEarned: 10,
            progressionBonusXPEarned: 0,
            scoringVersion: 1,
            countedTowardMandatoryWeeklyTarget: true
        )
        let quest = DailyQuest(
            title: ProgressionService.scheduledMandatoryTrainingQuestTitle,
            description: "Complete the weekly plan",
            category: "training",
            cadence: "weekly",
            xpReward: 50,
            tokenReward: 1,
            isOptional: false
        )
        let questCompletion = DailyQuestCompletion(
            dailyQuest: quest,
            completedAt: date.addingTimeInterval(150),
            xpEarned: 50,
            tokenEarned: 1
        )
        context.insert(profile)
        context.insert(protocolModel)
        context.insert(revertedTraining)
        context.insert(firstCardio)
        context.insert(secondCardio)
        context.insert(quest)
        context.insert(questCompletion)
        try context.save()

        _ = try ProfileReconciliationService.recalculateLedger(
            modelContext: context,
            recordsAuditEvent: false
        )

        #expect(questCompletion.isReverted)
        #expect(profile.totalXP == 20)
        #expect(profile.rewardTokens == 1)
    }
}
