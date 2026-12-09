import Foundation
import SwiftData
import Testing
@testable import solo_leveling

struct ProgressImportTests {
    @Test
    @MainActor
    func importMergesCardioProgressByNormalizedType() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        context.insert(CardioProgress(cardioType: "running", cardioXP: 10, bestDistanceKm: 2, completionsCount: 1))
        try context.save()
        let payload = ProgressExportService.Payload(
            exportVersion: ProgressExportService.currentExportVersion,
            exportedAt: .now,
            appName: "ShadowFit",
            schemaVersion: ShadowFitModelContainerFactory.persistentConfigurationName,
            profile: nil,
            exercises: [],
            cardio: [
                ProgressExportService.CardioPayload(
                    cardioType: " Running ",
                    rankCode: "D",
                    cardioXP: 80,
                    bestDistanceKm: 5,
                    bestDurationMinutes: 30,
                    bestAverageSpeedKmh: 10,
                    bestPaceSecondsPerKm: 360,
                    bestAscentMeters: nil,
                    bestEffortDistanceKm: nil,
                    completionsCount: 3
                )
            ],
            activities: []
        )

        let summary = try ProgressExportService.applyImportedProgress(payload, modelContext: context)
        let records = try context.fetch(FetchDescriptor<CardioProgress>())
        let record = try #require(records.first)

