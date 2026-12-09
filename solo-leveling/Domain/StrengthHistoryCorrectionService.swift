import Foundation
import SwiftData

struct StrengthSetEditDraft: Identifiable {
    let id: UUID
    let log: ExerciseSetLog
    private let originalWeight: String
    private let originalReps: String
    private let originalDuration: String
    var weightText: String
    var repsText: String
    var durationText: String

    init(log: ExerciseSetLog) {
        id = log.id
        self.log = log
        let weight = log.actualWeightValue.map { String($0) } ?? log.actualWeightText ?? ""
        let reps = log.actualReps.map(String.init) ?? ""
        let duration = log.actualDurationSeconds.map(String.init) ?? ""
        originalWeight = weight
        originalReps = reps
        originalDuration = duration
        weightText = weight
        repsText = reps
        durationText = duration
    }

    var weightChanged: Bool {
        trimmed(weightText) != trimmed(originalWeight)
    }

    var repsChanged: Bool {
        trimmed(repsText) != trimmed(originalReps)
    }

    var durationChanged: Bool {
        trimmed(durationText) != trimmed(originalDuration)
    }

    var hasChanges: Bool {
        weightChanged || repsChanged || durationChanged
    }

    var weight: Double? {
        WorkoutMetricInput.weight(weightText)
    }

    var reps: Int? {
        WorkoutMetricInput.count(repsText)
    }

    var duration: Int? {
        WorkoutMetricInput.count(durationText)
    }

    var weightError: String? {
        guard weightChanged, !trimmed(weightText).isEmpty else { return nil }
        return weight == nil ? "Enter a valid weight of 0 kg or more." : nil
    }

    var repsError: String? {
        guard repsChanged, !trimmed(repsText).isEmpty else { return nil }
        return reps == nil ? "Enter a positive whole number of reps." : nil
    }

    var durationError: String? {
        guard durationChanged, !trimmed(durationText).isEmpty else { return nil }
        return duration == nil ? "Enter a positive whole number of seconds." : nil
    }

