import Foundation

struct ExerciseLogInput {
    var weight: Double?
    var reps: Int?
    var durationSeconds: Int?
    var sets: Int
}

struct ExerciseMetricInputSupport: Equatable {
    let includesWeight: Bool
    let includesDuration: Bool
    let includesReps: Bool

    var actionTitle: String {
        switch (includesWeight, includesDuration, includesReps) {
        case (true, true, _): "Change Metrics"
        case (true, false, _): "Change Weight"
        case (false, true, _): "Increase Duration"
        case (false, false, true): "Add Reps"
        default: "Change Metrics"
        }
    }
}

struct ExerciseProgressResult {
    var bonusXP: Int
    var messages: [String]
    var didRankUp: Bool
}

struct ExerciseMasteryProgress {
    let rankCode: String
    let earnedXP: Int
    let requiredXP: Int?

    var progress: Double {
        guard let requiredXP, requiredXP > 0 else { return 1 }
        return min(max(Double(earnedXP) / Double(requiredXP), 0), 1)
    }
}

struct ExerciseScoringResult {
    var points: Double
    var xp: Int
    var messages: [String]
    var didRankUp: Bool
    var multiplier: Double
}

struct TrainingRewardSettlement {
    var finalXP: Int
    var finalTokens: Int
    var debtPaid: Int
    var disciplineModifierBefore: Double
    var disciplineModifierAfter: Double
}

struct CardioXPResult {
    var sessionXP: Int
    var progressionBonusXP: Int
    var masteryXP: Int
    var masteryProgressionXP: Int
    var tokenReward: Int
    var countedTowardMandatoryWeeklyTarget: Bool
    var messages: [String]
}

struct CardioScoringInput {
    var cardioType: String
    var durationMinutes: Int
    var distanceKm: Double?
    var averageSpeedKmh: Double?
    var paceSecondsPerKm: Int?
    var incline: Double?
    var calories: Double?
    var averageHeartRateBPM: Int?
    var totalAscentMeters: Double?
    var perceivedEffortRPE: Int
}

struct RankProgressSegment: Identifiable {
    let level: Int
    let requiredXP: Int
    let earnedXP: Int

    var id: Int {
        level
    }

    var progress: Double {
        guard requiredXP > 0 else { return 0 }
        return min(max(Double(earnedXP) / Double(requiredXP), 0), 1)
    }
}

struct RankProgressSummary: Identifiable {
    let code: String
    let startLevel: Int
    let endLevel: Int
    let isOpenEnded: Bool
    let segments: [RankProgressSegment]
    let isActive: Bool

    var id: String {
        code
    }

    var earnedXP: Int {
        segments.reduce(0) { $0 + $1.earnedXP }
    }

    var requiredXP: Int {
        segments.reduce(0) { $0 + $1.requiredXP }
    }

    var progress: Double {
        guard requiredXP > 0 else { return 0 }
        return min(max(Double(earnedXP) / Double(requiredXP), 0), 1)
    }

    var isCompleted: Bool {
        !isOpenEnded && earnedXP >= requiredXP
    }
}

struct StrengthWeekProgress {
    let planWeek: Int?
    let completed: Int
    let required: Int

    var isComplete: Bool {
        required > 0 && completed >= required
    }
}
