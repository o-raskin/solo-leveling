import Foundation

struct NutritionTotals {
    var calories: Int
    var protein: Double
    var fat: Double
    var carbs: Double

    static let zero = NutritionTotals(calories: 0, protein: 0, fat: 0, carbs: 0)
}

enum NutritionService {
    static func totals(for entries: [FoodEntry], on date: Date = .now, calendar: Calendar = .current) -> NutritionTotals {
        entries
            .filter { calendar.isDate($0.createdAt, inSameDayAs: date) }
            .reduce(.zero) { partial, entry in
                NutritionTotals(
                    calories: partial.calories + entry.calories,
                    protein: partial.protein + entry.protein,
                    fat: partial.fat + entry.fat,
                    carbs: partial.carbs + entry.carbs
                )
            }
    }
}

protocol FoodPhotoAnalysisService {
    func analyzeFoodPhoto(_ imageData: Data) async throws -> FoodEntry
}

struct MockFoodPhotoAnalysisService: FoodPhotoAnalysisService {
    func analyzeFoodPhoto(_ imageData: Data) async throws -> FoodEntry {
        FoodEntry(title: "AI Estimate Placeholder", calories: 0, protein: 0, fat: 0, carbs: 0, source: "aiEstimate", confidence: 0)
    }
}

// TODO: Add OpenAIFoodPhotoAnalysisService behind a backend endpoint. Do not ship direct OpenAI API calls or hardcoded API keys in the iOS app.
