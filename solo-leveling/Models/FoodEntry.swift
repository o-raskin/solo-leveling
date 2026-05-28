import Foundation
import SwiftData

@Model
final class FoodEntry {
    var id: UUID
    var title: String
    var calories: Int
    var protein: Double
    var fat: Double
    var carbs: Double
    var imageData: Data?
    var source: String
    var confidence: Double?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        calories: Int,
        protein: Double,
        fat: Double,
        carbs: Double,
        imageData: Data? = nil,
        source: String = "manual",
        confidence: Double? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
        self.imageData = imageData
        self.source = source
        self.confidence = confidence
        self.createdAt = createdAt
    }
}
