import Foundation
@testable import solo_leveling
import Testing

struct NutritionTests {
    @Test func nutritionTotalsOnlyIncludeEntriesFromRequestedDay() {
        let calendar = Calendar(identifier: .gregorian)
        let targetDate = Date(timeIntervalSince1970: 1_720_000_000)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: targetDate) ?? targetDate
        let entries = [
            FoodEntry(title: "Breakfast", calories: 500, protein: 35, fat: 18, carbs: 45, createdAt: targetDate),
            FoodEntry(title: "Dinner", calories: 700, protein: 45, fat: 25, carbs: 70, createdAt: targetDate.addingTimeInterval(3600)),
            FoodEntry(title: "Tomorrow", calories: 300, protein: 10, fat: 5, carbs: 35, createdAt: nextDay),
        ]

        let totals = NutritionService.totals(for: entries, on: targetDate, calendar: calendar)

        #expect(totals.calories == 1200)
        #expect(totals.protein == 80)
        #expect(totals.fat == 43)
        #expect(totals.carbs == 115)
    }

    @Test
    @MainActor
    func mockFoodPhotoAnalysisServiceReturnsSafePlaceholder() async throws {
        let entry = try await MockFoodPhotoAnalysisService().analyzeFoodPhoto(Data([1, 2, 3]))

        #expect(entry.title == "AI Estimate Placeholder")
        #expect(entry.source == "aiEstimate")
        #expect(entry.confidence == 0)
    }
}
