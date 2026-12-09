import Foundation
import SwiftData

enum ProfileReconciliationService {
    struct RecalculationSummary {
        var updatedTrainingRecords: Int
        var updatedCardioRecords: Int
        var updatedQuestRecords: Int
        var updatedPenaltyRecords: Int
        var oldTotalXP: Int
        var newTotalXP: Int
        var oldRewardTokens: Int
        var newRewardTokens: Int

        var xpDelta: Int {
            newTotalXP - oldTotalXP
        }

        var tokenDelta: Int {
            newRewardTokens - oldRewardTokens
        }

        var updatedRecords: Int {
            updatedTrainingRecords + updatedCardioRecords + updatedQuestRecords + updatedPenaltyRecords
        }
    }

    private struct ProfileReplayResult {
        let state: ProfileReplayState
        let updatedTrainingSettlements: Int
        let updatedQuestRecords: Int
        let updatedPenaltyRecords: Int
    }

    private struct ProfileReplayState {
        var level: Int = 1
        var currentXP: Int = 0
        var totalXP: Int = 0
        var rewardTokens: Int = 0
        var penaltyDebt: Int = 0
        var disciplineModifier: Double = 1.0
        var currentTrainingIndex: Int = 1

        var rankCode: String {
            ProgressionService.rankCode(for: level)
        }

        mutating func addXP(_ xp: Int, affectsTotalXP: Bool = true) {
            if xp >= 0 {
                if affectsTotalXP {
                    totalXP += xp
                }
                currentXP += xp
                while currentXP >= ProgressionService.xpNeeded(for: level) {
                    currentXP -= ProgressionService.xpNeeded(for: level)
                    level += 1
                }
            } else {
                currentXP = max(0, currentXP + xp)
            }
        }

        mutating func addTokens(_ tokens: Int) {
            rewardTokens = max(0, rewardTokens + tokens)
        }
    }

    private enum TimelineEntry {
        case training(TrainingCompletion)
        case cardio(CardioSession, tokenReward: Int)
        case quest(DailyQuestCompletion)
        case penalty(PenaltyReport)
        case redemption(RewardRedemption)

        var date: Date {
            switch self {
            case let .training(completion): completion.completedAt
            case let .cardio(session, _): session.completedAt
            case let .quest(completion): completion.completedAt
            case let .penalty(penalty): penalty.reportedDate
            case let .redemption(redemption): redemption.redeemedAt
            }
        }

        var priority: Int {
            switch self {
            case .training, .cardio, .quest: 0
            case .penalty: 2
            case .redemption: 3
            }
        }

        var stableID: UUID {
            switch self {
            case let .training(completion): completion.id
            case let .cardio(session, _): session.id
            case let .quest(completion): completion.id
            case let .penalty(penalty): penalty.id
            case let .redemption(redemption): redemption.id
            }
        }
    }

    private struct TrainingRecordRecalculation {
        var exerciseXP: Int
        var progressionXP: Int
        var rawXP: Int
        var rawTokens: Int
        var wasPerfect: Bool
    }

    private struct ExerciseRecalculationState {
        var exerciseName: String
        var rankCode = "E"
        var exerciseXP = 0
        var bestWeightValue: Double?
        var bestReps: Int?
        var bestDurationSeconds: Int?
        var bestVolume: Double?
        var suggestedNextWeightValue: Double?
        var suggestedNextWeightText: String?
        var lastUsedWeightValue: Double?
        var lastCompletedSets = 0
        var bestCompletedSets = 0
        var extraSetStreak = 0
        var lastProgressionReason: String?
        var completionsCount = 0
        var lastCompletedAt: Date?

