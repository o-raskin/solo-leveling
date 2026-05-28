import Foundation

enum ProgressionService {
    static func xpNeeded(for level: Int) -> Int {
        max(level, 1) * 100
    }

    static func addWorkoutRewards(
        to profile: UserProfile,
        xp: Int,
        tokens: Int,
        completedAt: Date = .now,
        calendar: Calendar = .current
    ) {
        profile.totalXP += xp
        profile.currentXP += xp
        profile.bonusTokens += tokens
        updateLevel(for: profile)
        updateStreak(for: profile, completedAt: completedAt, calendar: calendar)
    }

    static func updateLevel(for profile: UserProfile) {
        while profile.currentXP >= xpNeeded(for: profile.level) {
            profile.currentXP -= xpNeeded(for: profile.level)
            profile.level += 1
        }
    }

    static func canRedeem(_ reward: Reward, with profile: UserProfile) -> Bool {
        profile.bonusTokens >= reward.costTokens
    }

    @discardableResult
    static func redeem(_ reward: Reward, from profile: UserProfile) -> Bool {
        guard canRedeem(reward, with: profile) else { return false }
        profile.bonusTokens -= reward.costTokens
        return true
    }

    private static func updateStreak(for profile: UserProfile, completedAt: Date, calendar: Calendar) {
        defer { profile.lastWorkoutCompletionDate = completedAt }

        guard let lastDate = profile.lastWorkoutCompletionDate else {
            profile.streakDays = 1
            return
        }

        if calendar.isDate(lastDate, inSameDayAs: completedAt) {
            profile.streakDays = max(profile.streakDays, 1)
            return
        }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: completedAt)),
           calendar.isDate(lastDate, inSameDayAs: yesterday) {
            profile.streakDays += 1
        } else {
            profile.streakDays = 1
        }
    }
}
