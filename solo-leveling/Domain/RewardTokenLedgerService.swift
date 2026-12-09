import Foundation

struct RewardTokenLedgerEntry: Identifiable, Equatable {
    let id: UUID
    let date: Date
    let title: String
    let details: String?
    let type: String
    let sourceType: String?
    let tokenDelta: Int
    let isReverted: Bool
}

enum RewardTokenLedgerService {
    static func entries(from activityLogs: [ActivityLog]) -> [RewardTokenLedgerEntry] {
        activityLogs
            .filter { $0.tokenDelta != 0 }
            .sorted {
                if $0.date == $1.date {
                    return $0.createdAt > $1.createdAt
                }
                return $0.date > $1.date
            }
            .map {
                RewardTokenLedgerEntry(
                    id: $0.id,
                    date: $0.date,
                    title: $0.title,
                    details: $0.details,
                    type: $0.type,
                    sourceType: $0.sourceType,
                    tokenDelta: $0.tokenDelta,
                    isReverted: $0.isReverted
                )
            }
    }
}
