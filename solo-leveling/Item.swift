import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var displayName: String
    var level: Int
    var currentXP: Int
    var totalXP: Int
    var rankCode: String
    var rewardTokens: Int
    var penaltyDebt: Int
    var disciplineModifier: Double = 1.0
    var currentTrainingIndex: Int
    var createdAt: Date

    init(id: UUID = UUID(), displayName: String = "Hunter", level: Int = 1, currentXP: Int = 0, totalXP: Int = 0, rankCode: String = "E", rewardTokens: Int = 0, penaltyDebt: Int = 0, disciplineModifier: Double = 1.0, currentTrainingIndex: Int = 1, createdAt: Date = .now) {
        self.id = id
        self.displayName = displayName
        self.level = level
        self.currentXP = currentXP
        self.totalXP = totalXP
        self.rankCode = rankCode
        self.rewardTokens = rewardTokens
        self.penaltyDebt = penaltyDebt
        self.disciplineModifier = disciplineModifier
        self.currentTrainingIndex = currentTrainingIndex
        self.createdAt = createdAt
    }
}

@Model
final class TrainingProtocol {
    var id: UUID
    var title: String
    var weekNumber: Int
    var trainingNumber: Int
    var orderIndex: Int
    var baseXP: Int
    var isMandatory: Bool
    var estimatedDurationMinutes: Int?
    var createdAt: Date

    init(id: UUID = UUID(), title: String, weekNumber: Int, trainingNumber: Int, orderIndex: Int, baseXP: Int, isMandatory: Bool = true, estimatedDurationMinutes: Int? = nil, createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.weekNumber = weekNumber
        self.trainingNumber = trainingNumber
        self.orderIndex = orderIndex
        self.baseXP = baseXP
        self.isMandatory = isMandatory
        self.estimatedDurationMinutes = estimatedDurationMinutes
        self.createdAt = createdAt
    }
}

@Model
final class TrainingExercise {
    var id: UUID
    var trainingProtocol: TrainingProtocol?
    var name: String
    var orderIndex: Int
    var plannedWeightText: String
    var plannedWeightValue: Double?
    var plannedWeightUnit: String
    var plannedRepsText: String
    var plannedRepsMin: Int?
    var plannedRepsMax: Int?
    var plannedDurationSeconds: Int?
    var plannedSets: Int
    var plannedRPE: Int
    var notes: String
    var muscleGroupTags: String
    var progressionType: String

    init(id: UUID = UUID(), trainingProtocol: TrainingProtocol? = nil, name: String, orderIndex: Int, plannedWeightText: String, plannedWeightValue: Double? = nil, plannedWeightUnit: String = "kg", plannedRepsText: String = "", plannedRepsMin: Int? = nil, plannedRepsMax: Int? = nil, plannedDurationSeconds: Int? = nil, plannedSets: Int, plannedRPE: Int, notes: String = "", muscleGroupTags: String = "", progressionType: String) {
        self.id = id
        self.trainingProtocol = trainingProtocol
        self.name = name
        self.orderIndex = orderIndex
        self.plannedWeightText = plannedWeightText
        self.plannedWeightValue = plannedWeightValue
        self.plannedWeightUnit = plannedWeightUnit
        self.plannedRepsText = plannedRepsText
        self.plannedRepsMin = plannedRepsMin
        self.plannedRepsMax = plannedRepsMax
        self.plannedDurationSeconds = plannedDurationSeconds
        self.plannedSets = plannedSets
        self.plannedRPE = plannedRPE
        self.notes = notes
        self.muscleGroupTags = muscleGroupTags
        self.progressionType = progressionType
    }
}

