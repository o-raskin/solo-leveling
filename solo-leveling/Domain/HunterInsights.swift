import Foundation

/// Aggregated activity for one calendar day (reverted records excluded).
struct DayActivity: Identifiable, Equatable {
    let date: Date
    var strength = 0
    var cardio = 0
    var quests = 0
    var restDay = false
    var penalty = false

    var id: Date {
        date
    }

    var isActive: Bool {
        strength > 0 || cardio > 0 || quests > 0 || restDay
    }

    var hasTraining: Bool {
        strength > 0 || cardio > 0
    }
}

/// XP earned in one Monday-first week.
struct WeeklyXP: Identifiable, Equatable {
    let weekStart: Date
    let xp: Int

    var id: Date {
        weekStart
    }
}

/// A derived RPG attribute shown in the hunter status window.
struct HunterStat: Identifiable, Equatable {
    let code: String
    let title: String
    let value: Int
    /// Progress (0...1) toward the next attribute point.
    let progressToNext: Double
    let source: String

    var id: String {
        code
    }
}

/// Read-only insights derived from the same records the history ledger uses.
enum HunterInsights {
    static func activityByDay(
        trainingCompletions: [TrainingCompletion],
        cardioSessions: [CardioSession],
        questCompletions: [DailyQuestCompletion],
        activityLogs: [ActivityLog],
        penalties: [PenaltyReport],
        calendar: Calendar = ProgressionService.mondayFirstCalendar()
    ) -> [Date: DayActivity] {
        var days: [Date: DayActivity] = [:]

        func update(_ date: Date, _ change: (inout DayActivity) -> Void) {
            let day = calendar.startOfDay(for: date)
            var activity = days[day] ?? DayActivity(date: day)
            change(&activity)
            days[day] = activity
        }

        for completion in trainingCompletions where !completion.isReverted {
            update(completion.completedAt) { $0.strength += 1 }
        }
        for session in cardioSessions where !session.isReverted {
            update(session.completedAt) { $0.cardio += 1 }
        }
        for completion in questCompletions where !completion.isReverted {
            update(completion.completedAt) { $0.quests += 1 }
        }
        for log in activityLogs where log.type == ActivityLogType.restDay.rawValue && !log.isReverted {
            update(log.date) { $0.restDay = true }
        }
        for penalty in penalties where !penalty.isReverted {
            update(penalty.reportedDate) { $0.penalty = true }
        }
        return days
    }

    /// Monday-first week (7 entries) containing `date`.
    static func week(
        containing date: Date,
        activity: [Date: DayActivity],
        calendar: Calendar = ProgressionService.mondayFirstCalendar()
    ) -> [DayActivity] {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        return (0 ..< 7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: interval.start) else { return nil }
            let start = calendar.startOfDay(for: day)
            return activity[start] ?? DayActivity(date: start)
        }
    }

    /// Consecutive active days ending today; if today has no activity yet the streak continues from yesterday.
    static func currentStreak(
        activeDays: Set<Date>,
        today: Date = .now,
        calendar: Calendar = ProgressionService.mondayFirstCalendar()
    ) -> Int {
        var cursor = calendar.startOfDay(for: today)
        if !activeDays.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = yesterday
        }
        var streak = 0
        while activeDays.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    static func bestStreak(
        activeDays: Set<Date>,
        calendar: Calendar = ProgressionService.mondayFirstCalendar()
    ) -> Int {
        let sorted = activeDays.sorted()
        var best = 0
        var current = 0
        var previous: Date?
        for day in sorted {
            if let previous,
               let expected = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(expected, inSameDayAs: day)
            {
                current += 1
            } else {
                current = 1
            }
            best = max(best, current)
            previous = day
        }
        return best
    }

    /// XP from strength, cardio and quests per week, oldest first, ending with the current week.
    static func weeklyXP(
        trainingCompletions: [TrainingCompletion],
        cardioSessions: [CardioSession],
        questCompletions: [DailyQuestCompletion],
        weeks: Int = 8,
        now: Date = .now,
        calendar: Calendar = ProgressionService.mondayFirstCalendar()
    ) -> [WeeklyXP] {
        guard weeks > 0, let currentWeek = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        let starts = (0 ..< weeks).reversed().compactMap {
            calendar.date(byAdding: .weekOfYear, value: -$0, to: currentWeek.start)
        }
        var totals = Dictionary(uniqueKeysWithValues: starts.map { ($0, 0) })

        func add(_ date: Date, _ xp: Int) {
            guard let start = calendar.dateInterval(of: .weekOfYear, for: date)?.start,
                  totals[start] != nil
            else { return }
            totals[start, default: 0] += xp
        }

        for completion in trainingCompletions where !completion.isReverted {
            add(completion.completedAt, completion.totalXPEarned)
        }
        for session in cardioSessions where !session.isReverted {
            add(session.completedAt, session.xpEarned + session.progressionBonusXPEarned)
        }
        for completion in questCompletions where !completion.isReverted {
            add(completion.completedAt, completion.xpEarned)
        }
        return starts.map { WeeklyXP(weekStart: $0, xp: totals[$0] ?? 0) }
    }

    /// Total weight × reps across completed sets of non-reverted strength sessions.
    static func totalVolume(setLogs: [ExerciseSetLog]) -> Double {
        setLogs.reduce(0) { total, log in
            guard log.wasCompleted,
                  log.trainingCompletion?.isReverted != true,
                  let weight = log.actualWeightValue,
                  let reps = log.actualReps
            else { return total }
            return total + weight * Double(reps)
        }
    }

    static func cardioDistance(sessions: [CardioSession]) -> Double {
        sessions.filter { !$0.isReverted }.reduce(0) { $0 + ($1.distanceKm ?? 0) }
    }

    /// Derived attributes. Each stat starts at 10 and grows from logged work.
    static func stats(
        exerciseMasteryXP: Int,
        cardioMasteryXP: Int,
        activeDayCount: Int,
        perfectWorkouts: Int,
        activePenalties: Int,
        restDays: Int,
        recoveryQuestCompletions: Int
    ) -> [HunterStat] {
        func stat(_ code: String, _ title: String, points: Double, source: String) -> HunterStat {
            let clamped = max(points, 0)
            return HunterStat(
                code: code,
                title: title,
                value: 10 + Int(clamped.rounded(.down)),
                progressToNext: clamped - clamped.rounded(.down),
                source: source
            )
        }

        let discipline = Double(activeDayCount) / 2 + Double(perfectWorkouts) - Double(activePenalties * 2)
        return [
            stat("STR", "Strength", points: Double(exerciseMasteryXP) / 50, source: "\(exerciseMasteryXP.formatted()) mastery XP"),
            stat("END", "Endurance", points: Double(cardioMasteryXP) / 40, source: "\(cardioMasteryXP.formatted()) cardio XP"),
            stat("DIS", "Discipline", points: discipline, source: "\(activeDayCount) active days · \(perfectWorkouts) perfect"),
            stat("REC", "Recovery", points: Double(restDays * 2) + Double(recoveryQuestCompletions) / 2, source: "\(restDays) rest days · \(recoveryQuestCompletions) recovery quests"),
        ]
    }
}
