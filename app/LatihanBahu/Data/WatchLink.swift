import Observation
import WatchConnectivity

/// The iPhone's only connection to the Watch. Workout messages go to `TrainingDiary`;
/// research recordings are saved and answered with a receipt.
@Observable
final class WatchLink: NSObject, WatchSender, WCSessionDelegate {
    private(set) var recordings: [ReceivedStore.Recording] = []
    private(set) var problem: String?
    @ObservationIgnored private nonisolated let store: ReceivedStore
    @ObservationIgnored private let diary: TrainingDiary
    @ObservationIgnored private var outbox = Outbox<PhoneEvent>()

    init(store: ReceivedStore, diary: TrainingDiary) {
        self.store = store
        self.diary = diary
        super.init()
        reload()
        diary.sender = self
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: Workouts

    func send(_ event: PhoneEvent) {
        outbox.send(event, isOpen: WCSession.default.activationState == .activated, with: { Self.transfer($0) })
        refresh()
    }

    private static func transfer(_ event: PhoneEvent) {
        if let content = try? Envelope.pack(event) { WCSession.default.transferUserInfo(content) }
    }

    /// Fails while no Watch is paired. `refresh` tries again when that changes.
    func publish(_ state: PhoneState) {
        guard WCSession.default.activationState == .activated, let content = try? Envelope.pack(state) else { return }
        try? WCSession.default.updateApplicationContext(content)
    }

    func refresh() {
        let session = WCSession.default
        guard WCSession.isSupported(), session.activationState == .activated else { return }
        let old = diary.presence
        diary.presence = !session.isPaired ? .notPaired : !session.isWatchAppInstalled ? .appMissing : .ready
        diary.hasUndelivered = !session.outstandingUserInfoTransfers.isEmpty
        if diary.presence == .ready, old != .ready { diary.publish() }
    }

    // MARK: Research recordings

    func delete(_ recording: ReceivedStore.Recording) {
        do { try store.delete(recording) } catch { problem = error.localizedDescription }
        reload()
    }

    private func reload() {
        do { recordings = try store.recordings() } catch { problem = error.localizedDescription }
    }

    // MARK: WCSessionDelegate

    /// The system deletes the file when this returns, so it must be saved here and not on the main thread.
    nonisolated func session(_ session: WCSession, didReceive file: WCSessionFile) {
        var failure: String?
        do {
            let bytes = try store.save(file.fileURL)
            session.transferUserInfo(RecordingReceipt(name: file.fileURL.lastPathComponent, bytes: bytes).userInfo)
        } catch {
            failure = error.localizedDescription   // no receipt, so the Watch sends it again
        }
        Task { @MainActor [failure] in
            problem = failure
            reload()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let event = Envelope.open(WatchEvent.self, userInfo) else { return }
        Task { @MainActor in diary.handle(event) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        guard let state = Envelope.open(WatchState.self, context) else { return }
        Task { @MainActor in
            diary.apply(state)
            refresh()
        }
    }

    nonisolated func session(_ session: WCSession, didFinish transfer: WCSessionUserInfoTransfer, error: Error?) {
        Task { @MainActor in refresh() }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        let received = Envelope.open(WatchState.self, session.receivedApplicationContext)
        Task { @MainActor in
            if let received { diary.apply(received) }
            if state == .activated {
                outbox.flush(with: { Self.transfer($0) })
                diary.publish()      // it may be another Watch than before
            }
            refresh()
        }
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in refresh() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}