@Model
final class ExerciseProgress {
    var id: UUID
    var exerciseName: String
    var rankCode: String
    var exerciseXP: Int
    var bestWeightValue: Double?
    var bestReps: Int?
    var bestDurationSeconds: Int?
    var bestVolume: Double?
    var suggestedNextWeightValue: Double?
    var suggestedNextWeightText: String?
    var lastUsedWeightValue: Double?
    var lastCompletedSets: Int
    var bestCompletedSets: Int
    var extraSetStreak: Int
    var lastProgressionReason: String?
    var completionsCount: Int
    var lastCompletedAt: Date?

    init(id: UUID = UUID(), exerciseName: String, rankCode: String = "E", exerciseXP: Int = 0, bestWeightValue: Double? = nil, bestReps: Int? = nil, bestDurationSeconds: Int? = nil, bestVolume: Double? = nil, suggestedNextWeightValue: Double? = nil, suggestedNextWeightText: String? = nil, lastUsedWeightValue: Double? = nil, lastCompletedSets: Int = 0, bestCompletedSets: Int = 0, extraSetStreak: Int = 0, lastProgressionReason: String? = nil, completionsCount: Int = 0, lastCompletedAt: Date? = nil) {
        self.id = id
        self.exerciseName = exerciseName
        self.rankCode = rankCode
        self.exerciseXP = exerciseXP
        self.bestWeightValue = bestWeightValue
        self.bestReps = bestReps
        self.bestDurationSeconds = bestDurationSeconds
        self.bestVolume = bestVolume
        self.suggestedNextWeightValue = suggestedNextWeightValue
        self.suggestedNextWeightText = suggestedNextWeightText
        self.lastUsedWeightValue = lastUsedWeightValue
        self.lastCompletedSets = lastCompletedSets
        self.bestCompletedSets = bestCompletedSets
        self.extraSetStreak = extraSetStreak
        self.lastProgressionReason = lastProgressionReason
        self.completionsCount = completionsCount
        self.lastCompletedAt = lastCompletedAt
    }
}

@Model
final class TrainingCompletion {
    var id: UUID
    var trainingProtocol: TrainingProtocol?
    var completedAt: Date
    var totalXPEarned: Int
    var baseXPEarned: Int
    var exerciseXPEarned: Int
    var progressionBonusXPEarned: Int
    var rewardTokensEarned: Int
    var notes: String?
    var wasPerfectCompletion: Bool
    var isReverted: Bool = false
    var revertedAt: Date?

    init(id: UUID = UUID(), trainingProtocol: TrainingProtocol? = nil, completedAt: Date = .now, totalXPEarned: Int, baseXPEarned: Int, exerciseXPEarned: Int, progressionBonusXPEarned: Int, rewardTokensEarned: Int, notes: String? = nil, wasPerfectCompletion: Bool, isReverted: Bool = false, revertedAt: Date? = nil) {
        self.id = id
        self.trainingProtocol = trainingProtocol
        self.completedAt = completedAt
        self.totalXPEarned = totalXPEarned
        self.baseXPEarned = baseXPEarned
        self.exerciseXPEarned = exerciseXPEarned
        self.progressionBonusXPEarned = progressionBonusXPEarned
        self.rewardTokensEarned = rewardTokensEarned
        self.notes = notes
        self.wasPerfectCompletion = wasPerfectCompletion
        self.isReverted = isReverted
        self.revertedAt = revertedAt
    }
}

@Model
final class ExerciseSetLog {
    var id: UUID
    var trainingCompletion: TrainingCompletion?
    var exerciseName: String
    var setNumber: Int
    var actualWeightValue: Double?
    var actualWeightText: String?
    var actualReps: Int?
    var actualDurationSeconds: Int?
    var wasCompleted: Bool
    var isExtraSet: Bool
    var causedWeightIncrease: Bool
    var pointsEarned: Double
    var xpEarned: Int

