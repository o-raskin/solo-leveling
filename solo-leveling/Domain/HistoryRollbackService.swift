import Foundation
import SwiftData

@MainActor
enum HistoryRollbackService {
    enum Target {
        case training(TrainingCompletion)
        case cardio(CardioSession)
        case quest(DailyQuestCompletion)
        case reward(RewardRedemption)
        case penalty(PenaltyReport)
    }

    enum RollbackError: LocalizedError {
        case unavailable

        var errorDescription: String? {
            "This history entry can no longer be rolled back."
        }
    }

    private struct ReversalRecord {
        let type: ActivitySourceType
        let id: UUID
        let title: String
        let xpDelta: Int
        let tokenDelta: Int
    }

    static func canRollbackTraining(_ completion: TrainingCompletion, from completions: [TrainingCompletion]) -> Bool {
        guard !completion.isReverted else { return false }
        let latest = completions.filter { !$0.isReverted }.max {
            $0.completedAt == $1.completedAt ? $0.id.uuidString < $1.id.uuidString : $0.completedAt < $1.completedAt
        }
        return latest?.id == completion.id
    }

    static func apply(_ target: Target, linkedLog: ActivityLog? = nil, modelContext: ModelContext, now: Date = .now) throws {
        guard linkedLog?.isReverted != true else { throw RollbackError.unavailable }
        let logs = try modelContext.fetch(FetchDescriptor<ActivityLog>(sortBy: [SortDescriptor(\.date, order: .reverse)]))
        let record: ReversalRecord
        switch target {
        case let .training(completion):
            let completions = try modelContext.fetch(FetchDescriptor<TrainingCompletion>())
            guard canRollbackTraining(completion, from: completions) else { throw RollbackError.unavailable }
            completion.isReverted = true
            completion.revertedAt = now
            record = ReversalRecord(
                type: .training,
                id: completion.id,
                title: completion.trainingProtocol?.title ?? "Strength training",
                xpDelta: -completion.totalXPEarned,
                tokenDelta: -completion.rewardTokensEarned
            )
        case let .cardio(session):
            guard !session.isReverted else { throw RollbackError.unavailable }
            session.isReverted = true
            session.revertedAt = now
            record = ReversalRecord(
                type: .cardio,
                id: session.id,
                title: "\(session.cardioType.capitalized) cardio",
                xpDelta: -(session.xpEarned + session.progressionBonusXPEarned),
                tokenDelta: 0
            )
        case let .quest(completion):
            guard !completion.isReverted else { throw RollbackError.unavailable }
            completion.isReverted = true
            completion.revertedAt = now
            record = ReversalRecord(
                type: .quest,
                id: completion.id,
                title: completion.dailyQuest?.title ?? linkedLog?.title ?? "Quest",
                xpDelta: -completion.xpEarned,
                tokenDelta: -completion.tokenEarned
            )
        case let .reward(redemption):
            guard !redemption.isReverted else { throw RollbackError.unavailable }
            redemption.isReverted = true
            redemption.revertedAt = now
            record = ReversalRecord(type: .reward, id: redemption.id, title: redemption.rewardTitle, xpDelta: 0, tokenDelta: redemption.costTokens)
        case let .penalty(penalty):
            guard !penalty.isReverted else { throw RollbackError.unavailable }
            penalty.isReverted = true
            penalty.revertedAt = now
            record = ReversalRecord(type: .penalty, id: penalty.id, title: penalty.reason, xpDelta: -penalty.xpPenalty, tokenDelta: 0)
        }

        let sourceLog = linkedLog ?? logs.first {
            $0.sourceType == record.type.rawValue && $0.sourceID == record.id.uuidString && !$0.isReverted
        }
        sourceLog?.isReverted = true
        sourceLog?.revertedAt = now
        modelContext.insert(ActivityLog(
            date: now,
            type: ActivityLogType.ledgerRolledBack.rawValue,
            title: record.title,
            details: "History record rolled back.",
            sourceType: record.type.rawValue,
            sourceID: record.id.uuidString,
            reversalOfLogID: sourceLog?.id,
            xpDelta: record.xpDelta,
            tokenDelta: record.type == .cardio ? -(sourceLog?.tokenDelta ?? 0) : record.tokenDelta
        ))
        _ = try ProfileReconciliationService.recalculateLedger(modelContext: modelContext, recordsAuditEvent: false)
    }
}
