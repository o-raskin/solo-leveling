import Foundation

enum TrainingDraftStore {
    private struct StoredDraft: Codable {
        let version: Int
        let trainingID: UUID
        let states: [UUID: ExerciseExecutionState]
    }

    private static let currentVersion = 1

    static func load(
        for trainingID: UUID,
        defaults: UserDefaults = .standard
    ) -> [UUID: ExerciseExecutionState]? {
        let storageKey = key(for: trainingID)
        guard let data = defaults.data(forKey: storageKey) else { return nil }

        guard let draft = try? JSONDecoder().decode(StoredDraft.self, from: data),
              draft.version == currentVersion,
              draft.trainingID == trainingID
        else {
            defaults.removeObject(forKey: storageKey)
            return nil
        }
        return draft.states
    }

    static func save(
        _ states: [UUID: ExerciseExecutionState],
        for trainingID: UUID,
        defaults: UserDefaults = .standard
    ) {
        let draft = StoredDraft(version: currentVersion, trainingID: trainingID, states: states)
        guard let data = try? JSONEncoder().encode(draft) else { return }
        defaults.set(data, forKey: key(for: trainingID))
    }

    static func remove(
        for trainingID: UUID,
        defaults: UserDefaults = .standard
    ) {
        defaults.removeObject(forKey: key(for: trainingID))
    }

    static func removeAll(defaults: UserDefaults = .standard) {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(keyPrefix) {
            defaults.removeObject(forKey: key)
        }
    }

    private static let keyPrefix = "activeTrainingDraft."

    private static func key(for trainingID: UUID) -> String {
        "\(keyPrefix)\(trainingID.uuidString)"
    }
}
