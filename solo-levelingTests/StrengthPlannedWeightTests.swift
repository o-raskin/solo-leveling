@testable import solo_leveling
import Testing

struct StrengthPlannedWeightTests {
    @Test func effectiveExerciseWeightKeepsHigherOriginalPlan() {
        let exercise = ShadowFitTestSupport.weightedExercise(plannedWeight: 30)
        let progress = ExerciseProgress(exerciseName: exercise.name, lastUsedWeightValue: 25)

        #expect(ProgressionService.effectivePlannedWeight(for: exercise, progress: progress) == 30)
        #expect(ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress) == "30")
    }

    @Test func effectiveExerciseWeightUsesHigherPerformedWeight() {
        let exercise = ShadowFitTestSupport.weightedExercise(plannedWeight: 30)
        let progress = ExerciseProgress(exerciseName: exercise.name, lastUsedWeightValue: 35)

        #expect(ProgressionService.effectivePlannedWeight(for: exercise, progress: progress) == 35)
        #expect(ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress) == "35 kg")
    }

    @Test func plannedWeightCanUseProgressRecordedUnderExerciseAlias() throws {
        let exercise = ShadowFitTestSupport.weightedExercise(name: "Romanian deadlift", plannedWeight: 30)
        let progressRecords = [
            ExerciseProgress(exerciseName: "RDL", lastUsedWeightValue: 40),
        ]
        let exerciseKey = ProgressionService.exerciseProgressKey(for: exercise.name)
        let progress = try #require(progressRecords.first {
            ProgressionService.exerciseProgressKey(for: $0.exerciseName) == exerciseKey
        })

        #expect(ProgressionService.effectivePlannedWeight(for: exercise, progress: progress) == 40)
        #expect(ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress) == "40 kg")
    }

    @Test func plannedWeightStillWinsWhenAliasProgressIsLowerThanPlan() throws {
        let exercise = ShadowFitTestSupport.weightedExercise(name: "Romanian deadlift", plannedWeight: 45)
        let progressRecords = [
            ExerciseProgress(exerciseName: "RDL", lastUsedWeightValue: 40),
        ]
        let exerciseKey = ProgressionService.exerciseProgressKey(for: exercise.name)
        let progress = try #require(progressRecords.first {
            ProgressionService.exerciseProgressKey(for: $0.exerciseName) == exerciseKey
        })

        #expect(ProgressionService.effectivePlannedWeight(for: exercise, progress: progress) == 45)
        #expect(ProgressionService.effectivePlannedWeightText(for: exercise, progress: progress) == "45")
    }

    @Test func weightProgressionUsesExerciseProgressBaseline() {
        let exercise = ShadowFitTestSupport.weightedExercise(plannedWeight: 30)
        let progress = ExerciseProgress(exerciseName: exercise.name, bestWeightValue: 35, lastUsedWeightValue: 40)
        let reference = ProgressionService.weightProgressionReference(for: exercise, progress: progress)

        #expect(reference == 40)
        #expect(!ProgressionService.isWeightProgression(newWeight: 35, referenceWeight: reference))
        #expect(!ProgressionService.isWeightProgression(newWeight: 40, referenceWeight: reference))
        #expect(ProgressionService.isWeightProgression(newWeight: 42.5, referenceWeight: reference))
    }
}
