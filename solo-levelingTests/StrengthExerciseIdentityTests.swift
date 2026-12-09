import Testing
@testable import solo_leveling

struct StrengthExerciseIdentityTests {
    @Test func exerciseProgressKeyMapsKnownAliasesToCanonicalExercise() {
        #expect(ProgressionService.exerciseProgressKey(for: "RDL") == ProgressionService.exerciseProgressKey(for: "Romanian deadlift"))
        #expect(ProgressionService.exerciseProgressKey(for: "45° Leg Press") == ProgressionService.exerciseProgressKey(for: "45 degree leg press"))
        #expect(ProgressionService.exerciseProgressKey(for: "Kopenhagen adduction") == ProgressionService.exerciseProgressKey(for: "Copenhagen adduction"))
        #expect(ProgressionService.exerciseProgressKey(for: "Split squat") == ProgressionService.exerciseProgressKey(for: "Split squat with dumbbells"))
        #expect(ProgressionService.exerciseProgressKey(for: "Lat pulldown") == ProgressionService.exerciseProgressKey(for: "Lat pulldown with wide grip"))
        #expect(ProgressionService.exerciseProgressKey(for: "Pec fly") == ProgressionService.exerciseProgressKey(for: "Pec fly on butterfly machine"))
        #expect(ProgressionService.exerciseProgressKey(for: "Dumbbell lateral raise") == ProgressionService.exerciseProgressKey(for: "Lateral dumbbell raises"))
        #expect(ProgressionService.exerciseProgressKey(for: "Machine chest press") == ProgressionService.exerciseProgressKey(for: "Chest press on machine"))
        #expect(ProgressionService.exerciseProgressKey(for: "Dumbbell chest press") == ProgressionService.exerciseProgressKey(for: "Chest press with dumbbells"))
    }

    @Test func exerciseProgressKeyKeepsDistinctExerciseVariationsSeparate() {
        #expect(ProgressionService.exerciseProgressKey(for: "Bulgarian split squat") != ProgressionService.exerciseProgressKey(for: "Split squat with dumbbells"))
        #expect(ProgressionService.exerciseProgressKey(for: "Back squat") != ProgressionService.exerciseProgressKey(for: "Split squat"))
        #expect(ProgressionService.exerciseProgressKey(for: "Chest press on machine") != ProgressionService.exerciseProgressKey(for: "Chest press with dumbbells"))
    }

    @Test func canonicalExerciseNameNormalizesVisiblePlanNames() {
        #expect(ProgressionService.canonicalExerciseName(for: "RDL") == "Romanian deadlift")
        #expect(ProgressionService.canonicalExerciseName(for: "45 degree leg press") == "45° Leg Press")
        #expect(ProgressionService.canonicalExerciseName(for: "Cable row with semi wide handle") == "Cable row with semi-wide handle")
        #expect(ProgressionService.canonicalExerciseName(for: "Forearm flexion with EZ bar") == "Forearm flexion with EZ-bar")
        #expect(ProgressionService.canonicalExerciseName(for: "Split squat") == "Split squat with dumbbells")
        #expect(ProgressionService.canonicalExerciseName(for: "Bulgarian split squat") == "Bulgarian split squat")
    }
}
