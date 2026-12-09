import Foundation
import SwiftData
@testable import solo_leveling

enum ShadowFitTestSupport {
    @MainActor
    static func makeInMemoryContainer() throws -> ModelContainer {
        try ShadowFitModelContainerFactory.make(
            isStoredInMemoryOnly: true,
            configurationName: "ShadowFitTests-\(UUID().uuidString)"
        )
    }

    @MainActor
    static func seedCounts(in context: ModelContext) throws -> [String: Int] {
        [
            "profiles": try context.fetchCount(FetchDescriptor<UserProfile>()),
            "nutritionGoals": try context.fetchCount(FetchDescriptor<NutritionGoal>()),
            "trainingProtocols": try context.fetchCount(FetchDescriptor<TrainingProtocol>()),
            "cardioProtocols": try context.fetchCount(FetchDescriptor<CardioProtocol>()),
            "dailyQuests": try context.fetchCount(FetchDescriptor<DailyQuest>()),
            "rewards": try context.fetchCount(FetchDescriptor<Reward>())
        ]
    }
}
