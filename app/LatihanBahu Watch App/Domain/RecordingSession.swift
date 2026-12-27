import Foundation
import Observation

/// Runs the sensor for one set, measures its quality, and hands every good sample to a writer:
/// a CSV file for research, or the rep counter for a workout.
@Observable
final class RecordingSession {
    enum State: Equatable {
        case idle, waiting, running, finished
        case failed(RecordingFailure)
    }

    private(set) var state = State.idle
    private(set) var stats = MotionStats()
    /// Why background running is off, or nil while it is on or not needed.
    private(set) var backgroundProblem: String?
    @ObservationIgnored var isDimmed = false {
        didSet { passDimmed() }
    }
    @ObservationIgnored var onFinished: () -> Void = {}

    @ObservationIgnored private let source: MotionSource
    @ObservationIgnored private let background: BackgroundKeeper
    @ObservationIgnored private let openWriter: (RecordingName) throws -> RecordingWriter
    @ObservationIgnored private var pipeline: Pipeline?

    var isActive: Bool { state == .waiting || state == .running }

    init(source: MotionSource, background: BackgroundKeeper,
         openWriter: @escaping (RecordingName) throws -> RecordingWriter) {
        self.source = source
        self.background = background
        self.openWriter = openWriter
    }

    func start(_ name: RecordingName) {
        start { try openWriter(name) }
    }

    func start(_ makeWriter: () throws -> RecordingWriter) {
        guard !isActive else { return }
        stats = MotionStats()
        backgroundProblem = nil
        guard source.isAvailable else {
            state = .failed(.sensorUnavailable)
            return
        }
        let pipeline: Pipeline
        do {
            pipeline = Pipeline(writer: try makeWriter())
        } catch {
            state = .failed(RecordingFailure(error))
            return
        }
        self.pipeline = pipeline
        state = .waiting
        passDimmed()
        background.start(onExpire: { [weak self] in self?.stop() },
                         onProblem: { [weak self] in self?.backgroundProblem = $0 })
        source.start(on: pipeline.queue, handler: pipeline.handler { [weak self, weak pipeline] result in
            guard let self, self.isActive, let pipeline, pipeline === self.pipeline else { return }
            switch result {
            case .success(let stats):
                self.stats = stats
                self.state = .running
            case .failure(let error):
                self.end(.failed(RecordingFailure(error)))
            }
        })
    }

    func stop() {
        guard isActive else { return }
        end(.finished)
    }

    private func end(_ newState: State) {
        source.stop()
        background.stop()
        guard let pipeline else { return }
        self.pipeline = nil
        let closeError = pipeline.close()
        stats = pipeline.stats
        state = closeError.map { .failed(RecordingFailure($0)) } ?? newState
        onFinished()
    }

    private func passDimmed() {
        guard let pipeline else { return }
        pipeline.queue.addOperation { [isDimmed] in pipeline.isDimmed = isDimmed }
    }
}

/// The part that runs off the main thread. Everything except `close` is used only on `queue`.
private nonisolated final class Pipeline: @unchecked Sendable {
    let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        return queue
    }()
    var isDimmed = false
    private(set) var stats = MotionStats()
    private let writer: RecordingWriter
    private var isClosed = false

    init(writer: RecordingWriter) {
        self.writer = writer
    }

    /// `onUpdate` gets the first sample, then about one update a second, and every error.
    func handler(onUpdate: @escaping @MainActor (Result<MotionStats, Error>) -> Void) -> @Sendable (Result<MotionSample, Error>) -> Void {
        { [self] result in
            guard !isClosed else { return }
            do {
                let sample = try result.get()
                let length = (sample.acceleration * sample.acceleration).sum().squareRoot()
                guard sample.rotation.sum().isFinite,
                      stats.add(timestamp: sample.timestamp, acceleration: length, dimmed: isDimmed) else { return }
                try writer.write(sample)
                guard stats.count % 50 == 1 else { return }
                DispatchQueue.main.async { [stats] in onUpdate(.success(stats)) }
            } catch {
                DispatchQueue.main.async { onUpdate(.failure(error)) }
            }
        }
    }

    /// Waits for samples already in the queue, then saves.
    func close() -> Error? {
        var problem: Error?
        queue.addOperations([BlockOperation { [self] in
            isClosed = true
            do { try writer.close() } catch { problem = error }
        }], waitUntilFinished: true)
        return problem
    }
}