    var isValid: Bool {
        weightError == nil && repsError == nil && durationError == nil
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

@MainActor
struct StrengthHistoryCorrectionService {
    let completion: TrainingCompletion
    let modelContext: ModelContext
    let editableLogs: [ExerciseSetLog]

    enum CorrectionError: LocalizedError {
        case revertedWorkout
        case invalidEdits
        case snapshotUnavailable
        case correctionUnavailable

        var errorDescription: String? {
            switch self {
            case .revertedWorkout: "This workout was rolled back."
            case .invalidEdits: "Check your edits and try again."
            case .snapshotUnavailable: "The original values could not be backed up. Your edits are still here."
            case .correctionUnavailable: "Only the latest correction on an active workout can be reverted."
            }
        }
    }

    func apply(_ drafts: [StrengthSetEditDraft], now: Date = .now) throws -> String {
        let changes = drafts.filter(\.hasChanges)
        guard !completion.isReverted else { throw CorrectionError.revertedWorkout }
        let editableIDs = Set(editableLogs.map(\.id))
        guard !changes.isEmpty,
              changes.allSatisfy({ $0.isValid && editableIDs.contains($0.id) })
        else { throw CorrectionError.invalidEdits }

        let snapshot = StrengthCorrectionSnapshot(
            completionID: completion.id,
            completion: StrengthCompletionSnapshot(completion),
            setLogs: editableLogs.map(StrengthSetLogSnapshot.init)
        )
        guard let data = try? JSONEncoder().encode(snapshot),
              let metadata = String(data: data, encoding: .utf8)
        else { throw CorrectionError.snapshotUnavailable }

        for draft in changes {
            if draft.weightChanged {
                draft.log.actualWeightValue = draft.weight
                draft.log.actualWeightText = draft.weight.map { ProgressionService.formatWeight($0) }
            }
            if draft.repsChanged {
                draft.log.actualReps = draft.reps
            }
            if draft.durationChanged {
                draft.log.actualDurationSeconds = draft.duration
            }
        }

        completion.notes = [completion.notes, "Corrected \(now.formatted(date: .abbreviated, time: .shortened))"]
            .compactMap { $0 }
            .joined(separator: "\n")
        let result = try ProfileReconciliationService.recalculateLedger(
            modelContext: modelContext, recordsAuditEvent: false
        ) { summary in
            modelContext.insert(ActivityLog(
                date: now,
                type: ActivityLogType.trainingCorrected.rawValue,
                title: completion.trainingProtocol?.title ?? "Strength training corrected",
                details: "History edit applied. \(Self.deltaText(summary)).",
                metadata: metadata,
                sourceType: ActivitySourceType.correction.rawValue,
                sourceID: completion.id.uuidString,
                xpDelta: summary.xpDelta,
                tokenDelta: summary.tokenDelta
            ))
        }
        return "Correction applied: \(Self.deltaText(result))"
    }

    static func revertableCompletion(
        for log: ActivityLog,
        completions: [TrainingCompletion],
        activityLogs: [ActivityLog]
    ) -> TrainingCompletion? {
        guard let snapshot = snapshot(for: log),
              let completion = completions.first(where: { $0.id == snapshot.completionID && !$0.isReverted })
        else { return nil }

        let corrections = activityLogs.filter { snapshotForCompletion($0, completionID: completion.id) }
        let latest = corrections.max {
            $0.date == $1.date ? $0.id.uuidString < $1.id.uuidString : $0.date < $1.date
        }
        return latest?.id == log.id ? completion : nil
    }

    static func revert(_ log: ActivityLog, completion: TrainingCompletion, modelContext: ModelContext, now: Date = .now) throws {
        let activityLogs = try modelContext.fetch(FetchDescriptor<ActivityLog>())
        guard revertableCompletion(for: log, completions: [completion], activityLogs: activityLogs) != nil,
              let snapshot = snapshot(for: log)
        else { throw CorrectionError.correctionUnavailable }

        let setLogs = try modelContext.fetch(FetchDescriptor<ExerciseSetLog>()).filter { $0.trainingCompletion?.id == completion.id }
        let logsByID = Dictionary(grouping: setLogs, by: \.id)
        guard snapshot.setLogs.allSatisfy({ logsByID[$0.id]?.count == 1 }) else {
            throw CorrectionError.correctionUnavailable
        }

        completion.totalXPEarned = snapshot.completion.totalXPEarned
        completion.baseXPEarned = snapshot.completion.baseXPEarned
        completion.exerciseXPEarned = snapshot.completion.exerciseXPEarned
        completion.progressionBonusXPEarned = snapshot.completion.progressionBonusXPEarned
        completion.rewardTokensEarned = snapshot.completion.rewardTokensEarned
        completion.notes = snapshot.completion.notes
        completion.wasPerfectCompletion = snapshot.completion.wasPerfectCompletion

        for values in snapshot.setLogs {
            guard let setLog = logsByID[values.id]?.first else { continue }
            setLog.actualWeightValue = values.actualWeightValue
            setLog.actualWeightText = values.actualWeightText
            setLog.actualReps = values.actualReps
            setLog.actualDurationSeconds = values.actualDurationSeconds
            setLog.wasCompleted = values.wasCompleted
            setLog.isExtraSet = values.isExtraSet
            setLog.causedWeightIncrease = values.causedWeightIncrease
            setLog.pointsEarned = values.pointsEarned
            setLog.xpEarned = values.xpEarned
        }

        log.isReverted = true
        log.revertedAt = now
        log.metadata = nil
        _ = try ProfileReconciliationService.recalculateLedger(modelContext: modelContext, recordsAuditEvent: false) { summary in
            modelContext.insert(ActivityLog(
                date: now,
                type: ActivityLogType.trainingCorrectionReverted.rawValue,
                title: completion.trainingProtocol?.title ?? "Strength correction reverted",
                details: "History correction reverted. \(deltaText(summary)).",
                sourceType: ActivitySourceType.correction.rawValue,
                sourceID: completion.id.uuidString,
                reversalOfLogID: log.id,
                xpDelta: summary.xpDelta,
                tokenDelta: summary.tokenDelta
            ))
        }
    }

    private static func snapshotForCompletion(_ log: ActivityLog, completionID: UUID) -> Bool {
        guard log.type == ActivityLogType.trainingCorrected.rawValue, !log.isReverted else { return false }
        if let sourceID = log.sourceID {
            return sourceID == completionID.uuidString
        }
        return snapshot(for: log)?.completionID == completionID
    }

    private static func snapshot(for log: ActivityLog) -> StrengthCorrectionSnapshot? {
        guard log.type == ActivityLogType.trainingCorrected.rawValue,
              !log.isReverted, let metadata = log.metadata else { return nil }
        return try? JSONDecoder().decode(StrengthCorrectionSnapshot.self, from: Data(metadata.utf8))
    }

    private static func deltaText(_ result: ProfileReconciliationService.RecalculationSummary) -> String {
        let xp = result.xpDelta.formatted(.number.sign(strategy: .always()))
        let tokens = result.tokenDelta.formatted(.number.sign(strategy: .always()))
        return "XP \(xp), tokens \(tokens)"
    }
}
