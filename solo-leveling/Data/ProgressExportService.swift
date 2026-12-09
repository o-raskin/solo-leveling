import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct ProgressExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    static var writableContentTypes: [UTType] { [.json] }

    var data: Data

    init() {
        self.data = Data()
    }

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

enum ProgressPersistenceError: LocalizedError {
    case unsupportedVersion(Int)

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version):
            return "This progress file uses unsupported export version \(version)."
        }
    }
}

struct ProgressImportSummary {
    var importedExercises: Int
    var importedCardioProgress: Int
    var importedActivities: Int
    var importedTrainingCompletions: Int
    var importedSetLogs: Int
    var importedCardioSessions: Int
    var importedQuestCompletions: Int
    var importedPenalties: Int
    var importedRewardRedemptions: Int
    var importedFoodEntries: Int

    var totalRecords: Int {
        importedExercises
            + importedCardioProgress
            + importedActivities
            + importedTrainingCompletions
            + importedSetLogs
            + importedCardioSessions
            + importedQuestCompletions
            + importedPenalties
            + importedRewardRedemptions
            + importedFoodEntries
    }
}

@MainActor
enum ProgressExportService {
    static let currentExportVersion = 4
    static let supportedExportVersions = 1...currentExportVersion
    private static let maximumImportedLevel = 10_000
    private static let maximumImportedProgressXP = 1_000_000_000
    private static let maximumImportedRewardTokens = 1_000_000
    private static let maximumImportedCount = 1_000_000

    struct Payload: Codable {
        let exportVersion: Int
        let exportedAt: Date
        let appName: String
        let schemaVersion: String
        let profile: ProfilePayload?
        let exercises: [ExercisePayload]
        let cardio: [CardioPayload]
        let activities: [ActivityPayload]
        let trainingCompletions: [TrainingCompletionPayload]
        let exerciseSetLogs: [ExerciseSetLogPayload]
        let cardioSessions: [CardioSessionPayload]
        let questCompletions: [DailyQuestCompletionPayload]
        let penalties: [PenaltyPayload]
        let rewardRedemptions: [RewardRedemptionPayload]
        let foodEntries: [FoodEntryPayload]
        let nutritionGoals: [NutritionGoalPayload]

        init(
            exportVersion: Int,
            exportedAt: Date,
            appName: String,
            schemaVersion: String,
            profile: ProfilePayload?,
            exercises: [ExercisePayload],
            cardio: [CardioPayload],
            activities: [ActivityPayload],
            trainingCompletions: [TrainingCompletionPayload] = [],
            exerciseSetLogs: [ExerciseSetLogPayload] = [],
            cardioSessions: [CardioSessionPayload] = [],
            questCompletions: [DailyQuestCompletionPayload] = [],
            penalties: [PenaltyPayload] = [],
            rewardRedemptions: [RewardRedemptionPayload] = [],
            foodEntries: [FoodEntryPayload] = [],
            nutritionGoals: [NutritionGoalPayload] = []
        ) {
            self.exportVersion = exportVersion
            self.exportedAt = exportedAt
            self.appName = appName
            self.schemaVersion = schemaVersion
            self.profile = profile
            self.exercises = exercises
            self.cardio = cardio
            self.activities = activities
            self.trainingCompletions = trainingCompletions
            self.exerciseSetLogs = exerciseSetLogs
            self.cardioSessions = cardioSessions
            self.questCompletions = questCompletions
            self.penalties = penalties
            self.rewardRedemptions = rewardRedemptions
            self.foodEntries = foodEntries
            self.nutritionGoals = nutritionGoals
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            exportVersion = try container.decode(Int.self, forKey: .exportVersion)
            exportedAt = try container.decode(Date.self, forKey: .exportedAt)
            appName = try container.decode(String.self, forKey: .appName)
            schemaVersion = try container.decode(String.self, forKey: .schemaVersion)
            profile = try container.decodeIfPresent(ProfilePayload.self, forKey: .profile)
            exercises = try container.decodeIfPresent([ExercisePayload].self, forKey: .exercises) ?? []
            cardio = try container.decodeIfPresent([CardioPayload].self, forKey: .cardio) ?? []
            activities = try container.decodeIfPresent([ActivityPayload].self, forKey: .activities) ?? []
            trainingCompletions = try container.decodeIfPresent([TrainingCompletionPayload].self, forKey: .trainingCompletions) ?? []
            exerciseSetLogs = try container.decodeIfPresent([ExerciseSetLogPayload].self, forKey: .exerciseSetLogs) ?? []
            cardioSessions = try container.decodeIfPresent([CardioSessionPayload].self, forKey: .cardioSessions) ?? []
            questCompletions = try container.decodeIfPresent([DailyQuestCompletionPayload].self, forKey: .questCompletions) ?? []
            penalties = try container.decodeIfPresent([PenaltyPayload].self, forKey: .penalties) ?? []
            rewardRedemptions = try container.decodeIfPresent([RewardRedemptionPayload].self, forKey: .rewardRedemptions) ?? []
            foodEntries = try container.decodeIfPresent([FoodEntryPayload].self, forKey: .foodEntries) ?? []
            nutritionGoals = try container.decodeIfPresent([NutritionGoalPayload].self, forKey: .nutritionGoals) ?? []
        }
    }

    struct ProfilePayload: Codable {
        let level: Int
        let currentXP: Int
        let totalXP: Int
        let rankCode: String
        let rewardTokens: Int
        let penaltyDebt: Int
        let currentTrainingIndex: Int
        let disciplineModifier: Double?
    }

    struct ExercisePayload: Codable {
        let exerciseName: String
        let rankCode: String
        let exerciseXP: Int
        let bestWeightValue: Double?
        let bestReps: Int?
        let bestDurationSeconds: Int?
        let bestVolume: Double?
        let suggestedNextWeightValue: Double?
        let suggestedNextWeightText: String?
        let lastUsedWeightValue: Double?
        let bestCompletedSets: Int
        let extraSetStreak: Int
        let lastProgressionReason: String?
        let lastCompletedSets: Int?
        let completionsCount: Int?
        let lastCompletedAt: Date?
    }

