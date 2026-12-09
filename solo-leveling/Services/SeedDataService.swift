import Foundation
import SwiftData

enum SeedDataService {
    static func seedIfNeeded(modelContext: ModelContext) {
        seedProfileIfNeeded(modelContext: modelContext)
        seedNutritionGoalIfNeeded(modelContext: modelContext)
        seedWorkoutsIfNeeded(modelContext: modelContext)
        seedRewardsIfNeeded(modelContext: modelContext)
    }

    private static func seedProfileIfNeeded(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<UserProfile>()
        let count = (try? modelContext.fetchCount(descriptor)) ?? 0
        guard count == 0 else { return }
        modelContext.insert(UserProfile(displayName: "Hunter"))
    }

    private static func seedNutritionGoalIfNeeded(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<NutritionGoal>()
        let count = (try? modelContext.fetchCount(descriptor)) ?? 0
        guard count == 0 else { return }
        modelContext.insert(NutritionGoal())
    }

    private static func seedWorkoutsIfNeeded(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<Workout>()
        let count = (try? modelContext.fetchCount(descriptor)) ?? 0
        guard count == 0 else { return }

        [
            Workout(title: "Upper Body Awakening", description: "Press, push, and stabilize through a focused upper-body quest.", muscleGroups: ["Chest", "Shoulders", "Triceps"], xpReward: 80, bonusTokenReward: 1, estimatedDurationMinutes: 45, difficulty: "Medium"),
            Workout(title: "Leg Dungeon", description: "A lower-body dungeon built around strength, volume, and grit.", muscleGroups: ["Quads", "Hamstrings", "Glutes", "Calves"], xpReward: 100, bonusTokenReward: 2, estimatedDurationMinutes: 55, difficulty: "Hard"),
            Workout(title: "Core Gate", description: "Short, sharp core work for stability and armor.", muscleGroups: ["Abs", "Obliques", "Lower Back"], xpReward: 60, bonusTokenReward: 1, estimatedDurationMinutes: 25, difficulty: "Easy"),
            Workout(title: "Pull Day Hunt", description: "Build your back and arms with a classic hunt circuit.", muscleGroups: ["Back", "Biceps", "Rear Delts"], xpReward: 90, bonusTokenReward: 1, estimatedDurationMinutes: 50, difficulty: "Medium"),
            Workout(title: "Boss Raid Full Body", description: "A long raid combining compound lifts, conditioning, and resolve.", muscleGroups: ["Full Body"], xpReward: 150, bonusTokenReward: 3, estimatedDurationMinutes: 75, difficulty: "Boss")
        ].forEach(modelContext.insert)
    }

    private static func seedRewardsIfNeeded(modelContext: ModelContext) {
        let removedRewardTitles = Set(["One Episode Reward", "One Hour Gaming", "No Dishwashing Day"])
        let rewards = (try? modelContext.fetch(FetchDescriptor<Reward>())) ?? []

        for reward in rewards where removedRewardTitles.contains(reward.title) {
            modelContext.delete(reward)
        }

        let activeRewards = rewards.filter { !removedRewardTitles.contains($0.title) }
        let desiredRewards = [
            Reward(title: "Cheat Meal", description: "Cash in for a planned meal off the standard plan.", costTokens: 5, category: "Food"),
            Reward(title: "Coffee Shop Session", description: "Take your next focus block to a favorite cafe.", costTokens: 3, category: "Lifestyle"),
            Reward(title: "Desired Purchase Fund", description: "Put progress toward something you have wanted.", costTokens: 10, category: "Shopping"),
            Reward(title: "Travel Fund Contribution", description: "Convert discipline into a future trip deposit.", costTokens: 75, category: "Travel"),
            Reward(title: "Buy Game", description: "Trade discipline for a game purchase.", costTokens: 15, category: "Entertainment")
        ]

        for desiredReward in desiredRewards {
            if let existingReward = activeRewards.first(where: { $0.title == desiredReward.title }) {
                existingReward.rewardDescription = desiredReward.rewardDescription
                existingReward.costTokens = desiredReward.costTokens
                existingReward.category = desiredReward.category
                existingReward.isActive = desiredReward.isActive
            } else {
                modelContext.insert(desiredReward)
            }
        }
    }
}
