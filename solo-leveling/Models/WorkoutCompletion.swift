import Foundation
import SwiftData

@Model
final class WorkoutCompletion {
    var id: UUID
    var workout: Workout?
    var workoutTitle: String
    var completedAt: Date
    var xpEarned: Int
    var bonusTokensEarned: Int
    var notes: String?

    init(
        id: UUID = UUID(),
        workout: Workout? = nil,
        workoutTitle: String,
        completedAt: Date = .now,
        xpEarned: Int,
        bonusTokensEarned: Int,
        notes: String? = nil
    ) {
        self.id = id
        self.workout = workout
        self.workoutTitle = workoutTitle
        self.completedAt = completedAt
        self.xpEarned = xpEarned
        self.bonusTokensEarned = bonusTokensEarned
        self.notes = notes
    }
}