    struct CardioPayload: Codable {
        let cardioType: String
        let rankCode: String
        let cardioXP: Int
        let bestDistanceKm: Double?
        let bestDurationMinutes: Int?
        let bestAverageSpeedKmh: Double?
        let bestPaceSecondsPerKm: Int?
        let bestAscentMeters: Double?
        let bestEffortDistanceKm: Double?
        let completionsCount: Int
        let bestWeeklySessions: Int?
        let lastCompletedAt: Date?

        init(
            cardioType: String,
            rankCode: String,
            cardioXP: Int,
            bestDistanceKm: Double?,
            bestDurationMinutes: Int?,
            bestAverageSpeedKmh: Double?,
            bestPaceSecondsPerKm: Int?,
            bestAscentMeters: Double?,
            bestEffortDistanceKm: Double?,
            completionsCount: Int,
            bestWeeklySessions: Int? = nil,
            lastCompletedAt: Date? = nil
        ) {
            self.cardioType = cardioType
            self.rankCode = rankCode
            self.cardioXP = cardioXP
            self.bestDistanceKm = bestDistanceKm
            self.bestDurationMinutes = bestDurationMinutes
            self.bestAverageSpeedKmh = bestAverageSpeedKmh
            self.bestPaceSecondsPerKm = bestPaceSecondsPerKm
            self.bestAscentMeters = bestAscentMeters
            self.bestEffortDistanceKm = bestEffortDistanceKm
            self.completionsCount = completionsCount
            self.bestWeeklySessions = bestWeeklySessions
            self.lastCompletedAt = lastCompletedAt
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            cardioType = try container.decode(String.self, forKey: .cardioType)
            rankCode = try container.decode(String.self, forKey: .rankCode)
            cardioXP = try container.decode(Int.self, forKey: .cardioXP)
            bestDistanceKm = try container.decodeIfPresent(Double.self, forKey: .bestDistanceKm)
            bestDurationMinutes = try container.decodeIfPresent(Int.self, forKey: .bestDurationMinutes)
            bestAverageSpeedKmh = try container.decodeIfPresent(Double.self, forKey: .bestAverageSpeedKmh)
            bestPaceSecondsPerKm = try container.decodeIfPresent(Int.self, forKey: .bestPaceSecondsPerKm)
            bestAscentMeters = try container.decodeIfPresent(Double.self, forKey: .bestAscentMeters)
            bestEffortDistanceKm = try container.decodeIfPresent(Double.self, forKey: .bestEffortDistanceKm)
            completionsCount = try container.decode(Int.self, forKey: .completionsCount)
            bestWeeklySessions = try container.decodeIfPresent(Int.self, forKey: .bestWeeklySessions)
            lastCompletedAt = try container.decodeIfPresent(Date.self, forKey: .lastCompletedAt)
        }
    }

    struct ActivityPayload: Codable {
        let id: UUID?
        let date: Date
        let type: String
        let title: String
        let details: String?
        let metadata: String?
        let sourceType: String?
        let sourceID: String?
        let isReverted: Bool?
        let revertedAt: Date?
        let reversalOfLogID: UUID?
        let xpDelta: Int
        let tokenDelta: Int
        let createdAt: Date?

        init(activity: ActivityLog) {
            id = activity.id
            date = activity.date
            type = activity.type
            title = activity.title
            details = activity.details
            metadata = activity.metadata
            sourceType = activity.sourceType
            sourceID = activity.sourceID
            isReverted = activity.isReverted
            revertedAt = activity.revertedAt
            reversalOfLogID = activity.reversalOfLogID
            xpDelta = activity.xpDelta
            tokenDelta = activity.tokenDelta
            createdAt = activity.createdAt
        }

        init(date: Date, type: String, title: String, details: String?, xpDelta: Int, tokenDelta: Int) {
            id = nil
            self.date = date
            self.type = type
            self.title = title
            self.details = details
            metadata = nil
            sourceType = nil
            sourceID = nil
            isReverted = nil
            revertedAt = nil
            reversalOfLogID = nil
            self.xpDelta = xpDelta
            self.tokenDelta = tokenDelta
            createdAt = nil
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            id = try container.decodeIfPresent(UUID.self, forKey: .id)
            date = try container.decode(Date.self, forKey: .date)
            type = try container.decode(String.self, forKey: .type)
            title = try container.decode(String.self, forKey: .title)
            details = try container.decodeIfPresent(String.self, forKey: .details)
            metadata = try container.decodeIfPresent(String.self, forKey: .metadata)
            sourceType = try container.decodeIfPresent(String.self, forKey: .sourceType)
            sourceID = try container.decodeIfPresent(String.self, forKey: .sourceID)
            isReverted = try container.decodeIfPresent(Bool.self, forKey: .isReverted)
            revertedAt = try container.decodeIfPresent(Date.self, forKey: .revertedAt)
            reversalOfLogID = try container.decodeIfPresent(UUID.self, forKey: .reversalOfLogID)
            xpDelta = try container.decode(Int.self, forKey: .xpDelta)
            tokenDelta = try container.decode(Int.self, forKey: .tokenDelta)
            createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        }
    }

    struct TrainingCompletionPayload: Codable {
        let id: UUID
        let trainingProtocolID: UUID?
        let trainingNumber: Int?
        let completedAt: Date
        let totalXPEarned: Int
        let baseXPEarned: Int
        let exerciseXPEarned: Int
        let progressionBonusXPEarned: Int
        let rewardTokensEarned: Int
        let notes: String?
        let wasPerfectCompletion: Bool
        let isReverted: Bool
        let revertedAt: Date?
    }

