import Foundation

/// Receives the samples of a workout set, counts reps, and keeps the signal for the comparison.
/// Used on the sensor queue until the recording has stopped, and on the main thread after that.
nonisolated final class RepWriter: RecordingWriter, @unchecked Sendable {
    enum Report {
        case rep, second
        /// No rep for `quietSeconds`.
        case quiet
        /// The app was suspended, so reps may be missing.
        case suspended
    }

    static let getReadySeconds = 3.0, quietSeconds = 15.0, suspendedSeconds = 2.0

    private(set) var counter = RepCounter()
    private(set) var samples: [[Double]] = []
    private(set) var hasGap = false
    var seconds: Double { Double(samples.count) / 50 }

    private var first: TimeInterval?
    private var last: TimeInterval?
    private var quietSince = 0.0
    private let report: @Sendable (Report, _ swings: [Double], _ seconds: Double) -> Void

    init(report: @escaping @Sendable (Report, _ swings: [Double], _ seconds: Double) -> Void) {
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
        if counter.add(w, dt: step > Method.longestGap ? 0.02 : step) {
            quietSince = t
            send(.rep)
        } else if t - quietSince >= Self.quietSeconds {
            quietSince = t
            send(.quiet)
        }
        if samples.count % 50 == 0 { send(.second) }
    }

    func close() {}

    private func send(_ kind: Report) { report(kind, counter.swings, seconds) }
}
