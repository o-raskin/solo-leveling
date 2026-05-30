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

    init(id: UUID = UUID(), trainingProtocol: TrainingProtocol? = nil, completedAt: Date = .now, totalXPEarned: Int, baseXPEarned: Int, exerciseXPEarned: Int, progressionBonusXPEarned: Int, rewardTokensEarned: Int, notes: String? = nil, wasPerfectCompletion: Bool) {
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
    var perceivedEffortRPE: Int?
    var notes: String?
    var xpEarned: Int
    var progressionBonusXPEarned: Int
    var countedTowardMandatoryWeeklyTarget: Bool

    init(id: UUID = UUID(), completedAt: Date = .now, cardioType: String, durationMinutes: Int, distanceKm: Double? = nil, averageSpeedKmh: Double? = nil, averagePaceSecondsPerKm: Int? = nil, incline: Double? = nil, calories: Double? = nil, perceivedEffortRPE: Int? = nil, notes: String? = nil, xpEarned: Int, progressionBonusXPEarned: Int, countedTowardMandatoryWeeklyTarget: Bool) {
        self.id = id
        self.completedAt = completedAt
        self.cardioType = cardioType
        self.durationMinutes = durationMinutes
        self.distanceKm = distanceKm
        self.averageSpeedKmh = averageSpeedKmh
        self.averagePaceSecondsPerKm = averagePaceSecondsPerKm
        self.incline = incline
        self.calories = calories
        self.perceivedEffortRPE = perceivedEffortRPE
        self.notes = notes
        self.xpEarned = xpEarned
        self.progressionBonusXPEarned = progressionBonusXPEarned
        self.countedTowardMandatoryWeeklyTarget = countedTowardMandatoryWeeklyTarget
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
    var bestWeeklySessions: Int?
    var completionsCount: Int
    var lastCompletedAt: Date?

    init(id: UUID = UUID(), cardioType: String, rankCode: String = "E", cardioXP: Int = 0, bestDistanceKm: Double? = nil, bestDurationMinutes: Int? = nil, bestAverageSpeedKmh: Double? = nil, bestPaceSecondsPerKm: Int? = nil, bestWeeklySessions: Int? = nil, completionsCount: Int = 0, lastCompletedAt: Date? = nil) {
        self.id = id
        self.cardioType = cardioType
        self.rankCode = rankCode
        self.cardioXP = cardioXP
        self.bestDistanceKm = bestDistanceKm
        self.bestDurationMinutes = bestDurationMinutes
        self.bestAverageSpeedKmh = bestAverageSpeedKmh
        self.bestPaceSecondsPerKm = bestPaceSecondsPerKm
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

    init(id: UUID = UUID(), dailyQuest: DailyQuest? = nil, completedAt: Date = .now, actualValue: Double? = nil, xpEarned: Int, tokenEarned: Int) {
        self.id = id
        self.dailyQuest = dailyQuest
        self.completedAt = completedAt
        self.actualValue = actualValue
        self.xpEarned = xpEarned
        self.tokenEarned = tokenEarned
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

    init(id: UUID = UUID(), reportedDate: Date = .now, reason: String, penaltyType: String, xpPenalty: Int, penaltyDebtAdded: Int = 1, createdAt: Date = .now, resolvedAt: Date? = nil) {
        self.id = id
        self.reportedDate = reportedDate
        self.reason = reason
        self.penaltyType = penaltyType
        self.xpPenalty = xpPenalty
        self.penaltyDebtAdded = penaltyDebtAdded
        self.createdAt = createdAt
        self.resolvedAt = resolvedAt
    }
}

@Model
final class ActivityLog {
    var id: UUID
    var date: Date
    var type: String
    var title: String
    var details: String?
    var xpDelta: Int
    var tokenDelta: Int
    var createdAt: Date

    init(id: UUID = UUID(), date: Date = .now, type: String, title: String, details: String? = nil, xpDelta: Int = 0, tokenDelta: Int = 0, createdAt: Date = .now) {
        self.id = id
        self.date = date
        self.type = type
        self.title = title
        self.details = details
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

    init(id: UUID = UUID(), rewardTitle: String, redeemedAt: Date = .now, costTokens: Int) {
        self.id = id
        self.rewardTitle = rewardTitle
        self.redeemedAt = redeemedAt
        self.costTokens = costTokens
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

struct ExerciseLogInput {
    var weight: Double?
    var reps: Int?
    var durationSeconds: Int?
    var sets: Int
}

struct ExerciseProgressResult {
    var bonusXP: Int
    var messages: [String]
    var didRankUp: Bool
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
    var tokenReward: Int
    var countedTowardMandatoryWeeklyTarget: Bool
    var messages: [String]
}

enum ProgressionService {
    static let dailyQuestXPCap = 80

    static func xpNeeded(for level: Int) -> Int {
        Int((120 * pow(Double(max(level, 1)), 1.15)).rounded())
    }

    static func rankCode(for level: Int) -> String {
        switch level {
        case 1...9: "E"
        case 10...19: "D"
        case 20...34: "C"
        case 35...49: "B"
        case 50...74: "A"
        default: "S"
        }
    }

    static func rankTitle(for level: Int) -> String { "\(rankCode(for: level))-Rank" }

    static func rankIcon(for rankCode: String) -> String {
        switch rankCode {
        case "E": "shield"
        case "D": "shield.lefthalf.filled"
        case "C": "bolt.shield"
        case "B": "flame"
        case "A": "star.circle"
        default: "sparkles"
        }
    }

    static func masteryRank(for xp: Int) -> String {
        switch xp {
        case 0...99: "E"
        case 100...249: "D"
        case 250...499: "C"
        case 500...899: "B"
        case 900...1499: "A"
        default: "S"
        }
    }

    static func addXP(to profile: UserProfile, xp: Int, tokens: Int = 0) {
        if xp >= 0 {
            profile.totalXP += xp
            profile.currentXP += xp
            while profile.currentXP >= xpNeeded(for: profile.level) {
                profile.currentXP -= xpNeeded(for: profile.level)
                profile.level += 1
            }
        } else {
            profile.currentXP = max(0, profile.currentXP + xp)
        }
        profile.rewardTokens += tokens
        profile.rankCode = rankCode(for: profile.level)
    }

    static func availableDailyQuestXP(existingQuestCompletions: [DailyQuestCompletion], requestedXP: Int, on date: Date = .now, calendar: Calendar = .current) -> Int {
        let earnedToday = existingQuestCompletions
            .filter { calendar.isDate($0.completedAt, inSameDayAs: date) }
            .reduce(0) { $0 + $1.xpEarned }
        return max(0, min(requestedXP, dailyQuestXPCap - earnedToday))
    }

    static func applyPenalty(to profile: UserProfile, type: String) -> Int {
        let isCardioPenalty = type == "missedCardioTraining"
        let basePenalty = isCardioPenalty ? 40 : 60
        let percentage = isCardioPenalty ? 0.10 : 0.15
        let scaledPenalty = Int((Double(xpNeeded(for: profile.level)) * percentage).rounded())
        let streakMultiplier = penaltySeriesMultiplier(forDebt: profile.penaltyDebt)
        let penalty = -Int((Double(max(basePenalty, scaledPenalty)) * streakMultiplier).rounded())
        profile.penaltyDebt = min(profile.penaltyDebt + 1, 5)
        profile.disciplineModifier = max(0.60, profile.disciplineModifier - 0.15)
        addXP(to: profile, xp: penalty)
        return penalty
    }

    static func penaltySeriesMultiplier(forDebt debt: Int) -> Double {
        min(2.0, 1.0 + (Double(max(debt, 0)) * 0.25))
    }

    static func settleTrainingRewards(for profile: UserProfile, rawXP: Int, rawTokens: Int, wasPerfectCompletion: Bool) -> TrainingRewardSettlement {
        let modifierBefore = profile.disciplineModifier
        let finalXP = Int((Double(rawXP) * modifierBefore).rounded())
        let debtPaid = min(max(profile.penaltyDebt, 0), max(rawTokens, 0))
        let finalTokens = max(rawTokens - debtPaid, 0)

        profile.penaltyDebt = max(profile.penaltyDebt - debtPaid, 0)
        addXP(to: profile, xp: finalXP, tokens: finalTokens)
        profile.disciplineModifier = min(1.0, profile.disciplineModifier + (wasPerfectCompletion ? 0.05 : 0.03))

        return TrainingRewardSettlement(
            finalXP: finalXP,
            finalTokens: finalTokens,
            debtPaid: debtPaid,
            disciplineModifierBefore: modifierBefore,
            disciplineModifierAfter: profile.disciplineModifier
        )
    }

    static func canRedeem(_ reward: Reward, with profile: UserProfile) -> Bool {
        profile.rewardTokens >= reward.costTokens
    }

    @discardableResult
    static func redeem(_ reward: Reward, from profile: UserProfile) -> Bool {
        guard canRedeem(reward, with: profile) else { return false }
        profile.rewardTokens -= reward.costTokens
        return true
    }

    static func actionMode(completedSets: Int, plannedSets: Int) -> String {
        completedSets >= plannedSets ? "extra" : "planned"
    }

    static func nextTrainingIndex(after orderIndex: Int) -> Int {
        orderIndex >= 11 ? 1 : orderIndex + 1
    }

    static func applyExerciseLog(progress: ExerciseProgress, input: ExerciseLogInput) -> ExerciseProgressResult {
        var bonus = 0
        var messages: [String] = []
        let oldRank = progress.rankCode
        let volume = input.weight.map { $0 * Double(input.reps ?? 0) * Double(max(input.sets, 1)) }

        if let weight = input.weight, let best = progress.bestWeightValue, weight > best {
            bonus += 20
            messages.append("New weight PR")
        }
        if let reps = input.reps, let best = progress.bestReps, reps > best {
            bonus += 10
            messages.append("New reps PR")
        }
        if let duration = input.durationSeconds, let best = progress.bestDurationSeconds, duration > best {
            bonus += 10
            messages.append("New duration PR")
        }
        if let volume, let best = progress.bestVolume, volume > best {
            bonus += 15
            messages.append("New volume PR")
        }

        progress.bestWeightValue = maxOptional(progress.bestWeightValue, input.weight)
        progress.bestReps = maxOptional(progress.bestReps, input.reps)
        progress.bestDurationSeconds = maxOptional(progress.bestDurationSeconds, input.durationSeconds)
        progress.bestVolume = maxOptional(progress.bestVolume, volume)
        progress.exerciseXP += 10 + bonus
        progress.completionsCount += 1
        progress.lastCompletedAt = .now
        progress.rankCode = masteryRank(for: progress.exerciseXP)

        let didRankUp = progress.rankCode != oldRank
        if didRankUp {
            bonus += 50
            progress.exerciseXP += 50
            progress.rankCode = masteryRank(for: progress.exerciseXP)
            messages.append("Exercise rank-up")
        }
        return ExerciseProgressResult(bonusXP: bonus, messages: messages, didRankUp: didRankUp)
    }

    static func weightMultiplier(newWeight: Double?, referenceWeight: Double?) -> Double {
        guard let newWeight, let referenceWeight, referenceWeight > 0, newWeight > referenceWeight else { return 1.0 }
        let increasePercent = (newWeight - referenceWeight) / referenceWeight
        switch increasePercent {
        case ..<0.05: return 1.1
        case ..<0.10: return 1.25
        case ..<0.15: return 1.5
        case ..<0.25: return 1.75
        default: return 2.0
        }
    }

    static func suggestedNextWeight(currentWeight: Double, progressionType: String) -> Double {
        let increment: Double
        switch progressionType {
        case "unilateral":
            increment = 1
        case "machine", "weighted":
            increment = currentWeight < 40 ? 2.5 : 5
        default:
            increment = 2.5
        }
        return currentWeight + increment
    }

    static func scoreExerciseCompletion(progress: ExerciseProgress, exercise: TrainingExercise, completedSets: Int, extraSets: Int, weight: Double?, reps: Int?, durationSeconds: Int?, didIncreaseWeight: Bool, totalVolume: Double? = nil) -> ExerciseScoringResult {
        let oldRank = progress.rankCode
        let previousBestWeight = progress.bestWeightValue
        let previousBestReps = progress.bestReps
        let previousBestDuration = progress.bestDurationSeconds
        let previousBestVolume = progress.bestVolume
        let cappedExtraSets = min(max(extraSets, 0), 3)
        let plannedCompleted = min(completedSets, exercise.plannedSets)
        let exerciseType = exercise.progressionType
        let isDuration = exerciseType == "duration"
        let isBodyweight = exerciseType == "bodyweight"
        let isWeighted = !isDuration && !isBodyweight
        var xp = plannedCompleted * 10
        var messages: [String] = []

        if plannedCompleted >= exercise.plannedSets {
            xp += 20
        }
        xp += cappedExtraSets * 12
        if extraSets > cappedExtraSets {
            messages.append("Extra set XP capped")
        }

        let fallbackVolume: Double?
        if isDuration {
            fallbackVolume = durationSeconds.map(Double.init)
        } else if isBodyweight {
            fallbackVolume = reps.map { Double($0 * max(completedSets + extraSets, 1)) }
        } else {
            fallbackVolume = weight.map { $0 * Double(reps ?? 0) * Double(max(completedSets + extraSets, 1)) }
        }
        let volume = totalVolume ?? fallbackVolume

        if didIncreaseWeight && isWeighted {
            xp += 10
            messages.append("Weight increased")
        }
        if isWeighted, let weight, let best = previousBestWeight, weight > best {
            xp += 20
            messages.append("New weight PR")
        } else if isWeighted, let weight, previousBestWeight == nil, let planned = exercise.plannedWeightValue, weight > planned {
            xp += 20
            messages.append("New weight PR")
        }
        if !isDuration, let reps, let best = previousBestReps, reps > best {
            xp += 15
            messages.append("New reps PR")
        }
        if isDuration, let durationSeconds, let best = previousBestDuration, durationSeconds > best {
            xp += 20
            messages.append("New duration PR")
        }
        if let volume, let best = previousBestVolume, volume > best {
            xp += 25
            messages.append("New volume PR")
        }

        progress.exerciseXP += xp
        if isWeighted {
            progress.bestWeightValue = maxOptional(progress.bestWeightValue, weight)
        }
        if !isDuration {
            progress.bestReps = maxOptional(progress.bestReps, reps)
        }
        if isDuration {
            progress.bestDurationSeconds = maxOptional(progress.bestDurationSeconds, durationSeconds)
        }
        progress.bestVolume = maxOptional(progress.bestVolume, volume)
        progress.lastUsedWeightValue = weight
        progress.lastCompletedSets = completedSets + extraSets
        progress.bestCompletedSets = max(progress.bestCompletedSets, completedSets + extraSets)
        progress.extraSetStreak = extraSets > 0 ? progress.extraSetStreak + 1 : 0
        progress.completionsCount += 1
        progress.lastCompletedAt = .now

        if let weight, isWeighted, (extraSets > 0 || didIncreaseWeight || messages.contains("New weight PR")) {
            let next = suggestedNextWeight(currentWeight: weight, progressionType: exercise.progressionType)
            progress.suggestedNextWeightValue = next
            progress.suggestedNextWeightText = "\(formatWeight(next)) kg"
            progress.lastProgressionReason = didIncreaseWeight ? "Weight increased" : "Extra sets completed"
        }

        progress.rankCode = masteryRank(for: progress.exerciseXP)
        var finalXP = xp
        let didRankUp = progress.rankCode != oldRank
        if didRankUp {
            finalXP += 50
            progress.exerciseXP += 50
            progress.rankCode = masteryRank(for: progress.exerciseXP)
            messages.append("Exercise rank-up")
        }
        return ExerciseScoringResult(points: Double(finalXP) / 10, xp: finalXP, messages: messages, didRankUp: didRankUp, multiplier: 1.0)
    }

    static func formatWeight(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
    }

    static func cardioSpeed(distanceKm: Double?, durationMinutes: Int) -> Double? {
        guard let distanceKm, distanceKm > 0, durationMinutes > 0 else { return nil }
        return distanceKm / (Double(durationMinutes) / 60)
    }

    static func cardioPaceSecondsPerKm(distanceKm: Double?, durationMinutes: Int) -> Int? {
        guard let distanceKm, distanceKm > 0, durationMinutes > 0 else { return nil }
        return Int((Double(durationMinutes) * 60 / distanceKm).rounded())
    }

    static func weeklyCardioSessions(from sessions: [CardioSession], date: Date = .now, calendar: Calendar = .current) -> [CardioSession] {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        return sessions.filter { interval.contains($0.completedAt) }
    }

    static func weeklyCardioRequirementComplete(from sessions: [CardioSession], date: Date = .now, calendar: Calendar = .current) -> Bool {
        weeklyCardioSessions(from: sessions, date: date, calendar: calendar).filter(\.countedTowardMandatoryWeeklyTarget).count >= 2
    }

    static func evaluateCardioSession(progress: CardioProgress, previousWeeklySessions: Int, durationMinutes: Int, distanceKm: Double?, averageSpeedKmh: Double?, paceSecondsPerKm: Int?) -> CardioXPResult {
        var sessionXP = 0
        var progressionBonus = 0
        var tokens = 0
        var messages: [String] = []
        let counted = previousWeeklySessions < 2

        if previousWeeklySessions < 2 {
            sessionXP += 50
        } else if previousWeeklySessions == 2 {
            sessionXP += 20
            messages.append("Third cardio bonus")
        }

        if previousWeeklySessions == 1 {
            sessionXP += 50
            progressionBonus += 25
            tokens += 1
            messages.append("Weekly cardio target complete")
        }

        if let distanceKm, let best = progress.bestDistanceKm, distanceKm > best {
            progressionBonus += 20
            messages.append("New longest distance")
        }
        if let best = progress.bestDurationMinutes, durationMinutes > best {
            progressionBonus += 15
            messages.append("New longest duration")
        }
        if let averageSpeedKmh, let best = progress.bestAverageSpeedKmh, averageSpeedKmh > best {
            progressionBonus += 20
            messages.append("New best speed")
        }
        if let paceSecondsPerKm, let best = progress.bestPaceSecondsPerKm, paceSecondsPerKm < best {
            progressionBonus += 20
            messages.append("New best pace")
        }

        progress.bestDistanceKm = maxOptional(progress.bestDistanceKm, distanceKm)
        progress.bestDurationMinutes = maxOptional(progress.bestDurationMinutes, durationMinutes)
        progress.bestAverageSpeedKmh = maxOptional(progress.bestAverageSpeedKmh, averageSpeedKmh)
        progress.bestPaceSecondsPerKm = minOptional(progress.bestPaceSecondsPerKm, paceSecondsPerKm)
        progress.bestWeeklySessions = maxOptional(progress.bestWeeklySessions, previousWeeklySessions + 1)
        progress.cardioXP += sessionXP + progressionBonus
        progress.rankCode = masteryRank(for: progress.cardioXP)
        progress.completionsCount += 1
        progress.lastCompletedAt = .now

        return CardioXPResult(sessionXP: sessionXP, progressionBonusXP: progressionBonus, tokenReward: tokens, countedTowardMandatoryWeeklyTarget: counted, messages: messages)
    }

    private static func maxOptional<T: Comparable>(_ lhs: T?, _ rhs: T?) -> T? {
        guard let lhs else { return rhs }
        guard let rhs else { return lhs }
        return max(lhs, rhs)
    }

    private static func minOptional<T: Comparable>(_ lhs: T?, _ rhs: T?) -> T? {
        guard let lhs else { return rhs }
        guard let rhs else { return lhs }
        return min(lhs, rhs)
    }
}

struct NutritionTotals {
    var calories: Int
    var protein: Double
    var fat: Double
    var carbs: Double
    static let zero = NutritionTotals(calories: 0, protein: 0, fat: 0, carbs: 0)
}

enum NutritionService {
    static func totals(for entries: [FoodEntry], on date: Date = .now, calendar: Calendar = .current) -> NutritionTotals {
        entries.filter { calendar.isDate($0.createdAt, inSameDayAs: date) }.reduce(.zero) { partial, entry in
            NutritionTotals(calories: partial.calories + entry.calories, protein: partial.protein + entry.protein, fat: partial.fat + entry.fat, carbs: partial.carbs + entry.carbs)
        }
    }
}

@MainActor
protocol FoodPhotoAnalysisService {
    func analyzeFoodPhoto(_ imageData: Data) async throws -> FoodEntry
}

@MainActor
struct MockFoodPhotoAnalysisService: FoodPhotoAnalysisService {
    func analyzeFoodPhoto(_ imageData: Data) async throws -> FoodEntry {
        FoodEntry(title: "AI Estimate Placeholder", calories: 0, protein: 0, fat: 0, carbs: 0, source: "aiEstimate", confidence: 0)
    }
}

// TODO: Add OpenAIFoodPhotoAnalysisService behind a backend endpoint. Do not ship direct OpenAI API calls or hardcoded API keys in the iOS app.

enum SeedDataService {
    static func seedIfNeeded(modelContext: ModelContext) {
        seedProfileIfNeeded(modelContext: modelContext)
        seedNutritionGoalIfNeeded(modelContext: modelContext)
        seedStrengthProtocolsIfNeeded(modelContext: modelContext)
        seedCardioProtocolIfNeeded(modelContext: modelContext)
        seedDailyQuestsIfNeeded(modelContext: modelContext)
        seedRewardsIfNeeded(modelContext: modelContext)
    }

    private static func seedProfileIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<UserProfile>())) ?? 0) == 0 else { return }
        modelContext.insert(UserProfile())
    }

    private static func seedNutritionGoalIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<NutritionGoal>())) ?? 0) == 0 else { return }
        modelContext.insert(NutritionGoal())
    }

    private static func seedCardioProtocolIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<CardioProtocol>())) ?? 0) == 0 else { return }
        modelContext.insert(CardioProtocol(title: "Weekly Cardio Protocol", description: "Complete 2 cardio sessions per week. A 3rd session is allowed as extra; cardio should be separate from strength training when possible."))
    }

    private static func seedDailyQuestsIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<DailyQuest>())) ?? 0) == 0 else { return }
        [
            DailyQuest(title: "Drink 2L water", description: "Hydration target from the trainer recommendations.", category: "hydration", targetValue: 2, targetUnit: "liters", xpReward: 10, tokenReward: 0),
            DailyQuest(title: "Hit protein goal", description: "Track around 2g protein per kg of body weight.", category: "protein", targetValue: 2, targetUnit: "g/kg", xpReward: 20, tokenReward: 0),
            DailyQuest(title: "Sleep 8 hours", description: "Recovery target for consistent training.", category: "sleep", targetValue: 8, targetUnit: "hours", xpReward: 15, tokenReward: 0),
            DailyQuest(title: "Mobility 5-10 minutes", description: "Short mobility session for recovery and range of motion.", category: "mobility", targetValue: 5, targetUnit: "minutes", xpReward: 10, tokenReward: 0),
            DailyQuest(title: "Log meals", description: "Log meals to keep nutrition visible.", category: "nutrition", xpReward: 10, tokenReward: 0),
            DailyQuest(title: "Light walk / recovery activity", description: "Low-intensity recovery activity. This is not mandatory cardio.", category: "recovery", xpReward: 10, tokenReward: 0),
            DailyQuest(title: "Keep 1-2 rest days", description: "Weekly recovery objective with no training and only light activity.", category: "recovery", cadence: "weekly", targetValue: 1, targetUnit: "rest day", xpReward: 25, tokenReward: 1),
            DailyQuest(title: "Complete scheduled mandatory training", description: "Weekly consistency reward for planned strength and cardio work.", category: "training", cadence: "weekly", xpReward: 50, tokenReward: 1)
        ].forEach(modelContext.insert)
    }

    private static func seedRewardsIfNeeded(modelContext: ModelContext) {
        syncRewardCatalog(modelContext: modelContext)
    }

    private static func syncRewardCatalog(modelContext: ModelContext) {
        let removedRewardTitles = Set(["One Episode Reward", "One Hour Gaming", "No Dishwashing Day"])
        let rewards = (try? modelContext.fetch(FetchDescriptor<Reward>())) ?? []

        for reward in rewards where removedRewardTitles.contains(reward.title) {
            modelContext.delete(reward)
        }

        let activeRewards = rewards.filter { !removedRewardTitles.contains($0.title) }
        let desiredRewards = [
            Reward(title: "Cheat Meal", description: "Cash in for a planned meal off the standard plan.", costTokens: 5, category: "Food"),
            Reward(title: "Coffee Shop Session", description: "Take a focus block to a favorite cafe.", costTokens: 3, category: "Lifestyle"),
            Reward(title: "Desired Purchase Fund", description: "Put progress toward something you have wanted.", costTokens: 10, category: "Shopping"),
            Reward(title: "Travel Fund Contribution", description: "Convert discipline into a future trip deposit.", costTokens: 15, category: "Travel"),
            Reward(title: "Buy Game", description: "Trade discipline for a game purchase.", costTokens: 15, category: "Entertainment")
        ]

        for desiredReward in desiredRewards where !activeRewards.contains(where: { $0.title == desiredReward.title }) {
            modelContext.insert(desiredReward)
        }
    }

    private static func seedStrengthProtocolsIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<TrainingProtocol>())) ?? 0) == 0 else { return }
        let plans = trainingPlans()
        for plan in plans {
            let protocolModel = TrainingProtocol(title: "Training \(plan.number)", weekNumber: plan.week, trainingNumber: plan.number, orderIndex: plan.number, baseXP: baseXP(forExerciseCount: plan.exercises.count), isMandatory: true, estimatedDurationMinutes: plan.exercises.count >= 7 ? 75 : 60)
            modelContext.insert(protocolModel)
            for (index, exercise) in plan.exercises.enumerated() {
                modelContext.insert(TrainingExercise(trainingProtocol: protocolModel, name: exercise.name, orderIndex: index + 1, plannedWeightText: exercise.weightText, plannedWeightValue: exercise.weightValue, plannedRepsText: exercise.repsText, plannedRepsMin: exercise.repsMin, plannedRepsMax: exercise.repsMax, plannedDurationSeconds: exercise.durationSeconds, plannedSets: exercise.sets, plannedRPE: exercise.rpe, notes: exercise.notes, muscleGroupTags: exercise.tags, progressionType: exercise.progressionType))
            }
        }
    }

    private static func baseXP(forExerciseCount count: Int) -> Int {
        switch count {
        case 0...5: 80
        case 6: 100
        default: 120
        }
    }

    private struct TrainingPlan { let week: Int; let number: Int; let exercises: [ExerciseSeed] }
    private struct ExerciseSeed {
        let name: String
        let weightText: String
        let weightValue: Double?
        let repsText: String
        let repsMin: Int?
        let repsMax: Int?
        let durationSeconds: Int?
        let sets: Int
        let rpe: Int
        let notes: String
        let tags: String
        let progressionType: String
    }

    private static func ex(_ name: String, _ weight: String, _ reps: String, sets: Int, rpe: Int, notes: String = "", tags: String = "", type: String? = nil) -> ExerciseSeed {
        let duration = reps.lowercased().contains("s") ? Int(reps.filter(\.isNumber)) : nil
        let values = reps.split(separator: "-").compactMap { Int($0.filter(\.isNumber)) }
        let numericWeight = Double(weight.replacingOccurrences(of: ",", with: ".").split(separator: "x").first?.filter { $0.isNumber || $0 == "." } ?? "")
        let inferredType = type ?? (weight.lowercased().contains("bodyweight") ? "bodyweight" : duration != nil ? "duration" : weight.lowercased().contains("machine") || name.lowercased().contains("machine") ? "machine" : "weighted")
        return ExerciseSeed(name: name, weightText: weight, weightValue: numericWeight, repsText: reps, repsMin: values.first ?? Int(reps.filter(\.isNumber)), repsMax: values.count > 1 ? values.last : nil, durationSeconds: duration, sets: sets, rpe: rpe, notes: notes, tags: tags, progressionType: inferredType)
    }

    private static func trainingPlans() -> [TrainingPlan] {
        [
            TrainingPlan(week: 1, number: 1, exercises: [
                ex("Chest press on machine", "30", "8-10", sets: 3, rpe: 9, tags: "chest,push", type: "machine"),
                ex("Split squat with dumbbells", "7x2", "10-12", sets: 4, rpe: 7, notes: "7kg dumbbell in each hand, 2x each side", tags: "legs,unilateral", type: "unilateral"),
                ex("Lat pulldown with wide grip", "30", "10-12", sets: 3, rpe: 8, tags: "back,pull", type: "machine"),
                ex("Leg flexion on machine", "20", "8-10", sets: 3, rpe: 8, tags: "hamstrings,legs", type: "machine"),
                ex("Forearm flexion with EZ-bar", "10", "10-12", sets: 3, rpe: 9, tags: "arms"),
                ex("Plank", "bodyweight", "45s", sets: 3, rpe: 8, tags: "core", type: "duration")
            ]),
            TrainingPlan(week: 1, number: 2, exercises: [
                ex("RDL", "30", "10", sets: 4, rpe: 7, tags: "posterior chain"),
                ex("45° Leg Press", "empty platform", "10-12", sets: 3, rpe: 9, tags: "legs", type: "machine"),
                ex("Cable row with semi-wide handle", "25", "8-10", sets: 3, rpe: 8, tags: "back,pull", type: "machine"),
                ex("Pec fly on butterfly machine", "10", "8-10", sets: 3, rpe: 8, tags: "chest", type: "machine"),
                ex("Lateral dumbbell raises", "5x2", "8-10", sets: 3, rpe: 9, notes: "5kg dumbbell in each hand", tags: "shoulders"),
                ex("Copenhagen adduction", "bodyweight", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "adductors,core", type: "bodyweight"),
                ex("Side bends with kettlebell", "8", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "core")
            ]),
            TrainingPlan(week: 2, number: 3, exercises: [
                ex("Back squat", "20, 30, 30", "8-10", sets: 3, rpe: 9, tags: "legs"),
                ex("RDL", "35", "8-10", sets: 3, rpe: 8, tags: "posterior chain"),
                ex("Cossack squat with TRX", "bodyweight/TRX", "10-12", sets: 2, rpe: 7, tags: "legs,mobility", type: "bodyweight"),
                ex("Leg flexion on machine", "20", "10-12", sets: 3, rpe: 9, tags: "hamstrings", type: "machine"),
                ex("Reverse nordic curl", "bodyweight", "12", sets: 2, rpe: 8, tags: "quads", type: "bodyweight"),
                ex("Standing calf raises", "5x2", "12-15", sets: 2, rpe: 8, notes: "5kg dumbbell in each hand", tags: "calves")
            ]),
            TrainingPlan(week: 2, number: 4, exercises: [
                ex("Lat pulldown with wide grip", "30", "10-12", sets: 4, rpe: 8, tags: "back,pull", type: "machine"),
                ex("Single arm dumbbell row", "10", "8-10", sets: 6, rpe: 7, notes: "3x each side", tags: "back,unilateral", type: "unilateral"),
                ex("Shoulder press", "7x2", "8-10", sets: 3, rpe: 9, notes: "7kg dumbbell in each hand", tags: "shoulders"),
                ex("Cable forearm extension", "15", "10-12", sets: 3, rpe: 9, tags: "arms", type: "machine"),
                ex("Plank", "bodyweight", "45s", sets: 3, rpe: 8, tags: "core", type: "duration"),
                ex("Russian twist", "5", "45s", sets: 3, rpe: 8, notes: "holding 5kg plate", tags: "core", type: "duration")
            ]),
            TrainingPlan(week: 2, number: 5, exercises: [
                ex("Hip thrust", "30", "10-12", sets: 4, rpe: 8, tags: "glutes"),
                ex("Chest press on machine", "30", "10-12", sets: 3, rpe: 8, tags: "chest", type: "machine"),
                ex("Lateral dumbbell raises", "5x2", "10-12", sets: 3, rpe: 9, notes: "5kg dumbbell in each hand", tags: "shoulders"),
                ex("Forearm flexion with EZ-bar", "12.5", "8-10", sets: 3, rpe: 9, tags: "arms"),
                ex("Split squat with dumbbells", "7x2", "10-12", sets: 6, rpe: 7, notes: "7kg dumbbell in each hand, 3x each side", tags: "legs,unilateral", type: "unilateral"),
                ex("Leg extension", "25", "10-12", sets: 3, rpe: 9, tags: "quads", type: "machine")
            ]),
            TrainingPlan(week: 3, number: 6, exercises: [
                ex("Bulgarian split squat", "5x2", "8-10", sets: 4, rpe: 8, notes: "5kg dumbbell in each hand, 2x each side", tags: "legs,unilateral", type: "unilateral"),
                ex("Hip thrust", "40", "8-10", sets: 3, rpe: 9, tags: "glutes"),
                ex("Cossack squat with TRX", "bodyweight/TRX", "10-12", sets: 3, rpe: 7, tags: "legs,mobility", type: "bodyweight"),
                ex("Leg adduction", "25", "10-12", sets: 3, rpe: 9, tags: "adductors", type: "machine"),
                ex("Leg flexion on machine", "25", "8-10", sets: 3, rpe: 9, tags: "hamstrings", type: "machine"),
                ex("Standing calf raises", "6x2", "12-15", sets: 2, rpe: 8, notes: "6kg dumbbell in each hand", tags: "calves")
            ]),
            TrainingPlan(week: 3, number: 7, exercises: [
                ex("Chest press with dumbbells", "10x2", "8-10", sets: 4, rpe: 8, notes: "10kg dumbbell in each hand, 2x each side", tags: "chest"),
                ex("Shoulder press", "7x2", "10-12", sets: 3, rpe: 9, notes: "7kg dumbbell in each hand", tags: "shoulders"),
                ex("Pec fly on butterfly machine", "10", "8-10", sets: 3, rpe: 8, tags: "chest", type: "machine"),
                ex("Forearm flexion with EZ-bar", "12.5", "10-12", sets: 3, rpe: 9, tags: "arms"),
                ex("Half-crunches", "bodyweight", "30s", sets: 3, rpe: 8, tags: "core", type: "duration"),
                ex("Side bends with kettlebell", "8", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "core")
            ]),
            TrainingPlan(week: 3, number: 8, exercises: [
                ex("Back squat", "30", "10-12", sets: 4, rpe: 8, tags: "legs"),
                ex("Lat pulldown with wide grip", "40", "8-10", sets: 3, rpe: 8, tags: "back", type: "machine"),
                ex("Single arm dumbbell row", "10", "10-12", sets: 6, rpe: 7, notes: "3x each side", tags: "back,unilateral", type: "unilateral"),
                ex("Cable forearm extension", "15", "10-12", sets: 3, rpe: 9, tags: "arms", type: "machine"),
                ex("Leg extension", "30", "8-10", sets: 3, rpe: 9, tags: "quads", type: "machine"),
                ex("Leg adduction", "25", "10-12", sets: 3, rpe: 9, tags: "adductors", type: "machine")
            ]),
            TrainingPlan(week: 4, number: 9, exercises: [
                ex("45° Leg Press", "20", "8-10", sets: 3, rpe: 9, tags: "legs", type: "machine"),
                ex("RDL", "35", "10-12", sets: 3, rpe: 8, tags: "posterior chain"),
                ex("Leg abduction", "30", "10-12", sets: 3, rpe: 8, tags: "abductors", type: "machine"),
                ex("Reverse nordic curl", "5", "12", sets: 2, rpe: 7, notes: "holding 5kg plate", tags: "quads"),
                ex("Standing calf raises", "6x2", "12-15", sets: 3, rpe: 7, notes: "6kg dumbbell in each hand", tags: "calves")
            ]),
            TrainingPlan(week: 4, number: 10, exercises: [
                ex("Cable row with semi-wide handle", "30", "8-10", sets: 3, rpe: 8, tags: "back", type: "machine"),
                ex("Lat pulldown with wide grip", "35", "8-10", sets: 3, rpe: 8, tags: "back", type: "machine"),
                ex("Shoulder press", "8x2", "8-10", sets: 3, rpe: 8, notes: "8kg dumbbell in each hand", tags: "shoulders"),
                ex("Lateral dumbbell raises", "5x2", "10-12", sets: 3, rpe: 9, notes: "5kg dumbbell in each hand", tags: "shoulders"),
                ex("Cable forearm extension", "20", "8-10", sets: 3, rpe: 9, tags: "arms", type: "machine"),
                ex("Russian twist", "5", "45s", sets: 3, rpe: 7, notes: "holding 5kg plate", tags: "core", type: "duration"),
                ex("Half-crunches", "bodyweight", "30s", sets: 3, rpe: 7, notes: "holding 5kg plate if possible", tags: "core", type: "duration")
            ]),
            TrainingPlan(week: 4, number: 11, exercises: [
                ex("Hip thrust", "40", "8-10", sets: 3, rpe: 8, tags: "glutes"),
                ex("Back squat", "35", "8-10", sets: 3, rpe: 8, tags: "legs"),
                ex("Chest press with dumbbells", "10x2", "8-10", sets: 4, rpe: 8, notes: "10kg dumbbell in each hand, 2x each side", tags: "chest"),
                ex("Forearm flexion with EZ-bar", "12.5", "10-12", sets: 3, rpe: 9, tags: "arms"),
                ex("Copenhagen adduction", "bodyweight", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "adductors,core", type: "bodyweight"),
                ex("Side bends with kettlebell", "8", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "core")
            ])
        ]
    }
}
