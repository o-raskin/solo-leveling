import Foundation
@testable import solo_leveling
import Testing

struct ProgressExportCompatibilityTests {
    @Test
    @MainActor
    func versionOneExportWithoutNewCardioRecordsStillDecodes() throws {
        let cardio = CardioProgress(cardioType: "hiking", cardioXP: 80, bestDistanceKm: 5, completionsCount: 2)
        let currentData = try ProgressExportService.data(profile: nil, exercises: [], cardio: [cardio], activities: [])
        var json = try #require(JSONSerialization.jsonObject(with: currentData) as? [String: Any])
        json["exportVersion"] = 1
        var cardioItems = try #require(json["cardio"] as? [[String: Any]])
        cardioItems[0].removeValue(forKey: "bestAscentMeters")
        cardioItems[0].removeValue(forKey: "bestEffortDistanceKm")
        json["cardio"] = cardioItems
        let legacyData = try JSONSerialization.data(withJSONObject: json)

        let payload = try ProgressExportService.payload(from: legacyData)
        let decoded = try #require(payload.cardio.first)

        #expect(decoded.bestAscentMeters == nil)
        #expect(decoded.bestEffortDistanceKm == nil)
    }

    @Test
    @MainActor
    func versionThreeExportWithoutVersionFourProgressFieldsStillDecodes() throws {
        let profile = UserProfile(disciplineModifier: 1.2)
        let exercise = ExerciseProgress(
            exerciseName: "Pull-Up",
            lastCompletedSets: 4,
            completionsCount: 6,
            lastCompletedAt: .now
        )
        let cardio = CardioProgress(
            cardioType: "running",
            cardioXP: 120,
            bestWeeklySessions: 3,
            completionsCount: 5,
            lastCompletedAt: .now
        )
        let currentData = try ProgressExportService.data(
            profile: profile,
            exercises: [exercise],
            cardio: [cardio],
            activities: []
        )
        var json = try #require(JSONSerialization.jsonObject(with: currentData) as? [String: Any])
        json["exportVersion"] = 3

        var profilePayload = try #require(json["profile"] as? [String: Any])
        profilePayload.removeValue(forKey: "disciplineModifier")
        json["profile"] = profilePayload

        var exerciseItems = try #require(json["exercises"] as? [[String: Any]])
        exerciseItems[0].removeValue(forKey: "lastCompletedSets")
        exerciseItems[0].removeValue(forKey: "completionsCount")
        exerciseItems[0].removeValue(forKey: "lastCompletedAt")
        json["exercises"] = exerciseItems

        var cardioItems = try #require(json["cardio"] as? [[String: Any]])
        cardioItems[0].removeValue(forKey: "bestWeeklySessions")
        cardioItems[0].removeValue(forKey: "lastCompletedAt")
        json["cardio"] = cardioItems

        let legacyData = try JSONSerialization.data(withJSONObject: json)
        let payload = try ProgressExportService.payload(from: legacyData)

        #expect(payload.profile?.disciplineModifier == nil)
        #expect(payload.exercises.first?.lastCompletedSets == nil)
        #expect(payload.exercises.first?.completionsCount == nil)
        #expect(payload.exercises.first?.lastCompletedAt == nil)
        #expect(payload.cardio.first?.bestWeeklySessions == nil)
        #expect(payload.cardio.first?.lastCompletedAt == nil)
    }
}
