import Foundation

/// How far a set is from the person's own reference, compared with how much that reference varies.
/// Same method as ml/reference.py for one reference set; ml/fixtures/reference.json keeps the two equal.
nonisolated enum Comparator {
    private static let window = 200, hop = 100   // 4 s windows, 50% overlap at 50 Hz

    /// - Parameter samples: at 50 Hz, six numbers each: ax ay az wx wy wz.
    /// - Returns: 1 when the set is as different as the reference is from itself, or nil when a signal is too short.
    static func score(_ samples: [[Double]], reference: [[Double]]) -> Double? {
        let set = features(samples), ref = features(reference)
        guard !set.isEmpty, ref.count >= 4 else { return nil }
        let half = ref.count / 2
        let first = Array(ref[..<half]), second = Array(ref[(half + 1)...])   // skip one window, neighbours share samples
        let variation = (distance(first, second) + distance(second, first)) / 2
        return variation > 0 ? distance(set, ref) / variation : nil
    }

    /// How far a set is from another reference, as a share of the distance to the chosen one. Nil when a signal is too short.
    static func ratio(_ samples: [[Double]], to other: [[Double]], than chosen: [[Double]]) -> Double? {
        let set = features(samples), other = features(other), chosen = features(chosen)
        guard !set.isEmpty, !other.isEmpty, !chosen.isEmpty else { return nil }
        return distance(set, other) / distance(set, chosen)
    }

    /// Empty when the signal is shorter than one window.
    static func windows(_ x: [[Double]]) -> [[[Double]]] {
        guard x.count >= window else { return [] }
        return stride(from: 0, through: x.count - window, by: hop).map { Array(x[$0..<$0 + window]) }
    }

    /// Per window: mean, spread, lowest, highest, and mean change of the six channels.
    private static func features(_ x: [[Double]]) -> [[Double]] {
        windows(x).map { window in
            let channels = (0..<6).map { c in window.map { $0[c] } }
            let means = channels.map(mean)
            return means
                + zip(channels, means).map { values, m in mean(values.map { ($0 - m) * ($0 - m) }).squareRoot() }
                + channels.map { $0.min() ?? 0 }
                + channels.map { $0.max() ?? 0 }
                + channels.map { values in mean(zip(values.dropFirst(), values).map { abs($0 - $1) }) }
        }
    }

    /// Mean gap to the reference per window, in units of the usual movement size per channel.
    private static func distance(_ set: [[Double]], _ ref: [[Double]]) -> Double {
        let centre = (0..<30).map { i in mean(ref.map { $0[i] }) }
        return mean(set.flatMap { row in
            row.indices.map { i in abs(row[i] - centre[i]) / max(centre[6 + i % 6], 1e-2) }
        })
    }

    private static func mean(_ values: [Double]) -> Double {
        values.reduce(0, +) / Double(values.count)
    }
}
