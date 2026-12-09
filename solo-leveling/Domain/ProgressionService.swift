import Foundation

enum ProgressionService {
    static let scheduledMandatoryTrainingQuestTitle = "Complete scheduled mandatory training"
    static let currentCardioScoringVersion = 3

    static func canonicalQuestCategory(_ category: String) -> String {
        switch category.lowercased() {
        case "hydration", "protein", "nutrition":
            "nutrition"
        case "sleep", "recovery":
            "recovery"
        default:
            category.lowercased()
        }
    }

    static func mondayFirstCalendar() -> Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    static func xpNeeded(for level: Int) -> Int {
        Int((120 * pow(Double(max(level, 1)), 1.15)).rounded())
    }

    static func rankCode(for level: Int) -> String {
        switch level {
        case 1 ... 9: "E"
        case 10 ... 19: "D"
        case 20 ... 34: "C"
        case 35 ... 49: "B"
        case 50 ... 74: "A"
        default: "S"
        }
    }

    static func rankTitle(for level: Int) -> String {
        "\(rankCode(for: level))-Rank"
    }

    static func levelProgress(fromTotalXP totalXP: Int) -> (level: Int, currentXP: Int) {
        var level = 1
        var remainingXP = max(totalXP, 0)

        while remainingXP >= xpNeeded(for: level) {
            remainingXP -= xpNeeded(for: level)
            level += 1
        }

        return (level, remainingXP)
    }

    static func totalXPRequired(toReach level: Int) -> Int {
        guard level > 1 else { return 0 }
        return (1 ..< level).reduce(0) { $0 + xpNeeded(for: $1) }
    }

    private struct RankBand {
        let code: String
        let start: Int
        let end: Int
        var openEnded = false
    }

    static func rankProgress(fromTotalXP totalXP: Int) -> [RankProgressSummary] {
        let normalizedXP = max(totalXP, 0)
        let currentLevel = levelProgress(fromTotalXP: normalizedXP).level
        let sRankEndLevel = max(84, 74 + Int(ceil(Double(max(currentLevel - 74, 1)) / 10.0)) * 10)
        let bands = [
            RankBand(code: "E", start: 1, end: 9),
            RankBand(code: "D", start: 10, end: 19),
            RankBand(code: "C", start: 20, end: 34),
            RankBand(code: "B", start: 35, end: 49),
            RankBand(code: "A", start: 50, end: 74),
            RankBand(code: "S", start: 75, end: sRankEndLevel, openEnded: true),
        ]

        return bands.map { band in
            let segments = (band.start ... band.end).map { level in
                let requiredXP = xpNeeded(for: level)
                let segmentStartXP = totalXPRequired(toReach: level)
                let earnedXP = min(max(normalizedXP - segmentStartXP, 0), requiredXP)
                return RankProgressSegment(level: level, requiredXP: requiredXP, earnedXP: earnedXP)
            }

            return RankProgressSummary(
                code: band.code,
                startLevel: band.start,
                endLevel: band.end,
                isOpenEnded: band.openEnded,
                segments: segments,
                isActive: rankCode(for: currentLevel) == band.code
            )
        }
    }

    static func rankIcon(for rankCode: String) -> String {
        switch rankCode {
        case "E": "shield"
        case "D": "shield.lefthalf.filled"
        case "C": "bolt.shield"
        case "B": "flame"
        case "A": "star.circle"
        default: "sparkles"
        }
    }

    static func masteryRank(for xp: Int) -> String {
        switch xp {
        case 0 ... 99: "E"
        case 100 ... 249: "D"
        case 250 ... 499: "C"
        case 500 ... 899: "B"
        case 900 ... 1499: "A"
        default: "S"
        }
    }

    static func exerciseMasteryProgress(for xp: Int) -> ExerciseMasteryProgress {
        let normalizedXP = max(xp, 0)
        switch normalizedXP {
        case 0 ... 99:
            return ExerciseMasteryProgress(rankCode: "E", earnedXP: normalizedXP, requiredXP: 100)
        case 100 ... 249:
            return ExerciseMasteryProgress(rankCode: "D", earnedXP: normalizedXP - 100, requiredXP: 150)
        case 250 ... 499:
            return ExerciseMasteryProgress(rankCode: "C", earnedXP: normalizedXP - 250, requiredXP: 250)
        case 500 ... 899:
            return ExerciseMasteryProgress(rankCode: "B", earnedXP: normalizedXP - 500, requiredXP: 400)
        case 900 ... 1499:
            return ExerciseMasteryProgress(rankCode: "A", earnedXP: normalizedXP - 900, requiredXP: 600)
        default:
            return ExerciseMasteryProgress(rankCode: "S", earnedXP: normalizedXP - 1500, requiredXP: nil)
        }
    }

