import Foundation
import SwiftData

struct ExerciseSetSnapshot: Codable, Equatable {
    let setNumber: Int
    let weight: Double?
    let reps: Int?
    let durationSeconds: Int?
    let isExtraSet: Bool
}

struct ExerciseExecutionState: Codable, Equatable {
    var completedSets = 0
    var extraSets = 0
    var actualWeight: Double?
    var actualReps: Int?
    var actualDurationSeconds: Int?
    var setSnapshots: [ExerciseSetSnapshot] = []
    var didIncreaseWeight = false
    var hasWeightProgression = false
    var isClosed = false
    var usesPlannedSetWeights = false
    var hasMetricEdits = false
}

struct RestTimerContext: Identifiable {
    /// UserDefaults key for the default rest length chosen in Profile settings.
    static let durationStorageKey = "restTimerSeconds"
    static let defaultDuration: TimeInterval = 120

    let id = UUID()
    let exerciseName: String
    let completedSetNumber: Int
    let startedAt: Date = .now
    var restDuration: TimeInterval = RestTimerContext.defaultDuration

    var endsAt: Date {
        startedAt.addingTimeInterval(restDuration)
    }
}

enum WorkoutMetricField: Hashable {
    case weight
    case duration
    case reps
}

struct ExerciseMetricEditContext: Identifiable {
    let id = UUID()
    let exercise: TrainingExercise
    let currentWeight: Double?
    let currentDurationSeconds: Int?
    let currentReps: Int?
    let initialField: WorkoutMetricField

    static func workoutSupport(for exercise: TrainingExercise, progress: ExerciseProgress?) -> ExerciseMetricInputSupport {
        let support = ProgressionService.metricInputSupport(for: exercise, progress: progress)
        return ExerciseMetricInputSupport(
            includesWeight: support.includesWeight,
            includesDuration: support.includesDuration,
            includesReps: support.includesReps || (support.includesWeight && !support.includesDuration)
        )
    }
}

struct ExerciseMetricEditResult {
    let weight: Double?
    let durationSeconds: Int?
    let reps: Int?
}

struct ExerciseGuide: Identifiable {
    let id: String
    let exerciseName: String
    let aliases: [String]
    let equipment: String
    let targetMuscles: String
    let howTo: [String]
    let commonMistakes: [String]
    let trainerNotes: String
    let source: String
}

struct ExerciseGuideContext: Identifiable {
    let id = UUID()
    let exercise: TrainingExercise
    let guide: ExerciseGuide
}
