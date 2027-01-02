import simd

/// Counts reps live, one gyroscope sample at a time. A line-by-line copy of `RepCounter` in ml/counter.py;
/// ml/fixtures/reps.json keeps the two equal, so change both together.
nonisolated struct RepCounter {
    private static let minSwing = 0.2, size = 0.3, back = 0.5, memory = 20.0   // rad, share of usual swing, share of return, seconds

    /// Size of every counted rep in rad.
    private(set) var swings: [Double] = []
    var count: Int { swings.count }

    private var angle = 0.0
    private(set) var axis = SIMD3<Double>()
    private var squares = SIMD3<Double>()   // xx yy zz
    private var mixed = SIMD3<Double>()     // xy xz yz
    private var low = 0.0, high = 0.0
    private(set) var direction = 0.0             // sign of the outward swing, 0 before the first one
    private var isOutward = false
    private var base = 0.0, peak = 0.0

    /// - Returns: true when this sample completes a rep.
    mutating func add(_ w: SIMD3<Double>, dt: Double = 0.02) -> Bool {
        turn(w, dt)
        // Wait for 3 swings: one large movement while getting ready must not hide the smaller reps after it.
        let usual = swings.count >= 3 ? Array(swings.suffix(5)).median ?? 0 : 0
        let needed = max(Self.minSwing, Self.size * usual)
        if direction == 0 {
            low = min(low, angle)
            high = max(high, angle)
            if angle - low > needed {
                (direction, base) = (1, low)
            } else if high - angle > needed {
                (direction, base) = (-1, -high)
            } else {
                return false
            }
            (isOutward, peak) = (true, direction * angle)
            return false
        }
        let u = direction * angle
        guard isOutward else {
            base = min(base, u)
            if u - base > needed { (isOutward, peak) = (true, u) }
            return false
        }
        peak = max(peak, u)
        let swing = peak - base
        guard peak - u >= Self.back * swing else { return false }
        swings.append(swing)
        (isOutward, base) = (false, u)
        return true
    }

    /// Tracks the main axis (one power-iteration step per sample) and adds the turn about it.
    private mutating func turn(_ w: SIMD3<Double>, _ dt: Double) {
        let k = dt / Self.memory
        squares += k * (w * w - squares)
        mixed += k * (SIMD3(w.x * w.y, w.x * w.z, w.y * w.z) - mixed)
        let a = axis == .zero ? w : axis
        let b = SIMD3(squares.x * a.x + mixed.x * a.y + mixed.y * a.z,
                      mixed.x * a.x + squares.y * a.y + mixed.z * a.z,
                      mixed.y * a.x + mixed.z * a.y + squares.z * a.z)
        let n = simd_length(b)
        if n > 1e-12 {
            axis = b / n
            angle += simd_dot(w, axis) * dt
        }
    }
}
