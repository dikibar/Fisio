import WatchConnectivity

/// Carries workout messages between the Watch and the iPhone. The rules are in `TrainingBook`.
final class TrainingLink: NSObject, PhoneSender, WCSessionDelegate {
    private let book: TrainingBook
    private var outbox = Outbox<WatchEvent>()

    init(book: TrainingBook) {
        self.book = book
        super.init()
        book.phone = self
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// The system keeps these until the iPhone is near.
    func send(_ event: WatchEvent) {
        outbox.send(event, isOpen: WCSession.default.activationState == .activated, with: { Self.transfer($0) })
    }

    private static func transfer(_ event: WatchEvent) {
        if let content = try? Envelope.pack(event) { WCSession.default.transferUserInfo(content) }
    }

    func publish(_ state: WatchState) {
        guard WCSession.default.activationState == .activated, let content = try? Envelope.pack(state) else { return }
        try? WCSession.default.updateApplicationContext(content)   // `catchUp` publishes again on the next opening
    }

    func catchUp() {
        guard WCSession.default.activationState == .activated else { return }
        if let state = Envelope.open(PhoneState.self, WCSession.default.receivedApplicationContext) { book.apply(state) }
        if WCSession.default.outstandingUserInfoTransfers.isEmpty { book.catchUp() }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            if state == .activated { outbox.flush(with: { Self.transfer($0) }) }
            catchUp()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        guard let state = Envelope.open(PhoneState.self, context) else { return }
        Task { @MainActor in book.apply(state) }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let event = Envelope.open(PhoneEvent.self, userInfo) else { return }
        Task { @MainActor in book.handle(event) }
    }
}
