import Testing
@testable import LatihanBahu_Watch_App

@MainActor
struct MotionStatsTests {
    @Test func emptyHasNoRate() {
        let stats = MotionStats()
        #expect(stats.count == 0)
        #expect(stats.medianRate == nil && stats.p95Interval == nil && stats.longestGap == nil)
        #expect(stats.duration == 0)
    }

    @Test func oneSampleHasNoRate() {
        var stats = MotionStats()
        stats.add(timestamp: 5, acceleration: 1, dimmed: false)
        #expect(stats.count == 1 && stats.medianRate == nil)
    }

    @Test func steadyStreamIsFiftyHertz() throws {
        var stats = MotionStats()
        for i in 0..<3000 { stats.add(timestamp: 100 + Double(i) * 0.02, acceleration: 1, dimmed: i >= 1000) }
        #expect(abs(try #require(stats.medianRate) - 50) < 0.01)
        #expect(abs(stats.duration - 59.98) < 0.001)
        #expect(stats.dimmedCount == 2000)
        #expect(abs(stats.meanAcceleration - 1) < 1e-9)
    }

    @Test func oneGapShowsInLongestGapOnly() throws {
        var stats = MotionStats()
        for i in 0..<100 { stats.add(timestamp: Double(i) * 0.02 + (i >= 50 ? 1 : 0), acceleration: 1, dimmed: false) }
        #expect(abs(try #require(stats.longestGap) - 1.02) < 1e-6)
        #expect(abs(try #require(stats.medianRate) - 50) < 0.01)
        #expect(abs(try #require(stats.p95Interval) - 0.02) < 1e-6)
    }

    @Test func badSamplesAreRejected() {
        var stats = MotionStats()
        stats.add(timestamp: 1, acceleration: 1, dimmed: false)
        stats.add(timestamp: 1, acceleration: 1, dimmed: false)
        stats.add(timestamp: 0.5, acceleration: 1, dimmed: false)
        stats.add(timestamp: .nan, acceleration: 1, dimmed: false)
        stats.add(timestamp: 2, acceleration: .infinity, dimmed: false)
        stats.add(timestamp: 1.02, acceleration: 1, dimmed: false)
        #expect(stats.count == 2 && stats.rejected == 4)
        #expect(stats.meanAcceleration == 1)
    }
}