        func makeProgress() -> ExerciseProgress {
            ExerciseProgress(
                exerciseName: exerciseName,
                rankCode: rankCode,
                exerciseXP: exerciseXP,
                bestWeightValue: bestWeightValue,
                bestReps: bestReps,
                bestDurationSeconds: bestDurationSeconds,
                bestVolume: bestVolume,
                suggestedNextWeightValue: suggestedNextWeightValue,
                suggestedNextWeightText: suggestedNextWeightText,
                lastUsedWeightValue: lastUsedWeightValue,
                lastCompletedSets: lastCompletedSets,
                bestCompletedSets: bestCompletedSets,
                extraSetStreak: extraSetStreak,
                lastProgressionReason: lastProgressionReason,
                completionsCount: completionsCount,
                lastCompletedAt: lastCompletedAt
            )
        }

        mutating func absorb(_ progress: ExerciseProgress, completedAt: Date) {
            rankCode = progress.rankCode
            exerciseXP = progress.exerciseXP
            bestWeightValue = progress.bestWeightValue
            bestReps = progress.bestReps
            bestDurationSeconds = progress.bestDurationSeconds
            bestVolume = progress.bestVolume
            suggestedNextWeightValue = progress.suggestedNextWeightValue
            suggestedNextWeightText = progress.suggestedNextWeightText
            lastUsedWeightValue = progress.lastUsedWeightValue
            lastCompletedSets = progress.lastCompletedSets
            bestCompletedSets = progress.bestCompletedSets
            extraSetStreak = progress.extraSetStreak
            lastProgressionReason = progress.lastProgressionReason
            completionsCount = progress.completionsCount
            lastCompletedAt = completedAt
        }
    }

