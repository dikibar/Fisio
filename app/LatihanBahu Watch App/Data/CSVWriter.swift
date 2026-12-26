import Foundation

/// Writes one set as CSV, with time counted from the first sample.
nonisolated final class CSVWriter: RecordingWriter {
    static let header = "t,ax,ay,az,wx,wy,wz\n"

    private let url: URL
    private var file: FileHandle?
    private var pending = ""
    private var first: TimeInterval?
    private var count = 0

    /// Throws `CocoaError.fileWriteFileExists` instead of replacing an earlier recording.
    init(url: URL) throws {
        self.url = url
        try Data(Self.header.utf8).write(to: url, options: .withoutOverwriting)
        file = try FileHandle(forWritingTo: url)
        try file?.seekToEnd()
    }

    func write(_ sample: MotionSample) throws {
        let start = first ?? sample.timestamp
        first = start
        let a = sample.acceleration, w = sample.rotation
        pending += String(format: "%.4f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f\n", sample.timestamp - start, a.x, a.y, a.z, w.x, w.y, w.z)
        count += 1
        if count % 50 == 0 { try flush() }   // a crash loses at most about a second
    }

    /// Saves what is left. A recording without samples is removed so its name can be used again.
    func close() throws {
        guard let file else { return }
        defer { self.file = nil }
        try flush()
        try file.close()
        if count == 0 { try FileManager.default.removeItem(at: url) }
    }

    private func flush() throws {
        try file?.write(contentsOf: Data(pending.utf8))
        pending = ""
    }
}
