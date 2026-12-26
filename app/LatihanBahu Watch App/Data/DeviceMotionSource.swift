import CoreMotion

final class DeviceMotionSource: MotionSource {
    private let manager = CMMotionManager()

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func start(on queue: OperationQueue, handler: @escaping @Sendable (Result<MotionSample, Error>) -> Void) {
        manager.deviceMotionUpdateInterval = 1.0 / 50
        manager.startDeviceMotionUpdates(to: queue, withHandler: Self.adapt(handler))
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
    }

    /// Nonisolated: a closure made in a main-thread method would be tied to the main thread, and this one runs on `queue`.
    private nonisolated static func adapt(_ handler: @escaping @Sendable (Result<MotionSample, Error>) -> Void) -> CMDeviceMotionHandler {
        { motion, error in
            if let error {
                handler(.failure(isDenied(error) ? RecordingFailure.motionDenied : error))
            } else if let motion {
                let g = motion.gravity, u = motion.userAcceleration, w = motion.rotationRate
                handler(.success(MotionSample(timestamp: motion.timestamp,
                                              acceleration: SIMD3(g.x + u.x, g.y + u.y, g.z + u.z),
                                              rotation: SIMD3(w.x, w.y, w.z))))
            }
        }
    }

    private nonisolated static func isDenied(_ error: Error) -> Bool {
        let error = error as NSError
        return error.domain == CMErrorDomain
            && [CMErrorMotionActivityNotAuthorized, CMErrorNotAuthorized].contains { Int($0.rawValue) == error.code }
    }
}
