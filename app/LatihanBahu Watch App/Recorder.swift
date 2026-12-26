import CoreMotion

/// Which set a recording holds. The file name is the contract with ml/, see tiket.md "Format rekaman".
nonisolated struct RecordingName: Equatable {
    enum Exercise: String, CaseIterable {
        case forwardElevation = "forward_elevation"
        case externalRotation = "external_rotation"
        case trapeziusRow = "trapezius_row"
    }

    enum Kind: String, CaseIterable {
        case ref1, ref2, ref3, good, short, fast, form
    }

    let person: Int
    let day: Int
    let exercise: Exercise
    let kind: Kind

    var fileName: String {
        String(format: "P%02d_d%d_", person, day) + "\(exercise.rawValue)_\(kind.rawValue).csv"
    }
}

/// Writes one set to a CSV file. After `init`, use it only on `queue`.
nonisolated final class Recorder: @unchecked Sendable {
    static let header = "t,ax,ay,az,wx,wy,wz\n"

    let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        return queue
    }()
    var isDimmed = false
    private(set) var stats = MotionStats()
    private let url: URL
    private var file: FileHandle?
    private var pending = ""
    private var first: TimeInterval?

    /// Throws `CocoaError.fileWriteFileExists` instead of replacing an earlier recording.
    init(url: URL) throws {
        self.url = url
        try Data(Self.header.utf8).write(to: url, options: .withoutOverwriting)
        file = try FileHandle(forWritingTo: url)
        try file?.seekToEnd()
    }

    /// Not in MotionSession: a closure made there would be tied to the main thread, and this one runs on `queue`.
    func start(_ motion: CMMotionManager, onUpdate: @escaping @MainActor (Result<MotionStats, Error>) -> Void) {
        motion.startDeviceMotionUpdates(to: queue) { [weak self] sample, error in
            guard let self, self.file != nil else { return }
            do {
                if let error { throw error }
                guard let sample else { return }
                let g = sample.gravity, u = sample.userAcceleration, w = sample.rotationRate
                try self.add(timestamp: sample.timestamp,
                             acceleration: (g.x + u.x, g.y + u.y, g.z + u.z), rotation: (w.x, w.y, w.z))
                guard self.stats.count % 50 == 1 else { return }   // about once a second
                let stats = self.stats
                DispatchQueue.main.async { onUpdate(.success(stats)) }
            } catch {
                DispatchQueue.main.async { onUpdate(.failure(error)) }
            }
        }
    }

    /// Acceleration in g including gravity, rotation in rad/s.
    func add(timestamp: TimeInterval, acceleration a: (Double, Double, Double), rotation w: (Double, Double, Double)) throws {
        let length = (a.0 * a.0 + a.1 * a.1 + a.2 * a.2).squareRoot()
        guard w.0.isFinite, w.1.isFinite, w.2.isFinite,
              stats.add(timestamp: timestamp, acceleration: length, dimmed: isDimmed) else { return }
        let start = first ?? timestamp
        first = start
        pending += String(format: "%.4f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f\n", timestamp - start, a.0, a.1, a.2, w.0, w.1, w.2)
        if stats.count % 50 == 0 { try flush() }   // a crash loses at most about a second
    }

    /// Saves what is left. A recording without samples is removed so its name can be used again.
    func close() throws {
        guard let file else { return }
        defer { self.file = nil }
        try flush()
        try file.close()
        if stats.count == 0 { try FileManager.default.removeItem(at: url) }
    }

    private func flush() throws {
        try file?.write(contentsOf: Data(pending.utf8))
        pending = ""
    }
}