    init(id: UUID = UUID(), trainingCompletion: TrainingCompletion? = nil, exerciseName: String, setNumber: Int, actualWeightValue: Double? = nil, actualWeightText: String? = nil, actualReps: Int? = nil, actualDurationSeconds: Int? = nil, wasCompleted: Bool, isExtraSet: Bool = false, causedWeightIncrease: Bool = false, pointsEarned: Double = 0, xpEarned: Int = 0) {
        self.id = id
        self.trainingCompletion = trainingCompletion
        self.exerciseName = exerciseName
        self.setNumber = setNumber
        self.actualWeightValue = actualWeightValue
        self.actualWeightText = actualWeightText
        self.actualReps = actualReps
        self.actualDurationSeconds = actualDurationSeconds
        self.wasCompleted = wasCompleted
        self.isExtraSet = isExtraSet
        self.causedWeightIncrease = causedWeightIncrease
        self.pointsEarned = pointsEarned
        self.xpEarned = xpEarned
    }
}

@Model
final class CardioProtocol {
    var id: UUID
    var title: String
    var cardioDescription: String
    var targetSessionsPerWeek: Int
    var maxRecommendedSessionsPerWeek: Int
    var baseXP: Int
    var tokenReward: Int
    var isMandatory: Bool
    var isActive: Bool

    init(id: UUID = UUID(), title: String, description: String, targetSessionsPerWeek: Int = 2, maxRecommendedSessionsPerWeek: Int = 3, baseXP: Int = 50, tokenReward: Int = 1, isMandatory: Bool = true, isActive: Bool = true) {
        self.id = id
        self.title = title
        self.cardioDescription = description
        self.targetSessionsPerWeek = targetSessionsPerWeek
        self.maxRecommendedSessionsPerWeek = maxRecommendedSessionsPerWeek
        self.baseXP = baseXP
        self.tokenReward = tokenReward
        self.isMandatory = isMandatory
        self.isActive = isActive
    }
}

@Model
final class CardioSession {
    var id: UUID
    var completedAt: Date
    var cardioType: String
    var durationMinutes: Int
    var distanceKm: Double?
    var averageSpeedKmh: Double?
    var averagePaceSecondsPerKm: Int?
    var incline: Double?
    var calories: Double?
    var averageHeartRateBPM: Int?
    var totalAscentMeters: Double?
    var perceivedEffortRPE: Int?
    var notes: String?
    var xpEarned: Int
    var progressionBonusXPEarned: Int
    var masteryXPEarned: Int = 0
    var scoringVersion: Int = 1
    var countedTowardMandatoryWeeklyTarget: Bool
    var isReverted: Bool = false
    var revertedAt: Date?

    init(id: UUID = UUID(), completedAt: Date = .now, cardioType: String, durationMinutes: Int, distanceKm: Double? = nil, averageSpeedKmh: Double? = nil, averagePaceSecondsPerKm: Int? = nil, incline: Double? = nil, calories: Double? = nil, averageHeartRateBPM: Int? = nil, totalAscentMeters: Double? = nil, perceivedEffortRPE: Int? = nil, notes: String? = nil, xpEarned: Int, progressionBonusXPEarned: Int, masteryXPEarned: Int = 0, scoringVersion: Int = 1, countedTowardMandatoryWeeklyTarget: Bool, isReverted: Bool = false, revertedAt: Date? = nil) {
        self.id = id
        self.completedAt = completedAt
        self.cardioType = cardioType
        self.durationMinutes = durationMinutes
        self.distanceKm = distanceKm
        self.averageSpeedKmh = averageSpeedKmh
        self.averagePaceSecondsPerKm = averagePaceSecondsPerKm
        self.incline = incline
        self.calories = calories
        self.averageHeartRateBPM = averageHeartRateBPM
        self.totalAscentMeters = totalAscentMeters
        self.perceivedEffortRPE = perceivedEffortRPE
        self.notes = notes
        self.xpEarned = xpEarned
        self.progressionBonusXPEarned = progressionBonusXPEarned
        self.masteryXPEarned = masteryXPEarned
        self.scoringVersion = scoringVersion
        self.countedTowardMandatoryWeeklyTarget = countedTowardMandatoryWeeklyTarget
        self.isReverted = isReverted
        self.revertedAt = revertedAt
    }
}

