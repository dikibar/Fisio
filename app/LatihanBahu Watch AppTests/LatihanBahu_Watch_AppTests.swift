import Foundation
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

@MainActor
struct RecorderTests {
    private let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).csv")

    @Test func fileNameMatchesTheContract() {
        #expect(RecordingName(person: 1, day: 1, exercise: .externalRotation, kind: .good).fileName
            == "P01_d1_external_rotation_good.csv")
        #expect(RecordingName(person: 12, day: 2, exercise: .trapeziusRow, kind: .ref3).fileName
            == "P12_d2_trapezius_row_ref3.csv")
    }

    @Test func writesRowsFromTheSerialQueue() throws {
        let recorder = try Recorder(url: url)
        for i in 0..<120 {
            recorder.queue.addOperation {
                try? recorder.add(timestamp: 500 + Double(i) * 0.02, acceleration: (0, 0, -1), rotation: (0.5, 0, 0))
            }
        }
        recorder.queue.addOperation { try? recorder.add(timestamp: 1, acceleration: (9, 9, 9), rotation: (0, 0, 0)) }
        recorder.queue.waitUntilAllOperationsAreFinished()
        try recorder.close()
        let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
        #expect(lines.count == 121 && lines[0] == "t,ax,ay,az,wx,wy,wz")
        #expect(lines[1] == "0.0000,0.00000,0.00000,-1.00000,0.50000,0.00000,0.00000")
        #expect(lines[120].hasPrefix("2.3800,"))
        #expect(recorder.stats.count == 120 && recorder.stats.rejected == 1)
    }

    @Test func keepsDataWhenNeverClosed() throws {
        let recorder = try Recorder(url: url)
        for i in 0..<120 { try recorder.add(timestamp: Double(i) * 0.02, acceleration: (0, 0, 1), rotation: (0, 0, 0)) }
        #expect(try String(contentsOf: url, encoding: .utf8).split(separator: "\n").count == 101)
    }

    @Test func neverReplacesARecording() throws {
        try Data("lama".utf8).write(to: url)
        #expect(throws: CocoaError.self) { try Recorder(url: url) }
        #expect(try String(contentsOf: url, encoding: .utf8) == "lama")
    }

    @Test func removesAnEmptyRecording() throws {
        try Recorder(url: url).close()
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}
