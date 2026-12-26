import Foundation

/// The iPhone's answer after it has saved a recording. The Watch trusts only this, not the end of the transfer.
nonisolated struct RecordingReceipt: Equatable {
    let name: String
    let bytes: Int

    var userInfo: [String: Any] { ["name": name, "bytes": bytes] }

    init(name: String, bytes: Int) {
        self.name = name
        self.bytes = bytes
    }

    init?(userInfo: [String: Any]) {
        guard let name = userInfo["name"] as? String, let bytes = userInfo["bytes"] as? Int else { return nil }
        self.init(name: name, bytes: bytes)
    }
}
