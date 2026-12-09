import Foundation
import SwiftData

@MainActor
enum ProgressResetService {
    static func reset(modelContext: ModelContext, draftDefaults: UserDefaults = .standard) throws {
        do {
            for profile in try modelContext.fetch(FetchDescriptor<UserProfile>()) {
                profile.level = 1
                profile.currentXP = 0
                profile.totalXP = 0
                profile.rankCode = "E"
                profile.rewardTokens = 0
                profile.penaltyDebt = 0
                profile.disciplineModifier = 1.0
                profile.currentTrainingIndex = 1
            }

            try delete(ExerciseSetLog.self, from: modelContext)
            try delete(TrainingCompletion.self, from: modelContext)
            try delete(CardioSession.self, from: modelContext)
            try delete(CardioProgress.self, from: modelContext)
            try delete(DailyQuestCompletion.self, from: modelContext)
            try delete(PenaltyReport.self, from: modelContext)
            try delete(RewardRedemption.self, from: modelContext)
            try delete(FoodEntry.self, from: modelContext)
            try delete(ExerciseProgress.self, from: modelContext)
            try delete(ActivityLog.self, from: modelContext)
            modelContext.insert(ActivityLog(
                type: ActivityLogType.progressReset.rawValue,
                title: "[System] Progress reset",
                details: "All local progression data was reset."
            ))
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }

        TrainingDraftStore.removeAll(defaults: draftDefaults)
    }

    private static func delete<T: PersistentModel>(_ type: T.Type, from context: ModelContext) throws {
        for item in try context.fetch(FetchDescriptor<T>()) {
            context.delete(item)
        }
    }
}
