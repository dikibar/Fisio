import Foundation

/// Receives the samples of a workout set, counts reps, and keeps the signal for the comparison.
/// Used on the sensor queue until the recording has stopped, and on the main thread after that.
nonisolated final class RepWriter: RecordingWriter, @unchecked Sendable {
    enum Report {
        case rep, second
        /// The arm is somewhere else.
        case moved
        /// No rep for `quietSeconds`.
        case quiet
        /// The app was suspended, so reps may be missing.
        case suspended
    }

    struct State {
        let swings: [Double], angles: [Double]
        /// Where the arm is now, in degrees.
        let angle: Double
        let seconds: Double
    }

    static let getReadySeconds = 3.0, quietSeconds = 15.0, suspendedSeconds = 2.0

    private(set) var counter = RepCounter()
    private(set) var arm: ArmAngle
    private(set) var samples: [[Double]] = []
    private(set) var hasGap = false
    var seconds: Double { Double(samples.count) / 50 }

    private var first: TimeInterval?
    private var last: TimeInterval?
    private var quietSince = 0.0
    private let report: @Sendable (Report, State) -> Void

    init(_ movement: Movement, report: @escaping @Sendable (Report, State) -> Void) {
        arm = ArmAngle(movement)
        self.report = report
    }

    func write(_ sample: MotionSample) {
        let t = sample.timestamp
        let start = first ?? t
        first = start
        // Pressing the button and lowering the arm must not count.
        guard t - start >= Self.getReadySeconds else { return }
        let step = last.map { t - $0 } ?? 0.02
        if last == nil { quietSince = t }
        last = t
        if step > Method.longestGap { hasGap = true }
        if step > Self.suspendedSeconds { send(.suspended) }

        let a = sample.acceleration, w = sample.rotation
        samples.append([a.x, a.y, a.z, w.x, w.y, w.z])
        let dt = step > Method.longestGap ? 0.02 : step, counted = counter.add(w, dt: dt)
        arm.add(a, w, counter: counter, counted: counted, dt: dt)
        if counted {
            quietSince = t
            send(.rep)
        } else if t - quietSince >= Self.quietSeconds {
            quietSince = t
            send(.quiet)
        }
        if samples.count % 50 == 0 { send(.second) } else if samples.count % 3 == 0 { send(.moved) }
    }

    func close() {}

    private func send(_ kind: Report) { report(kind, State(swings: counter.swings, angles: arm.peaks, angle: arm.now, seconds: seconds)) }
}
