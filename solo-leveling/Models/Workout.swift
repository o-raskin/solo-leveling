import Foundation
import SwiftData

@Model
final class Workout {
    var id: UUID
    var title: String
    var workoutDescription: String
    var muscleGroupsStorage: String
    var xpReward: Int
    var bonusTokenReward: Int
    var estimatedDurationMinutes: Int
    var difficulty: String
    var imageName: String?
    var isArchived: Bool
    var createdAt: Date

    var muscleGroups: [String] {
        get { muscleGroupsStorage.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) } }
        set { muscleGroupsStorage = newValue.joined(separator: ", ") }
    }

    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        muscleGroups: [String],
        xpReward: Int,
        bonusTokenReward: Int,
        estimatedDurationMinutes: Int,
        difficulty: String,
        imageName: String? = nil,
        isArchived: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.workoutDescription = description
        self.muscleGroupsStorage = muscleGroups.joined(separator: ", ")
        self.xpReward = xpReward
        self.bonusTokenReward = bonusTokenReward
        self.estimatedDurationMinutes = estimatedDurationMinutes
        self.difficulty = difficulty
        self.imageName = imageName
        self.isArchived = isArchived
        self.createdAt = createdAt
    }
}
