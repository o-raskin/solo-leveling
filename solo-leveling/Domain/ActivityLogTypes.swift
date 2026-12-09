import Foundation

enum ActivityLogType: String {
    case trainingCompleted
    case cardioCompleted
    case questCompleted
    case penaltyReported
    case restDay
    case rewardRedeemed
    case trainingCorrected
    case trainingCorrectionReverted
    case ledgerRolledBack
    case progressImported
    case progressReset
    case progressRecalculated
}

enum ActivitySourceType: String {
    case training
    case cardio
    case quest
    case reward
    case penalty
    case correction
}

enum TrainingProgressionType: String {
    case weighted
    case machine
    case unilateral
    case duration
    case bodyweight
}

enum QuestCadence: String {
    case daily
    case weekly
}

enum QuestCategory: String {
    case nutrition
    case recovery
    case bodyweight
    case training
}

enum PenaltyType: String {
    case missedStrengthTraining
    case missedCardioTraining
}