@Model
final class CardioProgress {
    var id: UUID
    var cardioType: String
    var rankCode: String
    var cardioXP: Int
    var bestDistanceKm: Double?
    var bestDurationMinutes: Int?
    var bestAverageSpeedKmh: Double?
    var bestPaceSecondsPerKm: Int?
    var bestAscentMeters: Double?
    var bestEffortDistanceKm: Double?
    var bestWeeklySessions: Int?
    var completionsCount: Int
    var lastCompletedAt: Date?

    init(id: UUID = UUID(), cardioType: String, rankCode: String = "E", cardioXP: Int = 0, bestDistanceKm: Double? = nil, bestDurationMinutes: Int? = nil, bestAverageSpeedKmh: Double? = nil, bestPaceSecondsPerKm: Int? = nil, bestAscentMeters: Double? = nil, bestEffortDistanceKm: Double? = nil, bestWeeklySessions: Int? = nil, completionsCount: Int = 0, lastCompletedAt: Date? = nil) {
        self.id = id
        self.cardioType = cardioType
        self.rankCode = rankCode
        self.cardioXP = cardioXP
        self.bestDistanceKm = bestDistanceKm
        self.bestDurationMinutes = bestDurationMinutes
        self.bestAverageSpeedKmh = bestAverageSpeedKmh
        self.bestPaceSecondsPerKm = bestPaceSecondsPerKm
        self.bestAscentMeters = bestAscentMeters
        self.bestEffortDistanceKm = bestEffortDistanceKm
        self.bestWeeklySessions = bestWeeklySessions
        self.completionsCount = completionsCount
        self.lastCompletedAt = lastCompletedAt
    }
}

@Model
final class DailyQuest {
    var id: UUID
    var title: String
    var questDescription: String
    var category: String
    var cadence: String
    var targetValue: Double?
    var targetUnit: String?
    var xpReward: Int
    var tokenReward: Int
    var isOptional: Bool
    var isActive: Bool

    init(id: UUID = UUID(), title: String, description: String, category: String, cadence: String = "daily", targetValue: Double? = nil, targetUnit: String? = nil, xpReward: Int, tokenReward: Int, isOptional: Bool = true, isActive: Bool = true) {
        self.id = id
        self.title = title
        self.questDescription = description
        self.category = category
        self.cadence = cadence
        self.targetValue = targetValue
        self.targetUnit = targetUnit
        self.xpReward = xpReward
        self.tokenReward = tokenReward
        self.isOptional = isOptional
        self.isActive = isActive
    }
}

@Model
final class DailyQuestCompletion {
    var id: UUID
    var dailyQuest: DailyQuest?
    var completedAt: Date
    var actualValue: Double?
    var xpEarned: Int
    var tokenEarned: Int
    var isReverted: Bool = false
    var revertedAt: Date?

    init(id: UUID = UUID(), dailyQuest: DailyQuest? = nil, completedAt: Date = .now, actualValue: Double? = nil, xpEarned: Int, tokenEarned: Int, isReverted: Bool = false, revertedAt: Date? = nil) {
        self.id = id
        self.dailyQuest = dailyQuest
        self.completedAt = completedAt
        self.actualValue = actualValue
        self.xpEarned = xpEarned
        self.tokenEarned = tokenEarned
        self.isReverted = isReverted
        self.revertedAt = revertedAt
    }
}

@Model
final class PenaltyReport {
    var id: UUID
    var reportedDate: Date
    var reason: String
    var penaltyType: String
    var xpPenalty: Int
    var penaltyDebtAdded: Int
    var createdAt: Date
    var resolvedAt: Date?
    var isReverted: Bool = false
    var revertedAt: Date?