    static func recalculateLedger(
        modelContext: ModelContext,
        recordsAuditEvent: Bool = true,
        afterReplay: ((RecalculationSummary) -> Void)? = nil
    ) throws -> RecalculationSummary {
        do {
            let profiles = try modelContext.fetch(FetchDescriptor<UserProfile>())
            let profile = profiles.sorted { $0.createdAt < $1.createdAt }.first
            let oldTotalXP = profile?.totalXP ?? 0
            let oldRewardTokens = profile?.rewardTokens ?? 0
            let trainings = try modelContext.fetch(FetchDescriptor<TrainingCompletion>())
                .filter { !$0.isReverted }
                .sorted {
                    $0.completedAt == $1.completedAt
                        ? $0.id.uuidString < $1.id.uuidString
                        : $0.completedAt < $1.completedAt
                }
            let cardioSessions = try modelContext.fetch(FetchDescriptor<CardioSession>())
                .filter { !$0.isReverted }
                .sorted {
                    $0.completedAt == $1.completedAt
                        ? $0.id.uuidString < $1.id.uuidString
                        : $0.completedAt < $1.completedAt
                }
            let allQuestCompletions = try modelContext.fetch(FetchDescriptor<DailyQuestCompletion>())
            let penalties = try modelContext.fetch(FetchDescriptor<PenaltyReport>())
                .filter { !$0.isReverted }
            let redemptions = try modelContext.fetch(FetchDescriptor<RewardRedemption>())
                .filter { !$0.isReverted }
            let trainingProtocols = try modelContext.fetch(FetchDescriptor<TrainingProtocol>())
            let trainingExercises = try modelContext.fetch(FetchDescriptor<TrainingExercise>())
            let setLogs = try modelContext.fetch(FetchDescriptor<ExerciseSetLog>())
            let exerciseProgress = try modelContext.fetch(FetchDescriptor<ExerciseProgress>())
            let cardioProgress = try modelContext.fetch(FetchDescriptor<CardioProgress>())
            let activityLogs = try modelContext.fetch(FetchDescriptor<ActivityLog>())
            let invalidatedScheduledQuests = invalidateUnqualifiedScheduledQuestCompletions(
                allQuestCompletions,
                protocols: trainingProtocols,
                trainingCompletions: trainings,
                cardioSessions: cardioSessions,
                activityLogs: activityLogs,
                modelContext: modelContext
            )
            let questCompletions = allQuestCompletions.filter { !$0.isReverted }

            let strengthResult = recalculateStrengthRecords(
                completions: trainings,
                exercises: trainingExercises,
                setLogs: setLogs,
                persistedProgress: exerciseProgress,
                modelContext: modelContext
            )
            let cardioResult = recalculateCardioRecords(
                sessions: cardioSessions,
                persistedProgress: cardioProgress,
                activityLogs: activityLogs,
                modelContext: modelContext
            )
            let replayResult = replayProfile(
                trainings: trainings,
                strengthRecords: strengthResult.records,
                cardioSessions: cardioSessions,
                cardioTokenRewards: cardioResult.tokenRewards,
                questCompletions: questCompletions,
                penalties: penalties,
                redemptions: redemptions
            )

            if let profile {
                profile.level = replayResult.state.level
                profile.currentXP = replayResult.state.currentXP
                profile.totalXP = replayResult.state.totalXP
                profile.rankCode = replayResult.state.rankCode
                profile.rewardTokens = replayResult.state.rewardTokens
                profile.penaltyDebt = replayResult.state.penaltyDebt
                profile.disciplineModifier = replayResult.state.disciplineModifier
                profile.currentTrainingIndex = replayResult.state.currentTrainingIndex
            }

            let summary = RecalculationSummary(
                updatedTrainingRecords: strengthResult.updatedRecords + replayResult.updatedTrainingSettlements,
                updatedCardioRecords: cardioResult.updatedRecords,
                updatedQuestRecords: invalidatedScheduledQuests + replayResult.updatedQuestRecords,
                updatedPenaltyRecords: replayResult.updatedPenaltyRecords,
                oldTotalXP: oldTotalXP,
                newTotalXP: replayResult.state.totalXP,
                oldRewardTokens: oldRewardTokens,
                newRewardTokens: replayResult.state.rewardTokens
            )

            if recordsAuditEvent {
                modelContext.insert(ActivityLog(
                    type: ActivityLogType.progressRecalculated.rawValue,
                    title: "[System] Progress recalculated",
                    details: "Ledger repair updated \(summary.updatedRecords) records. XP \(signed(summary.xpDelta)), tokens \(signed(summary.tokenDelta)).",
                    xpDelta: summary.xpDelta,
                    tokenDelta: summary.tokenDelta
                ))
            }
            afterReplay?(summary)
            try modelContext.save()
            return summary
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    static func recalculateProfile(modelContext: ModelContext) throws {
        _ = try recalculateLedger(modelContext: modelContext)
    }

    private static func invalidateUnqualifiedScheduledQuestCompletions(
        _ completions: [DailyQuestCompletion],
        protocols: [TrainingProtocol],
        trainingCompletions: [TrainingCompletion],
        cardioSessions: [CardioSession],
        activityLogs: [ActivityLog],
        modelContext: ModelContext
    ) -> Int {
        let calendar = ProgressionService.mondayFirstCalendar()
        var invalidatedCount = 0

        for completion in completions where !completion.isReverted {
            guard completion.dailyQuest?.title == ProgressionService.scheduledMandatoryTrainingQuestTitle,
                  !ProgressionService.scheduledTrainingRequirementsMet(
                      protocols: protocols,
                      trainingCompletions: trainingCompletions,
                      cardioSessions: cardioSessions,
                      date: completion.completedAt,
                      calendar: calendar
                  )
            else { continue }

            completion.isReverted = true
            completion.revertedAt = .now
            let sourceLog = activityLogs.first { log in
                guard !log.isReverted,
                      log.type == ActivityLogType.questCompleted.rawValue
                else {
                    return false
                }
                if log.sourceType == ActivitySourceType.quest.rawValue,
                   log.sourceID == completion.id.uuidString
                {
                    return true
                }
                return log.title == completion.dailyQuest?.title
                    && calendar.isDate(log.date, inSameDayAs: completion.completedAt)
            }
            sourceLog?.isReverted = true
            sourceLog?.revertedAt = .now
            modelContext.insert(ActivityLog(
                type: ActivityLogType.ledgerRolledBack.rawValue,
                title: completion.dailyQuest?.title ?? "Scheduled training quest",
                details: "Automatic quest rolled back because its weekly requirements are no longer complete.",
                sourceType: ActivitySourceType.quest.rawValue,
                sourceID: completion.id.uuidString,
                reversalOfLogID: sourceLog?.id,
                xpDelta: -max(0, completion.xpEarned),
                tokenDelta: -max(0, completion.tokenEarned)
            ))
            invalidatedCount += 1
        }

        return invalidatedCount
    }

    private static func recalculateStrengthRecords(
        completions: [TrainingCompletion],
        exercises: [TrainingExercise],
        setLogs: [ExerciseSetLog],
        persistedProgress: [ExerciseProgress],
        modelContext: ModelContext
    ) -> (records: [UUID: TrainingRecordRecalculation], updatedRecords: Int) {
        let logsByCompletion = Dictionary(grouping: setLogs.filter(\.wasCompleted)) { $0.trainingCompletion?.id }
        let exercisesByTraining = Dictionary(grouping: exercises) { $0.trainingProtocol?.id }
        var exerciseStates: [String: ExerciseRecalculationState] = [:]
        var records: [UUID: TrainingRecordRecalculation] = [:]
        var updatedRecords = 0

        for completion in completions {
            let protocolExercises = (exercisesByTraining[completion.trainingProtocol?.id] ?? []).sorted { $0.orderIndex < $1.orderIndex }
            let completionLogs = logsByCompletion[completion.id] ?? []
            let groupedLogs = Dictionary(grouping: completionLogs) {
                ProgressionService.exerciseProgressKey(for: $0.exerciseName)
            }
            var exerciseXP = 0
            var progressionXP = 0

            for (exerciseKey, logs) in groupedLogs {
                guard let exercise = protocolExercises.first(where: { ProgressionService.exerciseProgressKey(for: $0.name) == exerciseKey }) else { continue }
                let stateKey = ProgressionService.exerciseProgressKey(for: exercise.name)
                let sortedLogs = logs.sorted { $0.setNumber < $1.setNumber }
                let regularSets = sortedLogs.filter { !$0.isExtraSet }.count
                let extraSets = sortedLogs.filter(\.isExtraSet).count
                let scoringWeight = sortedLogs.compactMap(\.actualWeightValue).max()
                let scoringReps = sortedLogs.compactMap(\.actualReps).max()
                let scoringDuration = sortedLogs.compactMap(\.actualDurationSeconds).max()
                let totalVolume = volume(for: sortedLogs, exercise: exercise)
                var state = exerciseStates[stateKey] ?? ExerciseRecalculationState(exerciseName: exercise.name)
                let progress = state.makeProgress()
                let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: regularSets, extraSets: extraSets, weight: scoringWeight, reps: scoringReps, durationSeconds: scoringDuration, didIncreaseWeight: sortedLogs.contains { $0.causedWeightIncrease }, totalVolume: totalVolume)
                state.absorb(progress, completedAt: completion.completedAt)
                exerciseStates[stateKey] = state

                exerciseXP += result.xp
                let baselineExerciseXP = (min(regularSets, exercise.plannedSets) * 10) + (min(extraSets, 3) * 12) + (regularSets >= exercise.plannedSets ? 20 : 0)
                progressionXP += max(0, result.xp - baselineExerciseXP)

                for (index, log) in sortedLogs.enumerated() {
                    log.xpEarned = index == 0 ? result.xp : 0
                    log.pointsEarned = log.isExtraSet ? 1.5 : 1
                }
            }

            let wasPerfect = !protocolExercises.isEmpty && protocolExercises.allSatisfy { exercise in
                (groupedLogs[ProgressionService.exerciseProgressKey(for: exercise.name)] ?? []).filter { !$0.isExtraSet }.count >= exercise.plannedSets
            }
            let perfectBonus = wasPerfect ? 25 : 0
            let baseXP = completion.trainingProtocol?.baseXP ?? completion.baseXPEarned
            let rawXP = baseXP + exerciseXP + perfectBonus
            let rawTokens = 1 + (wasPerfect ? 1 : 0)
            let newProgressionXP = progressionXP + perfectBonus
            records[completion.id] = TrainingRecordRecalculation(exerciseXP: exerciseXP, progressionXP: newProgressionXP, rawXP: rawXP, rawTokens: rawTokens, wasPerfect: wasPerfect)

            if completion.baseXPEarned != baseXP || completion.exerciseXPEarned != exerciseXP || completion.progressionBonusXPEarned != newProgressionXP || completion.wasPerfectCompletion != wasPerfect {
                updatedRecords += 1
            }
            completion.baseXPEarned = baseXP
            completion.exerciseXPEarned = exerciseXP
            completion.progressionBonusXPEarned = newProgressionXP
            completion.wasPerfectCompletion = wasPerfect
        }

        updateExerciseProgress(
            from: exerciseStates,
            persistedProgress: persistedProgress,
            modelContext: modelContext
        )
        return (records, updatedRecords)
    }

    private static func recalculateCardioRecords(
        sessions: [CardioSession],
        persistedProgress: [CardioProgress],
        activityLogs: [ActivityLog],
        modelContext: ModelContext
    ) -> (tokenRewards: [UUID: Int], updatedRecords: Int) {
        let calendar = ProgressionService.mondayFirstCalendar()
        var weeklyCounts: [Date: Int] = [:]
        var progressByType: [String: CardioProgress] = [:]
        var tokenRewards: [UUID: Int] = [:]
        var updatedRecords = 0
        var logsBySourceID: [String: [ActivityLog]] = [:]
        for log in activityLogs where log.type == "cardioCompleted" && log.sourceType == "cardio" {
            guard let sourceID = log.sourceID else { continue }
            logsBySourceID[sourceID, default: []].append(log)
        }

        for session in sessions {
            guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: session.completedAt)?.start else { continue }
            let previousWeeklySessions = weeklyCounts[weekStart, default: 0]
            let key = normalized(session.cardioType)
            let progress = progressByType[key] ?? CardioProgress(cardioType: session.cardioType)
            let activeLogs = (logsBySourceID[session.id.uuidString] ?? []).filter { !$0.isReverted }

            if session.scoringVersion < 2 {
                let fallbackTokenReward = ProgressionService.applyLegacyCardioSessionToProgress(
                    session,
                    progress: progress,
                    previousWeeklySessions: previousWeeklySessions
                )
                weeklyCounts[weekStart] = previousWeeklySessions + 1
                progressByType[key] = progress
                tokenRewards[session.id] = activeLogs
                    .map(\.tokenDelta)
                    .max()
                    .map { max(0, $0) }
                    ?? fallbackTokenReward
                continue
            }

            let input = CardioScoringInput(
                cardioType: session.cardioType,
                durationMinutes: session.durationMinutes,
                distanceKm: session.distanceKm,
                averageSpeedKmh: session.averageSpeedKmh,
                paceSecondsPerKm: session.averagePaceSecondsPerKm,
                incline: session.incline,
                calories: session.calories,
                averageHeartRateBPM: session.averageHeartRateBPM,
                totalAscentMeters: session.totalAscentMeters,
                perceivedEffortRPE: session.perceivedEffortRPE ?? 5
            )
            let result = ProgressionService.evaluateCardioSession(
                progress: progress,
                previousWeeklySessions: previousWeeklySessions,
                input: input
            )
            if ProgressionService.qualifiesForWeeklyCardio(durationMinutes: session.durationMinutes) {
                weeklyCounts[weekStart] = previousWeeklySessions + 1
            }
            progress.lastCompletedAt = session.completedAt
            progressByType[key] = progress
            tokenRewards[session.id] = result.tokenReward
            let accountXP = result.sessionXP + result.progressionBonusXP

            if session.xpEarned != result.sessionXP ||
                session.progressionBonusXPEarned != result.progressionBonusXP ||
                session.masteryXPEarned != result.masteryXP ||
                session.scoringVersion != ProgressionService.currentCardioScoringVersion ||
                session.countedTowardMandatoryWeeklyTarget != result.countedTowardMandatoryWeeklyTarget
            {
                updatedRecords += 1
            }
            session.xpEarned = result.sessionXP
            session.progressionBonusXPEarned = result.progressionBonusXP
            session.masteryXPEarned = result.masteryXP
            session.scoringVersion = ProgressionService.currentCardioScoringVersion
            session.countedTowardMandatoryWeeklyTarget = result.countedTowardMandatoryWeeklyTarget

            for log in activeLogs {
                let details = result.messages.joined(separator: ", ")
                if log.xpDelta != accountXP || log.tokenDelta != result.tokenReward || log.details != details {
                    updatedRecords += 1
                }
                log.xpDelta = accountXP
                log.tokenDelta = result.tokenReward
                log.details = details
            }
        }

        updateCardioProgress(
            from: progressByType,
            persistedProgress: persistedProgress,
            modelContext: modelContext
        )
        return (tokenRewards, updatedRecords)
    }

