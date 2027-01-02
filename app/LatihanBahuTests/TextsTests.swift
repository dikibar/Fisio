import Foundation
import Testing
@testable import LatihanBahu

struct TextsTests {
    @Test func clockAlwaysShowsTwoDigits() throws {
        let morning = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 9, minute: 5)))
        #expect(morning.clock == "09.05")
    }

    @Test func lengthTexts() {
        #expect([48, 59.6, 60, 65, 125].map(\.lengthText) == ["48 detik", "1 menit", "1 menit", "1 menit 5 detik", "2 menit 5 detik"])
    }

    @Test func planTexts() {
        #expect(PlanItem(.forwardElevation, right: 12, left: 10).repsText == "12 / 10")
        #expect(PlanItem(.forwardElevation, right: 12, left: 12).repsText == "12")
        #expect(PlanItem(.forwardElevation, right: 12, left: 10).scheduleText == "Kanan dan kiri, 3 set per hari")
    }

    @Test func planChangeSaysWhatChanged() {
        let old = PlanItem(.forwardElevation, right: 12)
        #expect(PlanChange(from: old, to: old) == nil)
        #expect(PlanChange(from: old, to: PlanItem(.forwardElevation, right: 15))?.text == "Dari 12 menjadi 15 repetisi")
        #expect(PlanChange(from: old, to: PlanItem(.forwardElevation, right: 12, sets: 4))?.text == "Dari 3 menjadi 4 set per hari")
        #expect(PlanChange(from: old, to: PlanItem(.forwardElevation, right: nil, left: 12))?.text == "Lengan kiri")
    }

    @Test func setsAreGroupedByDayAndMovement() {
        let day = Calendar.current.startOfDay(for: .now) + 36_000
        func set(_ exercise: Exercise, _ offset: TimeInterval) -> WorkoutSet {
            WorkoutSet(movement: Movement(exercise: exercise, side: .right), start: day + offset, end: day + offset + 40, target: 12, counted: 12,
                       swings: [], referenceSwing: nil, referenceID: nil, outcome: .noReference)
        }
        let days = [set(.trapeziusRow, 0), set(.forwardElevation, 60), set(.trapeziusRow, 120), set(.trapeziusRow, -86_400)].byDay()
        #expect(days.count == 2)
        #expect(days[0].movements.map(\.sets.count) == [2, 1])
        #expect(days[0].movements[0].movement.exercise == .trapeziusRow)
    }
}
