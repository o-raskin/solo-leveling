import Foundation
@testable import solo_leveling
import Testing

struct DailyQuestTests {
    @Test func dailyQuestCategoriesMergeNutritionAndRecoveryTypes() {
        #expect(ProgressionService.canonicalQuestCategory("hydration") == "nutrition")
        #expect(ProgressionService.canonicalQuestCategory("protein") == "nutrition")
        #expect(ProgressionService.canonicalQuestCategory("nutrition") == "nutrition")
        #expect(ProgressionService.canonicalQuestCategory("sleep") == "recovery")
        #expect(ProgressionService.canonicalQuestCategory("recovery") == "recovery")
    }

    @Test func optionalDailyQuestRewardsDoNotChangeTrainingIndex() {
        let profile = UserProfile(currentTrainingIndex: 3)
        let quest = DailyQuest(title: "Drink 2L water", description: "Hydration", category: "hydration", xpReward: 10, tokenReward: 0)

        ProgressionService.addXP(to: profile, xp: quest.xpReward, tokens: quest.tokenReward)

        #expect(profile.currentTrainingIndex == 3)
        #expect(profile.currentXP == 10)
    }

    @Test func scheduledQuestRemainsEligibleAfterFourthCardioSession() {
        let firstProtocol = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 100)
        let secondProtocol = TrainingProtocol(title: "Training 2", weekNumber: 1, trainingNumber: 2, orderIndex: 2, baseXP: 100)
        let quest = DailyQuest(
            title: ProgressionService.scheduledMandatoryTrainingQuestTitle,
            description: "Weekly training",
            category: "training",
            cadence: "weekly",
            xpReward: 50,
            tokenReward: 1
        )
        let now = Date.now
        let completions = [firstProtocol, secondProtocol].map {
            TrainingCompletion(
                trainingProtocol: $0,
                completedAt: now,
                totalXPEarned: 100,
                baseXPEarned: 100,
                exerciseXPEarned: 0,
                progressionBonusXPEarned: 0,
                rewardTokensEarned: 1,
                wasPerfectCompletion: false
            )
        }
        let cardioSessions = (0 ..< 4).map { offset in
            CardioSession(
                completedAt: now.addingTimeInterval(Double(offset)),
                cardioType: "running",
                durationMinutes: 30,
                xpEarned: 50,
                progressionBonusXPEarned: 0,
                scoringVersion: 2,
                countedTowardMandatoryWeeklyTarget: offset < 2
            )
        }

        let shouldComplete = ProgressionService.shouldCompleteScheduledTrainingQuest(
            protocols: [firstProtocol, secondProtocol],
            trainingCompletions: completions,
            cardioSessions: cardioSessions,
            quest: quest,
            questCompletions: [],
            date: now
        )

        #expect(shouldComplete)
    }

    @Test func revertedRecordsDoNotBlockOrSatisfyScheduledQuest() {
        let protocolModel = TrainingProtocol(title: "Training 1", weekNumber: 1, trainingNumber: 1, orderIndex: 1, baseXP: 100)
        let quest = DailyQuest(
            title: ProgressionService.scheduledMandatoryTrainingQuestTitle,
            description: "Weekly training",
            category: "training",
            cadence: "weekly",
            xpReward: 50,
            tokenReward: 1
        )
        let now = Date.now
        let revertedTraining = TrainingCompletion(
            trainingProtocol: protocolModel,
            completedAt: now,
            totalXPEarned: 100,
            baseXPEarned: 100,
            exerciseXPEarned: 0,
            progressionBonusXPEarned: 0,
            rewardTokensEarned: 1,
            wasPerfectCompletion: false,
            isReverted: true
        )
        let cardioSessions = (0 ..< 2).map { offset in
            CardioSession(
                completedAt: now.addingTimeInterval(Double(offset)),
                cardioType: "running",
                durationMinutes: 30,
                xpEarned: 50,
                progressionBonusXPEarned: 0,
                scoringVersion: 2,
                countedTowardMandatoryWeeklyTarget: true
            )
        }
        let revertedQuest = DailyQuestCompletion(
            dailyQuest: quest,
            completedAt: now,
            xpEarned: 50,
            tokenEarned: 1,
            isReverted: true
        )

        #expect(!ProgressionService.shouldCompleteScheduledTrainingQuest(
            protocols: [protocolModel],
            trainingCompletions: [revertedTraining],
            cardioSessions: cardioSessions,
            quest: quest,
            questCompletions: [revertedQuest],
            date: now
        ))

        revertedTraining.isReverted = false

        #expect(ProgressionService.shouldCompleteScheduledTrainingQuest(
            protocols: [protocolModel],
            trainingCompletions: [revertedTraining],
            cardioSessions: cardioSessions,
            quest: quest,
            questCompletions: [revertedQuest],
            date: now
        ))
    }
}
