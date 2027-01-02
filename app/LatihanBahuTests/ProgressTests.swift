import Foundation
import Testing
@testable import LatihanBahu

struct ProgressTests {
    private let now = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now)!

    private func set(_ exercise: Exercise = .forwardElevation, daysAgo: Int = 0, _ outcome: WorkoutSet.Outcome = .similar, reps: Int = 12,
                     distance: Double? = nil) -> WorkoutSet {
        let start = Calendar.current.date(byAdding: .day, value: -daysAgo, to: now)!
        return WorkoutSet(movement: Movement(exercise: exercise, side: .right), start: start, end: start + 40, target: 12, counted: reps, swings: [],
                          outcome: outcome, distance: distance)
    }

    @Test func deviationNeverContradictsTheResult() {
        #expect(set(distance: 0.5).deviation == 0 && set(distance: 0.3).deviation == 0)
        #expect(set(distance: 1.115).deviation.map { abs($0 - 0.5) < 0.001 } == true)
        #expect(set(.forwardElevation, .different, distance: 1.2).deviation == 1)      // judged with another limit
        #expect(set(distance: 3).deviation == 1)
        #expect(set().deviation == nil && set(.forwardElevation, .countedOnly, distance: 1).deviation == nil)
    }

    /// Sets saved before the distance was kept must still open.
    @Test func oldSetsStillOpen() throws {
        let data = try JSONEncoder().encode(set())
        #expect(!String(decoding: data, as: UTF8.self).contains("distance"))
        #expect(try JSONDecoder().decode(WorkoutSet.self, from: data).distance == nil)
    }

    @Test func weeksDoNotOverlap() {
        let sets = [14, 13, 7, 6, 0].map { set(daysAgo: $0) }
        #expect(sets.lastDays(7, until: now).count == 2)
        #expect(sets.lastDays(7, until: now, skipping: 7).count == 2)
    }

    @Test func aStretchAddsUp() {
        let stretch = Stretch(sets: [set(reps: 10), set(.forwardElevation, .different), set(daysAgo: 1), set(.forwardElevation, .noReference)])
        #expect(stretch.compared == 3 && stretch.similar == 2 && stretch.days == 2)
        #expect(stretch.usualReps == 12 && stretch.usualSeconds == 40)
        #expect(Stretch(sets: []).usualReps == nil)
    }

    @Test func currentExerciseMovesOnWhenItsSetsAreDone() {
        let plan = Plan(items: [PlanItem(.forwardElevation, sets: 2), PlanItem(.externalRotation, sets: 1), PlanItem(.trapeziusRow, sets: 1)], updated: now)
        #expect(plan.current(today: [])?.exercise == .forwardElevation)
        #expect(plan.current(today: [set(.externalRotation)])?.exercise == .forwardElevation)
        #expect(plan.current(today: [set()])?.exercise == .forwardElevation)
        #expect(plan.current(today: [set(), set()])?.exercise == .externalRotation)
        #expect(plan.current(today: [set(), set(), set(.externalRotation), set(.trapeziusRow)])?.exercise == .trapeziusRow)
    }
}
