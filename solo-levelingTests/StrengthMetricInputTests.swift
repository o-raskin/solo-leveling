@testable import solo_leveling
import Testing

struct StrengthMetricInputTests {
    @Test func metricInputSupportUsesWeightOnlyForWeightedExercises() {
        let exercise = ShadowFitTestSupport.weightedExercise()
        let support = ProgressionService.metricInputSupport(for: exercise)

        #expect(support.includesWeight)
        #expect(!support.includesDuration)
        #expect(!support.includesReps)
        #expect(support.actionTitle == "Change Weight")
    }

    @Test func metricInputSupportUsesDurationOnlyForTimedBodyweightExercises() {
        let exercise = ShadowFitTestSupport.timedBodyweightExercise()
        let support = ProgressionService.metricInputSupport(for: exercise)

        #expect(!support.includesWeight)
        #expect(support.includesDuration)
        #expect(!support.includesReps)
        #expect(support.actionTitle == "Increase Duration")
    }

    @Test func metricInputSupportUsesCombinedEditorForWeightedTimedExercises() {
        let exercise = ShadowFitTestSupport.weightedTimedExercise()
        let support = ProgressionService.metricInputSupport(for: exercise)

        #expect(support.includesWeight)
        #expect(support.includesDuration)
        #expect(!support.includesReps)
        #expect(support.actionTitle == "Change Metrics")
    }
}