    static func normalizedExerciseName(_ name: String) -> String {
        name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "°", with: "")
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "/", with: " ")
            .split(separator: " ")
            .joined(separator: " ")
    }

    static func exerciseProgressKey(for name: String) -> String {
        let normalized = normalizedExerciseName(name)
        let aliases: [String: String] = [
            "rdl": "romanian deadlift",
            "romanian deadlift": "romanian deadlift",
            "45 leg press": "45 leg press",
            "45 degree leg press": "45 leg press",
            "leg press 45": "45 leg press",
            "split squat": "split squat with dumbbells",
            "dumbbell split squat": "split squat with dumbbells",
            "split squat with dumbbells": "split squat with dumbbells",
            "machine chest press": "chest press on machine",
            "chest press on machine": "chest press on machine",
            "dumbbell chest press": "chest press with dumbbells",
            "chest press with dumbbells": "chest press with dumbbells",
            "lat pulldown": "lat pulldown with wide grip",
            "wide grip lat pulldown": "lat pulldown with wide grip",
            "lat pulldown with wide grip": "lat pulldown with wide grip",
            "cable row": "cable row with semi wide handle",
            "seated cable row": "cable row with semi wide handle",
            "cable row with semi wide handle": "cable row with semi wide handle",
            "forearm flexion": "forearm flexion with ez bar",
            "forearm flexion with ez bar": "forearm flexion with ez bar",
            "ez bar forearm flexion": "forearm flexion with ez bar",
            "cable forearm extension": "cable forearm extension",
            "forearm extension": "cable forearm extension",
            "pec fly": "pec fly on butterfly machine",
            "pec deck": "pec fly on butterfly machine",
            "butterfly machine": "pec fly on butterfly machine",
            "pec fly on butterfly machine": "pec fly on butterfly machine",
            "lateral raise": "lateral dumbbell raises",
            "lateral raises": "lateral dumbbell raises",
            "dumbbell lateral raise": "lateral dumbbell raises",
            "dumbbell lateral raises": "lateral dumbbell raises",
            "lateral dumbbell raise": "lateral dumbbell raises",
            "lateral dumbbell raises": "lateral dumbbell raises",
            "cossac squat with trx": "cossack squat with trx",
            "cossac squat": "cossack squat with trx",
            "cossack squat": "cossack squat with trx",
            "trx cossack squat": "cossack squat with trx",
            "cossack squat with trx": "cossack squat with trx",
            "kopenhagen adduction": "copenhagen adduction",
            "copenhagen adduction": "copenhagen adduction",
            "planks": "plank",
            "leg curl": "leg flexion on machine",
            "leg flexion": "leg flexion on machine",
            "leg flexion on machine": "leg flexion on machine",
            "reverse nordic": "reverse nordic curl",
            "reverse nordic curl": "reverse nordic curl",
            "single arm row": "single arm dumbbell row",
            "single arm dumbbell row": "single arm dumbbell row",
            "one arm row": "single arm dumbbell row",
            "one arm dumbbell row": "single arm dumbbell row",
            "dumbbell row": "single arm dumbbell row",
            "dumbbell shoulder press": "shoulder press",
            "db shoulder press": "shoulder press",
            "side bend": "side bends with kettlebell",
            "side bends": "side bends with kettlebell",
            "kettlebell side bend": "side bends with kettlebell",
            "kettlebell side bends": "side bends with kettlebell",
            "side bend with kettlebell": "side bends with kettlebell",
            "side bends with kettlebell": "side bends with kettlebell",
            "russian twists": "russian twist",
            "hip thrusts": "hip thrust",
            "leg extensions": "leg extension",
            "leg adduction machine": "leg adduction",
            "leg abduction machine": "leg abduction",
            "half crunch": "half crunches",
            "half crunches": "half crunches",
            "standing calf raise": "standing calf raises",
            "standing calf raises": "standing calf raises",
        ]
        return aliases[normalized] ?? normalized
    }

    static func canonicalExerciseName(for name: String) -> String {
        let key = exerciseProgressKey(for: name)
        let displayNames: [String: String] = [
            "romanian deadlift": "Romanian deadlift",
            "45 leg press": "45° Leg Press",
            "split squat with dumbbells": "Split squat with dumbbells",
            "chest press on machine": "Chest press on machine",
            "chest press with dumbbells": "Chest press with dumbbells",
            "lat pulldown with wide grip": "Lat pulldown with wide grip",
            "cable row with semi wide handle": "Cable row with semi-wide handle",
            "forearm flexion with ez bar": "Forearm flexion with EZ-bar",
            "cable forearm extension": "Cable forearm extension",
            "pec fly on butterfly machine": "Pec fly on butterfly machine",
            "lateral dumbbell raises": "Lateral dumbbell raises",
            "cossack squat with trx": "Cossack squat with TRX",
            "copenhagen adduction": "Copenhagen adduction",
            "leg flexion on machine": "Leg flexion on machine",
            "reverse nordic curl": "Reverse nordic curl",
            "single arm dumbbell row": "Single arm dumbbell row",
            "shoulder press": "Shoulder press",
            "side bends with kettlebell": "Side bends with kettlebell",
            "russian twist": "Russian twist",
            "hip thrust": "Hip thrust",
            "leg extension": "Leg extension",
            "leg adduction": "Leg adduction",
            "leg abduction": "Leg abduction",
            "half crunches": "Half-crunches",
            "standing calf raises": "Standing calf raises",
            "plank": "Plank",
            "back squat": "Back squat",
            "bulgarian split squat": "Bulgarian split squat",
        ]
        return displayNames[key] ?? name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func effectivePlannedWeight(
        for exercise: TrainingExercise,
        progress: ExerciseProgress?,
        setNumber: Int = 1
    ) -> Double? {
        let plannedWeights = weightValues(from: exercise.plannedWeightText)
        let fallbackPlannedWeight = exercise.plannedWeightValue ?? plannedWeights.first
        let planMaximum = ([exercise.plannedWeightValue].compactMap { $0 } + plannedWeights).max()
        let currentWeight = progress?.lastUsedWeightValue

        if let currentWeight, let planMaximum, currentWeight > planMaximum {
            return currentWeight
        }
        if let currentWeight, planMaximum == nil {
            return currentWeight
        }
        guard !plannedWeights.isEmpty else { return fallbackPlannedWeight }
        let index = max(setNumber - 1, 0)
        return plannedWeights[min(index, plannedWeights.count - 1)]
    }

    static func effectivePlannedWeightText(
        for exercise: TrainingExercise,
        progress: ExerciseProgress?
    ) -> String {
        let plannedWeights = weightValues(from: exercise.plannedWeightText)
        let planMaximum = ([exercise.plannedWeightValue].compactMap { $0 } + plannedWeights).max()
        guard let currentWeight = progress?.lastUsedWeightValue else {
            return exercise.plannedWeightText
        }
        if let planMaximum, currentWeight <= planMaximum {
            return exercise.plannedWeightText
        }
        return "\(formatWeight(currentWeight)) \(exercise.plannedWeightUnit)"
    }

    static func metricInputSupport(
        for exercise: TrainingExercise,
        progress: ExerciseProgress? = nil
    ) -> ExerciseMetricInputSupport {
        let normalizedWeightText = exercise.plannedWeightText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let isBodyweightText = normalizedWeightText == "bodyweight"
        let hasNumericWeight = exercise.plannedWeightValue != nil
            || !weightValues(from: exercise.plannedWeightText).isEmpty
            || progress?.lastUsedWeightValue != nil
            || progress?.bestWeightValue != nil
        let isWeightedType = ["weighted", "machine", "unilateral"].contains(exercise.progressionType)
        let includesWeight = !isBodyweightText && (hasNumericWeight || isWeightedType)
        let includesDuration = exercise.plannedDurationSeconds != nil || exercise.progressionType == "duration"
        let includesReps = !includesDuration && !includesWeight && exercise.progressionType == "bodyweight"

        return ExerciseMetricInputSupport(
            includesWeight: includesWeight,
            includesDuration: includesDuration,
            includesReps: includesReps
        )
    }

    static func addXP(to profile: UserProfile, xp: Int, tokens: Int = 0) {
        if xp >= 0 {
            profile.totalXP += xp
            profile.currentXP += xp
            while profile.currentXP >= xpNeeded(for: profile.level) {
                profile.currentXP -= xpNeeded(for: profile.level)
                profile.level += 1
            }
        } else {
            profile.currentXP = max(0, profile.currentXP + xp)
        }
        profile.rewardTokens += tokens
        profile.rankCode = rankCode(for: profile.level)
    }

    /// XP delta (negative) a penalty report would apply at the given level and current debt.
    static func penaltyXP(level: Int, penaltyDebt: Int, type: String) -> Int {
        let isCardioPenalty = type == "missedCardioTraining"
        let basePenalty = isCardioPenalty ? 40 : 60
        let percentage = isCardioPenalty ? 0.10 : 0.15
        let scaledPenalty = Int((Double(xpNeeded(for: level)) * percentage).rounded())
        let streakMultiplier = penaltySeriesMultiplier(forDebt: penaltyDebt)
        return -Int((Double(max(basePenalty, scaledPenalty)) * streakMultiplier).rounded())
    }

    static func applyPenalty(to profile: UserProfile, type: String) -> Int {
        let penalty = penaltyXP(level: profile.level, penaltyDebt: profile.penaltyDebt, type: type)
        profile.penaltyDebt = min(profile.penaltyDebt + 1, 5)
        profile.disciplineModifier = max(0.60, profile.disciplineModifier - 0.15)
        addXP(to: profile, xp: penalty)
        return penalty
    }

    static func penaltySeriesMultiplier(forDebt debt: Int) -> Double {
        min(2.0, 1.0 + (Double(max(debt, 0)) * 0.25))
    }

    static func settleTrainingRewards(for profile: UserProfile, rawXP: Int, rawTokens: Int, wasPerfectCompletion: Bool) -> TrainingRewardSettlement {
        let modifierBefore = profile.disciplineModifier
        let finalXP = Int((Double(rawXP) * modifierBefore).rounded())
        let debtPaid = min(max(profile.penaltyDebt, 0), max(rawTokens, 0))
        let finalTokens = max(rawTokens - debtPaid, 0)

        profile.penaltyDebt = max(profile.penaltyDebt - debtPaid, 0)
        addXP(to: profile, xp: finalXP, tokens: finalTokens)
        profile.disciplineModifier = min(1.0, profile.disciplineModifier + (wasPerfectCompletion ? 0.05 : 0.03))

        return TrainingRewardSettlement(
            finalXP: finalXP,
            finalTokens: finalTokens,
            debtPaid: debtPaid,
            disciplineModifierBefore: modifierBefore,
            disciplineModifierAfter: profile.disciplineModifier
        )
    }

    static func canRedeem(_ reward: Reward, with profile: UserProfile) -> Bool {
        profile.rewardTokens >= reward.costTokens
    }

    @discardableResult
    static func redeem(_ reward: Reward, from profile: UserProfile) -> Bool {
        guard canRedeem(reward, with: profile) else { return false }
        profile.rewardTokens -= reward.costTokens
        return true
    }

    static func actionMode(completedSets: Int, plannedSets: Int) -> String {
        completedSets >= plannedSets ? "extra" : "planned"
    }

    static func nextTrainingIndex(after orderIndex: Int) -> Int {
        orderIndex >= 11 ? 1 : orderIndex + 1
    }

    static func applyExerciseLog(progress: ExerciseProgress, input: ExerciseLogInput) -> ExerciseProgressResult {
        var bonus = 0
        var messages: [String] = []
        let oldRank = progress.rankCode
        let volume = input.weight.map { $0 * Double(input.reps ?? 0) * Double(max(input.sets, 1)) }

        if let weight = input.weight, let best = progress.bestWeightValue, weight > best {
            bonus += 20
            messages.append("New weight PR")
        }
        if let reps = input.reps, let best = progress.bestReps, reps > best {
            bonus += 10
            messages.append("New reps PR")
        }
        if let duration = input.durationSeconds, let best = progress.bestDurationSeconds, duration > best {
            bonus += 10
            messages.append("New duration PR")
        }
        if let volume, let best = progress.bestVolume, volume > best {
            bonus += 15
            messages.append("New volume PR")
        }

        progress.bestWeightValue = maxOptional(progress.bestWeightValue, input.weight)
        progress.bestReps = maxOptional(progress.bestReps, input.reps)
        progress.bestDurationSeconds = maxOptional(progress.bestDurationSeconds, input.durationSeconds)
        progress.bestVolume = maxOptional(progress.bestVolume, volume)
        progress.exerciseXP += 10 + bonus
        progress.completionsCount += 1
        progress.lastCompletedAt = .now
        progress.rankCode = masteryRank(for: progress.exerciseXP)

        let didRankUp = progress.rankCode != oldRank
        if didRankUp {
            bonus += 50
            progress.exerciseXP += 50
            progress.rankCode = masteryRank(for: progress.exerciseXP)
            messages.append("Exercise rank-up")
        }
        return ExerciseProgressResult(bonusXP: bonus, messages: messages, didRankUp: didRankUp)
    }

    static func weightMultiplier(newWeight: Double?, referenceWeight: Double?) -> Double {
        guard let newWeight, let referenceWeight, referenceWeight > 0, newWeight > referenceWeight else { return 1.0 }
        let increasePercent = (newWeight - referenceWeight) / referenceWeight
        switch increasePercent {
        case ..<0.05: return 1.1
        case ..<0.10: return 1.25
        case ..<0.15: return 1.5
        case ..<0.25: return 1.75
        default: return 2.0
        }
    }

    static func weightProgressionReference(for exercise: TrainingExercise, progress: ExerciseProgress?) -> Double? {
        progress?.lastUsedWeightValue
            ?? progress?.bestWeightValue
            ?? effectivePlannedWeight(for: exercise, progress: progress)
            ?? exercise.plannedWeightValue
            ?? firstWeightValue(from: exercise.plannedWeightText)
    }

    static func isWeightProgression(newWeight: Double?, referenceWeight: Double?) -> Bool {
        guard let newWeight, let referenceWeight else { return false }
        return newWeight > referenceWeight
    }

    static func suggestedNextWeight(currentWeight: Double, progressionType: String) -> Double {
        let increment: Double = switch progressionType {
        case "unilateral":
            1
        case "machine", "weighted":
            currentWeight < 40 ? 2.5 : 5
        default:
            2.5
        }
        return currentWeight + increment
    }

    static func scoreExerciseCompletion(progress: ExerciseProgress, exercise: TrainingExercise, completedSets: Int, extraSets: Int, weight: Double?, reps: Int?, durationSeconds: Int?, didIncreaseWeight: Bool, totalVolume: Double? = nil) -> ExerciseScoringResult {
        let oldRank = progress.rankCode
        let previousBestWeight = progress.bestWeightValue
        let previousBestReps = progress.bestReps
        let previousBestDuration = progress.bestDurationSeconds
        let previousBestVolume = progress.bestVolume
        let cappedExtraSets = min(max(extraSets, 0), 3)
        let plannedCompleted = min(completedSets, exercise.plannedSets)
        let exerciseType = exercise.progressionType
        let isDuration = exerciseType == "duration"
        let isBodyweight = exerciseType == "bodyweight"
        let hasWeightedLoad = metricInputSupport(for: exercise).includesWeight
        let isWeighted = !isDuration && !isBodyweight
        var xp = plannedCompleted * 10
        var messages: [String] = []

        if plannedCompleted >= exercise.plannedSets {
            xp += 20
        }
        xp += cappedExtraSets * 12
        if extraSets > cappedExtraSets {
            messages.append("Extra set XP capped")
        }

        let fallbackVolume: Double? = if isDuration {
            if hasWeightedLoad, let weight, let durationSeconds {
                weight * Double(durationSeconds) * Double(max(completedSets + extraSets, 1))
            } else {
                durationSeconds.map(Double.init)
            }
        } else if isBodyweight {
            reps.map { Double($0 * max(completedSets + extraSets, 1)) }
        } else {
            weight.map { $0 * Double(reps ?? 0) * Double(max(completedSets + extraSets, 1)) }
        }
        let volume = totalVolume ?? fallbackVolume

        if didIncreaseWeight, isWeighted || hasWeightedLoad {
            xp += 10
            messages.append("Weight increased")
        }
        if isWeighted || hasWeightedLoad, let weight, let best = previousBestWeight, weight > best {
            xp += 20
            messages.append("New weight PR")
        } else if isWeighted || hasWeightedLoad, let weight, previousBestWeight == nil {
            let planned = exercise.plannedWeightValue ?? firstWeightValue(from: exercise.plannedWeightText)
            if let planned, weight > planned {
                xp += 20
                messages.append("New weight PR")
            }
        }
        if !isDuration, let reps, let best = previousBestReps, reps > best {
            xp += 15
            messages.append("New reps PR")
        }
        if isDuration, let durationSeconds, let best = previousBestDuration, durationSeconds > best {
            xp += 20
            messages.append("New duration PR")
        }
        if let volume, let best = previousBestVolume, volume > best {
            xp += 25
            messages.append("New volume PR")
        }

        progress.exerciseXP += xp
        if isWeighted || hasWeightedLoad {
            progress.bestWeightValue = maxOptional(progress.bestWeightValue, weight)
        }
        if !isDuration {
            progress.bestReps = maxOptional(progress.bestReps, reps)
        }
        if isDuration {
            progress.bestDurationSeconds = maxOptional(progress.bestDurationSeconds, durationSeconds)
        }
        progress.bestVolume = maxOptional(progress.bestVolume, volume)
        progress.lastUsedWeightValue = weight
        progress.lastCompletedSets = completedSets + extraSets
        progress.bestCompletedSets = max(progress.bestCompletedSets, completedSets + extraSets)
        progress.extraSetStreak = extraSets > 0 ? progress.extraSetStreak + 1 : 0
        progress.completionsCount += 1
        progress.lastCompletedAt = .now

        if let weight, isWeighted || hasWeightedLoad, extraSets > 0 || didIncreaseWeight || messages.contains("New weight PR") {
            let next = suggestedNextWeight(currentWeight: weight, progressionType: exercise.progressionType)
            progress.suggestedNextWeightValue = next
            progress.suggestedNextWeightText = "\(formatWeight(next)) kg"
            progress.lastProgressionReason = didIncreaseWeight ? "Weight increased" : "Extra sets completed"
        }

        progress.rankCode = masteryRank(for: progress.exerciseXP)
        var finalXP = xp
        let didRankUp = progress.rankCode != oldRank
        if didRankUp {
            finalXP += 50
            progress.exerciseXP += 50
            progress.rankCode = masteryRank(for: progress.exerciseXP)
            messages.append("Exercise rank-up")
        }
        return ExerciseScoringResult(points: Double(finalXP) / 10, xp: finalXP, messages: messages, didRankUp: didRankUp, multiplier: 1.0)
    }

    static func formatWeight(_ value: Double) -> String {
        guard value.isFinite else { return "0" }
        let roundedValue = value.rounded()
        if roundedValue == value,
           roundedValue >= Double(Int.min),
           roundedValue <= Double(Int.max)
        {
            return String(Int(roundedValue))
        }
        return String(format: "%.1f", value)
    }

    static func weightValues(from text: String) -> [Double] {
        let normalizedText = text
            .replacingOccurrences(of: ";", with: ",")
            .replacingOccurrences(of: "|", with: ",")
        let components = normalizedText.contains(",")
            ? normalizedText.split(separator: ",").map(String.init)
            : [String(normalizedText.split(separator: "x").first ?? Substring(normalizedText))]

        return components.compactMap { component in
            let numeric = component.filter { $0.isNumber || $0 == "." }
            return Double(numeric)
        }
    }

    static func firstWeightValue(from text: String) -> Double? {
        weightValues(from: text).first
    }

    static func cardioSpeed(distanceKm: Double?, durationMinutes: Int) -> Double? {
        guard let distanceKm,
              distanceKm.isFinite,
              distanceKm > 0,
              durationMinutes > 0
        else { return nil }
        let speed = distanceKm / (Double(durationMinutes) / 60)
        return speed.isFinite ? speed : nil
    }

    static func cardioPaceSecondsPerKm(distanceKm: Double?, durationMinutes: Int) -> Int? {
        guard let distanceKm,
              distanceKm.isFinite,
              distanceKm > 0,
              durationMinutes > 0
        else { return nil }
        let pace = (Double(durationMinutes) * 60 / distanceKm).rounded()
        guard pace.isFinite, pace >= 0, pace <= Double(Int.max) else { return nil }
        return Int(pace)
    }

    static func weeklyCardioSessions(from sessions: [CardioSession], date: Date = .now, calendar: Calendar = mondayFirstCalendar()) -> [CardioSession] {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        return sessions.filter { !$0.isReverted && interval.contains($0.completedAt) }
    }

    static func weeklyCardioRequirementComplete(from sessions: [CardioSession], date: Date = .now, calendar: Calendar = mondayFirstCalendar()) -> Bool {
        weeklyCardioSessions(from: sessions, date: date, calendar: calendar).filter(\.countedTowardMandatoryWeeklyTarget).count >= 2
    }

    static func qualifiesForWeeklyCardio(durationMinutes: Int) -> Bool {
        durationMinutes >= 20
    }

    static func weeklyQualifyingCardioCount(from sessions: [CardioSession], date: Date = .now, calendar: Calendar = mondayFirstCalendar()) -> Int {
        weeklyCardioSessions(from: sessions, date: date, calendar: calendar).filter { session in
            session.scoringVersion < 2 || qualifiesForWeeklyCardio(durationMinutes: session.durationMinutes)
        }.count
    }

    static func weeklyStrengthProgress(
        protocols: [TrainingProtocol],
        completions: [TrainingCompletion],
        currentTrainingIndex: Int,
        date: Date = .now,
        calendar: Calendar = mondayFirstCalendar()
    ) -> StrengthWeekProgress {
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: date) else {
            return StrengthWeekProgress(planWeek: nil, completed: 0, required: 0)
        }

        let currentWeekCompletions = completions.filter {
            !$0.isReverted && weekInterval.contains($0.completedAt)
        }
        let latestCompletedPlanWeek = currentWeekCompletions
            .filter { $0.trainingProtocol != nil }
            .max { $0.completedAt < $1.completedAt }?
            .trainingProtocol?
            .weekNumber
        let activePlanWeek = latestCompletedPlanWeek
            ?? protocols.first { $0.trainingNumber == currentTrainingIndex }?.weekNumber

        guard let activePlanWeek else {
            return StrengthWeekProgress(planWeek: nil, completed: 0, required: 0)
        }

        let requiredProtocols = protocols.filter {
            $0.weekNumber == activePlanWeek && $0.isMandatory
        }
        let requiredIDs = Set(requiredProtocols.map(\.id))
        let completedIDs = Set(currentWeekCompletions.compactMap { completion -> UUID? in
            guard let protocolID = completion.trainingProtocol?.id,
                  requiredIDs.contains(protocolID)
            else { return nil }
            return protocolID
        })

        return StrengthWeekProgress(
            planWeek: activePlanWeek,
            completed: min(completedIDs.count, requiredProtocols.count),
            required: requiredProtocols.count
        )
    }

    static func shouldCompleteScheduledTrainingQuest(
        protocols: [TrainingProtocol],
        trainingCompletions: [TrainingCompletion],
        cardioSessions: [CardioSession],
        quest: DailyQuest?,
        questCompletions: [DailyQuestCompletion],
        date: Date = .now,
        calendar: Calendar = mondayFirstCalendar()
    ) -> Bool {
        guard let quest,
              quest.isActive,
              quest.title == scheduledMandatoryTrainingQuestTitle,
              let weekInterval = calendar.dateInterval(of: .weekOfYear, for: date)
        else { return false }

        let alreadyCompleted = questCompletions.contains {
            !$0.isReverted &&
                $0.dailyQuest?.id == quest.id &&
                weekInterval.contains($0.completedAt)
        }
        guard !alreadyCompleted else { return false }

        return scheduledTrainingRequirementsMet(
            protocols: protocols,
            trainingCompletions: trainingCompletions,
            cardioSessions: cardioSessions,
            date: date,
            calendar: calendar
        )
    }

    static func scheduledTrainingRequirementsMet(
        protocols: [TrainingProtocol],
        trainingCompletions: [TrainingCompletion],
        cardioSessions: [CardioSession],
        date: Date,
        calendar: Calendar = mondayFirstCalendar()
    ) -> Bool {
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: date) else {
            return false
        }

        let weeklyTrainingCompletions = trainingCompletions.filter {
            !$0.isReverted && weekInterval.contains($0.completedAt)
        }
        let completedPlanWeeks = Set(weeklyTrainingCompletions.compactMap { $0.trainingProtocol?.weekNumber })
        let strengthWeekComplete = completedPlanWeeks.contains { weekNumber in
            let requiredProtocols = protocols.filter { $0.weekNumber == weekNumber && $0.isMandatory }
            guard !requiredProtocols.isEmpty else { return false }
            return requiredProtocols.allSatisfy { requiredProtocol in
                weeklyTrainingCompletions.contains { $0.trainingProtocol?.id == requiredProtocol.id }
            }
        }

        let weeklyCardioCount = weeklyQualifyingCardioCount(from: cardioSessions, date: date, calendar: calendar)
        return strengthWeekComplete && weeklyCardioCount >= 2
    }

    static func canCompleteTrainingProtocol(totalExercises: Int, exercisesWithCompletedSets: Int) -> Bool {
        totalExercises > 0 && exercisesWithCompletedSets >= totalExercises
    }

    static func evaluateCardioSession(progress: CardioProgress, previousWeeklySessions: Int, input: CardioScoringInput) -> CardioXPResult {
        var slotXP = 0
        var weeklyCompletionXP = 0
        var tokens = 0
        var messages: [String] = []
        let qualifiesForWeeklyTarget = qualifiesForWeeklyCardio(durationMinutes: input.durationMinutes)
        let counted = qualifiesForWeeklyTarget && previousWeeklySessions < 2
        let loadXP = cardioLoadXP(input: input)
        let masteryProgression = qualifiesForWeeklyTarget
            ? cardioProgressionXP(progress: progress, input: input, messages: &messages)
            : 0

        if qualifiesForWeeklyTarget {
            if previousWeeklySessions < 2 {
                slotXP += 60
            } else if previousWeeklySessions == 2 {
                slotXP += 25
                messages.append("Third cardio bonus")
            }

            if previousWeeklySessions == 1 {
                weeklyCompletionXP += 40
                tokens += 1
                messages.append("Weekly cardio target complete")
            }
        } else {
            messages.append("Short session: reduced XP")
        }

        let sessionXP = qualifiesForWeeklyTarget
            ? slotXP + loadXP
            : min(40, Int((Double(loadXP) * 0.35).rounded()))
        let accountProgressionBonus = weeklyCompletionXP + masteryProgression
        let masteryXP = qualifiesForWeeklyTarget
            ? min(125, Int((Double(loadXP) * 0.65).rounded()) + masteryProgression)
            : min(25, Int((Double(loadXP) * 0.35).rounded()))

        updateCardioRecords(progress: progress, input: input)
        if qualifiesForWeeklyTarget {
            progress.bestWeeklySessions = maxOptional(progress.bestWeeklySessions, previousWeeklySessions + 1)
        }
        progress.cardioXP += masteryXP
        progress.rankCode = masteryRank(for: progress.cardioXP)
        progress.completionsCount += 1
        progress.lastCompletedAt = .now

        return CardioXPResult(
            sessionXP: sessionXP,
            progressionBonusXP: accountProgressionBonus,
            masteryXP: masteryXP,
            masteryProgressionXP: masteryProgression,
            tokenReward: tokens,
            countedTowardMandatoryWeeklyTarget: counted,
            messages: messages
        )
    }

    static func applyLegacyCardioSessionToProgress(_ session: CardioSession, progress: CardioProgress, previousWeeklySessions: Int) -> Int {
        let input = CardioScoringInput(
            cardioType: session.cardioType,
            durationMinutes: session.durationMinutes,
            distanceKm: session.distanceKm,
            averageSpeedKmh: session.averageSpeedKmh,
            paceSecondsPerKm: session.averagePaceSecondsPerKm,
            incline: session.incline,
            calories: session.calories,
            averageHeartRateBPM: session.averageHeartRateBPM,
            totalAscentMeters: session.totalAscentMeters,
            perceivedEffortRPE: session.perceivedEffortRPE ?? 5
        )
        updateCardioRecords(progress: progress, input: input)
        progress.bestWeeklySessions = maxOptional(progress.bestWeeklySessions, previousWeeklySessions + 1)
        progress.cardioXP += session.xpEarned + session.progressionBonusXPEarned
        progress.rankCode = masteryRank(for: progress.cardioXP)
        progress.completionsCount += 1
        progress.lastCompletedAt = session.completedAt
        return previousWeeklySessions == 1 ? 1 : 0
    }

    private static func cardioLoadXP(input: CardioScoringInput) -> Int {
        min(125, cardioDurationXP(input: input) + cardioActivityXP(input: input) + cardioIntensityXP(input: input) + cardioCalorieXP(input: input))
    }

    private static func cardioDurationXP(input: CardioScoringInput) -> Int {
        cappedRoundedInt(Double(max(input.durationMinutes, 0)) * 1.2, maximum: 55)
    }

    private static func cardioActivityXP(input: CardioScoringInput) -> Int {
        let distance = max(0, input.distanceKm ?? 0)
        switch normalizedCardioType(input.cardioType) {
        case "running", "treadmill":
            return cappedRoundedInt(distance * 8, maximum: 55)
        case "hiking":
            let ascent = max(0, input.totalAscentMeters ?? 0)
            return cappedRoundedInt((distance * 4) + (ascent / 12), maximum: 65)
        case "cycling":
            return cappedRoundedInt(distance * 2, maximum: 55)
        case "walking":
            return cappedRoundedInt(distance * 5, maximum: 45)
        default:
            let rpe = Double(min(max(input.perceivedEffortRPE, 1), 10)) / 10
            return cappedRoundedInt(Double(max(input.durationMinutes, 0)) * rpe * 1.4, maximum: 45)
        }
    }

    private static func cardioIntensityXP(input: CardioScoringInput) -> Int {
        if let averageHeartRateBPM = input.averageHeartRateBPM {
            switch averageHeartRateBPM {
            case ..<100:
                return 5
            case 100 ... 119:
                return 8
            case 120 ... 139:
                return 14
            case 140 ... 159:
                return 20
            default:
                return 25
            }
        }
        return min(20, Int((Double(min(max(input.perceivedEffortRPE, 1), 10)) * 2).rounded()))
    }

    private static func cardioCalorieXP(input: CardioScoringInput) -> Int {
        guard let calories = input.calories else { return 0 }
        return cappedRoundedInt(max(0, calories) / 20, maximum: 25)
    }

    private static func cappedRoundedInt(_ value: Double, maximum: Int) -> Int {
        guard value.isFinite, value > 0, maximum > 0 else { return 0 }
        return Int(min(value.rounded(), Double(maximum)))
    }

    private static func cardioProgressionXP(progress: CardioProgress, input: CardioScoringInput, messages: inout [String]) -> Int {
        guard progress.completionsCount > 0 else { return 0 }
        var bonus = 0
        let type = normalizedCardioType(input.cardioType)

        switch type {
        case "running", "treadmill":
            if isMeaningfulIncrease(input.distanceKm, over: progress.bestDistanceKm, minimumDelta: 0.1) {
                bonus += 18
                messages.append("New distance PR")
            }
            if isMeaningfulDecrease(input.paceSecondsPerKm, below: progress.bestPaceSecondsPerKm, minimumDelta: 5) {
                bonus += 17
                messages.append("New pace PR")
            }
        case "hiking":
            let effortDistance = (input.distanceKm ?? 0) + max(0, input.totalAscentMeters ?? 0) / 100
            if isMeaningfulIncrease(effortDistance, over: progress.bestEffortDistanceKm, minimumDelta: 0.2) {
                bonus += 20
                messages.append("New hiking effort PR")
            }
            if isMeaningfulIncrease(input.totalAscentMeters, over: progress.bestAscentMeters, minimumDelta: 10) {
                bonus += 15
                messages.append("New ascent PR")
            }
        case "cycling":
            if isMeaningfulIncrease(input.distanceKm, over: progress.bestDistanceKm, minimumDelta: 0.2) {
                bonus += 18
                messages.append("New distance PR")
            }
            if isMeaningfulIncrease(input.averageSpeedKmh, over: progress.bestAverageSpeedKmh, minimumDelta: 0.2) {
                bonus += 17
                messages.append("New speed PR")
            }
        case "walking":
            if isMeaningfulIncrease(input.distanceKm, over: progress.bestDistanceKm, minimumDelta: 0.1) {
                bonus += 18
                messages.append("New distance PR")
            }
            if isMeaningfulDecrease(input.paceSecondsPerKm, below: progress.bestPaceSecondsPerKm, minimumDelta: 5) {
                bonus += 12
                messages.append("New pace PR")
            }
        default:
            if isMeaningfulIncrease(input.durationMinutes, over: progress.bestDurationMinutes, minimumDelta: 5) {
                bonus += 20
                messages.append("New duration PR")
            }
        }

        return min(35, bonus)
    }

    private static func updateCardioRecords(progress: CardioProgress, input: CardioScoringInput) {
        progress.bestDistanceKm = maxOptional(progress.bestDistanceKm, input.distanceKm)
        progress.bestDurationMinutes = maxOptional(progress.bestDurationMinutes, input.durationMinutes)
        progress.bestAverageSpeedKmh = maxOptional(progress.bestAverageSpeedKmh, input.averageSpeedKmh)
        progress.bestPaceSecondsPerKm = minOptional(progress.bestPaceSecondsPerKm, input.paceSecondsPerKm)
        progress.bestAscentMeters = maxOptional(progress.bestAscentMeters, input.totalAscentMeters)
        if normalizedCardioType(input.cardioType) == "hiking" {
            let effortDistance = (input.distanceKm ?? 0) + max(0, input.totalAscentMeters ?? 0) / 100
            progress.bestEffortDistanceKm = maxOptional(progress.bestEffortDistanceKm, effortDistance)
        }
    }

    private static func normalizedCardioType(_ type: String) -> String {
        type.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func isMeaningfulIncrease<T: BinaryInteger>(_ value: T?, over best: T?, minimumDelta: T) -> Bool {
        guard let value, let best else { return false }
        return value >= best + minimumDelta && Double(value) >= Double(best) * 1.02
    }

    private static func isMeaningfulIncrease<T: BinaryFloatingPoint>(_ value: T?, over best: T?, minimumDelta: T) -> Bool {
        guard let value, let best else { return false }
        return value >= best + minimumDelta && value >= best * 1.02
    }

    private static func isMeaningfulDecrease<T: BinaryInteger>(_ value: T?, below best: T?, minimumDelta: T) -> Bool {
        guard let value, let best else { return false }
        return value <= best - minimumDelta && Double(value) <= Double(best) * 0.98
    }

    private static func maxOptional<T: Comparable>(_ lhs: T?, _ rhs: T?) -> T? {
        guard let lhs else { return rhs }
        guard let rhs else { return lhs }
        return max(lhs, rhs)
    }

    private static func minOptional<T: Comparable>(_ lhs: T?, _ rhs: T?) -> T? {
        guard let lhs else { return rhs }
        guard let rhs else { return lhs }
        return min(lhs, rhs)
    }
}
