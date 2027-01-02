import Foundation
import Observation

/// One set while it is being done: runs the sensor and publishes the count.
@Observable
final class LiveSet {
    enum Change: Equatable {
        case rep, second, moved, quiet
        /// The set was cut off. Reps so far are kept.
        case interrupted
        case failed(RecordingFailure)
    }

    struct Signal {
        let swings: [Double]
        /// The furthest angle of every rep, or nil when some are missing.
        let angles: [Double]?
        let samples: [[Double]]
        /// False after a gap or an interruption: the count stands, but a comparison would mislead.
        let isWhole: Bool
    }

    private(set) var swings: [Double] = []
    private(set) var angles: [Double] = []
    /// Where the arm is now, in degrees.
    private(set) var angle = 0.0
    private(set) var seconds = 0.0
    var count: Int { swings.count }
    @ObservationIgnored var onChange: (Change) -> Void = { _ in }

    @ObservationIgnored private let session: RecordingSession
    @ObservationIgnored private var writer: RepWriter?
    @ObservationIgnored private var earlier: (swings: [Double], angles: [Double]) = ([], [])

    init(session: RecordingSession) {
        self.session = session
        session.onFinished = { [weak self] in self?.sessionEnded() }
    }

    /// - Parameters:
    ///   - swings: reps counted before an interruption.
    ///   - angles: how far those came.
    func begin(_ movement: Movement, continuing swings: [Double] = [], angles: [Double] = []) {
        earlier = (swings, angles)
        (self.swings, self.angles, angle) = (swings, angles, 0)
        seconds = 0
        let relay = Relay()
        let writer = RepWriter(movement) { kind, state in
            DispatchQueue.main.async { relay.receive(kind, state) }
        }
        relay.receive = { [weak self, weak writer] kind, state in
            guard let self, let writer, writer === self.writer else { return }
            self.receive(kind, state)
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
        guard let writer else { return Signal(swings: swings, angles: wholeAngles, samples: [], isWhole: false) }
        self.writer = nil                      // first, so the end of the session is not taken for an interruption
        session.stop()
        (swings, angles) = (earlier.swings + writer.counter.swings, earlier.angles + writer.arm.peaks)
        return Signal(swings: swings, angles: wholeAngles, samples: writer.samples, isWhole: earlier.swings.isEmpty && !writer.hasGap)
    }

    /// A draft from before angles were kept has fewer of them than reps.
    private var wholeAngles: [Double]? { angles.count == swings.count ? angles : nil }

    private func receive(_ kind: RepWriter.Report, _ state: RepWriter.State) {
        (seconds, angle) = (state.seconds, state.angle)
        if kind == .rep { (swings, angles) = (earlier.swings + state.swings, earlier.angles + state.angles) }
        switch kind {
        case .rep: onChange(.rep)
        case .second: onChange(.second)
        case .moved: onChange(.moved)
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
    @MainActor var receive: (RepWriter.Report, RepWriter.State) -> Void = { _, _ in }
    nonisolated init() {}
}
