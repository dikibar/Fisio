import Foundation

nonisolated extension Exercise {
    var title: String {
        switch self {
        case .forwardElevation: "Angkat depan"
        case .externalRotation: "Rotasi luar"
        case .trapeziusRow: "Tarikan trapezius"
        }
    }

    /// For small places.
    var shortTitle: String { self == .trapeziusRow ? "Tarikan" : title }

    var muscle: String {
        switch self {
        case .forwardElevation: "Deltoid depan"
        case .externalRotation: "Infraspinatus"
        case .trapeziusRow: "Trapezius bawah"
        }
    }

    var equipment: String { self == .forwardElevation ? "Tanpa alat" : "Pita elastis" }
}

nonisolated extension Side {
    var title: String { self == .right ? "Kanan" : "Kiri" }
    var lower: String { self == .right ? "kanan" : "kiri" }
}

nonisolated extension Movement {
    var title: String { "\(exercise.title), \(side.lower)" }
}

nonisolated extension WorkoutSet {
    /// Never "benar" or "salah": the app compares, it does not judge.
    var resultTitle: String {
        switch outcome {
        case .similar: "Mirip acuan"
        case .different: "Berbeda dari acuan"
        case .noReference: "Belum ada acuan"
        case .countedOnly: "Hanya dihitung"
        }
    }

    /// Reps that reach the reference, or nil while single reps are not judged.
    var similarReps: Int? {
        guard Method.judgesSingleReps, outcome == .similar || outcome == .different else { return nil }
        return heights.count - ShortReps(heights: heights).count
    }

    /// "9 dari 12 mirip", or only the count.
    var repsText: String { similarReps.map { "\($0) dari \(heights.count) mirip" } ?? "\(reps) repetisi" }

    /// "3 terakhir lebih pendek", or nil while single reps are not judged.
    var shortRepsText: String? {
        guard similarReps != nil else { return nil }
        switch ShortReps(heights: heights) {
        case .none: return nil
        case .last(let n): return "\(n) terakhir lebih pendek"
        case .middle(let n): return "\(n) di tengah lebih pendek"
        case .scattered(let n): return "\(n) lebih pendek"
        }
    }
}

nonisolated extension Date {
    private static let indonesian = Locale(identifier: "id_ID")

    /// "Sabtu, 26 Desember"
    var dayTitle: String { formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Self.indonesian)) }
    /// "26 Desember"
    var dayMonth: String { formatted(.dateTime.day().month(.wide).locale(Self.indonesian)) }
    /// "26 Des"
    var shortDay: String { formatted(.dateTime.day().month(.abbreviated).locale(Self.indonesian)) }
    /// "20 Desember 2026"
    var fullDay: String { formatted(.dateTime.day().month(.wide).year().locale(Self.indonesian)) }
    /// "10.02"
    var clock: String { formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(Self.indonesian)) }
    /// "Sab"
    var weekday: String { formatted(.dateTime.weekday(.abbreviated).locale(Self.indonesian)) }
}
