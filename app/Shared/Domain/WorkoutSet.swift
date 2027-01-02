import Foundation

/// One finished set. The outcome is frozen here, so replacing a reference never changes old results.
nonisolated struct WorkoutSet: Codable, Equatable, Identifiable {
    enum Outcome: String, Codable {
        case similar, different
        /// No reference existed for this movement.
        case noReference
        /// The signal was too short, had a gap, or the set was interrupted.
        case countedOnly
    }

    var id = UUID()
    let movement: Movement
    let start: Date
    var end: Date
    let target: Int
    /// What the sensor counted. A correction is kept apart from it.
    var counted: Int
    var corrected: Int?
    /// Size of each rep in rad.
    var swings: [Double]
    /// Usual rep size in the reference, or nil without one.
    var referenceSwing: Double?
    var referenceID: UUID?
    var outcome = Outcome.countedOnly
    /// How far the set is from the reference, where 1 is as far as the reference is from itself. Nil when it was not
    /// compared, and for sets from before this was kept.
    var distance: Double?
    /// The furthest angle of each rep in degrees, as the wrist felt it. Nil for sets from before this was kept.
    var angles: [Double]?
    /// The angle to reach in this set.
    var targetAngle: Double?
    var methodVersion = Method.version
    var revision = 0

    var reps: Int { corrected ?? counted }

    func reaches(_ angle: Double) -> Bool { targetAngle.map { angle >= $0 - Method.angleSlack } ?? false }
    /// Reps that came as far as the target, or nil without angles.
    var reachedReps: Int? { targetAngle == nil ? nil : angles?.count(where: reaches) }
    /// Mean of the furthest angles.
    var meanAngle: Double? { angles.flatMap { $0.isEmpty ? nil : $0.reduce(0, +) / Double($0.count) } }

    /// Distance for a drawing: 0 is as close as a set gets, 1 is the limit. The saved outcome decides the
    /// side of the limit, because the limit may change later.
    var deviation: Double? {
        guard let distance, outcome == .similar || outcome == .different else { return nil }
        let value = max(0, (distance - Method.closest) / (Method.limit - Method.closest))
        return outcome == .similar ? min(1, value) : max(1, value)
    }

    /// Height of each rep, where 1 is the reference, or this set's usual rep without a reference.
    var heights: [Double] {
        guard let usual = referenceSwing ?? swings.median, usual > 0 else { return [] }
        return swings.map { $0 / usual }
    }
}

/// What the iPhone knows about a reference. The signal itself stays on the Watch.
nonisolated struct ReferenceSummary: Codable, Equatable, Identifiable {
    var id = UUID()
    let movement: Movement
    let recorded: Date
    let swings: [Double]
    /// The furthest angle of each rep in degrees. Nil for references from before this was kept.
    var angles: [Double]?

    var reps: Int { swings.count }
    /// The target for later sets. An arm that hardly moved does not make one.
    var endAngle: Double? { angles?.median.flatMap { $0 >= 10 ? $0.rounded() : nil } }
    var usualSwing: Double { swings.median ?? 0 }
    var heights: [Double] { usualSwing > 0 ? swings.map { $0 / usualSwing } : [] }
}

/// Limits of the comparison method. They change only after a new test in ml/.
nonisolated enum Method {
    static let version = 1
    /// shortcut: from PHYTMO, another sensor and other exercises; replace with the M6 result.
    static let limit = 1.73
    /// Only for drawings. Of the right sets in PHYTMO, 95% are further from their reference than 0.6, and the closest is at 0.42.
    static let closest = 0.5
    /// A set that is different, and this much closer to the reference of another exercise, may be that exercise.
    /// The most careful value tested in ml/which.py: it misses some, but rarely asks without need.
    static let otherExercise = 0.3
    /// The trained model must find one exercise more likely than all others together. Tested in ml/recognise.py.
    static let sureExercise = 0.5
    /// shortcut: single reps are not judged until ticket M8 passes; then set this to true.
    static let judgesSingleReps = false
    /// A rep below this share of the reference is called shorter. Used only when single reps are judged.
    static let shortRep = 0.8
    static let referenceReps = 8
    static let referenceSeconds = 10.0
    static let longestGap = 0.2
    /// A rep this close to the target counts as there. In SPAR a rep is usually 2 to 5 degrees from the others of its set.
    /// shortcut: never compared with a known angle on a real arm; replace after that test.
    static let angleSlack = 5.0
}

/// Where the shorter reps are in a set.
nonisolated enum ShortReps: Equatable {
    case none, last(Int), middle(Int), scattered(Int)

    init(heights: [Double]) {
        let short = heights.indices.filter { heights[$0] < Method.shortRep }
        guard let first = short.first, let last = short.last else { self = .none; return }
        let together = last - first + 1 == short.count
        if together, last == heights.count - 1 {
            self = .last(short.count)
        } else if together, first > 0 {
            self = .middle(short.count)
        } else {
            self = .scattered(short.count)
        }
    }

    var count: Int {
        switch self {
        case .none: 0
        case .last(let n), .middle(let n), .scattered(let n): n
        }
    }
}

nonisolated extension Array where Element == Double {
    /// Same as Python's `statistics.median`: the mean of the middle two for an even count.
    var median: Double? {
        guard !isEmpty else { return nil }
        let s = sorted(), m = s.count / 2
        return s.count % 2 == 1 ? s[m] : (s[m - 1] + s[m]) / 2
    }
}

nonisolated extension Array where Element == WorkoutSet {
    func on(_ day: Date, calendar: Calendar = .current) -> [WorkoutSet] {
        filter { calendar.isDate($0.start, inSameDayAs: day) }
    }

    /// Place of a set among the sets of the same movement on the same day, from 1.
    func number(of set: WorkoutSet) -> Int {
        on(set.start).count { $0.movement == set.movement && ($0.start, $0.id.uuidString) < (set.start, set.id.uuidString) } + 1
    }
}
