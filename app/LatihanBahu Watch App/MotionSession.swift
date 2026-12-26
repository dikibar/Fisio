import CoreMotion
import Observation
import WatchKit

/// Reads wrist motion at 50 Hz and keeps the app running while the wrist is down.
@Observable
final class MotionSession: NSObject, WKExtendedRuntimeSessionDelegate {
    enum State: Equatable {
        case idle, waiting, running, finished
        case failed(String)
    }

    private(set) var state = State.idle
    private(set) var stats = MotionStats()
    /// Why background running is off, or nil while it is on or not needed.
    private(set) var backgroundProblem: String?
    @ObservationIgnored var isDimmed = false

    @ObservationIgnored private let motion = CMMotionManager()
    @ObservationIgnored private var runtime: WKExtendedRuntimeSession?
    @ObservationIgnored private var live = MotionStats()

    var isActive: Bool { state == .waiting || state == .running }

    func start() {
        guard !isActive else { return }
        live = MotionStats()
        stats = live
        backgroundProblem = nil
        guard motion.isDeviceMotionAvailable else {
            state = .failed("Sensor gerak tidak tersedia di perangkat ini.")
            return
        }
        state = .waiting

        let runtime = WKExtendedRuntimeSession()
        runtime.delegate = self
        runtime.start()
        self.runtime = runtime

        motion.deviceMotionUpdateInterval = 1.0 / 50
        // shortcut: samples arrive on the main queue, move to a serial queue when they are also saved or classified
        motion.startDeviceMotionUpdates(to: .main) { [weak self] sample, error in
            MainActor.assumeIsolated { self?.receive(sample, error) }
        }
    }

    func stop() {
        guard isActive else { return }
        end(.finished)
    }

    private func end(_ newState: State) {
        motion.stopDeviceMotionUpdates()
        let old = runtime
        runtime = nil                          // so its invalidation is not reported as a problem
        old?.invalidate()
        stats = live
        state = newState
    }

    private func receive(_ sample: CMDeviceMotion?, _ error: Error?) {
        guard isActive else { return }         // late callbacks after stop
        if let error {
            let denied = (error as NSError).code == Int(CMErrorMotionActivityNotAuthorized.rawValue)
                || (error as NSError).code == Int(CMErrorNotAuthorized.rawValue)
            end(.failed(denied
                ? "Izin gerak ditolak. Aktifkan di Settings, Privacy & Security, Motion & Fitness."
                : "Sensor berhenti: \(error.localizedDescription)"))
            return
        }
        guard let sample else { return }
        let x = sample.gravity.x + sample.userAcceleration.x
        let y = sample.gravity.y + sample.userAcceleration.y
        let z = sample.gravity.z + sample.userAcceleration.z
        live.add(timestamp: sample.timestamp, acceleration: (x * x + y * y + z * z).squareRoot(), dimmed: isDimmed)
        state = .running
        if live.count % 50 == 0 { stats = live }   // redraw about once a second
    }

    // MARK: WKExtendedRuntimeSessionDelegate

    func extendedRuntimeSessionDidStart(_ session: WKExtendedRuntimeSession) {}

    func extendedRuntimeSessionWillExpire(_ session: WKExtendedRuntimeSession) {
        if session === runtime { stop() }
    }

    func extendedRuntimeSession(_ session: WKExtendedRuntimeSession,
                                didInvalidateWith reason: WKExtendedRuntimeSessionInvalidationReason, error: Error?) {
        guard session === runtime else { return }
        runtime = nil
        backgroundProblem = "Sesi latar berhenti (kode \(reason.rawValue)). \(error?.localizedDescription ?? "")"
    }
}
