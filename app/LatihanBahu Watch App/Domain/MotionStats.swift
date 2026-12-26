import Foundation

/// Timing quality of a motion stream, measured from the sensor's own timestamps.
nonisolated struct MotionStats: Equatable {
    private(set) var count = 0
    private(set) var rejected = 0
    private(set) var dimmedCount = 0
    private(set) var meanAcceleration = 0.0
    private(set) var intervals: [TimeInterval] = []
    private var last: TimeInterval?

    /// - Parameters:
    ///   - acceleration: length of gravity + user acceleration, in g; about 1 at rest.
    ///   - dimmed: true when the app was not in the foreground with the screen lit.
    /// - Returns: false when the sample was rejected.
    @discardableResult
    mutating func add(timestamp: TimeInterval, acceleration: Double, dimmed: Bool) -> Bool {
        guard timestamp.isFinite, acceleration.isFinite, last.map({ timestamp > $0 }) ?? true else {
            rejected += 1
            return false
        }
        if let last { intervals.append(timestamp - last) }
        last = timestamp
        count += 1
        if dimmed { dimmedCount += 1 }
        meanAcceleration += (acceleration - meanAcceleration) / Double(count)
        return true
    }

    var duration: TimeInterval { intervals.reduce(0, +) }
    var longestGap: TimeInterval? { intervals.max() }
    var medianRate: Double? { quantile(0.5).map { 1 / $0 } }
    var p95Interval: TimeInterval? { quantile(0.95) }

    /// Nearest-rank quantile of the sample intervals.
    private func quantile(_ q: Double) -> TimeInterval? {
        guard !intervals.isEmpty else { return nil }
        return intervals.sorted()[max(0, Int((q * Double(intervals.count)).rounded(.up)) - 1)]
    }
}
