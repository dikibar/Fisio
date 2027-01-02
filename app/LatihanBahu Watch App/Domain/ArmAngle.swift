import Foundation
import simd

/// Where the arm is, in degrees, read from the wrist. A line-by-line copy of `ArmAngle` in ml/angle.py, where each
/// exercise is explained; ml/fixtures/angles.json keeps the two equal, so change both together.
nonisolated struct ArmAngle {
    private static let pull = 0.5      // share per second by which gravity follows the accelerometer

    private static let rise = 5.0      // degrees up from the lowest point before a rep has a top

    /// The furthest angle of every counted rep.
    private(set) var peaks: [Double] = []
    private(set) var now = 0.0

    private let exercise: Exercise
    private let out: Double             // 1 on the left arm, -1 on the right
    private var down: SIMD3<Double>?    // gravity as the Watch feels it
    private var hand = 0.0              // the way to the hand along the Watch's x, which depends on the crown
    private var turned = 0.0, start = 0.0
    private var low: Double?, peak: Double?      // since the last counted rep

    init(_ movement: Movement) {
        exercise = movement.exercise
        out = movement.side == .left ? 1 : -1
    }

    /// Give every sample to the counter first.
    @discardableResult
    mutating func add(_ a: SIMD3<Double>, _ w: SIMD3<Double>, counter: RepCounter, counted: Bool, dt: Double = 0.02) -> Double {
        if let g = down {
            let turn = simd_cross(w, g)
            down = g - turn * dt + Self.pull * dt * (a - g + turn * dt)
        } else {
            (down, hand) = (a, a.x >= 0 ? 1 : -1)       // the set starts with the arm down
        }
        let size = simd_length(down!), down = down! / (size > 0 ? size : 1)
        switch exercise {
        case .externalRotation:
            turned -= out * simd_dot(w, down) * dt
            // A rep is counted half way back; until then it is measured from its own start.
            start = counted ? turned : min(start, turned)
            now = (turned - start) * 180 / .pi
        case .trapeziusRow:
            var n = counter.direction == 0 ? SIMD3(0, 0, 1) : counter.axis      // before the first swing the axis is noise
            // The axis for moving back points out of the screen or along the strap, however the palm is held.
            if hand * n.y + out * n.z < 0 { n = -n }
            now = atan2(-simd_dot(n, simd_cross(SIMD3(hand, 0, 0), down)), hand * (down.x - n.x * simd_dot(n, down))) * 180 / .pi
        case .forwardElevation:
            now = acos(max(-1, min(1, hand * down.x))) * 180 / .pi
        }
        // The way down from the rep before does not count. The counter's outward cannot tell: it may have begun the other way round.
        low = min(low ?? now, now)
        if now > low! + Self.rise { peak = max(peak ?? now, now) }
        if counted {
            peaks.append(peak ?? now)
            (low, peak) = (nil, nil)
        }
        return now
    }

    /// The furthest angle of every rep in a finished signal.
    static func peaks(_ samples: [[Double]], _ movement: Movement) -> [Double] {
        var counter = RepCounter(), arm = ArmAngle(movement)
        for row in samples {
            let w = SIMD3(row[3], row[4], row[5]), counted = counter.add(w)
            arm.add(SIMD3(row[0], row[1], row[2]), w, counter: counter, counted: counted)
        }
        return arm.peaks
    }
}
