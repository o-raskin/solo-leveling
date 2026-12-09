import Foundation

struct StrengthCorrectionSnapshot: Codable {
    var completionID: UUID
    var completion: StrengthCompletionSnapshot
    var setLogs: [StrengthSetLogSnapshot]
}

struct StrengthCompletionSnapshot: Codable {
    var totalXPEarned: Int
    var baseXPEarned: Int
    var exerciseXPEarned: Int
    var progressionBonusXPEarned: Int
    var rewardTokensEarned: Int
    var notes: String?
    var wasPerfectCompletion: Bool

    init(_ completion: TrainingCompletion) {
        totalXPEarned = completion.totalXPEarned
        baseXPEarned = completion.baseXPEarned
        exerciseXPEarned = completion.exerciseXPEarned
        progressionBonusXPEarned = completion.progressionBonusXPEarned
        rewardTokensEarned = completion.rewardTokensEarned
        notes = completion.notes
        wasPerfectCompletion = completion.wasPerfectCompletion
    }
}

struct StrengthSetLogSnapshot: Codable {
    var id: UUID
    var actualWeightValue: Double?
    var actualWeightText: String?
    var actualReps: Int?
    var actualDurationSeconds: Int?
    var wasCompleted: Bool
    var isExtraSet: Bool
    var causedWeightIncrease: Bool
    var pointsEarned: Double
    var xpEarned: Int

    init(_ log: ExerciseSetLog) {
        id = log.id
        actualWeightValue = log.actualWeightValue
        actualWeightText = log.actualWeightText
        actualReps = log.actualReps
        actualDurationSeconds = log.actualDurationSeconds
        wasCompleted = log.wasCompleted
        isExtraSet = log.isExtraSet
        causedWeightIncrease = log.causedWeightIncrease
        pointsEarned = log.pointsEarned
        xpEarned = log.xpEarned
    }
}
