import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var displayName: String
    var level: Int
    var currentXP: Int
    var totalXP: Int
    var bonusTokens: Int
    var streakDays: Int
    var lastWorkoutCompletionDate: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        displayName: String = "Hunter",
        level: Int = 1,
        currentXP: Int = 0,
        totalXP: Int = 0,
        bonusTokens: Int = 0,
        streakDays: Int = 0,
        lastWorkoutCompletionDate: Date? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.displayName = displayName
        self.level = level
        self.currentXP = currentXP
        self.totalXP = totalXP
        self.bonusTokens = bonusTokens
        self.streakDays = streakDays
        self.lastWorkoutCompletionDate = lastWorkoutCompletionDate
        self.createdAt = createdAt
    }
}
