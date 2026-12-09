import Foundation
@testable import solo_leveling
import Testing

struct HunterInsightsTests {
    private let calendar = ProgressionService.mondayFirstCalendar()

    private func day(_ offset: Int, from base: Date = .now) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: base))!.addingTimeInterval(9 * 3600)
    }

    @Test func activityByDayExcludesRevertedRecordsAndFlagsRestAndPenalty() {
        let protocolModel = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 100)
        let completions = [
            TrainingCompletion(trainingProtocol: protocolModel, completedAt: day(0), totalXPEarned: 100, baseXPEarned: 100, exerciseXPEarned: 0, progressionBonusXPEarned: 0, rewardTokensEarned: 1, wasPerfectCompletion: false),
            TrainingCompletion(trainingProtocol: protocolModel, completedAt: day(-1), totalXPEarned: 100, baseXPEarned: 100, exerciseXPEarned: 0, progressionBonusXPEarned: 0, rewardTokensEarned: 1, wasPerfectCompletion: false, isReverted: true),
        ]
        let cardio = [
            CardioSession(completedAt: day(0), cardioType: "running", durationMinutes: 30, xpEarned: 60, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true),
        ]
        let logs = [
            ActivityLog(date: day(-2), type: ActivityLogType.restDay.rawValue, title: "[System] Rest Day"),
        ]
        let penalties = [
            PenaltyReport(reportedDate: day(-3), reason: "Missed", penaltyType: "manual", xpPenalty: -60),
        ]

        let activity = HunterInsights.activityByDay(
            trainingCompletions: completions,
            cardioSessions: cardio,
            questCompletions: [],
            activityLogs: logs,
            penalties: penalties,
            calendar: calendar
        )

        let today = activity[calendar.startOfDay(for: day(0))]
        #expect(today?.strength == 1)
        #expect(today?.cardio == 1)
        #expect(activity[calendar.startOfDay(for: day(-1))] == nil)
        #expect(activity[calendar.startOfDay(for: day(-2))]?.restDay == true)
        #expect(activity[calendar.startOfDay(for: day(-2))]?.isActive == true)
        #expect(activity[calendar.startOfDay(for: day(-3))]?.penalty == true)
        #expect(activity[calendar.startOfDay(for: day(-3))]?.isActive == false)
    }

    @Test func weekReturnsSevenMondayFirstDays() {
        let week = HunterInsights.week(containing: .now, activity: [:], calendar: calendar)
        #expect(week.count == 7)
        #expect(calendar.component(.weekday, from: week[0].date) == 2)
        #expect(week.allSatisfy { !$0.isActive })
    }

    @Test func currentStreakCountsFromTodayOrYesterday() {
        let activeThroughToday: Set<Date> = Set((0 ... 3).map { calendar.startOfDay(for: day(-$0)) })
        #expect(HunterInsights.currentStreak(activeDays: activeThroughToday, today: day(0), calendar: calendar) == 4)

        let activeThroughYesterday: Set<Date> = Set((1 ... 2).map { calendar.startOfDay(for: day(-$0)) })
        #expect(HunterInsights.currentStreak(activeDays: activeThroughYesterday, today: day(0), calendar: calendar) == 2)

        let brokenStreak: Set<Date> = [calendar.startOfDay(for: day(-2))]
        #expect(HunterInsights.currentStreak(activeDays: brokenStreak, today: day(0), calendar: calendar) == 0)
    }

    @Test func bestStreakFindsLongestRun() {
        let days: Set<Date> = Set([-10, -9, -8, -5, -4, -3, -2, 0].map { calendar.startOfDay(for: day($0)) })
        #expect(HunterInsights.bestStreak(activeDays: days, calendar: calendar) == 4)
        #expect(HunterInsights.bestStreak(activeDays: [], calendar: calendar) == 0)
    }

    @Test func totalVolumeCountsOnlyCompletedSetsFromActiveCompletions() {
        let active = TrainingCompletion(totalXPEarned: 0, baseXPEarned: 0, exerciseXPEarned: 0, progressionBonusXPEarned: 0, rewardTokensEarned: 0, wasPerfectCompletion: false)
        let reverted = TrainingCompletion(totalXPEarned: 0, baseXPEarned: 0, exerciseXPEarned: 0, progressionBonusXPEarned: 0, rewardTokensEarned: 0, wasPerfectCompletion: false, isReverted: true)
        let logs = [
            ExerciseSetLog(trainingCompletion: active, exerciseName: "Back squat", setNumber: 1, actualWeightValue: 50, actualReps: 10, wasCompleted: true),
            ExerciseSetLog(trainingCompletion: active, exerciseName: "Back squat", setNumber: 2, actualWeightValue: 50, actualReps: 8, wasCompleted: true),
            ExerciseSetLog(trainingCompletion: active, exerciseName: "Back squat", setNumber: 3, actualWeightValue: 50, actualReps: 8, wasCompleted: false),
            ExerciseSetLog(trainingCompletion: reverted, exerciseName: "Back squat", setNumber: 1, actualWeightValue: 100, actualReps: 10, wasCompleted: true),
            ExerciseSetLog(trainingCompletion: active, exerciseName: "Plank", setNumber: 1, actualDurationSeconds: 45, wasCompleted: true),
        ]

        #expect(HunterInsights.totalVolume(setLogs: logs) == 900)
    }

    @Test func cardioDistanceSkipsRevertedSessions() {
        let sessions = [
            CardioSession(cardioType: "running", durationMinutes: 30, distanceKm: 5.5, xpEarned: 60, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true),
            CardioSession(cardioType: "running", durationMinutes: 30, distanceKm: 4, xpEarned: 60, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true, isReverted: true),
            CardioSession(cardioType: "elliptical", durationMinutes: 30, xpEarned: 60, progressionBonusXPEarned: 0, countedTowardMandatoryWeeklyTarget: true),
        ]

        #expect(HunterInsights.cardioDistance(sessions: sessions) == 5.5)
    }

    @Test func statsStartAtTenAndGrowFromLoggedWork() {
        let stats = HunterInsights.stats(
            exerciseMasteryXP: 125,
            cardioMasteryXP: 0,
            activeDayCount: 5,
            perfectWorkouts: 1,
            activePenalties: 0,
            restDays: 1,
            recoveryQuestCompletions: 3
        )

        let byCode = Dictionary(uniqueKeysWithValues: stats.map { ($0.code, $0) })
        #expect(byCode["STR"]?.value == 12)
        #expect(abs((byCode["STR"]?.progressToNext ?? 0) - 0.5) < 0.001)
        #expect(byCode["END"]?.value == 10)
        #expect(byCode["DIS"]?.value == 13)
        #expect(byCode["REC"]?.value == 13)
    }

    @Test func weeklyXPBucketsActiveRecordsIntoTheLastWeeks() throws {
        let now = Date.now
        let currentWeek = try #require(calendar.dateInterval(of: .weekOfYear, for: now))
        let lastWeek = currentWeek.start.addingTimeInterval(-2 * 86400)
        let longAgo = currentWeek.start.addingTimeInterval(-90 * 86400)
        let completions = [
            TrainingCompletion(completedAt: currentWeek.start.addingTimeInterval(3600), totalXPEarned: 200, baseXPEarned: 100, exerciseXPEarned: 100, progressionBonusXPEarned: 0, rewardTokensEarned: 1, wasPerfectCompletion: false),
            TrainingCompletion(completedAt: lastWeek, totalXPEarned: 150, baseXPEarned: 100, exerciseXPEarned: 50, progressionBonusXPEarned: 0, rewardTokensEarned: 1, wasPerfectCompletion: false),
            TrainingCompletion(completedAt: lastWeek, totalXPEarned: 999, baseXPEarned: 100, exerciseXPEarned: 50, progressionBonusXPEarned: 0, rewardTokensEarned: 1, wasPerfectCompletion: false, isReverted: true),
            TrainingCompletion(completedAt: longAgo, totalXPEarned: 500, baseXPEarned: 100, exerciseXPEarned: 50, progressionBonusXPEarned: 0, rewardTokensEarned: 1, wasPerfectCompletion: false),
        ]
        let cardio = [
            CardioSession(completedAt: currentWeek.start.addingTimeInterval(7200), cardioType: "running", durationMinutes: 30, xpEarned: 60, progressionBonusXPEarned: 40, countedTowardMandatoryWeeklyTarget: true),
        ]
        let quests = [
            DailyQuestCompletion(completedAt: lastWeek, xpEarned: 10, tokenEarned: 0),
        ]

        let weeks = HunterInsights.weeklyXP(trainingCompletions: completions, cardioSessions: cardio, questCompletions: quests, weeks: 8, now: now, calendar: calendar)

        #expect(weeks.count == 8)
        #expect(weeks.last?.weekStart == currentWeek.start)
        #expect(weeks.last?.xp == 300)
        #expect(weeks[weeks.count - 2].xp == 160)
        #expect(weeks.reduce(0) { $0 + $1.xp } == 460)
    }

    @Test func penaltiesCannotPushDisciplineBelowBaseline() {
        let stats = HunterInsights.stats(
            exerciseMasteryXP: 0,
            cardioMasteryXP: 0,
            activeDayCount: 0,
            perfectWorkouts: 0,
            activePenalties: 3,
            restDays: 0,
            recoveryQuestCompletions: 0
        )

        #expect(stats.first { $0.code == "DIS" }?.value == 10)
    }
}
