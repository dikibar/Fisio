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

struct RecordingNameTests {
    @Test func fileNameMatchesTheContract() {
        #expect(RecordingName(person: 1, day: 1, exercise: .externalRotation, kind: .good).fileName
            == "P01_d1_external_rotation_good.csv")
        #expect(RecordingName(person: 12, day: 2, exercise: .trapeziusRow, kind: .ref3).fileName
            == "P12_d2_trapezius_row_ref3.csv")
    }
}

struct CSVWriterTests {
    private let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).csv")

    private func lines() throws -> [Substring] {
        try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
    }

    @Test func writesTimeFromTheFirstSample() throws {
        let writer = try CSVWriter(url: url)
        for i in 0..<120 { try writer.write(sample(i)) }
        try writer.close()
        #expect(try lines().count == 121)
        #expect(try lines()[0] == "t,ax,ay,az,wx,wy,wz")
        #expect(try lines()[1] == "0.0000,0.00000,0.00000,-1.00000,0.50000,0.00000,0.00000")
        #expect(try lines()[120].hasPrefix("2.3800,"))
    }

    @Test func keepsDataWhenNeverClosed() throws {
        let writer = try CSVWriter(url: url)
        for i in 0..<120 { try writer.write(sample(i)) }
        #expect(try lines().count == 101)
    }

    @Test func removesAnEmptyRecording() throws {
        try CSVWriter(url: url).close()
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}

/// The whole recording flow with a made-up sensor.
@MainActor
struct RecordingSessionTests {
    private let source = FakeSource()
    private let background = FakeBackground()
    private let store: RecordingStore
    private let session: RecordingSession
    private let name = RecordingName(person: 1, day: 1, exercise: .externalRotation, kind: .good)

    init() throws {
        let store = RecordingStore(directory: .temporaryDirectory.appending(path: UUID().uuidString))
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        self.store = store
        session = RecordingSession(source: source, background: background, openWriter: store.openWriter)
    }

    private func savedLines() throws -> Int {
        try String(contentsOf: try #require(try store.files().first), encoding: .utf8).split(separator: "\n").count
    }

    @Test func recordsFromStartToStop() async throws {
        var finished = 0
        session.onFinished = { finished += 1 }
        session.start(name)
        #expect(session.state == .waiting && background.isRunning)
        for i in 0..<120 { source.send(.success(sample(i))) }
        source.send(.success(sample(0)))                    // time goes back
        try await until { session.state == .running }
        session.stop()
        #expect(session.state == .finished && session.stats.count == 120 && session.stats.rejected == 1)
        #expect(try savedLines() == 121)
        #expect(finished == 1 && !background.isRunning && !source.isRunning)
    }

    @Test func samplesAfterStopAreIgnored() throws {
        session.start(name)
        let late = source.handler, queue = source.queue
        source.send(.success(sample(0)))
        session.stop()
        queue?.addOperation { late?(.success(sample(1))) }
        queue?.waitUntilAllOperationsAreFinished()
        #expect(try savedLines() == 2)
    }

    @Test func aSensorErrorKeepsWhatWasRecorded() async throws {
        session.start(name)
        for i in 0..<10 { source.send(.success(sample(i))) }
        source.send(.failure(RecordingFailure.motionDenied))
        try await until { !session.isActive }
        #expect(session.state == .failed(.motionDenied))
        #expect(try savedLines() == 11)
    }

    @Test func expiryStopsAndSaves() throws {
        session.start(name)
        source.send(.success(sample(0)))
        background.onExpire()
        #expect(session.state == .finished)
        #expect(try savedLines() == 2)
    }

    @Test func neverReplacesARecording() throws {
        session.start(name)
        source.send(.success(sample(0)))
        session.stop()
        session.start(name)
        #expect(session.state == .failed(.alreadyRecorded) && !source.isRunning)
        #expect(try savedLines() == 2)
    }

    @Test func missingSensorLeavesNoFile() throws {
        source.isAvailable = false
        session.start(name)
        #expect(session.state == .failed(.sensorUnavailable))
        #expect(try store.files().isEmpty)
    }

    private func until(_ condition: () -> Bool) async throws {
        for _ in 0..<200 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition())
    }
}

nonisolated private func sample(_ i: Int) -> MotionSample {
    MotionSample(timestamp: 500 + Double(i) * 0.02, acceleration: SIMD3(0, 0, -1), rotation: SIMD3(0.5, 0, 0))
}

@MainActor
private final class FakeSource: MotionSource {
    var isAvailable = true
    private(set) var isRunning = false
    private(set) var queue: OperationQueue?
    private(set) var handler: (@Sendable (Result<MotionSample, Error>) -> Void)?

    func start(on queue: OperationQueue, handler: @escaping @Sendable (Result<MotionSample, Error>) -> Void) {
        self.queue = queue
        self.handler = handler
        isRunning = true
    }

    func stop() { isRunning = false }

    func send(_ result: Result<MotionSample, Error>) {
        queue?.addOperation { [handler] in handler?(result) }
    }
}

@MainActor
private final class FakeBackground: BackgroundKeeper {
    private(set) var isRunning = false
    private(set) var onExpire: () -> Void = {}

    func start(onExpire: @escaping () -> Void, onProblem: @escaping (String) -> Void) {
        self.onExpire = onExpire
        isRunning = true
    }

    func stop() { isRunning = false }
}
