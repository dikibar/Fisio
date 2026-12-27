import Foundation

nonisolated enum Exercise: String, Codable, CaseIterable, Identifiable {
    case forwardElevation = "forward_elevation"
    case externalRotation = "external_rotation"
    case trapeziusRow = "trapezius_row"

    var id: Self { self }
}

nonisolated enum Side: String, Codable, CaseIterable, Identifiable {
    case right, left

    var id: Self { self }
}

/// One exercise for one arm. A reference belongs to exactly this pair.
nonisolated struct Movement: Codable, Hashable {
    let exercise: Exercise
    let side: Side
}

nonisolated struct PlanItem: Codable, Hashable, Identifiable {
    static let repRange = 1...30
    static let setRange = 1...10

    let exercise: Exercise
    /// Target reps per set. An arm without a target is not trained.
    var right: Int?
    var left: Int?
    /// Sets a day for each trained arm.
    var sets: Int

    init(_ exercise: Exercise, right: Int? = 12, left: Int? = nil, sets: Int = 3) {
        self.exercise = exercise
        self.right = right
        self.left = left
        self.sets = sets
    }

    var id: Exercise { exercise }
    var movements: [Movement] { Side.allCases.filter { self[$0] != nil }.map { Movement(exercise: exercise, side: $0) } }
    var totalSets: Int { sets * movements.count }

    /// Sets done and to do for the planned arms. Extra sets raise the total, so it never says "4 of 3".
    func progress(_ sets: [WorkoutSet]) -> (done: Int, total: Int) {
        movements.reduce(into: (0, 0)) { sum, movement in
            let done = sets.count { $0.movement == movement }
            sum = (sum.0 + done, sum.1 + max(self.sets, done))
        }
    }

    subscript(side: Side) -> Int? {
        get { side == .right ? right : left }
        set { if side == .right { right = newValue } else { left = newValue } }
    }
}

nonisolated struct Plan: Codable, Equatable {
    var items: [PlanItem]
    var updated: Date

    func trains(_ movement: Movement) -> Bool { items.contains { $0.movements.contains(movement) } }
}

/// The set to do next.
nonisolated struct Assignment: Equatable {
    let movement: Movement
    let target: Int
    /// 1 for the first set of the day.
    let number: Int
    let sets: Int

    /// Nil when every arm has done its sets for the day.
    static func next(for item: PlanItem, doneToday: [WorkoutSet]) -> Assignment? {
        for movement in item.movements {
            let done = doneToday.count { $0.movement == movement }
            if done < item.sets, let target = item[movement.side] {
                return Assignment(movement: movement, target: target, number: done + 1, sets: item.sets)
            }
        }
        return nil
    }
}
