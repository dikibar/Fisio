import Foundation

extension PlanItem {
    /// "Kanan dan kiri"
    var sidesText: String {
        let sides = movements.map(\.side)
        return sides.count == 2 ? "Kanan dan kiri" : sides.first?.title ?? ""
    }

    /// "12", or "12 / 10" when the arms differ.
    var repsText: String {
        let targets = movements.compactMap { self[$0.side] }
        return Set(targets).count == 1 ? "\(targets[0])" : targets.map(String.init).joined(separator: " / ")
    }

    var scheduleText: String { "\(sidesText), \(sets) set per hari" }
}

nonisolated extension Array where Element == WorkoutSet {
    /// "3 set, 1 berbeda dari acuan"
    var summary: String {
        let different = count { $0.outcome == .different }
        return "\(count) set" + (different > 0 ? ", \(different) berbeda dari acuan" : "")
    }
}

nonisolated extension WorkoutSet {
    /// What the ribbon shows at this set, for who cannot see it.
    var straightnessText: String? {
        deviation.map { outcome == .different ? "Di luar jalur acuan" : $0 <= 0.5 ? "Di dalam jalur, dekat garis acuan" : "Di dalam jalur, dekat tepinya" }
    }
}

nonisolated extension TimeInterval {
    /// "48 detik", "2 menit", or "1 menit 5 detik"
    var lengthText: String {
        let seconds = Int(rounded()), rest = seconds % 60
        if seconds < 60 { return "\(seconds) detik" }
        return "\(seconds / 60) menit" + (rest > 0 ? " \(rest) detik" : "")
    }
}

/// What the user changed in the plan, for the screen that confirms it.
struct PlanChange: Hashable {
    let exercise: Exercise
    let text: String

    /// Nil when nothing changed.
    init?(from old: PlanItem?, to new: PlanItem) {
        exercise = new.exercise
        guard let old else { text = "Ditambahkan ke rencana"; return }
        if old == new { return nil }
        if old.repsText != new.repsText, old.sidesText == new.sidesText {
            text = "Dari \(old.repsText) menjadi \(new.repsText) repetisi"
        } else if old.sidesText != new.sidesText {
            text = "Lengan \(new.sidesText.lowercased())"
        } else {
            text = "Dari \(old.sets) menjadi \(new.sets) set per hari"
        }
    }

    init(stopped exercise: Exercise) {
        self.exercise = exercise
        text = "Dihapus dari rencana"
    }
}
