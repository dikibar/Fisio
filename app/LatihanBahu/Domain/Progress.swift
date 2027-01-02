import Foundation

/// What a number of sets say together.
nonisolated struct Stretch {
    let sets: [WorkoutSet]

    /// Sets that could be compared with a reference.
    var compared: Int { sets.count { $0.outcome == .similar || $0.outcome == .different } }
    var similar: Int { sets.count { $0.outcome == .similar } }
    var days: Int { Set(sets.map { Calendar.current.startOfDay(for: $0.start) }).count }
    /// Mean of the furthest angle of every rep.
    var meanAngle: Double? {
        let angles = sets.flatMap { $0.angles ?? [] }
        return angles.isEmpty ? nil : angles.reduce(0, +) / Double(angles.count)
    }
}

nonisolated extension Array where Element == WorkoutSet {
    /// Sets of a number of whole days that end with `date`.
    func lastDays(_ count: Int, until date: Date, calendar: Calendar = .current) -> [WorkoutSet] {
        let today = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: today),
              let start = calendar.date(byAdding: .day, value: -count, to: end) else { return [] }
        return filter { $0.start >= start && $0.start < end }
    }
}

nonisolated extension Plan {
    /// The exercise the user is doing: the latest one while it has sets left, then the next one that has.
    func current(today: [WorkoutSet]) -> PlanItem? {
        let latest = today.last.flatMap { set in items.first { $0.exercise == set.movement.exercise } }
        return ([latest].compactMap(\.self) + items).first { Assignment.next(for: $0, doneToday: today) != nil } ?? latest ?? items.first
    }
}
