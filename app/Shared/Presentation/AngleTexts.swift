import Foundation

nonisolated extension Exercise {
    /// "62°"
    func angleText(_ degrees: Double) -> String { "\(Int(abs(degrees).rounded()))°" }

    /// Which side of the body, where the movement passes it: "di belakang".
    func angleSide(_ degrees: Double) -> String? {
        guard self == .trapeziusRow else { return nil }
        return degrees.rounded() < 0 ? "di depan" : "di belakang"
    }

    /// "90°", "25° di belakang"
    func placeText(_ degrees: Double) -> String { [angleText(degrees), angleSide(degrees)].compactMap(\.self).joined(separator: " ") }
    func targetText(_ degrees: Double) -> String { "Target \(placeText(degrees))" }
}

nonisolated extension WorkoutSet {
    /// "4 dari 12 repetisi sampai 90°", or nil for a set without angles.
    var reachedText: String? {
        guard let angles, let reached = reachedReps, let targetAngle, !angles.isEmpty else { return nil }
        let goal = movement.exercise.placeText(targetAngle)
        return reached == angles.count ? "Semua repetisi sampai \(goal)" : "\(reached) dari \(angles.count) repetisi sampai \(goal)"
    }

    /// "Rata-rata sekitar 79°", because it is an estimate.
    var meanText: String? { meanAngle.map { "Rata-rata sekitar \(movement.exercise.placeText($0))" } }

    /// Where the reps began to stay before the target, when all before it reached it.
    var fadingText: String? {
        guard let angles, let first = angles.firstIndex(where: { !reaches($0) }), first > 0, !angles[first...].contains(where: reaches) else { return nil }
        return "Mulai repetisi ke-\(first + 1), lenganmu berhenti sebelum target."
    }
}
