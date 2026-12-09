import Foundation
import SwiftData
import Testing
@testable import solo_leveling

struct DailyQuestServiceTests {
    @MainActor
    @Test func completingOptionalQuestAwardsRewardsAndWritesLedgerOncePerDay() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile()
        let quest = DailyQuest(title: "Drink 2L water", description: "Hydration", category: "nutrition", xpReward: 10, tokenReward: 1)
        context.insert(profile)
        context.insert(quest)
        let now = Date.now

        let result = try #require(
            DailyQuestService.complete(quest, profile: profile, completions: [], modelContext: context, now: now)
        )

        #expect(result.title == "Drink 2L water")
        #expect(result.xp == 10)
        #expect(result.token == 1)
        #expect(profile.totalXP == 10)
        #expect(profile.rewardTokens == 1)

        let completions = try context.fetch(FetchDescriptor<DailyQuestCompletion>())
        let logs = try context.fetch(FetchDescriptor<ActivityLog>())
        #expect(completions.count == 1)
        #expect(logs.count == 1)
        #expect(logs.first?.type == ActivityLogType.questCompleted.rawValue)
        #expect(logs.first?.sourceType == ActivitySourceType.quest.rawValue)
        #expect(logs.first?.sourceID == completions.first?.id.uuidString)

        #expect(DailyQuestService.isCompletedForCadence(quest, completions: completions, now: now))
        let secondAttempt = DailyQuestService.complete(quest, profile: profile, completions: completions, modelContext: context, now: now)
        #expect(secondAttempt == nil)
        #expect(profile.totalXP == 10)
    }

    @MainActor
    @Test func automaticScheduledQuestCannotBeCompletedManually() throws {
        let container = try ShadowFitTestSupport.makeInMemoryContainer()
        let context = container.mainContext
        let profile = UserProfile()
        let quest = DailyQuest(
            title: ProgressionService.scheduledMandatoryTrainingQuestTitle,
            description: "Weekly",
            category: "training",
            cadence: "weekly",
            xpReward: 50,
            tokenReward: 1
        )
        context.insert(profile)
        context.insert(quest)

        #expect(DailyQuestService.isAutomatic(quest))
        #expect(DailyQuestService.complete(quest, profile: profile, completions: [], modelContext: context) == nil)
        #expect(profile.totalXP == 0)
        #expect(try context.fetchCount(FetchDescriptor<DailyQuestCompletion>()) == 0)
    }

    @Test func revertedAndPreviousDayCompletionsDoNotCloseDailyQuest() {
        let quest = DailyQuest(title: "Sleep 8 hours", description: "Recovery", category: "recovery", xpReward: 15, tokenReward: 0)
        let now = Date.now
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now
        let completions = [
            DailyQuestCompletion(dailyQuest: quest, completedAt: yesterday, xpEarned: 15, tokenEarned: 0),
            DailyQuestCompletion(dailyQuest: quest, completedAt: now, xpEarned: 15, tokenEarned: 0, isReverted: true)
        ]

        #expect(!DailyQuestService.isCompletedForCadence(quest, completions: completions, now: now))
    }

    @Test func weeklyQuestStaysClosedForTheMondayFirstWeek() throws {
        let quest = DailyQuest(title: "Keep 1-2 rest days", description: "Weekly", category: "recovery", cadence: "weekly", xpReward: 25, tokenReward: 1)
        let calendar = ProgressionService.mondayFirstCalendar()
        let week = try #require(calendar.dateInterval(of: .weekOfYear, for: .now))
        let monday = week.start.addingTimeInterval(3_600)
        let sunday = week.end.addingTimeInterval(-3_600)
        let completions = [DailyQuestCompletion(dailyQuest: quest, completedAt: monday, xpEarned: 25, tokenEarned: 1)]

        #expect(DailyQuestService.isCompletedForCadence(quest, completions: completions, now: sunday))
        #expect(!DailyQuestService.isCompletedForCadence(quest, completions: completions, now: week.end.addingTimeInterval(3_600)))
    }

    @Test func resetTimesPointToNextDayAndNextWeek() throws {
        let calendar = Calendar.current
        let now = Date.now
        let dailyReset = DailyQuestService.nextDailyReset(after: now, calendar: calendar)
        #expect(dailyReset > now)
        #expect(calendar.isDate(dailyReset, inSameDayAs: try #require(calendar.date(byAdding: .day, value: 1, to: now))))
        #expect(calendar.component(.hour, from: dailyReset) == 0)

        let weeklyReset = DailyQuestService.nextWeeklyReset(after: now)
        #expect(weeklyReset > now)
        #expect(ProgressionService.mondayFirstCalendar().component(.weekday, from: weeklyReset) == 2)
    }
}