    private static func replayProfile(
        trainings: [TrainingCompletion],
        strengthRecords: [UUID: TrainingRecordRecalculation],
        cardioSessions: [CardioSession],
        cardioTokenRewards: [UUID: Int],
        questCompletions: [DailyQuestCompletion],
        penalties: [PenaltyReport],
        redemptions: [RewardRedemption]
    ) -> ProfileReplayResult {
        let entries: [TimelineEntry] = trainings.map { .training($0) } + cardioSessions.map { .cardio($0, tokenReward: cardioTokenRewards[$0.id, default: 0]) } + questCompletions.map { .quest($0) } + penalties.map { .penalty($0) } + redemptions.map { .redemption($0) }
        var state = ProfileReplayState()
        var updatedTrainingSettlements = 0
        var updatedQuestRecords = 0
        var updatedPenaltyRecords = 0

        let sortedEntries = entries.sorted { lhs, rhs in
            if lhs.date != rhs.date {
                return lhs.date < rhs.date
            }
            if lhs.priority != rhs.priority {
                return lhs.priority < rhs.priority
            }
            return lhs.stableID.uuidString < rhs.stableID.uuidString
        }
        for entry in sortedEntries {
            switch entry {
            case let .training(completion):
                guard let record = strengthRecords[completion.id] else { continue }
                let finalXP = Int((Double(record.rawXP) * state.disciplineModifier).rounded())
                let debtPaid = min(max(state.penaltyDebt, 0), max(record.rawTokens, 0))
                let finalTokens = max(record.rawTokens - debtPaid, 0)
                if completion.totalXPEarned != finalXP || completion.rewardTokensEarned != finalTokens {
                    updatedTrainingSettlements += 1
                }
                completion.totalXPEarned = finalXP
                completion.rewardTokensEarned = finalTokens
                state.penaltyDebt = max(state.penaltyDebt - debtPaid, 0)
                state.addXP(finalXP)
                state.addTokens(finalTokens)
                state.disciplineModifier = min(1.0, state.disciplineModifier + (record.wasPerfect ? 0.05 : 0.03))
                if let trainingNumber = completion.trainingProtocol?.trainingNumber,
                   trainingNumber == state.currentTrainingIndex
                {
                    state.currentTrainingIndex = ProgressionService.nextTrainingIndex(after: trainingNumber)
                }

            case let .cardio(session, tokenReward):
                state.addXP(max(0, session.xpEarned + session.progressionBonusXPEarned))
                state.addTokens(max(0, tokenReward))

            case let .quest(completion):
                let xp = max(0, completion.xpEarned)
                let tokens = max(0, completion.tokenEarned)
                if completion.xpEarned != xp || completion.tokenEarned != tokens {
                    updatedQuestRecords += 1
                }
                completion.xpEarned = xp
                completion.tokenEarned = tokens
                state.addXP(xp)
                state.addTokens(tokens)

            case let .penalty(penalty):
                let newPenalty = recalculatedPenalty(for: state, type: penalty.penaltyType)
                if penalty.xpPenalty != newPenalty || penalty.penaltyDebtAdded != 1 {
                    updatedPenaltyRecords += 1
                }
                penalty.xpPenalty = newPenalty
                penalty.penaltyDebtAdded = 1
                state.penaltyDebt = min(state.penaltyDebt + 1, 5)
                state.disciplineModifier = max(0.60, state.disciplineModifier - 0.15)
                state.addXP(newPenalty, affectsTotalXP: false)

            case let .redemption(redemption):
                state.addTokens(-max(0, redemption.costTokens))
            }
        }

        return ProfileReplayResult(
            state: state,
            updatedTrainingSettlements: updatedTrainingSettlements,
            updatedQuestRecords: updatedQuestRecords,
            updatedPenaltyRecords: updatedPenaltyRecords
        )
    }

