import Foundation

/// Keeps workout data in its own folder, so "Hapus semua data" can never touch research recordings.
nonisolated struct JSONFiles: Storage {
    var directory = URL.documentsDirectory.appending(path: "Latihan")

    func read<Value: Decodable>(_ type: Value.Type, _ name: String) -> Value? {
        (try? Data(contentsOf: url(name))).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    func write(_ value: some Encodable, _ name: String) throws {
        let url = url(name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(value).write(to: url, options: .atomic)
    }

    func remove(_ name: String) throws {
        do {
            try FileManager.default.removeItem(at: url(name))
        } catch CocoaError.fileNoSuchFile {}
    }

    func names(in folder: String) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(at: directory.appending(path: folder), includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "json" }
            .map { $0.deletingPathExtension().lastPathComponent }
    }

    private func url(_ name: String) -> URL { directory.appending(path: "\(name).json") }
}
