import Foundation
@testable import solo_leveling
import Testing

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
                ),
            ],
            hasMetricEdits: true
        )

        TrainingDraftStore.save(
            [exerciseID: state],
            for: trainingID,
            selectedExerciseID: exerciseID,
            defaults: defaults
        )

        let restored = try #require(TrainingDraftStore.load(for: trainingID, defaults: defaults))
        #expect(restored == [exerciseID: state])
        #expect(TrainingDraftStore.resume(for: trainingID, defaults: defaults)?.selectedExerciseID == exerciseID)

        TrainingDraftStore.remove(for: trainingID, defaults: defaults)
        #expect(TrainingDraftStore.load(for: trainingID, defaults: defaults) == nil)

        TrainingDraftStore.save([exerciseID: state], for: trainingID, defaults: defaults)
        TrainingDraftStore.save([exerciseID: state], for: UUID(), defaults: defaults)
        TrainingDraftStore.removeAll(defaults: defaults)
        #expect(TrainingDraftStore.load(for: trainingID, defaults: defaults) == nil)
    }

    @MainActor
    @Test func draftFromBeforeExerciseSelectionStillRestoresSets() throws {
        struct LegacyDraft: Encodable {
            let version = 1
            let trainingID: UUID
            let states: [UUID: ExerciseExecutionState]
        }

        let suiteName = "TrainingDraftStoreTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let trainingID = UUID()
        let states = [UUID(): ExerciseExecutionState(completedSets: 2, actualReps: 8)]
        let draft = try JSONEncoder().encode(LegacyDraft(trainingID: trainingID, states: states))
        defaults.set(draft, forKey: "activeTrainingDraft.\(trainingID.uuidString)")

        let restored = try #require(TrainingDraftStore.resume(for: trainingID, defaults: defaults))
        #expect(restored.states == states)
        #expect(restored.selectedExerciseID == nil)
    }
}
