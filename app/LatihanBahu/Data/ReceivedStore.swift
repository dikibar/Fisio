import Foundation

/// Recordings that arrived from the Watch.
nonisolated struct ReceivedStore {
    struct Recording: Identifiable, Equatable {
        let url: URL
        let samples: Int
        var id: URL { url }
    }

    var directory = URL.documentsDirectory

    /// Moves the file in and returns its size. A different recording with the same name is kept as "(lama n)".
    func save(_ file: URL) throws -> Int {
        let target = directory.appending(path: file.lastPathComponent)
        let files = FileManager.default
        if files.fileExists(atPath: target.path), !files.contentsEqual(atPath: file.path, andPath: target.path) {
            try files.moveItem(at: target, to: unusedName(for: target))
        }
        if !files.fileExists(atPath: target.path) { try files.moveItem(at: file, to: target) }
        return try Data(contentsOf: target).count
    }

    func recordings() throws -> [Recording] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "csv" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .map { Recording(url: $0, samples: try Data(contentsOf: $0).count { $0 == UInt8(ascii: "\n") } - 1) }
    }

    func delete(_ recording: Recording) throws {
        try FileManager.default.removeItem(at: recording.url)
    }

    private func unusedName(for url: URL) -> URL {
        let name = url.deletingPathExtension().lastPathComponent
        var n = 1
        while true {
            let candidate = directory.appending(path: "\(name) (lama \(n)).csv")
            if !FileManager.default.fileExists(atPath: candidate.path) { return candidate }
            n += 1
        }
    }
}
