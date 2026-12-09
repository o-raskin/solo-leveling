import Foundation
import SwiftData

enum SeedDataService {
    static func seedIfNeeded(modelContext: ModelContext) {
        seedProfileIfNeeded(modelContext: modelContext)
        seedNutritionGoalIfNeeded(modelContext: modelContext)
        seedStrengthProtocolsIfNeeded(modelContext: modelContext)
        normalizeStrengthExerciseNames(modelContext: modelContext)
        seedCardioProtocolIfNeeded(modelContext: modelContext)
        seedDailyQuestsIfNeeded(modelContext: modelContext)
        seedRewardsIfNeeded(modelContext: modelContext)
    }

    private static func seedProfileIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<UserProfile>())) ?? 0) == 0 else { return }
        modelContext.insert(UserProfile())
    }

    private static func seedNutritionGoalIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<NutritionGoal>())) ?? 0) == 0 else { return }
        modelContext.insert(NutritionGoal())
    }

    private static func seedCardioProtocolIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<CardioProtocol>())) ?? 0) == 0 else { return }
        modelContext.insert(CardioProtocol(title: "Weekly Cardio Protocol", description: "Complete 2 cardio sessions per week. A 3rd session is allowed as extra; cardio should be separate from strength training when possible."))
    }

    private static func seedDailyQuestsIfNeeded(modelContext: ModelContext) {
        let quests = (try? modelContext.fetch(FetchDescriptor<DailyQuest>())) ?? []
        let removedQuestTitles = Set(["Mobility 5-10 minutes"])
        for quest in quests where removedQuestTitles.contains(quest.title) {
            quest.isActive = false
        }

        let desiredQuests = [
            DailyQuest(title: "Drink 2L water", description: "Hydration target from the trainer recommendations.", category: "nutrition", targetValue: 2, targetUnit: "liters", xpReward: 10, tokenReward: 0),
            DailyQuest(title: "Hit protein goal", description: "Track around 2g protein per kg of body weight.", category: "nutrition", targetValue: 2, targetUnit: "g/kg", xpReward: 20, tokenReward: 0),
            DailyQuest(title: "Sleep 8 hours", description: "Recovery target for consistent training.", category: "recovery", targetValue: 8, targetUnit: "hours", xpReward: 15, tokenReward: 0),
            DailyQuest(title: "Log meals", description: "Log meals to keep nutrition visible.", category: "nutrition", xpReward: 10, tokenReward: 0),
            DailyQuest(title: "Nutrition Day", description: "Complete the daily nutrition check-in.", category: "nutrition", xpReward: 5, tokenReward: 0),
            DailyQuest(title: "Light walk / recovery activity", description: "Low-intensity recovery activity. This is not mandatory cardio.", category: "recovery", xpReward: 10, tokenReward: 0),
            DailyQuest(title: "Push-ups", description: "Complete 3 sets of 30 push-ups with clean form.", category: "bodyweight", targetValue: 90, targetUnit: "reps / 3 sets", xpReward: 15, tokenReward: 0),
            DailyQuest(title: "Abs", description: "Complete 3 sets of 30 ab reps.", category: "bodyweight", targetValue: 90, targetUnit: "reps / 3 sets", xpReward: 15, tokenReward: 0),
            DailyQuest(title: "Squats", description: "Complete 3 sets of 30 bodyweight squats with controlled depth.", category: "bodyweight", targetValue: 90, targetUnit: "reps / 3 sets", xpReward: 15, tokenReward: 0),
            DailyQuest(title: "Bends", description: "Complete 3 sets of 30 controlled bends.", category: "bodyweight", targetValue: 90, targetUnit: "reps / 3 sets", xpReward: 15, tokenReward: 0),
            DailyQuest(title: "Keep 1-2 rest days", description: "Weekly recovery objective with no training and only light activity.", category: "recovery", cadence: "weekly", targetValue: 1, targetUnit: "rest day", xpReward: 25, tokenReward: 1),
            DailyQuest(title: "Complete scheduled mandatory training", description: "Weekly consistency reward for planned strength and cardio work.", category: "training", cadence: "weekly", xpReward: 50, tokenReward: 1),
        ]

        for desiredQuest in desiredQuests {
            if let existingQuest = quests.first(where: { $0.title == desiredQuest.title }) {
                existingQuest.questDescription = desiredQuest.questDescription
                existingQuest.category = desiredQuest.category
                existingQuest.cadence = desiredQuest.cadence
                existingQuest.targetValue = desiredQuest.targetValue
                existingQuest.targetUnit = desiredQuest.targetUnit
                existingQuest.xpReward = desiredQuest.xpReward
                existingQuest.tokenReward = desiredQuest.tokenReward
                existingQuest.isOptional = desiredQuest.isOptional
                existingQuest.isActive = desiredQuest.isActive
            } else {
                modelContext.insert(desiredQuest)
            }
        }
    }

    private static func seedRewardsIfNeeded(modelContext: ModelContext) {
        syncRewardCatalog(modelContext: modelContext)
    }

    private static func syncRewardCatalog(modelContext: ModelContext) {
        let removedRewardTitles = Set(["One Episode Reward", "One Hour Gaming", "No Dishwashing Day"])
        let rewards = (try? modelContext.fetch(FetchDescriptor<Reward>())) ?? []

        for reward in rewards where removedRewardTitles.contains(reward.title) {
            modelContext.delete(reward)
        }

        let activeRewards = rewards.filter { !removedRewardTitles.contains($0.title) }
        let desiredRewards = [
            Reward(title: "Cheat Meal", description: "Cash in for a planned meal off the standard plan.", costTokens: 5, category: "Food"),
            Reward(title: "Coffee Shop Session", description: "Take a focus block to a favorite cafe.", costTokens: 3, category: "Lifestyle"),
            Reward(title: "Desired Purchase Fund", description: "Put progress toward something you have wanted.", costTokens: 10, category: "Shopping"),
            Reward(title: "Travel Fund Contribution", description: "Convert discipline into a future trip deposit.", costTokens: 75, category: "Travel"),
            Reward(title: "Buy Game", description: "Trade discipline for a game purchase.", costTokens: 15, category: "Entertainment"),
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

    private static func seedStrengthProtocolsIfNeeded(modelContext: ModelContext) {
        guard ((try? modelContext.fetchCount(FetchDescriptor<TrainingProtocol>())) ?? 0) == 0 else { return }
        let plans = trainingPlans()
        for plan in plans {
            let protocolModel = TrainingProtocol(title: "Training \(plan.number)", weekNumber: plan.week, trainingNumber: plan.number, orderIndex: plan.number, baseXP: baseXP(forExerciseCount: plan.exercises.count), isMandatory: true, estimatedDurationMinutes: plan.exercises.count >= 7 ? 75 : 60)
            modelContext.insert(protocolModel)
            for (index, exercise) in plan.exercises.enumerated() {
                modelContext.insert(TrainingExercise(trainingProtocol: protocolModel, name: ProgressionService.canonicalExerciseName(for: exercise.name), orderIndex: index + 1, plannedWeightText: exercise.weightText, plannedWeightValue: exercise.weightValue, plannedRepsText: exercise.repsText, plannedRepsMin: exercise.repsMin, plannedRepsMax: exercise.repsMax, plannedDurationSeconds: exercise.durationSeconds, plannedSets: exercise.sets, plannedRPE: exercise.rpe, notes: exercise.notes, muscleGroupTags: exercise.tags, progressionType: exercise.progressionType))
            }
        }
    }

    private static func normalizeStrengthExerciseNames(modelContext: ModelContext) {
        let exercises = (try? modelContext.fetch(FetchDescriptor<TrainingExercise>())) ?? []
        for exercise in exercises {
            let canonicalName = ProgressionService.canonicalExerciseName(for: exercise.name)
            if !canonicalName.isEmpty, exercise.name != canonicalName {
                exercise.name = canonicalName
            }
        }

        let progressRecords = (try? modelContext.fetch(FetchDescriptor<ExerciseProgress>())) ?? []
        for progress in progressRecords {
            let canonicalName = ProgressionService.canonicalExerciseName(for: progress.exerciseName)
            if !canonicalName.isEmpty, progress.exerciseName != canonicalName {
                progress.exerciseName = canonicalName
            }
        }

        let setLogs = (try? modelContext.fetch(FetchDescriptor<ExerciseSetLog>())) ?? []
        for setLog in setLogs {
            let canonicalName = ProgressionService.canonicalExerciseName(for: setLog.exerciseName)
            if !canonicalName.isEmpty, setLog.exerciseName != canonicalName {
                setLog.exerciseName = canonicalName
            }
        }
    }

    private static func baseXP(forExerciseCount count: Int) -> Int {
        switch count {
        case 0 ... 5: 80
        case 6: 100
        default: 120
        }
    }

    private struct TrainingPlan { let week: Int
        let number: Int
        let exercises: [ExerciseSeed]
    }

    private struct ExerciseSeed {
        let name: String
        let weightText: String
        let weightValue: Double?
        let repsText: String
        let repsMin: Int?
        let repsMax: Int?
        let durationSeconds: Int?
        let sets: Int
        let rpe: Int
        let notes: String
        let tags: String
        let progressionType: String
    }

    private static func ex(_ name: String, _ weight: String, _ reps: String, sets: Int, rpe: Int, notes: String = "", tags: String = "", type: String? = nil) -> ExerciseSeed {
        let duration = reps.lowercased().contains("s") ? Int(reps.filter(\.isNumber)) : nil
        let values = reps.split(separator: "-").compactMap { Int($0.filter(\.isNumber)) }
        let numericWeight = ProgressionService.firstWeightValue(from: weight)
        let inferredType = type ?? (weight.lowercased().contains("bodyweight") ? "bodyweight" : duration != nil ? "duration" : weight.lowercased().contains("machine") || name.lowercased().contains("machine") ? "machine" : "weighted")
        return ExerciseSeed(name: name, weightText: weight, weightValue: numericWeight, repsText: reps, repsMin: values.first ?? Int(reps.filter(\.isNumber)), repsMax: values.count > 1 ? values.last : nil, durationSeconds: duration, sets: sets, rpe: rpe, notes: notes, tags: tags, progressionType: inferredType)
    }

    private static func trainingPlans() -> [TrainingPlan] {
        [
            TrainingPlan(week: 1, number: 1, exercises: [
                ex("Chest press on machine", "30", "8-10", sets: 3, rpe: 9, tags: "chest,push", type: "machine"),
                ex("Split squat with dumbbells", "7x2", "10-12", sets: 4, rpe: 7, notes: "7kg dumbbell in each hand, 2x each side", tags: "legs,unilateral", type: "unilateral"),
                ex("Lat pulldown with wide grip", "30", "10-12", sets: 3, rpe: 8, tags: "back,pull", type: "machine"),
                ex("Leg flexion on machine", "20", "8-10", sets: 3, rpe: 8, tags: "hamstrings,legs", type: "machine"),
                ex("Forearm flexion with EZ-bar", "10", "10-12", sets: 3, rpe: 9, tags: "arms"),
                ex("Plank", "bodyweight", "45s", sets: 3, rpe: 8, tags: "core", type: "duration"),
            ]),
            TrainingPlan(week: 1, number: 2, exercises: [
                ex("Romanian deadlift", "30", "10", sets: 4, rpe: 7, tags: "posterior chain"),
                ex("45° Leg Press", "empty platform", "10-12", sets: 3, rpe: 9, tags: "legs", type: "machine"),
                ex("Cable row with semi-wide handle", "25", "8-10", sets: 3, rpe: 8, tags: "back,pull", type: "machine"),
                ex("Pec fly on butterfly machine", "10", "8-10", sets: 3, rpe: 8, tags: "chest", type: "machine"),
                ex("Lateral dumbbell raises", "5x2", "8-10", sets: 3, rpe: 9, notes: "5kg dumbbell in each hand", tags: "shoulders"),
                ex("Copenhagen adduction", "bodyweight", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "adductors,core", type: "bodyweight"),
                ex("Side bends with kettlebell", "8", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "core"),
            ]),
            TrainingPlan(week: 2, number: 3, exercises: [
                ex("Back squat", "20, 30, 30", "8-10", sets: 3, rpe: 9, tags: "legs"),
                ex("Romanian deadlift", "35", "8-10", sets: 3, rpe: 8, tags: "posterior chain"),
                ex("Cossack squat with TRX", "bodyweight/TRX", "10-12", sets: 2, rpe: 7, tags: "legs,mobility", type: "bodyweight"),
                ex("Leg flexion on machine", "20", "10-12", sets: 3, rpe: 9, tags: "hamstrings", type: "machine"),
                ex("Reverse nordic curl", "bodyweight", "12", sets: 2, rpe: 8, tags: "quads", type: "bodyweight"),
                ex("Standing calf raises", "5x2", "12-15", sets: 2, rpe: 8, notes: "5kg dumbbell in each hand", tags: "calves"),
            ]),
            TrainingPlan(week: 2, number: 4, exercises: [
                ex("Lat pulldown with wide grip", "30", "10-12", sets: 4, rpe: 8, tags: "back,pull", type: "machine"),
                ex("Single arm dumbbell row", "10", "8-10", sets: 6, rpe: 7, notes: "3x each side", tags: "back,unilateral", type: "unilateral"),
                ex("Shoulder press", "7x2", "8-10", sets: 3, rpe: 9, notes: "7kg dumbbell in each hand", tags: "shoulders"),
                ex("Cable forearm extension", "15", "10-12", sets: 3, rpe: 9, tags: "arms", type: "machine"),
                ex("Plank", "bodyweight", "45s", sets: 3, rpe: 8, tags: "core", type: "duration"),
                ex("Russian twist", "5", "45s", sets: 3, rpe: 8, notes: "holding 5kg plate", tags: "core", type: "duration"),
            ]),
            TrainingPlan(week: 2, number: 5, exercises: [
                ex("Hip thrust", "30", "10-12", sets: 4, rpe: 8, tags: "glutes"),
                ex("Chest press on machine", "30", "10-12", sets: 3, rpe: 8, tags: "chest", type: "machine"),
                ex("Lateral dumbbell raises", "5x2", "10-12", sets: 3, rpe: 9, notes: "5kg dumbbell in each hand", tags: "shoulders"),
                ex("Forearm flexion with EZ-bar", "12.5", "8-10", sets: 3, rpe: 9, tags: "arms"),
                ex("Split squat with dumbbells", "7x2", "10-12", sets: 6, rpe: 7, notes: "7kg dumbbell in each hand, 3x each side", tags: "legs,unilateral", type: "unilateral"),
                ex("Leg extension", "25", "10-12", sets: 3, rpe: 9, tags: "quads", type: "machine"),
            ]),
            TrainingPlan(week: 3, number: 6, exercises: [
                ex("Bulgarian split squat", "5x2", "8-10", sets: 4, rpe: 8, notes: "5kg dumbbell in each hand, 2x each side", tags: "legs,unilateral", type: "unilateral"),
                ex("Hip thrust", "40", "8-10", sets: 3, rpe: 9, tags: "glutes"),
                ex("Cossack squat with TRX", "bodyweight/TRX", "10-12", sets: 3, rpe: 7, tags: "legs,mobility", type: "bodyweight"),
                ex("Leg adduction", "25", "10-12", sets: 3, rpe: 9, tags: "adductors", type: "machine"),
                ex("Leg flexion on machine", "25", "8-10", sets: 3, rpe: 9, tags: "hamstrings", type: "machine"),
                ex("Standing calf raises", "6x2", "12-15", sets: 2, rpe: 8, notes: "6kg dumbbell in each hand", tags: "calves"),
            ]),
            TrainingPlan(week: 3, number: 7, exercises: [
                ex("Chest press with dumbbells", "10x2", "8-10", sets: 4, rpe: 8, notes: "10kg dumbbell in each hand, 2x each side", tags: "chest"),
                ex("Shoulder press", "7x2", "10-12", sets: 3, rpe: 9, notes: "7kg dumbbell in each hand", tags: "shoulders"),
                ex("Pec fly on butterfly machine", "10", "8-10", sets: 3, rpe: 8, tags: "chest", type: "machine"),
                ex("Forearm flexion with EZ-bar", "12.5", "10-12", sets: 3, rpe: 9, tags: "arms"),
                ex("Half-crunches", "bodyweight", "30s", sets: 3, rpe: 8, tags: "core", type: "duration"),
                ex("Side bends with kettlebell", "8", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "core"),
            ]),
            TrainingPlan(week: 3, number: 8, exercises: [
                ex("Back squat", "30", "10-12", sets: 4, rpe: 8, tags: "legs"),
                ex("Lat pulldown with wide grip", "40", "8-10", sets: 3, rpe: 8, tags: "back", type: "machine"),
                ex("Single arm dumbbell row", "10", "10-12", sets: 6, rpe: 7, notes: "3x each side", tags: "back,unilateral", type: "unilateral"),
                ex("Cable forearm extension", "15", "10-12", sets: 3, rpe: 9, tags: "arms", type: "machine"),
                ex("Leg extension", "30", "8-10", sets: 3, rpe: 9, tags: "quads", type: "machine"),
                ex("Leg adduction", "25", "10-12", sets: 3, rpe: 9, tags: "adductors", type: "machine"),
            ]),
            TrainingPlan(week: 4, number: 9, exercises: [
                ex("45° Leg Press", "20", "8-10", sets: 3, rpe: 9, tags: "legs", type: "machine"),
                ex("Romanian deadlift", "35", "10-12", sets: 3, rpe: 8, tags: "posterior chain"),
                ex("Leg abduction", "30", "10-12", sets: 3, rpe: 8, tags: "abductors", type: "machine"),
                ex("Reverse nordic curl", "5", "12", sets: 2, rpe: 7, notes: "holding 5kg plate", tags: "quads"),
                ex("Standing calf raises", "6x2", "12-15", sets: 3, rpe: 7, notes: "6kg dumbbell in each hand", tags: "calves"),
            ]),
            TrainingPlan(week: 4, number: 10, exercises: [
                ex("Cable row with semi-wide handle", "30", "8-10", sets: 3, rpe: 8, tags: "back", type: "machine"),
                ex("Lat pulldown with wide grip", "35", "8-10", sets: 3, rpe: 8, tags: "back", type: "machine"),
                ex("Shoulder press", "8x2", "8-10", sets: 3, rpe: 8, notes: "8kg dumbbell in each hand", tags: "shoulders"),
                ex("Lateral dumbbell raises", "5x2", "10-12", sets: 3, rpe: 9, notes: "5kg dumbbell in each hand", tags: "shoulders"),
                ex("Cable forearm extension", "20", "8-10", sets: 3, rpe: 9, tags: "arms", type: "machine"),
                ex("Russian twist", "5", "45s", sets: 3, rpe: 7, notes: "holding 5kg plate", tags: "core", type: "duration"),
                ex("Half-crunches", "bodyweight", "30s", sets: 3, rpe: 7, notes: "holding 5kg plate if possible", tags: "core", type: "duration"),
            ]),
            TrainingPlan(week: 4, number: 11, exercises: [
                ex("Hip thrust", "40", "8-10", sets: 3, rpe: 8, tags: "glutes"),
                ex("Back squat", "35", "8-10", sets: 3, rpe: 8, tags: "legs"),
                ex("Chest press with dumbbells", "10x2", "8-10", sets: 4, rpe: 8, notes: "10kg dumbbell in each hand, 2x each side", tags: "chest"),
                ex("Forearm flexion with EZ-bar", "12.5", "10-12", sets: 3, rpe: 9, tags: "arms"),
                ex("Copenhagen adduction", "bodyweight", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "adductors,core", type: "bodyweight"),
                ex("Side bends with kettlebell", "8", "12", sets: 4, rpe: 7, notes: "2x each side", tags: "core"),
            ]),
        ]
    }
}