    init(id: UUID = UUID(), reportedDate: Date = .now, reason: String, penaltyType: String, xpPenalty: Int, penaltyDebtAdded: Int = 1, createdAt: Date = .now, resolvedAt: Date? = nil, isReverted: Bool = false, revertedAt: Date? = nil) {
        self.id = id
        self.reportedDate = reportedDate
        self.reason = reason
        self.penaltyType = penaltyType
        self.xpPenalty = xpPenalty
        self.penaltyDebtAdded = penaltyDebtAdded
        self.createdAt = createdAt
        self.resolvedAt = resolvedAt
        self.isReverted = isReverted
        self.revertedAt = revertedAt
    }
}

@Model
final class ActivityLog {
    var id: UUID
    var date: Date
    var type: String
    var title: String
    var details: String?
    var metadata: String?
    var sourceType: String?
    var sourceID: String?
    var isReverted: Bool = false
    var revertedAt: Date?
    var reversalOfLogID: UUID?
    var xpDelta: Int
    var tokenDelta: Int
    var createdAt: Date

    init(id: UUID = UUID(), date: Date = .now, type: String, title: String, details: String? = nil, metadata: String? = nil, sourceType: String? = nil, sourceID: String? = nil, isReverted: Bool = false, revertedAt: Date? = nil, reversalOfLogID: UUID? = nil, xpDelta: Int = 0, tokenDelta: Int = 0, createdAt: Date = .now) {
        self.id = id
        self.date = date
        self.type = type
        self.title = title
        self.details = details
        self.metadata = metadata
        self.sourceType = sourceType
        self.sourceID = sourceID
        self.isReverted = isReverted
        self.revertedAt = revertedAt
        self.reversalOfLogID = reversalOfLogID
        self.xpDelta = xpDelta
        self.tokenDelta = tokenDelta
        self.createdAt = createdAt
    }
}

@Model
final class Reward {
    var id: UUID
    var title: String
    var rewardDescription: String
    var costTokens: Int
    var category: String
    var isActive: Bool
    var createdAt: Date

    init(id: UUID = UUID(), title: String, description: String, costTokens: Int, category: String, isActive: Bool = true, createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.rewardDescription = description
        self.costTokens = costTokens
        self.category = category
        self.isActive = isActive
        self.createdAt = createdAt
    }
}

@Model
final class RewardRedemption {
    var id: UUID
    var rewardTitle: String
    var redeemedAt: Date
    var costTokens: Int
    var isReverted: Bool = false
    var revertedAt: Date?

    init(id: UUID = UUID(), rewardTitle: String, redeemedAt: Date = .now, costTokens: Int, isReverted: Bool = false, revertedAt: Date? = nil) {
        self.id = id
        self.rewardTitle = rewardTitle
        self.redeemedAt = redeemedAt
        self.costTokens = costTokens
        self.isReverted = isReverted
        self.revertedAt = revertedAt
    }
}

@Model
final class FoodEntry {
    var id: UUID
    var title: String
    var calories: Int
    var protein: Double
    var fat: Double
    var carbs: Double
    var imageData: Data?
    var source: String
    var confidence: Double?
    var createdAt: Date

    init(id: UUID = UUID(), title: String, calories: Int, protein: Double, fat: Double, carbs: Double, imageData: Data? = nil, source: String = "manual", confidence: Double? = nil, createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
        self.imageData = imageData
        self.source = source
        self.confidence = confidence
        self.createdAt = createdAt
    }
}

@Model
final class NutritionGoal {
    var id: UUID
    var dailyCalories: Int
    var dailyProtein: Double
    var dailyFat: Double
    var dailyCarbs: Double

    init(id: UUID = UUID(), dailyCalories: Int = 2200, dailyProtein: Double = 160, dailyFat: Double = 70, dailyCarbs: Double = 240) {
        self.id = id
        self.dailyCalories = dailyCalories
        self.dailyProtein = dailyProtein
        self.dailyFat = dailyFat
        self.dailyCarbs = dailyCarbs
    }
}
