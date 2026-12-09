import Foundation
import Testing
@testable import solo_leveling

struct TrainingDraftStoreTests {
    @MainActor
    @Test func draftRoundTripsAndCanBeDiscarded() throws {
        let suiteName = "TrainingDraftStoreTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let trainingID = UUID()
        let exerciseID = UUID()
        let state = ExerciseExecutionState(
            completedSets: 1,
            actualWeight: 42.5,
            actualReps: 10,
            setSnapshots: [
                ExerciseSetSnapshot(
                    setNumber: 1,
                    weight: 42.5,
                    reps: 10,
                    durationSeconds: nil,
                    isExtraSet: false
                )
            ],
            hasMetricEdits: true
        )

        TrainingDraftStore.save([exerciseID: state], for: trainingID, defaults: defaults)

        let restored = try #require(TrainingDraftStore.load(for: trainingID, defaults: defaults))
        #expect(restored == [exerciseID: state])

        TrainingDraftStore.remove(for: trainingID, defaults: defaults)
        #expect(TrainingDraftStore.load(for: trainingID, defaults: defaults) == nil)

        TrainingDraftStore.save([exerciseID: state], for: trainingID, defaults: defaults)
        TrainingDraftStore.save([exerciseID: state], for: UUID(), defaults: defaults)
        TrainingDraftStore.removeAll(defaults: defaults)
        #expect(TrainingDraftStore.load(for: trainingID, defaults: defaults) == nil)
    }
}
