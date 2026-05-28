import Foundation
import SwiftData

@Model
final class Reward {
    var id: UUID
    var title: String
    var rewardDescription: String
    var costTokens: Int
    var category: String
    var isActive: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        costTokens: Int,
        category: String,
        isActive: Bool = true,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.rewardDescription = description
        self.costTokens = costTokens
        self.category = category
        self.isActive = isActive
        self.createdAt = createdAt
    }
}
