import WatchKit

final class PhysicalTherapyBackground: NSObject, BackgroundKeeper, WKExtendedRuntimeSessionDelegate {
    private var session: WKExtendedRuntimeSession?
    private var onExpire: () -> Void = {}
    private var onProblem: (String) -> Void = { _ in }

    func start(onExpire: @escaping () -> Void, onProblem: @escaping (String) -> Void) {
        self.onExpire = onExpire
        self.onProblem = onProblem
        let session = WKExtendedRuntimeSession()
        session.delegate = self
        session.start()
        self.session = session
    }

    func stop() {
        let old = session
        session = nil                          // so its invalidation is not reported as a problem
        old?.invalidate()
    }

    func extendedRuntimeSessionDidStart(_ session: WKExtendedRuntimeSession) {}

    func extendedRuntimeSessionWillExpire(_ session: WKExtendedRuntimeSession) {
        if session === self.session { onExpire() }
    }

    func extendedRuntimeSession(_ session: WKExtendedRuntimeSession,
                                didInvalidateWith reason: WKExtendedRuntimeSessionInvalidationReason, error: Error?) {
        guard session === self.session else { return }
        self.session = nil
        onProblem("Sesi latar berhenti (kode \(reason.rawValue)). \(error?.localizedDescription ?? "")")
    }
}
