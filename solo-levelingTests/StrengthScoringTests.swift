@testable import solo_leveling
import Testing

struct StrengthScoringTests {
    @Test func exerciseProgressDetectsWeightRepsAndVolumePRs() {
        let progress = ExerciseProgress(exerciseName: "Back squat", bestWeightValue: 30, bestReps: 8, bestVolume: 720, completionsCount: 1)

        let result = ProgressionService.applyExerciseLog(
            progress: progress,
            input: ExerciseLogInput(weight: 35, reps: 10, durationSeconds: nil, sets: 3)
        )

        #expect(result.bonusXP >= 45)
        #expect(progress.bestWeightValue == 35)
        #expect(progress.bestReps == 10)
        #expect(progress.bestVolume == 1050)
    }

    @Test func lowerChangedWeightDoesNotEarnWeightIncreaseXP() {
        let exercise = ShadowFitTestSupport.weightedExercise(plannedWeight: 40)
        let loweredProgress = ExerciseProgress(exerciseName: exercise.name, bestWeightValue: 40)
        let progressedProgress = ExerciseProgress(exerciseName: exercise.name, bestWeightValue: 40)

        let lowered = ProgressionService.scoreExerciseCompletion(progress: loweredProgress, exercise: exercise, completedSets: 3, extraSets: 0, weight: 35, reps: 10, durationSeconds: nil, didIncreaseWeight: false)
        let progressed = ProgressionService.scoreExerciseCompletion(progress: progressedProgress, exercise: exercise, completedSets: 3, extraSets: 0, weight: 42.5, reps: 10, durationSeconds: nil, didIncreaseWeight: true)

        #expect(!lowered.messages.contains("Weight increased"))
        #expect(progressed.messages.contains("Weight increased"))
        #expect(progressed.xp > lowered.xp)
    }

    @Test func weightedTimedExerciseCanEarnWeightProgressionXP() {
        let exercise = ShadowFitTestSupport.weightedTimedExercise()
        let progress = ExerciseProgress(exerciseName: exercise.name, bestWeightValue: 5, bestDurationSeconds: 45, bestVolume: 675)

        let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: 3, extraSets: 0, weight: 7.5, reps: nil, durationSeconds: 45, didIncreaseWeight: true)

        #expect(result.messages.contains("Weight increased"))
        #expect(result.messages.contains("New weight PR"))
        #expect(progress.bestWeightValue == 7.5)
    }

    @Test func exerciseScoringCapsExtraSetsAndUsesProgressionBonuses() {
        let protocolModel = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 100)
        let exercise = ShadowFitTestSupport.weightedExercise(
            name: "Chest press on machine",
            plannedWeight: 30,
            plannedRepsMin: 8,
            plannedRepsMax: 10,
            plannedRPE: 9,
            progressionType: "machine",
            trainingProtocol: protocolModel
        )
        let progress = ExerciseProgress(exerciseName: exercise.name, bestWeightValue: 30, bestReps: 10, bestVolume: 900)

        let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: 3, extraSets: 4, weight: 33, reps: 10, durationSeconds: nil, didIncreaseWeight: true, totalVolume: 990)

        #expect(result.multiplier == 1.0)
        #expect(result.xp >= 100)
        #expect(progress.suggestedNextWeightValue != nil)
        #expect(progress.bestVolume == 990)
    }

    @Test func bodyweightScoringUsesTotalRepsAsVolume() {
        let protocolModel = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 100)
        let exercise = ShadowFitTestSupport.bodyweightExercise(trainingProtocol: protocolModel)
        let progress = ExerciseProgress(exerciseName: exercise.name, bestReps: 10, bestVolume: 30)

        let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: 3, extraSets: 0, weight: nil, reps: 12, durationSeconds: nil, didIncreaseWeight: false, totalVolume: 36)

        #expect(result.messages.contains("New reps PR"))
        #expect(result.messages.contains("New volume PR"))
        #expect(progress.bestVolume == 36)
    }
}
