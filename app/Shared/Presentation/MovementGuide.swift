import Foundation

/// How an exercise is done, for the guide. General movement, not measured and not set by a physiotherapist.
/// The angles are the ones drawn by design/guide/render.py; the sources are in design/guide/README.md.
nonisolated struct MovementGuide {
    /// Degrees at the start and the end. Negative is behind the body.
    let start: Double, end: Double
    let ready: Step, out: Step, back: Step
    /// What the picture shows, for VoiceOver.
    let description: String

    struct Step {
        let title: String
        let detail: String
    }

    /// Negative behind the body.
    private func angle(at progress: Double) -> Int { Int((start + (end - start) * progress).rounded()) }

    /// The angles as the Watch measures them: behind the body is positive, because the movement goes there.
    var measuredStart: Double { start > 0 ? -start : start }
    var measuredEnd: Double { abs(end) }

    func angleText(at progress: Double) -> String { "\(abs(angle(at: progress)))°" }

    /// What the angle on the screen means: where it goes, or on which side of the body the arm is.
    func angleNote(at progress: Double) -> String {
        let angle = angle(at: progress)
        if start == 0 { return "dari \(Int(end))°" }
        return angle == 0 ? "di samping badan" : angle > 0 ? "di depan badan" : "di belakang badan"
    }
}

nonisolated extension Exercise {
    var guide: MovementGuide {
        switch self {
        case .forwardElevation:
            MovementGuide(start: 0, end: 90,
                          ready: .init(title: "Siku lurus", detail: "Lengan di samping badan"),
                          out: .init(title: "Angkat ke depan", detail: "Sampai setinggi bahu, sekitar 90°"),
                          back: .init(title: "Turunkan pelan", detail: "Siku tetap lurus sampai bawah"),
                          description: "Lengan lurus naik ke depan dari samping badan sampai setinggi bahu, sekitar 90°, lalu turun pelan.")
        case .externalRotation:
            MovementGuide(start: 0, end: 45,
                          ready: .init(title: "Siku menempel badan", detail: "Tekuk 90°, tangan ke depan"),
                          out: .init(title: "Putar ke luar", detail: "Sekitar 45°, siku tetap menempel"),
                          back: .init(title: "Kembali pelan", detail: "Tahan tarikan pitanya"),
                          description: "Siku menempel badan dan ditekuk 90°. Tangan berputar ke luar sekitar 45°, lalu kembali pelan.")
        case .trapeziusRow:
            MovementGuide(start: 35, end: -25,
                          ready: .init(title: "Siku lurus", detail: "Pegang pita di depan badan"),
                          out: .init(title: "Tarik ke belakang", detail: "Sampai sekitar 25° di belakang badan"),
                          back: .init(title: "Kembali pelan", detail: "Tahan tarikan pitanya"),
                          description: "Lengan lurus menarik pita dari depan badan sampai sekitar 25° di belakang badan, lalu kembali pelan.")
        }
    }
}

/// Where the arm is at a moment of the loop: out in two seconds, a short hold, back more slowly.
nonisolated struct GuideMoment: Equatable {
    enum Phase { case ready, out, hold, back }

    let progress: Double
    let phase: Phase

    private static let ready = 0.8, out = 2.0, hold = 1.0, back = 3.0
    static let duration = ready + out + hold + back

    init(seconds: Double) {
        let time = max(0, seconds).truncatingRemainder(dividingBy: Self.duration)
        switch time {
        case ..<Self.ready: (progress, phase) = (0, .ready)
        case ..<(Self.ready + Self.out): (progress, phase) = (Self.eased((time - Self.ready) / Self.out), .out)
        case ..<(Self.ready + Self.out + Self.hold): (progress, phase) = (1, .hold)
        default: (progress, phase) = (1 - Self.eased((time - Self.ready - Self.out - Self.hold) / Self.back), .back)
        }
    }

    private static func eased(_ x: Double) -> Double { (1 - cos(x * .pi)) / 2 }

    /// When the arm passes this position on the way out.
    static func seconds(at progress: Double) -> Double {
        switch progress {
        case ...0: 0
        case 1...: ready + out
        default: ready + out * acos(1 - 2 * progress) / .pi
        }
    }
}

/// Plays the loop, pauses it, or holds the position the user chose.
nonisolated struct GuideClock {
    private(set) var isPlaying = true
    private var offset = 0.0
    private var started = Date.now

    func seconds(at now: Date) -> Double { isPlaying ? offset + max(0, now.timeIntervalSince(started)) : offset }
    func moment(at now: Date) -> GuideMoment { GuideMoment(seconds: seconds(at: now)) }

    mutating func toggle(at now: Date = .now) {
        offset = seconds(at: now)
        started = now
        isPlaying.toggle()
    }

    mutating func hold(_ progress: Double) {
        offset = GuideMoment.seconds(at: progress)
        isPlaying = false
    }
}

nonisolated extension MovementGuide {
    func step(_ phase: GuideMoment.Phase) -> Step {
        switch phase {
        case .ready: ready
        case .out, .hold: out
        case .back: back
        }
    }
}
