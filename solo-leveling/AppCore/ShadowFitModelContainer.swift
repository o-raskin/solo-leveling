import SwiftData

enum ShadowFitModelContainerFactory {
    static let persistentConfigurationName = "ShadowFitTrainingV2"

    static var schema: Schema {
        Schema([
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
            NutritionGoal.self,
        ])
    }

    static func make(
        isStoredInMemoryOnly: Bool = false,
        configurationName: String = persistentConfigurationName
    ) throws -> ModelContainer {
        let schema = schema
        let modelConfiguration = ModelConfiguration(
            configurationName,
            schema: schema,
            isStoredInMemoryOnly: isStoredInMemoryOnly
        )
        return try ModelContainer(for: schema, configurations: [modelConfiguration])
    }
}
