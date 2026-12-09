import Foundation

enum TrainingDraftStore {
    private struct StoredDraft: Codable {
        let version: Int
        let trainingID: UUID
        let states: [UUID: ExerciseExecutionState]
        let selectedExerciseID: UUID?
    }

    private static let currentVersion = 1

    static func load(
        for trainingID: UUID,
        defaults: UserDefaults = .standard
    ) -> [UUID: ExerciseExecutionState]? {
        loadDraft(for: trainingID, defaults: defaults)?.states
    }

    static func resume(
        for trainingID: UUID,
        defaults: UserDefaults = .standard
    ) -> (states: [UUID: ExerciseExecutionState], selectedExerciseID: UUID?)? {
        guard let draft = loadDraft(for: trainingID, defaults: defaults) else { return nil }
        return (draft.states, draft.selectedExerciseID)
    }

    private static func loadDraft(for trainingID: UUID, defaults: UserDefaults) -> StoredDraft? {
        let storageKey = key(for: trainingID)
        guard let data = defaults.data(forKey: storageKey) else { return nil }

        guard let draft = try? JSONDecoder().decode(StoredDraft.self, from: data),
              draft.version == currentVersion,
              draft.trainingID == trainingID
        else {
            defaults.removeObject(forKey: storageKey)
            return nil
        }
        return draft
    }

    static func save(
        _ states: [UUID: ExerciseExecutionState],
        for trainingID: UUID,
        selectedExerciseID: UUID? = nil,
        defaults: UserDefaults = .standard
    ) {
        let draft = StoredDraft(
            version: currentVersion,
            trainingID: trainingID,
            states: states,
            selectedExerciseID: selectedExerciseID
        )
        guard let data = try? JSONEncoder().encode(draft) else { return }
        defaults.set(data, forKey: key(for: trainingID))
    }

    static func remove(
        for trainingID: UUID,
        defaults: UserDefaults = .standard
    ) {
        defaults.removeObject(forKey: key(for: trainingID))
        defaults.removeObject(forKey: sessionStartKey(for: trainingID))
    }

    /// When the first set of the current draft was logged; drives the workout clock.
    static func sessionStartDate(
        for trainingID: UUID,
        defaults: UserDefaults = .standard
    ) -> Date? {
        defaults.object(forKey: sessionStartKey(for: trainingID)) as? Date
    }

    /// Records the session start once; later calls keep the original start time.
    static func markSessionStarted(
        for trainingID: UUID,
        at date: Date = .now,
        defaults: UserDefaults = .standard
    ) {
        guard sessionStartDate(for: trainingID, defaults: defaults) == nil else { return }
        defaults.set(date, forKey: sessionStartKey(for: trainingID))
    }

    static func removeAll(defaults: UserDefaults = .standard) {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(keyPrefix) {
            defaults.removeObject(forKey: key)
        }
    }

    private static var keyPrefix: String {
        guard UITestSession.isEnabled else { return "activeTrainingDraft." }
        return "uiTestTrainingDraft.\(UITestSession.sessionID?.uuidString ?? "memory")."
    }

    private static func key(for trainingID: UUID) -> String {
        "\(keyPrefix)\(trainingID.uuidString)"
    }

    /// Shares `keyPrefix` so `removeAll` also clears session clocks.
    private static func sessionStartKey(for trainingID: UUID) -> String {
        "\(keyPrefix)startedAt.\(trainingID.uuidString)"
    }
}
