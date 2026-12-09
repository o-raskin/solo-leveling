import Foundation
import SwiftData

enum UITestSession {
    static var isEnabled: Bool {
        #if DEBUG
            ProcessInfo.processInfo.arguments.contains("-ui-testing")
        #else
            false
        #endif
    }

    static var sessionID: UUID? {
        guard isEnabled, let id = ProcessInfo.processInfo.environment["SOLO_LEVELING_TEST_SESSION"] else { return nil }
        return UUID(uuidString: id)
    }

    static func makeContainer() throws -> ModelContainer {
        let container: ModelContainer
        if let sessionID {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent("UITestStores", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let schema = ShadowFitModelContainerFactory.schema
            let url = directory.appendingPathComponent("\(sessionID.uuidString).store")
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            container = try ModelContainer(for: schema, configurations: [configuration])
        } else {
            TrainingDraftStore.removeAll()
            container = try ShadowFitModelContainerFactory.make(isStoredInMemoryOnly: true, configurationName: "ShadowFitUITests")
        }

        if sessionID == nil, ProcessInfo.processInfo.arguments.contains("-ui-test-reward-balance") {
            let context = container.mainContext
            SeedDataService.seedIfNeeded(modelContext: context)
            if let profile = try context.fetch(FetchDescriptor<UserProfile>()).first {
                let quest = DailyQuest(title: "Test quest", description: "", category: "recovery", xpReward: 10, tokenReward: 4)
                context.insert(quest)
                _ = DailyQuestService.complete(quest, profile: profile, completions: [], modelContext: context)
            }
        }
        return container
    }
}
