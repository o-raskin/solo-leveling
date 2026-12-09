import Foundation
import Testing
@testable import solo_leveling

struct WorkoutPresentationTests {
    @MainActor
    @Test func sessionClockIsSetOnceAndClearedWithTheDraft() throws {
        let suiteName = "WorkoutPresentationTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let trainingID = UUID()
        let firstStart = Date(timeIntervalSince1970: 1_000)
        #expect(TrainingDraftStore.sessionStartDate(for: trainingID, defaults: defaults) == nil)

        TrainingDraftStore.markSessionStarted(for: trainingID, at: firstStart, defaults: defaults)
        TrainingDraftStore.markSessionStarted(for: trainingID, at: firstStart.addingTimeInterval(600), defaults: defaults)
        #expect(TrainingDraftStore.sessionStartDate(for: trainingID, defaults: defaults) == firstStart)

        TrainingDraftStore.save([UUID(): ExerciseExecutionState(completedSets: 1)], for: trainingID, defaults: defaults)
        #expect(TrainingDraftStore.load(for: trainingID, defaults: defaults) != nil)

        TrainingDraftStore.remove(for: trainingID, defaults: defaults)
        #expect(TrainingDraftStore.sessionStartDate(for: trainingID, defaults: defaults) == nil)

        TrainingDraftStore.markSessionStarted(for: trainingID, at: firstStart, defaults: defaults)
        TrainingDraftStore.removeAll(defaults: defaults)
        #expect(TrainingDraftStore.sessionStartDate(for: trainingID, defaults: defaults) == nil)
    }

    @Test func restTimerContextEndsAfterItsDuration() {
        var context = RestTimerContext(exerciseName: "Back squat", completedSetNumber: 2)
        #expect(context.restDuration == RestTimerContext.defaultDuration)
        #expect(abs(context.endsAt.timeIntervalSince(context.startedAt) - RestTimerContext.defaultDuration) < 0.001)

        context.restDuration += 15
        #expect(abs(context.endsAt.timeIntervalSince(context.startedAt) - (RestTimerContext.defaultDuration + 15)) < 0.001)
    }

    @Test func planWeightsGetUnitsWithoutRewritingDescriptiveText() {
        #expect(WeightDisplay.text("30") == "30 kg")
        #expect(WeightDisplay.text("12.5") == "12.5 kg")
        #expect(WeightDisplay.text("20, 30, 30") == "20, 30, 30 kg")
        #expect(WeightDisplay.text("7x2") == "7x2")
        #expect(WeightDisplay.text("bodyweight") == "Bodyweight")
        #expect(WeightDisplay.text("empty platform") == "Empty platform")
        #expect(WeightDisplay.text("32.5 kg") == "32.5 kg")
    }

    @Test func exactWeightAcceptsZeroAndBothDecimalSeparators() {
        #expect(WorkoutMetricInput.weight("0") == 0)
        #expect(WorkoutMetricInput.weight(" 37,5 ") == 37.5)
        #expect(WorkoutMetricInput.weight("37.5") == 37.5)
        for invalid in ["", "-0.5", "NaN", "Infinity", String(Int.max), "37.5 kg"] {
            #expect(WorkoutMetricInput.weight(invalid) == nil)
        }
    }

    @Test func exactRepAndDurationCountsRequirePositiveWholeNumbers() {
        #expect(WorkoutMetricInput.count(" 1 ") == 1)
        #expect(WorkoutMetricInput.count(String(Int32.max)) == Int(Int32.max))
        for invalid in ["", "0", "-1", "1.5", "1,5", String(Int(Int32.max) + 1), "12 reps"] {
            #expect(WorkoutMetricInput.count(invalid) == nil)
        }
    }

    @Test func penaltyPreviewMatchesAppliedPenalty() {
        for type in ["missedStrengthTraining", "missedCardioTraining", "manual"] {
            let profile = UserProfile(level: 12, currentXP: 400, penaltyDebt: 2)
            let preview = ProgressionService.penaltyXP(level: profile.level, penaltyDebt: profile.penaltyDebt, type: type)
            let applied = ProgressionService.applyPenalty(to: profile, type: type)
            #expect(preview == applied)
        }
    }
}
