import Foundation
import SwiftData

struct QuestCompletionResult: Identifiable {
    let id = UUID()
    let title: String
    let xp: Int
    let token: Int
}

/// Shared quest rules used by the Quest Board and dashboard quick actions.
enum DailyQuestService {
    static func isAutomatic(_ quest: DailyQuest) -> Bool {
        quest.title == ProgressionService.scheduledMandatoryTrainingQuestTitle
    }

    /// A weekly quest is closed for the Monday-first week; a daily quest for the calendar day.
    static func isCompletedForCadence(
        _ quest: DailyQuest,
        completions: [DailyQuestCompletion],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Bool {
        if quest.cadence == QuestCadence.weekly.rawValue,
           let interval = ProgressionService.mondayFirstCalendar().dateInterval(of: .weekOfYear, for: now) {
            return completions.contains {
                !$0.isReverted &&
                $0.dailyQuest?.id == quest.id &&
                interval.contains($0.completedAt)
            }
        }

        return completions.contains {
            !$0.isReverted &&
            $0.dailyQuest?.id == quest.id &&
            calendar.isDate($0.completedAt, inSameDayAs: now)
        }
    }

    /// Awards an optional quest and writes its completion + ledger entry.
    /// Returns nil when the quest is automatic or already closed for its cadence.
    @discardableResult
    static func complete(
        _ quest: DailyQuest,
        profile: UserProfile,
        completions: [DailyQuestCompletion],
        modelContext: ModelContext,
        now: Date = .now
    ) -> QuestCompletionResult? {
        guard !isAutomatic(quest) else { return nil }
        guard !isCompletedForCadence(quest, completions: completions, now: now) else { return nil }

        let awardedXP = quest.xpReward
        ProgressionService.addXP(to: profile, xp: awardedXP, tokens: quest.tokenReward)
        let completion = DailyQuestCompletion(dailyQuest: quest, completedAt: now, xpEarned: awardedXP, tokenEarned: quest.tokenReward)
        modelContext.insert(completion)
        modelContext.insert(
            ActivityLog(
                date: now,
                type: ActivityLogType.questCompleted.rawValue,
                title: quest.title,
                details: "Optional daily quest",
                sourceType: ActivitySourceType.quest.rawValue,
                sourceID: completion.id.uuidString,
                xpDelta: awardedXP,
                tokenDelta: quest.tokenReward,
                createdAt: now
            )
        )
        return QuestCompletionResult(title: quest.title, xp: awardedXP, token: quest.tokenReward)
    }

    /// Start of the next calendar day (daily quest reset).
    static func nextDailyReset(after date: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: date) ?? date)
    }

    /// Start of next Monday-first week (weekly quest reset).
    static func nextWeeklyReset(after date: Date = .now) -> Date {
        let calendar = ProgressionService.mondayFirstCalendar()
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return date }
        return interval.end
    }
}