    private static func recalculatedPenalty(for state: ProfileReplayState, type: String) -> Int {
        let isCardioPenalty = type == "missedCardioTraining"
        let basePenalty = isCardioPenalty ? 40 : 60
        let percentage = isCardioPenalty ? 0.10 : 0.15
        let scaledPenalty = Int((Double(ProgressionService.xpNeeded(for: state.level)) * percentage).rounded())
        let multiplier = ProgressionService.penaltySeriesMultiplier(forDebt: state.penaltyDebt)
        return -Int((Double(max(basePenalty, scaledPenalty)) * multiplier).rounded())
    }

    private static func updateExerciseProgress(
        from states: [String: ExerciseRecalculationState],
        persistedProgress: [ExerciseProgress],
        modelContext: ModelContext
    ) {
        var survivorByKey: [String: ExerciseProgress] = [:]
        for progress in persistedProgress {
            let key = ProgressionService.exerciseProgressKey(for: progress.exerciseName)
            guard survivorByKey[key] == nil else {
                modelContext.delete(progress)
                continue
            }
            survivorByKey[key] = progress
            if let state = states[key] {
                apply(state, to: progress)
            } else {
                progress.exerciseName = ProgressionService.canonicalExerciseName(for: progress.exerciseName)
                reset(progress)
            }
        }

        for (key, state) in states where survivorByKey[key] == nil {
            modelContext.insert(state.makeProgress())
        }
    }