    struct ExerciseSetLogPayload: Codable {
        let id: UUID
        let trainingCompletionID: UUID?
        let exerciseName: String
        let setNumber: Int
        let actualWeightValue: Double?
        let actualWeightText: String?
        let actualReps: Int?
        let actualDurationSeconds: Int?
        let wasCompleted: Bool
        let isExtraSet: Bool
        let causedWeightIncrease: Bool
        let pointsEarned: Double
        let xpEarned: Int
    }

    struct CardioSessionPayload: Codable {
        let id: UUID
        let completedAt: Date
        let cardioType: String
        let durationMinutes: Int
        let distanceKm: Double?
        let averageSpeedKmh: Double?
        let averagePaceSecondsPerKm: Int?
        let incline: Double?
        let calories: Double?
        let averageHeartRateBPM: Int?
        let totalAscentMeters: Double?
        let perceivedEffortRPE: Int?
        let notes: String?
        let xpEarned: Int
        let progressionBonusXPEarned: Int
        let masteryXPEarned: Int
        let scoringVersion: Int
        let countedTowardMandatoryWeeklyTarget: Bool
        let isReverted: Bool
        let revertedAt: Date?
    }

    struct DailyQuestCompletionPayload: Codable {
        let id: UUID
        let questID: UUID?
        let questTitle: String?
        let completedAt: Date
        let actualValue: Double?
        let xpEarned: Int
        let tokenEarned: Int
        let isReverted: Bool
        let revertedAt: Date?
    }

    struct PenaltyPayload: Codable {
        let id: UUID
        let reportedDate: Date
        let reason: String
        let penaltyType: String
        let xpPenalty: Int
        let penaltyDebtAdded: Int
        let createdAt: Date
        let resolvedAt: Date?
        let isReverted: Bool
        let revertedAt: Date?
    }

    struct RewardRedemptionPayload: Codable {
        let id: UUID
        let rewardTitle: String
        let redeemedAt: Date
        let costTokens: Int
        let isReverted: Bool
        let revertedAt: Date?
    }

    struct FoodEntryPayload: Codable {
        let id: UUID
        let title: String
        let calories: Int
        let protein: Double
        let fat: Double
        let carbs: Double
        let imageData: Data?
        let source: String
        let confidence: Double?
        let createdAt: Date
    }

    struct NutritionGoalPayload: Codable {
        let id: UUID
        let dailyCalories: Int
        let dailyProtein: Double
        let dailyFat: Double
        let dailyCarbs: Double
    }

    static func document(modelContext: ModelContext) throws -> ProgressExportDocument {
        ProgressExportDocument(data: try data(modelContext: modelContext))
    }

    static func data(modelContext: ModelContext) throws -> Data {
        try data(
            profile: fetchFirstProfile(modelContext: modelContext),
            exercises: modelContext.fetch(FetchDescriptor<ExerciseProgress>()),
            cardio: modelContext.fetch(FetchDescriptor<CardioProgress>()),
            activities: modelContext.fetch(FetchDescriptor<ActivityLog>()),
            trainingCompletions: modelContext.fetch(FetchDescriptor<TrainingCompletion>()),
            setLogs: modelContext.fetch(FetchDescriptor<ExerciseSetLog>()),
            cardioSessions: modelContext.fetch(FetchDescriptor<CardioSession>()),
            questCompletions: modelContext.fetch(FetchDescriptor<DailyQuestCompletion>()),
            penalties: modelContext.fetch(FetchDescriptor<PenaltyReport>()),
            rewardRedemptions: modelContext.fetch(FetchDescriptor<RewardRedemption>()),
            foodEntries: modelContext.fetch(FetchDescriptor<FoodEntry>()),
            nutritionGoals: modelContext.fetch(FetchDescriptor<NutritionGoal>())
        )
    }

    static func data(
        profile: UserProfile?,
        exercises: [ExerciseProgress],
        cardio: [CardioProgress],
        activities: [ActivityLog]
    ) throws -> Data {
        try data(
            profile: profile,
            exercises: exercises,
            cardio: cardio,
            activities: activities,
            trainingCompletions: [],
            setLogs: [],
            cardioSessions: [],
            questCompletions: [],
            penalties: [],
            rewardRedemptions: [],
            foodEntries: [],
            nutritionGoals: []
        )
    }

    static func data(
        profile: UserProfile?,
        exercises: [ExerciseProgress],
        cardio: [CardioProgress],
        activities: [ActivityLog],
        trainingCompletions: [TrainingCompletion],
        setLogs: [ExerciseSetLog],
        cardioSessions: [CardioSession],
        questCompletions: [DailyQuestCompletion],
        penalties: [PenaltyReport],
        rewardRedemptions: [RewardRedemption],
        foodEntries: [FoodEntry],
        nutritionGoals: [NutritionGoal]
    ) throws -> Data {
        let payload = Payload(
            exportVersion: currentExportVersion,
            exportedAt: .now,
            appName: "ShadowFit",
            schemaVersion: ShadowFitModelContainerFactory.persistentConfigurationName,
            profile: profile.map {
                ProfilePayload(
                    level: $0.level,
                    currentXP: $0.currentXP,
                    totalXP: $0.totalXP,
                    rankCode: $0.rankCode,
                    rewardTokens: $0.rewardTokens,
                    penaltyDebt: $0.penaltyDebt,
                    currentTrainingIndex: $0.currentTrainingIndex,
                    disciplineModifier: $0.disciplineModifier
                )
            },
            exercises: exercises.map(ExercisePayload.init),
            cardio: cardio.map(CardioPayload.init),
            activities: activities.map(ActivityPayload.init),
            trainingCompletions: trainingCompletions.map(TrainingCompletionPayload.init),
            exerciseSetLogs: setLogs.map(ExerciseSetLogPayload.init),
            cardioSessions: cardioSessions.map(CardioSessionPayload.init),
            questCompletions: questCompletions.map(DailyQuestCompletionPayload.init),
            penalties: penalties.map(PenaltyPayload.init),
            rewardRedemptions: rewardRedemptions.map(RewardRedemptionPayload.init),
            foodEntries: foodEntries.map(FoodEntryPayload.init),
            nutritionGoals: nutritionGoals.map(NutritionGoalPayload.init)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    static func document(
        profile: UserProfile?,
        exercises: [ExerciseProgress],
        cardio: [CardioProgress],
        activities: [ActivityLog]
    ) throws -> ProgressExportDocument {
        ProgressExportDocument(data: try data(profile: profile, exercises: exercises, cardio: cardio, activities: activities))
    }

    static func payload(from data: Data) throws -> Payload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Payload.self, from: data)
    }

