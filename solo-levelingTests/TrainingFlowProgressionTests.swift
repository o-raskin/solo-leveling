import Foundation
@testable import solo_leveling
import Testing

struct TrainingFlowProgressionTests {
    @Test func weeklyStrengthProgressUsesActivePlanWeekAndUniqueCompletions() {
        let first = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 80)
        let second = TrainingProtocol(title: "Training 2", weekNumber: 1, trainingNumber: 2, orderIndex: 2, baseXP: 80)
        let nextWeek = TrainingProtocol(title: "Training 3", weekNumber: 2, trainingNumber: 3, orderIndex: 3, baseXP: 80)
        let now = Date.now
        let completion = TrainingCompletion(
            trainingProtocol: first,
            completedAt: now,
            totalXPEarned: 100,
            baseXPEarned: 80,
            exerciseXPEarned: 20,
            progressionBonusXPEarned: 0,
            rewardTokensEarned: 0,
            wasPerfectCompletion: false
        )
        let duplicate = TrainingCompletion(
            trainingProtocol: first,
            completedAt: now.addingTimeInterval(60),
            totalXPEarned: 100,
            baseXPEarned: 80,
            exerciseXPEarned: 20,
            progressionBonusXPEarned: 0,
            rewardTokensEarned: 0,
            wasPerfectCompletion: false
        )

        let progress = ProgressionService.weeklyStrengthProgress(
            protocols: [first, second, nextWeek],
            completions: [completion, duplicate],
            currentTrainingIndex: 2,
            date: now
        )

        #expect(progress.planWeek == 1)
        #expect(progress.completed == 1)
        #expect(progress.required == 2)
        #expect(!progress.isComplete)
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

    @Test func protocolCompletionRequiresWorkForEveryExercise() {
        #expect(!ProgressionService.canCompleteTrainingProtocol(totalExercises: 6, exercisesWithCompletedSets: 0))
        #expect(!ProgressionService.canCompleteTrainingProtocol(totalExercises: 6, exercisesWithCompletedSets: 5))
        #expect(ProgressionService.canCompleteTrainingProtocol(totalExercises: 6, exercisesWithCompletedSets: 6))
        #expect(!ProgressionService.canCompleteTrainingProtocol(totalExercises: 0, exercisesWithCompletedSets: 0))
    }
}