    private static func updateCardioProgress(
        from recalculated: [String: CardioProgress],
        persistedProgress: [CardioProgress],
        modelContext: ModelContext
    ) {
        var survivorByKey: [String: CardioProgress] = [:]
        for progress in persistedProgress {
            let key = normalized(progress.cardioType)
            guard survivorByKey[key] == nil else {
                modelContext.delete(progress)
                continue
            }
            survivorByKey[key] = progress
            progress.cardioType = key
            guard let state = recalculated[key] else {
                progress.rankCode = "E"
                progress.cardioXP = 0
                progress.bestDistanceKm = nil
                progress.bestDurationMinutes = nil
                progress.bestAverageSpeedKmh = nil
                progress.bestPaceSecondsPerKm = nil
                progress.bestAscentMeters = nil
                progress.bestEffortDistanceKm = nil
                progress.bestWeeklySessions = nil
                progress.completionsCount = 0
                progress.lastCompletedAt = nil
                continue
            }

            progress.rankCode = state.rankCode
            progress.cardioXP = state.cardioXP
            progress.bestDistanceKm = state.bestDistanceKm
            progress.bestDurationMinutes = state.bestDurationMinutes
            progress.bestAverageSpeedKmh = state.bestAverageSpeedKmh
            progress.bestPaceSecondsPerKm = state.bestPaceSecondsPerKm
            progress.bestAscentMeters = state.bestAscentMeters
            progress.bestEffortDistanceKm = state.bestEffortDistanceKm
            progress.bestWeeklySessions = state.bestWeeklySessions
            progress.completionsCount = state.completionsCount
            progress.lastCompletedAt = state.lastCompletedAt
        }

        for (key, state) in recalculated where survivorByKey[key] == nil {
            modelContext.insert(state)
        }
    }

