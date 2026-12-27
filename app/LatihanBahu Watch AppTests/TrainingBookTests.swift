import Foundation
import Testing
@testable import LatihanBahu_Watch_App

let raise = Movement(exercise: .forwardElevation, side: .right)
let rotate = Movement(exercise: .externalRotation, side: .right)
let day = Date(timeIntervalSince1970: 1_798_000_000)

func finished(_ movement: Movement = raise, at start: Date = day, reps: Int = 12, outcome: WorkoutSet.Outcome = .similar) -> WorkoutSet {
    WorkoutSet(movement: movement, start: start, end: start + 40, target: 12, counted: reps,
               swings: Array(repeating: 1.5, count: reps), outcome: outcome)
}

struct SetLedgerTests {
    @Test func theHighestRevisionWinsAndTiesFollowTheIPhone() {
        var watch = SetLedger(), phone = SetLedger()
        let set = finished()
        watch.merge(set, winsTie: false)
        phone.merge(set, winsTie: false)
        let onWatch = watch.correct(set.id, to: 11)!, onPhone = phone.correct(set.id, to: 10)!
        phone.merge(onWatch, winsTie: false)
        watch.merge(onPhone, winsTie: true)
        #expect(watch.byID == phone.byID && watch.byID[set.id]?.reps == 10)
        let cameBack = watch.merge(set, winsTie: true)
        #expect(!cameBack, "an older revision never comes back")
    }

    @Test func aCorrectionKeepsTheSensorCountAndTheOutcome() {
        var ledger = SetLedger(sets: [finished(outcome: .different)])
        let id = ledger.sets[0].id
        let set = ledger.correct(id, to: 9)
        #expect(set?.reps == 9 && set?.counted == 12 && set?.outcome == .different)
        let undone = ledger.correct(id, to: 12), unknown = ledger.correct(UUID(), to: 1)
        #expect(undone?.revision == 2 && undone?.corrected == nil && unknown == nil)
    }

    @Test func deletedAndErasedSetsStayAway() {
        var ledger = SetLedger()
        let old = finished(), new = finished(at: day + 100)
        ledger.merge(old, winsTie: false)
        ledger.delete(old.id)
        let oldCameBack = ledger.merge(old, winsTie: true)
        #expect(!oldCameBack && ledger.sets.isEmpty)
        ledger.merge(new, winsTie: false)
        let gone = ledger.wipe(at: day + 100)
        let late = ledger.merge(finished(at: day + 50), winsTie: true), later = ledger.merge(finished(at: day + 101), winsTie: false)
        #expect(gone == [new.id] && !late && later)
    }

    @Test func numbersFollowTheDay() {
        let sets = [finished(), finished(at: day + 60), finished(Movement(exercise: .forwardElevation, side: .left), at: day + 90),
                    finished(at: day + 86_400)]
        #expect(sets.map(sets.number(of:)) == [1, 2, 1, 1])
    }

    @Test func theNextSetSwitchesArmsAndThenStops() {
        let item = PlanItem(.forwardElevation, right: 12, left: 10, sets: 1)
        let left = Movement(exercise: .forwardElevation, side: .left)
        #expect(Assignment.next(for: item, doneToday: []) == Assignment(movement: raise, target: 12, number: 1, sets: 1))
        #expect(Assignment.next(for: item, doneToday: [finished()]) == Assignment(movement: left, target: 10, number: 1, sets: 1))
        #expect(Assignment.next(for: item, doneToday: [finished(), finished(left)]) == nil)
    }

    @Test func progressCountsPlannedArmsAndExtraSets() {
        let left = Movement(exercise: .forwardElevation, side: .left)
        let item = PlanItem(.forwardElevation, right: nil, left: 10, sets: 3)
        #expect(item.progress([finished(), finished()]) == (0, 3), "the right arm is no longer in the plan")
        #expect(item.progress((0..<4).map { _ in finished(left) }) == (4, 4))
        #expect(PlanItem(.forwardElevation, left: 10, sets: 2).progress([finished(), finished(), finished(), finished(left)]) == (4, 5))
    }
}

@MainActor
struct TrainingBookTests {
    private let files = JSONFiles(directory: .temporaryDirectory.appending(path: UUID().uuidString))
    private let phone = FakePhone()
    private let book: TrainingBook

    init() {
        book = TrainingBook(storage: files)
        book.phone = phone
    }

    private func reference(_ recorded: Date = day) -> ReferenceRecording {
        ReferenceRecording(summary: ReferenceSummary(movement: raise, recorded: recorded, swings: [1.5, 1.4]), samples: [[0, 0, -1, 0, 0, 0]])
    }

    @Test func everythingIsStillThereAfterARestart() {
        let set = finished()
        book.apply(PhoneState(plan: Plan(items: [PlanItem(.forwardElevation)], updated: day)))
        #expect(book.add(set))
        #expect(book.save(reference()))
        book.report(.working)
        book.saveDraft(set)
        let again = TrainingBook(storage: files)
        #expect(again.sets == [set] && again.plan == book.plan && again.sensor == .working)
        #expect(again.references[raise]?.summary == book.references[raise]?.summary)
        #expect(again.draft() == set)
    }

