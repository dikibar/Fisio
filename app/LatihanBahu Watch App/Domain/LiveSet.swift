import Foundation
import Observation

/// One set while it is being done: runs the sensor and publishes the count.
@Observable
final class LiveSet {
    enum Change: Equatable {
        case rep, second, quiet
        /// The set was cut off. Reps so far are kept.
        case interrupted
        case failed(RecordingFailure)
    }

    struct Signal {
        let swings: [Double]
        let samples: [[Double]]
        /// False after a gap or an interruption: the count stands, but a comparison would mislead.
        let isWhole: Bool
    }

    private(set) var swings: [Double] = []
    private(set) var seconds = 0.0
    var count: Int { swings.count }
    @ObservationIgnored var onChange: (Change) -> Void = { _ in }

    @ObservationIgnored private let session: RecordingSession
    @ObservationIgnored private var writer: RepWriter?
    @ObservationIgnored private var earlier: [Double] = []

    init(session: RecordingSession) {
        self.session = session
        session.onFinished = { [weak self] in self?.sessionEnded() }
    }

    /// - Parameter earlier: reps counted before an interruption.
    func begin(continuing earlier: [Double] = []) {
        self.earlier = earlier
        swings = earlier
        seconds = 0
        let relay = Relay()
        let writer = RepWriter { kind, swings, seconds in
            DispatchQueue.main.async { relay.receive(kind, swings, seconds) }
        }
        relay.receive = { [weak self, weak writer] kind, swings, seconds in
            guard let self, let writer, writer === self.writer else { return }
            self.receive(kind, swings, seconds)
        }
        self.writer = writer
        session.start { writer }
        if case .failed(let failure) = session.state {
            self.writer = nil
            onChange(.failed(failure))
        }
    }

    @discardableResult
    func end() -> Signal {
        guard let writer else { return Signal(swings: swings, samples: [], isWhole: false) }
        self.writer = nil                      // first, so the end of the session is not taken for an interruption
        session.stop()
        swings = earlier + writer.counter.swings
        return Signal(swings: swings, samples: writer.samples, isWhole: earlier.isEmpty && !writer.hasGap)
    }

    private func receive(_ kind: RepWriter.Report, _ newSwings: [Double], _ seconds: Double) {
        self.seconds = seconds
        if kind == .rep { swings = earlier + newSwings }
        switch kind {
        case .rep: onChange(.rep)
        case .second: onChange(.second)
        case .quiet: onChange(.quiet)
        case .suspended:
            end()
            onChange(.interrupted)
        }
    }

    /// The system or the sensor ended the session, not the user.
    private func sessionEnded() {
        guard writer != nil else { return }
        end()
        if case .failed(let failure) = session.state, failure == .motionDenied || failure == .sensorUnavailable {
            onChange(.failed(failure))
        } else {
            onChange(.interrupted)
        }
    }
}

/// Lets the writer's report closure exist before the thing that handles it.
private final class Relay: Sendable {
    @MainActor var receive: (RepWriter.Report, [Double], Double) -> Void = { _, _, _ in }
    nonisolated init() {}
}
