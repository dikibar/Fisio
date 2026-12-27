import Foundation

/// One reading from the wrist.
nonisolated struct MotionSample: Equatable {
    let timestamp: TimeInterval
    /// In g, including gravity.
    let acceleration: SIMD3<Double>
    /// In rad/s.
    let rotation: SIMD3<Double>
}

nonisolated enum RecordingFailure: Error, Equatable {
    case sensorUnavailable, motionDenied, alreadyRecorded
    case other(String)

    init(_ error: Error) {
        self = error as? RecordingFailure ?? .other(error.localizedDescription)
    }
}

// What the domain needs from the outside. Data/ provides the real versions, the tests provide fakes.

protocol MotionSource {
    var isAvailable: Bool { get }
    /// Calls `handler` on `queue`, never on the main thread.
    func start(on queue: OperationQueue, handler: @escaping @Sendable (Result<MotionSample, Error>) -> Void)
    func stop()
}

nonisolated protocol RecordingWriter: AnyObject {
    func write(_ sample: MotionSample) throws
    func close() throws
}

/// Keeps the app running while the wrist is down.
protocol BackgroundKeeper {
    func start(onExpire: @escaping () -> Void, onProblem: @escaping (String) -> Void)
    func stop()
}

protocol Haptics {
    func success()
}

/// Messages to the iPhone. Events all arrive in order; of the states only the newest one does.
protocol PhoneSender: AnyObject {
    func send(_ event: WatchEvent)
    func publish(_ state: WatchState)
}
