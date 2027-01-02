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

    @Test func aWeekIsSevenDays() {
        let sets = [14, 13, 7, 6, 0].map { set(daysAgo: $0) }
        #expect(sets.lastDays(7, until: now).count == 2)
    }

    @Test func aStretchAddsUp() {
        let stretch = Stretch(sets: [set(reps: 10), set(.forwardElevation, .different), set(daysAgo: 1), set(.forwardElevation, .noReference)])
        #expect(stretch.compared == 3 && stretch.similar == 2 && stretch.days == 2)
        #expect(stretch.meanAngle == nil)
    }

    private func angles(_ angles: Double..., target: Double = 90, exercise: Exercise = .forwardElevation) -> WorkoutSet {
        var set = set(exercise)
        (set.angles, set.targetAngle) = (angles, target)
        return set
    }

    @Test func aSetSaysHowManyRepsReachedTheTarget() {
        let set = angles(90, 85, 84, 60)
        #expect(set.reachedReps == 2 && set.meanText == "Rata-rata sekitar 80°")
        #expect(set.reachedText == "2 dari 4 repetisi sampai 90°")
        #expect(set.fadingText == "Mulai repetisi ke-3, lenganmu berhenti sebelum target.")
        #expect(angles(90, 60, 91).fadingText == nil && angles(60, 50).fadingText == nil && angles(90, 91).fadingText == nil)
        #expect(angles(90, 91).reachedText == "Semua repetisi sampai 90°")
        #expect(angles(24, -3, target: 25, exercise: .trapeziusRow).reachedText == "1 dari 2 repetisi sampai 25° di belakang")
        #expect(self.set().reachedText == nil && self.set().meanText == nil && angles().reachedText == nil)
    }

    @Test func daysCountEveryRepOnce() {
        #expect(Stretch(sets: [angles(90, 90, 90), angles(50), set()]).meanAngle == 80)
    }

    @Test func aReferenceSetsTheTarget() {
        func reference(_ angles: [Double]?) -> ReferenceSummary {
            ReferenceSummary(movement: Movement(exercise: .forwardElevation, side: .right), recorded: now, swings: [1], angles: angles)
        }
        #expect(reference([70, 72.4, 80]).endAngle == 72)
        #expect(reference([3, 4, 5]).endAngle == nil && reference(nil).endAngle == nil)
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