    private static func apply(_ state: ExerciseRecalculationState, to progress: ExerciseProgress) {
        progress.exerciseName = state.exerciseName
        progress.rankCode = state.rankCode
        progress.exerciseXP = state.exerciseXP
        progress.bestWeightValue = state.bestWeightValue
        progress.bestReps = state.bestReps
        progress.bestDurationSeconds = state.bestDurationSeconds
        progress.bestVolume = state.bestVolume
        progress.suggestedNextWeightValue = state.suggestedNextWeightValue
        progress.suggestedNextWeightText = state.suggestedNextWeightText
        progress.lastUsedWeightValue = state.lastUsedWeightValue
        progress.lastCompletedSets = state.lastCompletedSets
        progress.bestCompletedSets = state.bestCompletedSets
        progress.extraSetStreak = state.extraSetStreak
        progress.lastProgressionReason = state.lastProgressionReason
        progress.completionsCount = state.completionsCount
        progress.lastCompletedAt = state.lastCompletedAt
    }

    private static func reset(_ progress: ExerciseProgress) {
        progress.rankCode = "E"
        progress.exerciseXP = 0
        progress.bestWeightValue = nil
        progress.bestReps = nil
        progress.bestDurationSeconds = nil
        progress.bestVolume = nil
        progress.suggestedNextWeightValue = nil
        progress.suggestedNextWeightText = nil
        progress.lastUsedWeightValue = nil
        progress.lastCompletedSets = 0
        progress.bestCompletedSets = 0
        progress.extraSetStreak = 0
        progress.lastProgressionReason = nil
        progress.completionsCount = 0
        progress.lastCompletedAt = nil
    }

