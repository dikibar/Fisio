import Foundation
import Testing
@testable import LatihanBahu

struct ReceivedStoreTests {
    private let store: ReceivedStore
    private let inbox: URL

    init() throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        store = ReceivedStore(directory: root.appending(path: "saved"))
        inbox = root.appending(path: "inbox")
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
    }

    private func arrive(_ text: String) throws -> Int {
        let file = inbox.appending(path: "P01_d1_external_rotation_good.csv")
        try Data(text.utf8).write(to: file)
        return try store.save(file)
    }

    @Test func savesAndCountsSamples() throws {
        #expect(try arrive("t\n0\n1\n") == 6)
        #expect(try store.recordings().map(\.samples) == [2])
    }

    @Test func sameFileTwiceIsKeptOnce() throws {
        _ = try arrive("t\n0\n")
        #expect(try arrive("t\n0\n") == 4)
        #expect(try store.recordings().count == 1)
    }

    @Test func aRepeatedSetNeverReplacesTheOldOne() throws {
        for text in ["t\n0\n", "t\n0\n1\n", "t\n0\n1\n2\n"] { _ = try arrive(text) }
        #expect(try store.recordings().map(\.samples).sorted() == [1, 2, 3])
        let newest = store.directory.appending(path: "P01_d1_external_rotation_good.csv")
        #expect(try String(contentsOf: newest, encoding: .utf8) == "t\n0\n1\n2\n")
    }

    @Test func receiptSurvivesTheTrip() {
        let receipt = RecordingReceipt(name: "a.csv", bytes: 9)
        #expect(RecordingReceipt(userInfo: receipt.userInfo) == receipt)
        #expect(RecordingReceipt(userInfo: ["name": "a.csv"]) == nil)
    }
}
