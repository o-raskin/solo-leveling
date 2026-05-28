import SwiftUI
import SwiftData

@main
struct solo_levelingApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            TrainingProtocol.self,
            TrainingExercise.self,
            ExerciseProgress.self,
            TrainingCompletion.self,
            ExerciseSetLog.self,
            CardioProtocol.self,
            CardioSession.self,
            CardioProgress.self,
            DailyQuest.self,
            DailyQuestCompletion.self,
            PenaltyReport.self,
            ActivityLog.self,
            Reward.self,
            RewardRedemption.self,
            FoodEntry.self,
            NutritionGoal.self
        ])
        let modelConfiguration = ModelConfiguration("ShadowFitTrainingV2", schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