    @Test func setsAreSentUntilTheIPhoneHasThem() {
        let set = finished()
        _ = book.add(set)
        book.catchUp(now: day)
        #expect(phone.events == [.finished(set), .finished(set)])
        book.handle(.received(id: set.id, revision: 0))
        book.catchUp(now: .now)
        #expect(phone.events.count == 2 && book.sets.count == 1)
        book.correct(set.id, to: 11)
        book.catchUp(now: .now)
        #expect(phone.events.count == 4, "a correction needs its own receipt")
    }

    @Test func oldSetsLeaveTheWatchOnlyAfterAReceipt() {
        let kept = finished(), sent = finished(at: day + 60)
        _ = book.add(kept)
        _ = book.add(sent)
        book.handle(.received(id: sent.id, revision: 0))
        book.catchUp(now: .now + 8 * 24 * 3600)
        #expect(book.sets == [kept])
        #expect(TrainingBook(storage: files).sets == [kept])
    }

    @Test func anEraseRemovesOnlyWhatIsOlder() {
        _ = book.add(finished())
        _ = book.save(reference())
        book.saveDraft(finished())
        book.apply(PhoneState(plan: nil, wipedAt: day + 10))
        #expect(book.sets.isEmpty && book.references.isEmpty && book.plan == nil && book.draft() == nil)
        #expect(phone.states.last?.wipedAt == day + 10)
        _ = book.add(finished(at: day + 20))
        _ = book.save(reference(day + 20))
        book.apply(PhoneState(plan: nil, wipedAt: day + 10))
        #expect(book.sets.count == 1 && book.references.count == 1, "the same erase must not run twice")
    }

    @Test func nothingFromBeforeAnEraseIsWrittenAgain() {
        book.apply(PhoneState(plan: nil, wipedAt: day + 10))
        book.saveDraft(finished())
        #expect(!book.save(reference()) && book.problem != nil)
        #expect(book.draft() == nil && book.references.isEmpty && files.names(in: "references").isEmpty)
        book.saveDraft(finished(at: day + 20))
        #expect(book.draft() != nil)
    }

    @Test func anEraseLeavesNoTrace() throws {
        let set = finished()
        _ = book.add(set)
        book.handle(.received(id: set.id, revision: 0))
        book.apply(PhoneState(plan: nil, wipedAt: day + 10))
        #expect(files.read([UUID: Leftover].self, "receipts")?.isEmpty ?? true)

        try files.write(set, "sets/\(set.id.uuidString)")          // as if the app died before this file was removed
        #expect(TrainingBook(storage: files).sets.isEmpty && files.names(in: "sets").isEmpty)
    }

    private struct Leftover: Decodable {}

    @Test func aSetThatCouldNotBeWrittenIsNotCountedAsSaved() {
        let storage = FullableFiles(), book = TrainingBook(storage: storage), set = finished()
        storage.isFull = true
        #expect(!book.add(set) && book.set(set.id) == nil)
        storage.isFull = false
        #expect(book.add(set) && TrainingBook(storage: storage).sets == [set])
    }

    @Test func aNewReferenceIsWantedOnlyWhenMissingOrAskedFor() {
        #expect(book.wantsReference(raise))
        _ = book.save(reference())
        #expect(!book.wantsReference(raise))
        book.apply(PhoneState(request: .init(movement: raise, asked: day + 5)))
        #expect(book.wantsReference(raise))
        _ = book.save(reference(day + 9))
        #expect(!book.wantsReference(raise))
    }

    @Test func messagesSurviveTheTrip() throws {
        let state = PhoneState(plan: Plan(items: [PlanItem(.trapeziusRow, right: nil, left: 8, sets: 2)], updated: day))
        #expect(Envelope.open(PhoneState.self, try Envelope.pack(state)) == state)
        let event = WatchEvent.finished(finished())
        #expect(Envelope.open(WatchEvent.self, try Envelope.pack(event)) == event)
        #expect(Envelope.open(PhoneEvent.self, RecordingReceipt(name: "a", bytes: 1).userInfo) == nil)
    }
}

@MainActor
final class FakePhone: PhoneSender {
    private(set) var events: [WatchEvent] = []
    private(set) var states: [WatchState] = []
    func send(_ event: WatchEvent) { events.append(event) }
    func publish(_ state: WatchState) { states.append(state) }
}

/// Files on a device that may run out of space.
nonisolated final class FullableFiles: Storage {
    struct NoSpace: Error {}
    let files = JSONFiles(directory: .temporaryDirectory.appending(path: UUID().uuidString))
    var isFull = false

    func read<Value: Decodable>(_ type: Value.Type, _ name: String) -> Value? { files.read(type, name) }
    func write(_ value: some Encodable, _ name: String) throws {
        if isFull { throw NoSpace() }
        try files.write(value, name)
    }
    func remove(_ name: String) throws { try files.remove(name) }
    func names(in folder: String) -> [String] { files.names(in: folder) }
}
