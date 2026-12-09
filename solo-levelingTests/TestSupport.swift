import Foundation
@testable import solo_leveling
import SwiftData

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
        try [
            "profiles": context.fetchCount(FetchDescriptor<UserProfile>()),
            "nutritionGoals": context.fetchCount(FetchDescriptor<NutritionGoal>()),
            "trainingProtocols": context.fetchCount(FetchDescriptor<TrainingProtocol>()),
            "cardioProtocols": context.fetchCount(FetchDescriptor<CardioProtocol>()),
            "dailyQuests": context.fetchCount(FetchDescriptor<DailyQuest>()),
            "rewards": context.fetchCount(FetchDescriptor<Reward>()),
        ]
    }
}
