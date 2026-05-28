import Foundation
import SwiftData

@Model
final class NutritionGoal {
    var id: UUID
    var dailyCalories: Int
    var dailyProtein: Double
    var dailyFat: Double
    var dailyCarbs: Double

    init(
        id: UUID = UUID(),
        dailyCalories: Int = 2200,
        dailyProtein: Double = 160,
        dailyFat: Double = 70,
        dailyCarbs: Double = 240
    ) {
        self.id = id
        self.dailyCalories = dailyCalories
        self.dailyProtein = dailyProtein
        self.dailyFat = dailyFat
        self.dailyCarbs = dailyCarbs
    }
}
