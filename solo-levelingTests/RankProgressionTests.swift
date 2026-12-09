@testable import solo_leveling
import Testing

struct RankProgressionTests {
    @Test func levelUpLogicUsesModerateRPGCurve() {
        let profile = UserProfile()

        ProgressionService.addXP(to: profile, xp: 650)

        #expect(ProgressionService.xpNeeded(for: 1) == 120)
        #expect(profile.level == 3)
        #expect(profile.currentXP == 264)
        #expect(profile.rankCode == "E")
    }

    @Test func userRankMappingUsesConfiguredBands() {
        #expect(ProgressionService.rankCode(for: 1) == "E")
        #expect(ProgressionService.rankCode(for: 10) == "D")
        #expect(ProgressionService.rankCode(for: 20) == "C")
        #expect(ProgressionService.rankCode(for: 35) == "B")
        #expect(ProgressionService.rankCode(for: 50) == "A")
        #expect(ProgressionService.rankCode(for: 75) == "S")
    }

    @Test func rankProgressUsesCumulativeTotalXPAndCompletesPriorRanks() throws {
        let dRankStartXP = ProgressionService.totalXPRequired(toReach: 10)
        let summaries = ProgressionService.rankProgress(fromTotalXP: dRankStartXP)
        let eRank = try #require(summaries.first { $0.code == "E" })
        let dRank = try #require(summaries.first { $0.code == "D" })

        #expect(eRank.isCompleted)
        #expect(eRank.segments.allSatisfy { $0.progress == 1 })
        #expect(dRank.isActive)
        #expect(dRank.earnedXP == 0)
    }

    @Test func rankProgressSegmentsMatchTheMainLevelXPCurve() throws {
        let level = 10
        let earnedInLevel = ProgressionService.xpNeeded(for: level) / 2
        let totalXP = ProgressionService.totalXPRequired(toReach: level) + earnedInLevel
        let dRank = try #require(ProgressionService.rankProgress(fromTotalXP: totalXP).first { $0.code == "D" })
        let levelSegment = try #require(dRank.segments.first { $0.level == level })

        #expect(levelSegment.requiredXP == ProgressionService.xpNeeded(for: level))
        #expect(levelSegment.earnedXP == earnedInLevel)
        #expect(levelSegment.progress > 0.49 && levelSegment.progress < 0.51)
    }

    @Test func exerciseRankMappingUsesMasteryXP() {
        #expect(ProgressionService.masteryRank(for: 0) == "E")
        #expect(ProgressionService.masteryRank(for: 100) == "D")
        #expect(ProgressionService.masteryRank(for: 250) == "C")
        #expect(ProgressionService.masteryRank(for: 500) == "B")
        #expect(ProgressionService.masteryRank(for: 900) == "A")
        #expect(ProgressionService.masteryRank(for: 1500) == "S")
    }

    @Test func exerciseMasteryProgressMatchesRankThresholds() {
        let progress = ProgressionService.exerciseMasteryProgress(for: 175)

        #expect(progress.rankCode == "D")
        #expect(progress.earnedXP == 75)
        #expect(progress.requiredXP == 150)
        #expect(progress.progress == 0.5)
    }
}
