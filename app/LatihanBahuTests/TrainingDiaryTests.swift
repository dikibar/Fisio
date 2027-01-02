import Foundation
import Testing
@testable import LatihanBahu

@MainActor
struct TrainingDiaryTests {
    private let files = JSONFiles(directory: .temporaryDirectory.appending(path: UUID().uuidString))
    private let watch = FakeWatch()
    private let diary: TrainingDiary
    private let raise = Movement(exercise: .forwardElevation, side: .right)
    private let day = Date(timeIntervalSince1970: 1_798_000_000)

    init() {
        diary = TrainingDiary(storage: files)
        diary.sender = watch
    }

    private func set(at start: Date, _ outcome: WorkoutSet.Outcome = .similar) -> WorkoutSet {
        WorkoutSet(movement: raise, start: start, end: start + 40, target: 12, counted: 12, swings: [1.5], outcome: outcome)
    }

    @Test func aPlanIsOnTheWatchOnlyAfterItSaysSo() {
        #expect(!diary.isWatchAway)
        diary.save([PlanItem(.forwardElevation)], now: day)
        #expect(watch.states.last?.plan?.items.count == 1 && !diary.isPlanOnWatch && diary.isWatchAway)
        diary.apply(WatchState(sensor: .working, planUpdated: day), now: day)
        #expect(diary.isPlanOnWatch && !diary.isWatchAway && diary.lastSync == day)
        #expect(TrainingDiary(storage: files).plan == diary.plan)
    }

    @Test func everySetGetsAReceiptAndRepeatsAreHarmless() {
        let set = set(at: day)
        #expect(diary.handle(.finished(set)) && diary.handle(.finished(set)))
        #expect(diary.sets == [set])
        #expect(watch.events == [.received(id: set.id, revision: 0), .received(id: set.id, revision: 0)])
        #expect(TrainingDiary(storage: files).sets == [set])
    }

    @Test func aDeletedSetDoesNotComeBack() {
        let set = set(at: day)
        diary.handle(.finished(set))
        diary.delete(set.id)
        diary.handle(.finished(set))
        #expect(diary.sets.isEmpty)
        #expect(watch.events.suffix(3) == [.deleted(set.id), .received(id: set.id, revision: 0), .deleted(set.id)])
    }

    @Test func correctionsGoToTheWatch() {
        let set = set(at: day)
        diary.handle(.finished(set))
        diary.correct(set.id, to: 11)
        #expect(diary.set(set.id)?.reps == 11 && diary.set(set.id)?.counted == 12)
        #expect(watch.events.last == .corrected(diary.sets[0]))
    }

    @Test func anEraseWaitsForTheWatchAndRefusesOldSets() {
        let reference = ReferenceSummary(movement: raise, recorded: day, swings: [1.5])
        diary.save([PlanItem(.forwardElevation)], now: day)
        diary.handle(.finished(set(at: day)))
        diary.apply(WatchState(references: [reference], planUpdated: day))
        #expect(diary.reference(for: raise) == reference)

        diary.wipe(now: day + 100)
        #expect(diary.sets.isEmpty && diary.references.isEmpty && diary.reference(reference.id) == nil && diary.plan == nil)
        #expect(diary.isWipePending && watch.states.last?.wipedAt == day + 100)
        diary.apply(WatchState(references: [reference]))
        diary.handle(.finished(set(at: day + 50)))
        #expect(diary.sets.isEmpty && diary.references.isEmpty && diary.reference(reference.id) == nil)
        diary.apply(WatchState(wipedAt: day + 100))
        #expect(!diary.isWipePending && !TrainingDiary(storage: files).isWipePending)
    }

    @Test func anEraseRemovesReferencesFromDiskAtOnce() {
        let reference = ReferenceSummary(movement: raise, recorded: day, swings: [1.5])
        let old = WatchState(references: [reference], planUpdated: day)
        diary.apply(old)
        diary.wipe(now: day + 100)
        #expect(files.read(WatchState.self, "watch")?.references.isEmpty == true)
        diary.apply(old)        // iOS hands over the last known state again at every launch
        #expect(files.read(WatchState.self, "watch")?.references.isEmpty == true)
    }

    @Test func anEraseWithoutAWatchIsDoneForGood() {
        diary.save([PlanItem(.forwardElevation)], now: day)
        diary.wipe(now: day + 100)
        #expect(!diary.isWipePending && !TrainingDiary(storage: files).isWipePending)
    }

    @Test func oldNewsIsNotASync() {
        let state = WatchState(planUpdated: day)
        diary.apply(state, now: day)
        diary.apply(state, now: day + 500)
        #expect(diary.lastSync == day)
    }

    @Test func aReceiptMeansTheSetIsOnDisk() {
        let storage = FullableFiles(), diary = TrainingDiary(storage: storage), set = set(at: day)
        diary.sender = watch
        storage.isFull = true
        #expect(!diary.handle(.finished(set)) && !diary.handle(.finished(set)) && watch.events.isEmpty)
        storage.isFull = false
        #expect(diary.handle(.finished(set)) && TrainingDiary(storage: storage).sets == [set])
    }

    @Test func aReferenceRequestEndsWhenTheNewOneArrives() {
        diary.askForReference(raise, now: day)
        diary.apply(WatchState(references: [ReferenceSummary(movement: raise, recorded: day - 5, swings: [1])]))
        #expect(diary.state.request != nil)
        diary.apply(WatchState(references: [ReferenceSummary(movement: raise, recorded: day + 5, swings: [1])]))
        #expect(diary.state.request == nil && watch.states.last?.request == nil)
    }

    @Test func theVisitListStartsAfterTheLastVisit() {
        diary.handle(.finished(set(at: day, .different)))
        diary.handle(.finished(set(at: day + 10)))
        #expect(diary.setsSinceVisit.count == 2 && diary.setsToDiscuss.count == 1)
        diary.markDiscussed(now: day + 20)
        diary.handle(.finished(set(at: day + 30, .different)))
        #expect(diary.setsSinceVisit.count == 1 && diary.setsToDiscuss.count == 1)
        diary.undoDiscussed(back: nil)
        #expect(diary.lastVisit == nil && diary.setsToDiscuss.count == 2)
    }
}

@MainActor
private final class FakeWatch: WatchSender {
    private(set) var events: [PhoneEvent] = []
    private(set) var states: [PhoneState] = []
    func send(_ event: PhoneEvent) { events.append(event) }
    func publish(_ state: PhoneState) { states.append(state) }
}

struct OutboxTests {
    @Test func nothingIsLostBeforeTheConnectionOpens() {
        var outbox = Outbox<Int>(), sent: [Int] = []
        outbox.send(1, isOpen: false) { sent.append($0) }
        outbox.send(2, isOpen: false) { sent.append($0) }
        #expect(sent.isEmpty)
        outbox.flush { sent.append($0) }
        outbox.send(3, isOpen: true) { sent.append($0) }
        outbox.flush { sent.append($0) }
        #expect(sent == [1, 2, 3], "in order, and each one once")
    }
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
