import Testing
@testable import solo_leveling

struct CardioMetricTests {
    @Test func cardioCalculatesSpeedAndPace() throws {
        let speed = try #require(ProgressionService.cardioSpeed(distanceKm: 5, durationMinutes: 30))
        let pace = try #require(ProgressionService.cardioPaceSecondsPerKm(distanceKm: 5, durationMinutes: 30))

        #expect(abs(speed - 10) < 0.001)
        #expect(pace == 360)
    }

    @Test func cardioMetricsRejectNonFiniteAndOverflowingPace() {
        #expect(ProgressionService.cardioSpeed(distanceKm: .infinity, durationMinutes: 30) == nil)
        #expect(ProgressionService.cardioPaceSecondsPerKm(distanceKm: .nan, durationMinutes: 30) == nil)
        #expect(ProgressionService.cardioPaceSecondsPerKm(distanceKm: .leastNonzeroMagnitude, durationMinutes: 30) == nil)
    }

    @Test func extremeCardioValuesAreCappedWithoutTrapping() {
        let progress = CardioProgress(cardioType: "running")
        let input = CardioScoringInput(
            cardioType: "running",
            durationMinutes: .max,
            distanceKm: .greatestFiniteMagnitude,
            averageSpeedKmh: nil,
            paceSecondsPerKm: nil,
            calories: .greatestFiniteMagnitude,
            totalAscentMeters: nil,
            perceivedEffortRPE: 10
        )

        let result = ProgressionService.evaluateCardioSession(
            progress: progress,
            previousWeeklySessions: 0,
            input: input
        )

        #expect(result.sessionXP <= 185)
        #expect(result.masteryXP <= 125)
    }
}
