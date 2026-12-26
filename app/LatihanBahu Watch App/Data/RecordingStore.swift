import Foundation

/// The recordings kept on this Watch.
struct RecordingStore {
    var directory = URL.documentsDirectory

    func openWriter(_ name: RecordingName) throws -> RecordingWriter {
        do {
            return try CSVWriter(url: directory.appending(path: name.fileName))
        } catch CocoaError.fileWriteFileExists {
            throw RecordingFailure.alreadyRecorded
        }
    }

    func files() throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "csv" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    func bytes(of file: URL) -> Int? {
        (try? FileManager.default.attributesOfItem(atPath: file.path))?[.size] as? Int
    }

    func delete(_ file: URL) throws {
        try FileManager.default.removeItem(at: file)
    }
}
