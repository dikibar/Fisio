import Observation
import WatchConnectivity

/// Receives recordings from the Watch and answers with a receipt once each one is saved.
@Observable
final class WatchLink: NSObject, WCSessionDelegate {
    private(set) var recordings: [ReceivedStore.Recording] = []
    private(set) var problem: String?
    @ObservationIgnored private nonisolated let store: ReceivedStore

    init(store: ReceivedStore) {
        self.store = store
        super.init()
        reload()
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func delete(_ recording: ReceivedStore.Recording) {
        do { try store.delete(recording) } catch { problem = error.localizedDescription }
        reload()
    }

    private func reload() {
        do { recordings = try store.recordings() } catch { problem = error.localizedDescription }
    }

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

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {}
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}
