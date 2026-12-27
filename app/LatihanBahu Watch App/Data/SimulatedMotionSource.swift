#if targetEnvironment(simulator)
import Foundation

/// Made-up arm swings, because the simulator has no motion sensor. Never part of a build for a real Watch.
final class SimulatedMotionSource: MotionSource {
    private var timer: DispatchSourceTimer?
    let isAvailable = true

    func start(on queue: OperationQueue, handler: @escaping @Sendable (Result<MotionSample, Error>) -> Void) {
        let timer = DispatchSource.makeTimerSource(queue: .global())
        timer.schedule(deadline: .now(), repeating: 0.02)
        timer.setEventHandler(handler: Self.swinging { sample in queue.addOperation { handler(.success(sample)) } })
        timer.resume()
        self.timer = timer
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    /// Still for 3.5 s, then one rep every 2 s.
    private nonisolated static func swinging(_ send: @escaping (MotionSample) -> Void) -> () -> Void {
        var i = 0
        return {
            let t = Double(i) * 0.02
            i += 1
            let phase = max(0, t - 3.5) * .pi
            let angle = 0.75 * (1 - cos(phase)), speed = 0.75 * .pi * sin(phase)
            send(MotionSample(timestamp: t, acceleration: SIMD3(-cos(angle), sin(angle), .random(in: -0.02...0.02)),
                              rotation: SIMD3(0.1 * speed, 0, speed)))
        }
    }
}
#endif
