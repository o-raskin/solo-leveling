@testable import solo_leveling

extension ShadowFitTestSupport {
    static func weightedExercise(
        name: String = "Back squat",
        plannedWeight: Double = 40,
        plannedWeightText: String? = nil,
        plannedRepsText: String = "8-10",
        plannedRepsMin: Int? = nil,
        plannedRepsMax: Int? = nil,
        plannedSets: Int = 3,
        plannedRPE: Int = 8,
        progressionType: String = "weighted",
        trainingProtocol: TrainingProtocol? = nil
    ) -> TrainingExercise {
        TrainingExercise(
            trainingProtocol: trainingProtocol,
            name: name,
            orderIndex: 1,
            plannedWeightText: plannedWeightText ?? weightText(plannedWeight),
            plannedWeightValue: plannedWeight,
            plannedRepsText: plannedRepsText,
            plannedRepsMin: plannedRepsMin,
            plannedRepsMax: plannedRepsMax,
            plannedSets: plannedSets,
            plannedRPE: plannedRPE,
            progressionType: progressionType
        )
    }

    static func timedBodyweightExercise(
        name: String = "Plank",
        durationSeconds: Int = 45,
        plannedSets: Int = 3,
        plannedRPE: Int = 8
    ) -> TrainingExercise {
        TrainingExercise(
            name: name,
            orderIndex: 1,
            plannedWeightText: "bodyweight",
            plannedRepsText: "\(durationSeconds)s",
            plannedDurationSeconds: durationSeconds,
            plannedSets: plannedSets,
            plannedRPE: plannedRPE,
            progressionType: "duration"
        )
    }

    static func weightedTimedExercise(
        name: String = "Russian twist",
        plannedWeight: Double = 5,
        durationSeconds: Int = 45,
        plannedSets: Int = 3,
        plannedRPE: Int = 8
    ) -> TrainingExercise {
        TrainingExercise(
            name: name,
            orderIndex: 1,
            plannedWeightText: weightText(plannedWeight),
            plannedWeightValue: plannedWeight,
            plannedRepsText: "\(durationSeconds)s",
            plannedDurationSeconds: durationSeconds,
            plannedSets: plannedSets,
            plannedRPE: plannedRPE,
            progressionType: "duration"
        )
    }

    static func bodyweightExercise(
        name: String = "Push-up",
        plannedRepsText: String = "8-10",
        plannedRepsMin: Int? = 8,
        plannedRepsMax: Int? = 10,
        plannedSets: Int = 3,
        plannedRPE: Int = 8,
        trainingProtocol: TrainingProtocol? = nil
    ) -> TrainingExercise {
        TrainingExercise(
            trainingProtocol: trainingProtocol,
            name: name,
            orderIndex: 1,
            plannedWeightText: "bodyweight",
            plannedRepsText: plannedRepsText,
            plannedRepsMin: plannedRepsMin,
            plannedRepsMax: plannedRepsMax,
            plannedSets: plannedSets,
            plannedRPE: plannedRPE,
            progressionType: "bodyweight"
        )
    }

    private static func weightText(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(value))" : "\(value)"
    }
}