        #expect(summary.importedCardioProgress == 1)
        #expect(records.count == 1)
        #expect(record.cardioType == "running")
        #expect(record.rankCode == "E")
        #expect(record.cardioXP == 80)
        #expect(record.bestDistanceKm == 5)
        #expect(record.completionsCount == 3)
    }

    @Test
    @MainActor
    func importMergesDuplicateExerciseAliasesWithinOnePayload() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let alias = ExerciseProgress(exerciseName: "RDL", exerciseXP: 20)
        let canonical = ExerciseProgress(exerciseName: "Romanian deadlift", exerciseXP: 90)
        let data = try ProgressExportService.data(
            profile: nil,
            exercises: [alias, canonical],
            cardio: [],
            activities: []
        )
        let payload = try ProgressExportService.payload(from: data)

        _ = try ProgressExportService.applyImportedProgress(payload, modelContext: context)
        let records = try context.fetch(FetchDescriptor<ExerciseProgress>())

        #expect(records.count == 1)
        #expect(records.first?.exerciseName == "Romanian deadlift")
        #expect(records.first?.exerciseXP == 90)
    }

    @Test
    @MainActor
    func versionFourLedgerImportReconcilesMergedHistoryBeforeSaving() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile(level: 8, currentXP: 400, totalXP: 9_000, rewardTokens: 20)
        let protocolModel = TrainingProtocol(
            title: "Training 1",
            weekNumber: 1,
            trainingNumber: 1,
            orderIndex: 1,
            baseXP: 100
        )
        let exercise = TrainingExercise(
            trainingProtocol: protocolModel,
            name: "Romanian deadlift",
            orderIndex: 1,
            plannedWeightText: "40 kg",
            plannedWeightValue: 40,
            plannedRepsText: "8",
            plannedRepsMin: 8,
            plannedRepsMax: 8,
            plannedSets: 1,
            plannedRPE: 8,
            progressionType: "weight_reps"
        )
        let localCompletion = TrainingCompletion(
            trainingProtocol: protocolModel,
            completedAt: Date(timeIntervalSince1970: 1_000),
            totalXPEarned: 1,
            baseXPEarned: 1,
            exerciseXPEarned: 0,
            progressionBonusXPEarned: 0,
            rewardTokensEarned: 0,
            wasPerfectCompletion: false
        )
        let localSet = ExerciseSetLog(
            trainingCompletion: localCompletion,
            exerciseName: exercise.name,
            setNumber: 1,
            actualWeightValue: 40,
            actualReps: 8,
            wasCompleted: true
        )
        context.insert(profile)
        context.insert(protocolModel)
        context.insert(exercise)
        context.insert(localCompletion)
        context.insert(localSet)
        try context.save()

        let importedCompletionID = UUID()
        let payload = ProgressExportService.Payload(
            exportVersion: 4,
            exportedAt: .now,
            appName: "ShadowFit",
            schemaVersion: ShadowFitModelContainerFactory.persistentConfigurationName,
            profile: ProgressExportService.ProfilePayload(
                level: 99,
                currentXP: 99_999,
                totalXP: 99_999,
                rankCode: "S",
                rewardTokens: 999,
                penaltyDebt: 0,
                currentTrainingIndex: 11,
                disciplineModifier: 1
            ),
            exercises: [],
            cardio: [],
            activities: [],
            trainingCompletions: [
                ProgressExportService.TrainingCompletionPayload(
                    id: importedCompletionID,
                    trainingProtocolID: protocolModel.id,
                    trainingNumber: protocolModel.trainingNumber,
                    completedAt: Date(timeIntervalSince1970: 2_000),
                    totalXPEarned: 1,
                    baseXPEarned: 1,
                    exerciseXPEarned: 0,
                    progressionBonusXPEarned: 0,
                    rewardTokensEarned: 0,
                    notes: nil,
                    wasPerfectCompletion: false,
                    isReverted: false,
                    revertedAt: nil
                )
            ],
            exerciseSetLogs: [
                ProgressExportService.ExerciseSetLogPayload(
                    id: UUID(),
                    trainingCompletionID: importedCompletionID,
                    exerciseName: exercise.name,
                    setNumber: 1,
                    actualWeightValue: 42.5,
                    actualWeightText: "42.5 kg",
                    actualReps: 8,
                    actualDurationSeconds: nil,
                    wasCompleted: true,
                    isExtraSet: false,
                    causedWeightIncrease: true,
                    pointsEarned: 1,
                    xpEarned: 0
                )
            ]
        )

        _ = try ProgressExportService.applyImportedProgress(payload, modelContext: context)
        let totalAfterImport = profile.totalXP
        let tokensAfterImport = profile.rewardTokens
        let secondReplay = try ProfileReconciliationService.recalculateLedger(
            modelContext: context,
            recordsAuditEvent: false
        )

        #expect(try context.fetchCount(FetchDescriptor<TrainingCompletion>()) == 2)
        #expect(totalAfterImport < 99_999)
        #expect(tokensAfterImport < 999)
        #expect(secondReplay.xpDelta == 0)
        #expect(secondReplay.tokenDelta == 0)
        #expect(profile.totalXP == totalAfterImport)
        #expect(profile.rewardTokens == tokensAfterImport)
    }

    @Test
    @MainActor
    func importClampsHostileProjectionValuesBeforePersisting() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let payload = ProgressExportService.Payload(
            exportVersion: 4,
            exportedAt: .now,
            appName: "ShadowFit",
            schemaVersion: ShadowFitModelContainerFactory.persistentConfigurationName,
            profile: ProgressExportService.ProfilePayload(
                level: Int.max,
                currentXP: Int.max,
                totalXP: Int.max,
                rankCode: "S",
                rewardTokens: Int.max,
                penaltyDebt: Int.max,
                currentTrainingIndex: Int.max,
                disciplineModifier: 100
            ),
            exercises: [
                ProgressExportService.ExercisePayload(
                    exerciseName: "RDL",
                    rankCode: "S",
                    exerciseXP: Int.max,
                    bestWeightValue: .infinity,
                    bestReps: Int.max,
                    bestDurationSeconds: Int.max,
                    bestVolume: .greatestFiniteMagnitude,
                    suggestedNextWeightValue: .infinity,
                    suggestedNextWeightText: "unsafe",
                    lastUsedWeightValue: -Double.infinity,
                    bestCompletedSets: Int.max,
                    extraSetStreak: Int.max,
                    lastProgressionReason: nil,
                    lastCompletedSets: Int.max,
                    completionsCount: Int.max,
                    lastCompletedAt: .now
                )
            ],
            cardio: [
                ProgressExportService.CardioPayload(
                    cardioType: "running",
                    rankCode: "S",
                    cardioXP: Int.max,
                    bestDistanceKm: .greatestFiniteMagnitude,
                    bestDurationMinutes: Int.max,
                    bestAverageSpeedKmh: .infinity,
                    bestPaceSecondsPerKm: Int.max,
                    bestAscentMeters: .greatestFiniteMagnitude,
                    bestEffortDistanceKm: .greatestFiniteMagnitude,
                    completionsCount: Int.max,
                    bestWeeklySessions: Int.max,
                    lastCompletedAt: .now
                )
            ],
            activities: []
        )

        _ = try ProgressExportService.applyImportedProgress(payload, modelContext: context)
        let profile = try #require(context.fetch(FetchDescriptor<UserProfile>()).first)
        let exercise = try #require(context.fetch(FetchDescriptor<ExerciseProgress>()).first)
        let cardio = try #require(context.fetch(FetchDescriptor<CardioProgress>()).first)

        #expect(profile.level == 10_000)
        #expect(profile.currentXP < ProgressionService.xpNeeded(for: profile.level))
        #expect(profile.totalXP == 1_000_000_000)
        #expect(profile.rewardTokens == 1_000_000)
        #expect(profile.penaltyDebt == 5)
        #expect(profile.currentTrainingIndex == 11)
        #expect(profile.disciplineModifier == 1)
        #expect(exercise.exerciseXP == 1_000_000_000)
        #expect(exercise.bestWeightValue == nil)
        #expect(exercise.bestVolume == nil)
        #expect(exercise.bestReps == 1_000_000)
        #expect(exercise.completionsCount == 1_000_000)
        #expect(cardio.cardioXP == 1_000_000_000)
        #expect(cardio.bestDistanceKm == nil)
        #expect(cardio.bestAverageSpeedKmh == nil)
        #expect(cardio.bestDurationMinutes == 100_000)
        #expect(cardio.bestWeeklySessions == 1_000_000)
    }

    @Test
    @MainActor
    func unsupportedExportVersionThrowsReadableError() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let payload = ProgressExportService.Payload(
            exportVersion: 99,
            exportedAt: .now,
            appName: "ShadowFit",
            schemaVersion: ShadowFitModelContainerFactory.persistentConfigurationName,
            profile: nil,
            exercises: [],
            cardio: [],
            activities: []
        )
        var rejectedUnsupportedVersion = false

        do {
            _ = try ProgressExportService.applyImportedProgress(payload, modelContext: context)
        } catch ProgressPersistenceError.unsupportedVersion(let version) {
            rejectedUnsupportedVersion = version == 99
        }

        #expect(rejectedUnsupportedVersion)
    }
}
