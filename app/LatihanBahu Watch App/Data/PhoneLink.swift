import Observation
import WatchConnectivity

/// Sends recordings to the iPhone. A recording counts as delivered only after the iPhone's receipt.
@Observable
final class PhoneLink: NSObject, WCSessionDelegate {
    private static let key = "delivered"

    private var delivered = UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:]
    /// Why the last transfer failed. It is tried again the next time the app is opened.
    private(set) var problem: String?
    @ObservationIgnored private let store: RecordingStore
    /// True while a set is being recorded; its file is not complete yet.
    @ObservationIgnored private let isPaused: () -> Bool

    init(store: RecordingStore, isPaused: @escaping () -> Bool) {
        self.store = store
        self.isPaused = isPaused
        super.init()
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// The size is compared too, so a set recorded again under the same name is sent again.
    func isDelivered(_ file: URL) -> Bool {
        delivered[file.lastPathComponent].map { $0 == store.bytes(of: file) } ?? false
    }

    /// Safe to call often: files already on their way are skipped, and iOS delivers them when the iPhone is near.
    func sendPending() {
        guard WCSession.default.activationState == .activated, !isPaused() else { return }
        let onTheirWay = Set(WCSession.default.outstandingFileTransfers.map(\.file.fileURL.lastPathComponent))
        for file in (try? store.files()) ?? [] where !isDelivered(file) && !onTheirWay.contains(file.lastPathComponent) {
            WCSession.default.transferFile(file, metadata: nil)
        }
    }

    private func accept(_ receipt: RecordingReceipt) {
        problem = nil
        delivered[receipt.name] = receipt.bytes
        UserDefaults.standard.set(delivered, forKey: Self.key)
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        Task { @MainActor in sendPending() }
    }

    nonisolated func session(_ session: WCSession, didFinish transfer: WCSessionFileTransfer, error: Error?) {
        guard let error else { return }
        Task { @MainActor in problem = error.localizedDescription }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let receipt = RecordingReceipt(userInfo: userInfo) else { return }
        Task { @MainActor in accept(receipt) }
    }
}
