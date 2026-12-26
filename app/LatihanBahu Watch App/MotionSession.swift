import CoreMotion
import Observation
import WatchKit

/// Records wrist motion at 50 Hz and keeps the app running while the wrist is down.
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
    @ObservationIgnored var isDimmed = false {
        didSet { passDimmed() }
    }

    @ObservationIgnored private let motion = CMMotionManager()
    @ObservationIgnored private var runtime: WKExtendedRuntimeSession?
    @ObservationIgnored private var recorder: Recorder?

    var isActive: Bool { state == .waiting || state == .running }

    func start(savingTo url: URL) {
        guard !isActive else { return }
        stats = MotionStats()
        backgroundProblem = nil
        guard motion.isDeviceMotionAvailable else {
            state = .failed("Sensor gerak tidak tersedia di perangkat ini.")
            return
        }
        let recorder: Recorder
        do {
            recorder = try Recorder(url: url)
        } catch CocoaError.fileWriteFileExists {
            state = .failed("Set ini sudah direkam. Hapus rekaman lama untuk mengulang.")
            return
        } catch {
            state = .failed("Berkas tidak bisa dibuat: \(error.localizedDescription)")
            return
        }
        self.recorder = recorder
        state = .waiting
        passDimmed()

        let runtime = WKExtendedRuntimeSession()
        runtime.delegate = self
        runtime.start()
        self.runtime = runtime

        motion.deviceMotionUpdateInterval = 1.0 / 50
        recorder.start(motion) { [weak self, weak recorder] result in
            guard let self, self.isActive, let recorder, recorder === self.recorder else { return }
            switch result {
            case .success(let stats):
                self.stats = stats
                self.state = .running
            case .failure(let error):
                self.end(.failed(Self.message(for: error)))
            }
        }
    }

    func stop() {
        guard isActive else { return }
        end(.finished)
    }

    private func end(_ newState: State) {
        motion.stopDeviceMotionUpdates()
        let oldRuntime = runtime
        runtime = nil                          // so its invalidation is not reported as a problem
        oldRuntime?.invalidate()
        guard let recorder else { return }
        self.recorder = nil
        var closeError: Error?
        recorder.queue.addOperations([BlockOperation {
            do { try recorder.close() } catch { closeError = error }
        }], waitUntilFinished: true)
        stats = recorder.stats
        state = closeError.map { .failed(Self.message(for: $0)) } ?? newState
    }

    private func passDimmed() {
        guard let recorder else { return }
        recorder.queue.addOperation { [isDimmed] in recorder.isDimmed = isDimmed }
    }

    private static func message(for error: Error) -> String {
        let code = (error as NSError).code
        guard (error as NSError).domain == CMErrorDomain else {
            return "Rekaman berhenti, data sebelumnya tersimpan: \(error.localizedDescription)"
        }
        return code == Int(CMErrorMotionActivityNotAuthorized.rawValue) || code == Int(CMErrorNotAuthorized.rawValue)
            ? "Izin gerak ditolak. Aktifkan di Settings, Privacy & Security, Motion & Fitness."
            : "Sensor berhenti: \(error.localizedDescription)"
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
