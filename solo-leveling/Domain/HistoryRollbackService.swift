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

        var errorDescription: String? { "This history entry can no longer be rolled back." }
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
        let record: (type: ActivitySourceType, id: UUID, title: String, xpDelta: Int, tokenDelta: Int)
        switch target {
        case .training(let completion):
            let completions = try modelContext.fetch(FetchDescriptor<TrainingCompletion>())
            guard canRollbackTraining(completion, from: completions) else { throw RollbackError.unavailable }
            completion.isReverted = true
            completion.revertedAt = now
            record = (.training, completion.id, completion.trainingProtocol?.title ?? "Strength training", -completion.totalXPEarned, -completion.rewardTokensEarned)
        case .cardio(let session):
            guard !session.isReverted else { throw RollbackError.unavailable }
            session.isReverted = true
            session.revertedAt = now
            record = (.cardio, session.id, "\(session.cardioType.capitalized) cardio", -(session.xpEarned + session.progressionBonusXPEarned), 0)
        case .quest(let completion):
            guard !completion.isReverted else { throw RollbackError.unavailable }
            completion.isReverted = true
            completion.revertedAt = now
            record = (.quest, completion.id, completion.dailyQuest?.title ?? linkedLog?.title ?? "Quest", -completion.xpEarned, -completion.tokenEarned)
        case .reward(let redemption):
            guard !redemption.isReverted else { throw RollbackError.unavailable }
            redemption.isReverted = true
            redemption.revertedAt = now
            record = (.reward, redemption.id, redemption.rewardTitle, 0, redemption.costTokens)
        case .penalty(let penalty):
            guard !penalty.isReverted else { throw RollbackError.unavailable }
            penalty.isReverted = true
            penalty.revertedAt = now
            record = (.penalty, penalty.id, penalty.reason, -penalty.xpPenalty, 0)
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
