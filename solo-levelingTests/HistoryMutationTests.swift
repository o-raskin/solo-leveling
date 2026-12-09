import Foundation
@testable import solo_leveling
import SwiftData
import Testing

@MainActor
struct HistoryMutationTests {
    @Test func correctionAndUndoRestoreSavedSetsMasteryXPAndTokens() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let workout = try insertWorkout(in: context)
        let startingXP = workout.profile.totalXP
        let startingTokens = workout.profile.rewardTokens
        let correction = workout.correction(in: context)
        var edit = StrengthSetEditDraft(log: workout.set)
        edit.weightText = "55,5"

        _ = try correction.apply([edit])

        let savedContext = ModelContext(container)
        let correctedSet = try #require(savedContext.fetch(FetchDescriptor<ExerciseSetLog>()).first)
        let correctedMastery = try #require(savedContext.fetch(FetchDescriptor<ExerciseProgress>()).first)
        #expect(correctedSet.actualWeightValue == 55.5)
        #expect(correctedSet.actualReps == 8)
        #expect(correctedMastery.bestWeightValue == 55.5)
        #expect(workout.profile.totalXP == workout.completion.totalXPEarned)
        #expect(workout.profile.rewardTokens == workout.completion.rewardTokensEarned)

        let event = try auditEvent(.trainingCorrected, in: context)
        #expect(event.xpDelta == workout.profile.totalXP - startingXP)
        #expect(event.tokenDelta == workout.profile.rewardTokens - startingTokens)
        try StrengthHistoryCorrectionService.revert(event, completion: workout.completion, modelContext: context)