    private static func volume(for logs: [ExerciseSetLog], exercise: TrainingExercise) -> Double? {
        if exercise.progressionType == "duration" {
            if ProgressionService.metricInputSupport(for: exercise).includesWeight {
                let weightedDurations = logs.compactMap { log -> Double? in
                    guard let weight = log.actualWeightValue, let duration = log.actualDurationSeconds else { return nil }
                    return weight * Double(duration)
                }
                if !weightedDurations.isEmpty {
                    return weightedDurations.reduce(0, +)
                }
            }
            let durations = logs.compactMap(\.actualDurationSeconds)
            return durations.isEmpty ? nil : Double(durations.reduce(0, +))
        }
        if exercise.progressionType == "bodyweight" {
            let reps = logs.compactMap(\.actualReps)
            return reps.isEmpty ? nil : Double(reps.reduce(0, +))
        }
        let setVolumes = logs.compactMap { log -> Double? in
            guard let weight = log.actualWeightValue, let reps = log.actualReps else { return nil }
            return weight * Double(reps)
        }
        return setVolumes.isEmpty ? nil : setVolumes.reduce(0, +)
    }

    private static func normalized(_ name: String) -> String {
        name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "°", with: "")
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "/", with: " ")
            .split(separator: " ")
            .joined(separator: " ")
    }

    private static func signed(_ value: Int) -> String {
        "\(value >= 0 ? "+" : "")\(value)"
    }
}