    @discardableResult
    static func applyImportedProgress(_ payload: Payload, modelContext: ModelContext) throws -> ProgressImportSummary {
        guard supportedExportVersions.contains(payload.exportVersion) else {
            throw ProgressPersistenceError.unsupportedVersion(payload.exportVersion)
        }

        do {
            return try applyImportedProgressChanges(payload, modelContext: modelContext)
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    private static func applyImportedProgressChanges(
        _ payload: Payload,
        modelContext: ModelContext
    ) throws -> ProgressImportSummary {
        let profiles = try modelContext.fetch(FetchDescriptor<UserProfile>())
        let exerciseProgress = try modelContext.fetch(FetchDescriptor<ExerciseProgress>())
        let cardioProgress = try modelContext.fetch(FetchDescriptor<CardioProgress>())
        let trainingProtocols = try modelContext.fetch(FetchDescriptor<TrainingProtocol>())
        let dailyQuests = try modelContext.fetch(FetchDescriptor<DailyQuest>())
        let trainingCompletions = try modelContext.fetch(FetchDescriptor<TrainingCompletion>())
        let setLogs = try modelContext.fetch(FetchDescriptor<ExerciseSetLog>())
        let cardioSessions = try modelContext.fetch(FetchDescriptor<CardioSession>())
        let questCompletions = try modelContext.fetch(FetchDescriptor<DailyQuestCompletion>())
        let penalties = try modelContext.fetch(FetchDescriptor<PenaltyReport>())
        let rewardRedemptions = try modelContext.fetch(FetchDescriptor<RewardRedemption>())
        let foodEntries = try modelContext.fetch(FetchDescriptor<FoodEntry>())
        let nutritionGoals = try modelContext.fetch(FetchDescriptor<NutritionGoal>())
        let activityLogs = try modelContext.fetch(FetchDescriptor<ActivityLog>())

        if let importedProfile = payload.profile {
            let profile = profiles.sorted { $0.createdAt < $1.createdAt }.first ?? UserProfile()
            profile.level = clamped(importedProfile.level, to: 1...maximumImportedLevel)
            profile.currentXP = clamped(
                importedProfile.currentXP,
                to: 0...max(0, ProgressionService.xpNeeded(for: profile.level) - 1)
            )
            profile.totalXP = clamped(importedProfile.totalXP, to: 0...maximumImportedProgressXP)
            profile.rankCode = ProgressionService.rankCode(for: profile.level)
            profile.rewardTokens = clamped(importedProfile.rewardTokens, to: 0...maximumImportedRewardTokens)
            profile.penaltyDebt = clamped(importedProfile.penaltyDebt, to: 0...5)
            profile.currentTrainingIndex = min(max(importedProfile.currentTrainingIndex, 1), 11)
            profile.disciplineModifier = min(max(importedProfile.disciplineModifier ?? 1.0, 0.6), 1.0)
            if profiles.isEmpty {
                modelContext.insert(profile)
            }
        }

        var exerciseProgressByKey: [String: ExerciseProgress] = [:]
        for progress in exerciseProgress {
            let key = ProgressionService.exerciseProgressKey(for: progress.exerciseName)
            exerciseProgressByKey[key] = exerciseProgressByKey[key] ?? progress
        }

        var importedExerciseCount = 0
        for importedExercise in payload.exercises {
            let importedKey = ProgressionService.exerciseProgressKey(for: importedExercise.exerciseName)
            let existingProgress = exerciseProgressByKey[importedKey]
            let progress = existingProgress
                ?? ExerciseProgress(exerciseName: ProgressionService.canonicalExerciseName(for: importedExercise.exerciseName))
            progress.exerciseXP = clamped(importedExercise.exerciseXP, to: 0...maximumImportedProgressXP)
            progress.rankCode = ProgressionService.masteryRank(for: progress.exerciseXP)
            progress.bestWeightValue = sanitizedMetric(importedExercise.bestWeightValue, maximum: 100_000)
            progress.bestReps = sanitizedOptionalCount(importedExercise.bestReps, maximum: 1_000_000)
            progress.bestDurationSeconds = sanitizedOptionalCount(importedExercise.bestDurationSeconds, maximum: 1_000_000)
            progress.bestVolume = sanitizedMetric(importedExercise.bestVolume, maximum: 1_000_000_000_000)
            progress.suggestedNextWeightValue = sanitizedMetric(importedExercise.suggestedNextWeightValue, maximum: 100_000)
            progress.suggestedNextWeightText = importedExercise.suggestedNextWeightText
            progress.lastUsedWeightValue = sanitizedMetric(importedExercise.lastUsedWeightValue, maximum: 100_000)
            progress.bestCompletedSets = clamped(importedExercise.bestCompletedSets, to: 0...maximumImportedCount)
            progress.extraSetStreak = clamped(importedExercise.extraSetStreak, to: 0...maximumImportedCount)
            progress.lastProgressionReason = importedExercise.lastProgressionReason
            progress.lastCompletedSets = clamped(
                importedExercise.lastCompletedSets ?? progress.lastCompletedSets,
                to: 0...maximumImportedCount
            )
            progress.completionsCount = clamped(
                importedExercise.completionsCount ?? progress.completionsCount,
                to: 0...maximumImportedCount
            )
            progress.lastCompletedAt = importedExercise.lastCompletedAt ?? progress.lastCompletedAt
            if existingProgress == nil {
                modelContext.insert(progress)
                exerciseProgressByKey[importedKey] = progress
            }
            importedExerciseCount += 1
        }

        var cardioProgressByType: [String: CardioProgress] = [:]
        for progress in cardioProgress {
            let key = normalizedCardioType(progress.cardioType)
            cardioProgressByType[key] = cardioProgressByType[key] ?? progress
        }

        var importedCardioProgressCount = 0
        for importedCardio in payload.cardio {
            let importedKey = normalizedCardioType(importedCardio.cardioType)
            let existingProgress = cardioProgressByType[importedKey]
            let progress = existingProgress ?? CardioProgress(cardioType: importedKey)
            progress.cardioType = importedKey
            progress.cardioXP = clamped(importedCardio.cardioXP, to: 0...maximumImportedProgressXP)
            progress.rankCode = ProgressionService.masteryRank(for: progress.cardioXP)
            progress.bestDistanceKm = sanitizedMetric(importedCardio.bestDistanceKm, maximum: 1_000)
            progress.bestDurationMinutes = sanitizedOptionalCount(importedCardio.bestDurationMinutes, maximum: 100_000)
            progress.bestAverageSpeedKmh = sanitizedMetric(importedCardio.bestAverageSpeedKmh, maximum: 1_000)
            progress.bestPaceSecondsPerKm = sanitizedOptionalCount(importedCardio.bestPaceSecondsPerKm, maximum: 1_000_000)
            progress.bestAscentMeters = sanitizedMetric(importedCardio.bestAscentMeters, maximum: 1_000_000)
            progress.bestEffortDistanceKm = sanitizedMetric(importedCardio.bestEffortDistanceKm, maximum: 10_000)
            progress.completionsCount = clamped(importedCardio.completionsCount, to: 0...maximumImportedCount)
            progress.bestWeeklySessions = sanitizedOptionalCount(
                importedCardio.bestWeeklySessions ?? progress.bestWeeklySessions,
                maximum: maximumImportedCount
            )
            progress.lastCompletedAt = importedCardio.lastCompletedAt ?? progress.lastCompletedAt
            if existingProgress == nil {
                modelContext.insert(progress)
                cardioProgressByType[importedKey] = progress
            }
            importedCardioProgressCount += 1
        }

        var importedTrainingCount = 0
        for item in payload.trainingCompletions {
            let protocolModel = trainingProtocols.first { $0.id == item.trainingProtocolID }
                ?? trainingProtocols.first { $0.trainingNumber == item.trainingNumber }
            let completion = trainingCompletions.first { $0.id == item.id } ?? TrainingCompletion(
                id: item.id,
                trainingProtocol: protocolModel,
                completedAt: item.completedAt,
                totalXPEarned: item.totalXPEarned,
                baseXPEarned: item.baseXPEarned,
                exerciseXPEarned: item.exerciseXPEarned,
                progressionBonusXPEarned: item.progressionBonusXPEarned,
                rewardTokensEarned: item.rewardTokensEarned,
                notes: item.notes,
                wasPerfectCompletion: item.wasPerfectCompletion
            )
            completion.trainingProtocol = protocolModel
            completion.completedAt = item.completedAt
            completion.totalXPEarned = clamped(item.totalXPEarned, to: 0...maximumImportedProgressXP)
            completion.baseXPEarned = clamped(item.baseXPEarned, to: 0...maximumImportedProgressXP)
            completion.exerciseXPEarned = clamped(item.exerciseXPEarned, to: 0...maximumImportedProgressXP)
            completion.progressionBonusXPEarned = clamped(item.progressionBonusXPEarned, to: 0...maximumImportedProgressXP)
            completion.rewardTokensEarned = clamped(item.rewardTokensEarned, to: 0...maximumImportedRewardTokens)
            completion.notes = item.notes
            completion.wasPerfectCompletion = item.wasPerfectCompletion
            completion.isReverted = item.isReverted
            completion.revertedAt = item.revertedAt
            if !trainingCompletions.contains(where: { $0.id == item.id }) {
                modelContext.insert(completion)
            }
            importedTrainingCount += 1
        }

        let importedCompletions = try modelContext.fetch(FetchDescriptor<TrainingCompletion>())
        var importedSetLogCount = 0
        for item in payload.exerciseSetLogs {
            let completion = importedCompletions.first { $0.id == item.trainingCompletionID }
            let log = setLogs.first { $0.id == item.id } ?? ExerciseSetLog(
                id: item.id,
                trainingCompletion: completion,
                exerciseName: ProgressionService.canonicalExerciseName(for: item.exerciseName),
                setNumber: item.setNumber,
                actualWeightValue: item.actualWeightValue,
                actualWeightText: item.actualWeightText,
                actualReps: item.actualReps,
                actualDurationSeconds: item.actualDurationSeconds,
                wasCompleted: item.wasCompleted,
                isExtraSet: item.isExtraSet,
                causedWeightIncrease: item.causedWeightIncrease,
                pointsEarned: item.pointsEarned,
                xpEarned: item.xpEarned
            )
            log.trainingCompletion = completion
            log.exerciseName = ProgressionService.canonicalExerciseName(for: item.exerciseName)
            log.setNumber = clamped(item.setNumber, to: 1...maximumImportedCount)
            log.actualWeightValue = sanitizedMetric(item.actualWeightValue, maximum: 100_000)
            log.actualWeightText = item.actualWeightText
            log.actualReps = sanitizedOptionalCount(item.actualReps, maximum: 1_000_000)
            log.actualDurationSeconds = sanitizedOptionalCount(item.actualDurationSeconds, maximum: 1_000_000)
            log.wasCompleted = item.wasCompleted
            log.isExtraSet = item.isExtraSet
            log.causedWeightIncrease = item.causedWeightIncrease
            log.pointsEarned = sanitizedMetric(item.pointsEarned, maximum: 1_000_000) ?? 0
            log.xpEarned = clamped(item.xpEarned, to: 0...maximumImportedProgressXP)
            if !setLogs.contains(where: { $0.id == item.id }) {
                modelContext.insert(log)
            }
            importedSetLogCount += 1
        }

        var importedCardioSessionCount = 0
        for item in payload.cardioSessions {
            let session = cardioSessions.first { $0.id == item.id } ?? CardioSession(
                id: item.id,
                completedAt: item.completedAt,
                cardioType: normalizedCardioType(item.cardioType),
                durationMinutes: item.durationMinutes,
                xpEarned: item.xpEarned,
                progressionBonusXPEarned: item.progressionBonusXPEarned,
                countedTowardMandatoryWeeklyTarget: item.countedTowardMandatoryWeeklyTarget
            )
            session.completedAt = item.completedAt
            session.cardioType = normalizedCardioType(item.cardioType)
            session.durationMinutes = clamped(item.durationMinutes, to: 0...100_000)
            session.distanceKm = sanitizedMetric(item.distanceKm, maximum: 1_000)
            session.averageSpeedKmh = sanitizedMetric(item.averageSpeedKmh, maximum: 1_000)
            session.averagePaceSecondsPerKm = sanitizedOptionalCount(item.averagePaceSecondsPerKm, maximum: 1_000_000)
            session.incline = sanitizedMetric(item.incline, maximum: 100)
            session.calories = sanitizedMetric(item.calories, maximum: 1_000_000)
            session.averageHeartRateBPM = item.averageHeartRateBPM.map { clamped($0, to: 0...400) }
            session.totalAscentMeters = sanitizedMetric(item.totalAscentMeters, maximum: 1_000_000)
            session.perceivedEffortRPE = item.perceivedEffortRPE.map { clamped($0, to: 1...10) }
            session.notes = item.notes
            session.xpEarned = clamped(item.xpEarned, to: 0...maximumImportedProgressXP)
            session.progressionBonusXPEarned = clamped(item.progressionBonusXPEarned, to: 0...maximumImportedProgressXP)
            session.masteryXPEarned = clamped(item.masteryXPEarned, to: 0...maximumImportedProgressXP)
            session.scoringVersion = clamped(item.scoringVersion, to: 1...ProgressionService.currentCardioScoringVersion)
            session.countedTowardMandatoryWeeklyTarget = item.countedTowardMandatoryWeeklyTarget
            session.isReverted = item.isReverted
            session.revertedAt = item.revertedAt
            if !cardioSessions.contains(where: { $0.id == item.id }) {
                modelContext.insert(session)
            }
            importedCardioSessionCount += 1
        }

        var importedQuestCompletionCount = 0
        for item in payload.questCompletions {
            let quest = dailyQuests.first { $0.id == item.questID }
                ?? dailyQuests.first { $0.title == item.questTitle }
            let completion = questCompletions.first { $0.id == item.id } ?? DailyQuestCompletion(
                id: item.id,
                dailyQuest: quest,
                completedAt: item.completedAt,
                actualValue: item.actualValue,
                xpEarned: item.xpEarned,
                tokenEarned: item.tokenEarned
            )
            completion.dailyQuest = quest
            completion.completedAt = item.completedAt
            completion.actualValue = sanitizedMetric(item.actualValue, maximum: 1_000_000_000)
            completion.xpEarned = clamped(item.xpEarned, to: 0...maximumImportedProgressXP)
            completion.tokenEarned = clamped(item.tokenEarned, to: 0...maximumImportedRewardTokens)
            completion.isReverted = item.isReverted
            completion.revertedAt = item.revertedAt
            if !questCompletions.contains(where: { $0.id == item.id }) {
                modelContext.insert(completion)
            }
            importedQuestCompletionCount += 1
        }

        var importedPenaltyCount = 0
        for item in payload.penalties {
            let penalty = penalties.first { $0.id == item.id } ?? PenaltyReport(
                id: item.id,
                reportedDate: item.reportedDate,
                reason: item.reason,
                penaltyType: item.penaltyType,
                xpPenalty: item.xpPenalty,
                penaltyDebtAdded: item.penaltyDebtAdded,
                createdAt: item.createdAt,
                resolvedAt: item.resolvedAt,
                isReverted: item.isReverted,
                revertedAt: item.revertedAt
            )
            penalty.reportedDate = item.reportedDate
            penalty.reason = item.reason
            penalty.penaltyType = item.penaltyType
            penalty.xpPenalty = clamped(item.xpPenalty, to: -maximumImportedProgressXP...0)
            penalty.penaltyDebtAdded = clamped(item.penaltyDebtAdded, to: 0...5)
            penalty.createdAt = item.createdAt
            penalty.resolvedAt = item.resolvedAt
            penalty.isReverted = item.isReverted
            penalty.revertedAt = item.revertedAt
            if !penalties.contains(where: { $0.id == item.id }) {
                modelContext.insert(penalty)
            }
            importedPenaltyCount += 1
        }

        var importedRewardCount = 0
        for item in payload.rewardRedemptions {
            let redemption = rewardRedemptions.first { $0.id == item.id } ?? RewardRedemption(
                id: item.id,
                rewardTitle: item.rewardTitle,
                redeemedAt: item.redeemedAt,
                costTokens: item.costTokens,
                isReverted: item.isReverted,
                revertedAt: item.revertedAt
            )
            redemption.rewardTitle = item.rewardTitle
            redemption.redeemedAt = item.redeemedAt
            redemption.costTokens = clamped(item.costTokens, to: 0...maximumImportedRewardTokens)
            redemption.isReverted = item.isReverted
            redemption.revertedAt = item.revertedAt
            if !rewardRedemptions.contains(where: { $0.id == item.id }) {
                modelContext.insert(redemption)
            }
            importedRewardCount += 1
        }

        var importedFoodCount = 0
        for item in payload.foodEntries {
            let entry = foodEntries.first { $0.id == item.id } ?? FoodEntry(
                id: item.id,
                title: item.title,
                calories: item.calories,
                protein: item.protein,
                fat: item.fat,
                carbs: item.carbs,
                imageData: item.imageData,
                source: item.source,
                confidence: item.confidence,
                createdAt: item.createdAt
            )
            entry.title = item.title
            entry.calories = clamped(item.calories, to: 0...1_000_000)
            entry.protein = sanitizedMetric(item.protein, maximum: 100_000) ?? 0
            entry.fat = sanitizedMetric(item.fat, maximum: 100_000) ?? 0
            entry.carbs = sanitizedMetric(item.carbs, maximum: 100_000) ?? 0
            entry.imageData = item.imageData
            entry.source = item.source
            entry.confidence = item.confidence
            entry.createdAt = item.createdAt
            if !foodEntries.contains(where: { $0.id == item.id }) {
                modelContext.insert(entry)
            }
            importedFoodCount += 1
        }

        for item in payload.nutritionGoals {
            let goal = nutritionGoals.first { $0.id == item.id } ?? nutritionGoals.first ?? NutritionGoal(id: item.id)
            goal.dailyCalories = clamped(item.dailyCalories, to: 0...1_000_000)
            goal.dailyProtein = sanitizedMetric(item.dailyProtein, maximum: 100_000) ?? 0
            goal.dailyFat = sanitizedMetric(item.dailyFat, maximum: 100_000) ?? 0
            goal.dailyCarbs = sanitizedMetric(item.dailyCarbs, maximum: 100_000) ?? 0
            if nutritionGoals.isEmpty {
                modelContext.insert(goal)
            }
        }

        var importedActivityCount = 0
        for item in payload.activities {
            let existing = item.id.flatMap { id in activityLogs.first { $0.id == id } }
            let log = existing ?? ActivityLog(
                id: item.id ?? UUID(),
                date: item.date,
                type: item.type,
                title: item.title,
                details: item.details,
                metadata: item.metadata,
                sourceType: item.sourceType,
                sourceID: item.sourceID,
                isReverted: item.isReverted ?? false,
                revertedAt: item.revertedAt,
                reversalOfLogID: item.reversalOfLogID,
                xpDelta: item.xpDelta,
                tokenDelta: item.tokenDelta,
                createdAt: item.createdAt ?? item.date
            )
            log.date = item.date
            log.type = item.type
            log.title = item.title
            log.details = item.details
            log.metadata = item.metadata
            log.sourceType = item.sourceType
            log.sourceID = item.sourceID
            log.isReverted = item.isReverted ?? false
            log.revertedAt = item.revertedAt
            log.reversalOfLogID = item.reversalOfLogID
            log.xpDelta = clamped(item.xpDelta, to: -maximumImportedProgressXP...maximumImportedProgressXP)
            log.tokenDelta = clamped(item.tokenDelta, to: -maximumImportedRewardTokens...maximumImportedRewardTokens)
            log.createdAt = item.createdAt ?? item.date
            if existing == nil {
                modelContext.insert(log)
            }
            importedActivityCount += 1
        }

        modelContext.insert(ActivityLog(
            type: ActivityLogType.progressImported.rawValue,
            title: "[System] Progress imported",
            details: "Imported export version \(payload.exportVersion)."
        ))
        let shouldReconcileLedger = payload.exportVersion >= 4 && (
            !payload.trainingCompletions.isEmpty
                || !payload.cardioSessions.isEmpty
                || !payload.questCompletions.isEmpty
                || !payload.penalties.isEmpty
                || !payload.rewardRedemptions.isEmpty
        )
        if shouldReconcileLedger {
            _ = try ProfileReconciliationService.recalculateLedger(
                modelContext: modelContext,
                recordsAuditEvent: false
            )
        } else {
            try modelContext.save()
        }

        return ProgressImportSummary(
            importedExercises: importedExerciseCount,
            importedCardioProgress: importedCardioProgressCount,
            importedActivities: importedActivityCount,
            importedTrainingCompletions: importedTrainingCount,
            importedSetLogs: importedSetLogCount,
            importedCardioSessions: importedCardioSessionCount,
            importedQuestCompletions: importedQuestCompletionCount,
            importedPenalties: importedPenaltyCount,
            importedRewardRedemptions: importedRewardCount,
            importedFoodEntries: importedFoodCount
        )
    }

    private static func fetchFirstProfile(modelContext: ModelContext) throws -> UserProfile? {
        try modelContext.fetch(FetchDescriptor<UserProfile>())
            .sorted { $0.createdAt < $1.createdAt }
            .first
    }

    private static func normalizedCardioType(_ type: String) -> String {
        type.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func clamped(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    private static func sanitizedOptionalCount(_ value: Int?, maximum: Int) -> Int? {
        value.map { clamped($0, to: 0...maximum) }
    }

    private static func sanitizedMetric(_ value: Double?, maximum: Double) -> Double? {
        guard let value, value.isFinite, value >= 0, value <= maximum else { return nil }
        return value
    }
}

private extension ProgressExportService.ExercisePayload {
    init(_ progress: ExerciseProgress) {
        self.init(
            exerciseName: progress.exerciseName,
            rankCode: progress.rankCode,
            exerciseXP: progress.exerciseXP,
            bestWeightValue: progress.bestWeightValue,
            bestReps: progress.bestReps,
            bestDurationSeconds: progress.bestDurationSeconds,
            bestVolume: progress.bestVolume,
            suggestedNextWeightValue: progress.suggestedNextWeightValue,
            suggestedNextWeightText: progress.suggestedNextWeightText,
            lastUsedWeightValue: progress.lastUsedWeightValue,
            bestCompletedSets: progress.bestCompletedSets,
            extraSetStreak: progress.extraSetStreak,
            lastProgressionReason: progress.lastProgressionReason,
            lastCompletedSets: progress.lastCompletedSets,
            completionsCount: progress.completionsCount,
            lastCompletedAt: progress.lastCompletedAt
        )
    }
}

private extension ProgressExportService.CardioPayload {
    init(_ progress: CardioProgress) {
        self.init(
            cardioType: progress.cardioType,
            rankCode: progress.rankCode,
            cardioXP: progress.cardioXP,
            bestDistanceKm: progress.bestDistanceKm,
            bestDurationMinutes: progress.bestDurationMinutes,
            bestAverageSpeedKmh: progress.bestAverageSpeedKmh,
            bestPaceSecondsPerKm: progress.bestPaceSecondsPerKm,
            bestAscentMeters: progress.bestAscentMeters,
            bestEffortDistanceKm: progress.bestEffortDistanceKm,
            completionsCount: progress.completionsCount,
            bestWeeklySessions: progress.bestWeeklySessions,
            lastCompletedAt: progress.lastCompletedAt
        )
    }
}

private extension ProgressExportService.TrainingCompletionPayload {
    init(_ completion: TrainingCompletion) {
        self.init(
            id: completion.id,
            trainingProtocolID: completion.trainingProtocol?.id,
            trainingNumber: completion.trainingProtocol?.trainingNumber,
            completedAt: completion.completedAt,
            totalXPEarned: completion.totalXPEarned,
            baseXPEarned: completion.baseXPEarned,
            exerciseXPEarned: completion.exerciseXPEarned,
            progressionBonusXPEarned: completion.progressionBonusXPEarned,
            rewardTokensEarned: completion.rewardTokensEarned,
            notes: completion.notes,
            wasPerfectCompletion: completion.wasPerfectCompletion,
            isReverted: completion.isReverted,
            revertedAt: completion.revertedAt
        )
    }
}

private extension ProgressExportService.ExerciseSetLogPayload {
    init(_ log: ExerciseSetLog) {
        self.init(
            id: log.id,
            trainingCompletionID: log.trainingCompletion?.id,
            exerciseName: log.exerciseName,
            setNumber: log.setNumber,
            actualWeightValue: log.actualWeightValue,
            actualWeightText: log.actualWeightText,
            actualReps: log.actualReps,
            actualDurationSeconds: log.actualDurationSeconds,
            wasCompleted: log.wasCompleted,
            isExtraSet: log.isExtraSet,
            causedWeightIncrease: log.causedWeightIncrease,
            pointsEarned: log.pointsEarned,
            xpEarned: log.xpEarned
        )
    }
}

private extension ProgressExportService.CardioSessionPayload {
    init(_ session: CardioSession) {
        self.init(
            id: session.id,
            completedAt: session.completedAt,
            cardioType: session.cardioType,
            durationMinutes: session.durationMinutes,
            distanceKm: session.distanceKm,
            averageSpeedKmh: session.averageSpeedKmh,
            averagePaceSecondsPerKm: session.averagePaceSecondsPerKm,
            incline: session.incline,
            calories: session.calories,
            averageHeartRateBPM: session.averageHeartRateBPM,
            totalAscentMeters: session.totalAscentMeters,
            perceivedEffortRPE: session.perceivedEffortRPE,
            notes: session.notes,
            xpEarned: session.xpEarned,
            progressionBonusXPEarned: session.progressionBonusXPEarned,
            masteryXPEarned: session.masteryXPEarned,
            scoringVersion: session.scoringVersion,
            countedTowardMandatoryWeeklyTarget: session.countedTowardMandatoryWeeklyTarget,
            isReverted: session.isReverted,
            revertedAt: session.revertedAt
        )
    }
}

private extension ProgressExportService.DailyQuestCompletionPayload {
    init(_ completion: DailyQuestCompletion) {
        self.init(
            id: completion.id,
            questID: completion.dailyQuest?.id,
            questTitle: completion.dailyQuest?.title,
            completedAt: completion.completedAt,
            actualValue: completion.actualValue,
            xpEarned: completion.xpEarned,
            tokenEarned: completion.tokenEarned,
            isReverted: completion.isReverted,
            revertedAt: completion.revertedAt
        )
    }
}

private extension ProgressExportService.PenaltyPayload {
    init(_ penalty: PenaltyReport) {
        self.init(
            id: penalty.id,
            reportedDate: penalty.reportedDate,
            reason: penalty.reason,
            penaltyType: penalty.penaltyType,
            xpPenalty: penalty.xpPenalty,
            penaltyDebtAdded: penalty.penaltyDebtAdded,
            createdAt: penalty.createdAt,
            resolvedAt: penalty.resolvedAt,
            isReverted: penalty.isReverted,
            revertedAt: penalty.revertedAt
        )
    }
}

private extension ProgressExportService.RewardRedemptionPayload {
    init(_ redemption: RewardRedemption) {
        self.init(
            id: redemption.id,
            rewardTitle: redemption.rewardTitle,
            redeemedAt: redemption.redeemedAt,
            costTokens: redemption.costTokens,
            isReverted: redemption.isReverted,
            revertedAt: redemption.revertedAt
        )
    }
}

private extension ProgressExportService.FoodEntryPayload {
    init(_ entry: FoodEntry) {
        self.init(
            id: entry.id,
            title: entry.title,
            calories: entry.calories,
            protein: entry.protein,
            fat: entry.fat,
            carbs: entry.carbs,
            imageData: entry.imageData,
            source: entry.source,
            confidence: entry.confidence,
            createdAt: entry.createdAt
        )
    }
}

private extension ProgressExportService.NutritionGoalPayload {
    init(_ goal: NutritionGoal) {
        self.init(
            id: goal.id,
            dailyCalories: goal.dailyCalories,
            dailyProtein: goal.dailyProtein,
            dailyFat: goal.dailyFat,
            dailyCarbs: goal.dailyCarbs
        )
    }
}