        let reopened = ModelContext(container)
        let restoredSet = try #require(reopened.fetch(FetchDescriptor<ExerciseSetLog>()).first)
        let restoredMastery = try #require(reopened.fetch(FetchDescriptor<ExerciseProgress>()).first)
        let restoredProfile = try #require(reopened.fetch(FetchDescriptor<UserProfile>()).first)
        #expect(restoredSet.actualWeightValue == 45)
        #expect(restoredSet.actualReps == 8)
        #expect(restoredMastery.bestWeightValue == 45)
        #expect(restoredProfile.totalXP == startingXP)
        #expect(restoredProfile.rewardTokens == startingTokens)
        #expect(event.isReverted)
        let reversal = try auditEvent(.trainingCorrectionReverted, in: reopened)
        #expect(reversal.reversalOfLogID == event.id)
        #expect(reversal.xpDelta == -event.xpDelta)
        #expect(reversal.tokenDelta == -event.tokenDelta)
    }

    @Test func olderCorrectionCannotOverwriteNewerEdits() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let workout = try insertWorkout(in: context)
        let correction = workout.correction(in: context)
        let firstDate = Date.now
        var firstEdit = StrengthSetEditDraft(log: workout.set)
        firstEdit.repsText = "9"
        _ = try correction.apply([firstEdit], now: firstDate)
        let firstEvent = try auditEvent(.trainingCorrected, in: context)
        var secondEdit = StrengthSetEditDraft(log: workout.set)
        secondEdit.repsText = "12"
        _ = try correction.apply([secondEdit], now: firstDate.addingTimeInterval(1))
        let secondEvent = try auditEvent(.trainingCorrected, in: context)

        #expect(throws: StrengthHistoryCorrectionService.CorrectionError.correctionUnavailable) {
            try StrengthHistoryCorrectionService.revert(firstEvent, completion: workout.completion, modelContext: context)
        }
        #expect(workout.set.actualReps == 12)
        try StrengthHistoryCorrectionService.revert(secondEvent, completion: workout.completion, modelContext: context)
        #expect(workout.set.actualReps == 9)
        try StrengthHistoryCorrectionService.revert(firstEvent, completion: workout.completion, modelContext: context)
        #expect(workout.set.actualReps == 8)
    }

    @Test func invalidCorrectionsLeaveSavedRecordsAndLedgerUntouched() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let workout = try insertWorkout(in: context)
        var invalidEdit = StrengthSetEditDraft(log: workout.set)
        invalidEdit.weightText = "NaN"
        invalidEdit.repsText = "15"

        #expect(throws: StrengthHistoryCorrectionService.CorrectionError.invalidEdits) {
            _ = try workout.correction(in: context).apply([invalidEdit])
        }
        #expect(workout.set.actualWeightValue == 45)
        #expect(workout.set.actualReps == 8)
        #expect(try context.fetchCount(FetchDescriptor<ActivityLog>()) == 0)
    }

    @Test func rollingBackAWorkoutUpdatesHistoryAndProgressOnlyOnce() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let workout = try insertWorkout(in: context)
        let original = ActivityLog(
            type: ActivityLogType.trainingCompleted.rawValue,
            title: "Training 1",
            sourceType: ActivitySourceType.training.rawValue,
            sourceID: workout.completion.id.uuidString,
            xpDelta: workout.completion.totalXPEarned,
            tokenDelta: workout.completion.rewardTokensEarned
        )
        context.insert(original)
        try context.save()

        try HistoryRollbackService.apply(.training(workout.completion), modelContext: context)
        #expect(throws: HistoryRollbackService.RollbackError.unavailable) {
            try HistoryRollbackService.apply(.training(workout.completion), modelContext: context)
        }

        let saved = ModelContext(container)
        let restoredProfile = try #require(saved.fetch(FetchDescriptor<UserProfile>()).first)
        let excludedMastery = try #require(saved.fetch(FetchDescriptor<ExerciseProgress>()).first)
        #expect(restoredProfile.currentTrainingIndex == 1)
        #expect(restoredProfile.totalXP == 0)
        #expect(restoredProfile.rewardTokens == 0)
        #expect(excludedMastery.bestWeightValue == nil)
        #expect(workout.completion.isReverted && original.isReverted)
        #expect(try saved.fetchCount(FetchDescriptor<ActivityLog>()) == 2)
        #expect(try auditEvent(.ledgerRolledBack, in: saved).reversalOfLogID == original.id)
    }

    @Test func rollingBackCardioRemovesWeeklyCreditAndMastery() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile()
        let session = CardioSession(
            cardioType: "running", durationMinutes: 30, distanceKm: 5, xpEarned: 40,
            progressionBonusXPEarned: 10, masteryXPEarned: 25, countedTowardMandatoryWeeklyTarget: true
        )
        context.insert(profile)
        context.insert(session)
        _ = try ProfileReconciliationService.recalculateLedger(modelContext: context, recordsAuditEvent: false)
        #expect(profile.totalXP == 50)

        try HistoryRollbackService.apply(.cardio(session), modelContext: context)

        #expect(session.isReverted)
        #expect(profile.totalXP == 0)
        #expect(ProgressionService.weeklyQualifyingCardioCount(from: [session]) == 0)
        #expect(try context.fetch(FetchDescriptor<CardioProgress>()).allSatisfy { $0.completionsCount == 0 })
        #expect(try auditEvent(.ledgerRolledBack, in: context).sourceID == session.id.uuidString)
    }

    @Test func rollbackOfPenaltyRedemptionAndQuestRestoresLedgerInOrder() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile()
        let quest = DailyQuest(title: "Recovery", description: "", category: "recovery", xpReward: 30, tokenReward: 5)
        let earned = DailyQuestCompletion(dailyQuest: quest, completedAt: Date(timeIntervalSince1970: 100), xpEarned: 30, tokenEarned: 5)
        let redeemed = RewardRedemption(rewardTitle: "Coffee", redeemedAt: Date(timeIntervalSince1970: 200), costTokens: 2)
        let penalty = PenaltyReport(reportedDate: Date(timeIntervalSince1970: 300), reason: "Missed strength", penaltyType: "missedStrengthTraining", xpPenalty: -15)
        context.insert(profile)
        context.insert(quest)
        context.insert(earned)
        context.insert(redeemed)
        context.insert(penalty)
        _ = try ProfileReconciliationService.recalculateLedger(modelContext: context, recordsAuditEvent: false)
        #expect(profile.penaltyDebt > 0)
        #expect(profile.rewardTokens == 3)

        try HistoryRollbackService.apply(.penalty(penalty), modelContext: context)
        #expect(profile.penaltyDebt == 0)
        #expect(profile.currentXP == 30)
        try HistoryRollbackService.apply(.reward(redeemed), modelContext: context)
        #expect(profile.rewardTokens == 5)
        try HistoryRollbackService.apply(.quest(earned), modelContext: context)
        #expect(profile.currentXP == 0)
        #expect(profile.rewardTokens == 0)
        #expect(penalty.isReverted && redeemed.isReverted && earned.isReverted)
        let logs = try context.fetch(FetchDescriptor<ActivityLog>())
        #expect(logs.filter { $0.type == ActivityLogType.ledgerRolledBack.rawValue }.count == 3)
    }

    private struct Workout {
        let profile: UserProfile
        let completion: TrainingCompletion
        let set: ExerciseSetLog

        func correction(in context: ModelContext) -> StrengthHistoryCorrectionService {
            StrengthHistoryCorrectionService(
                completion: completion, modelContext: context, editableLogs: [set]
            )
        }
    }

    private func insertWorkout(in context: ModelContext) throws -> Workout {
        let profile = UserProfile()
        let plan = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 100)
        let exercise = ShadowFitTestSupport.weightedExercise(plannedSets: 1, trainingProtocol: plan)
        let completion = TrainingCompletion(
            trainingProtocol: plan, totalXPEarned: 0, baseXPEarned: 100,
            exerciseXPEarned: 0, progressionBonusXPEarned: 0, rewardTokensEarned: 0, wasPerfectCompletion: false
        )
        let set = ExerciseSetLog(
            trainingCompletion: completion, exerciseName: exercise.name, setNumber: 1,
            actualWeightValue: 45, actualWeightText: "45", actualReps: 8, wasCompleted: true
        )
        context.insert(profile)
        context.insert(plan)
        context.insert(exercise)
        context.insert(completion)
        context.insert(set)
        _ = try ProfileReconciliationService.recalculateLedger(modelContext: context, recordsAuditEvent: false)
        return Workout(profile: profile, completion: completion, set: set)
    }

    private func auditEvent(_ type: ActivityLogType, in context: ModelContext) throws -> ActivityLog {
        let events = try context.fetch(FetchDescriptor<ActivityLog>(sortBy: [SortDescriptor(\.date, order: .reverse)]))
        return try #require(events.first { $0.type == type.rawValue })
    }
}
