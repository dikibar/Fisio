import Foundation
import Observation

nonisolated enum WatchPresence {
    case unknown, notPaired, appMissing, ready
}

protocol WatchSender: AnyObject {
    func send(_ event: PhoneEvent)
    func publish(_ state: PhoneState)
}

/// Everything the iPhone knows about workouts: the plan it decides, and the sets and references the Watch reports.
@Observable
final class TrainingDiary {
    private struct Dates: Codable {
        var lastSync: Date?
        var lastVisit: Date?
    }

    private(set) var state: PhoneState
    private(set) var watch: WatchState
    /// Why something could not be saved.
    private(set) var problem: String?
    var presence = WatchPresence.unknown
    /// True while messages still wait for the Watch.
    var hasUndelivered = false
    private var records: SetRecords
    private var dates: Dates
    /// Every reference ever reported, so an old set can still name the one it was compared with.
    private var knownReferences: [UUID: ReferenceSummary] = [:]
    @ObservationIgnored private let storage: Storage
    @ObservationIgnored weak var sender: WatchSender?

    init(storage: Storage) {
        self.storage = storage
        state = storage.read(PhoneState.self, "phone") ?? PhoneState()
        watch = storage.read(WatchState.self, "watch") ?? WatchState()
        dates = storage.read(Dates.self, "dates") ?? Dates()
        records = SetRecords(storage: storage)
        for reference in storage.readAll(ReferenceSummary.self, in: "references") { knownReferences[reference.id] = reference }
    }

    var plan: Plan? { state.plan }
    var sets: [WorkoutSet] { records.ledger.sets }
    var lastSync: Date? { dates.lastSync }
    var lastVisit: Date? { dates.lastVisit }

    /// References in use, oldest first. Until the Watch confirms an erase it may still report old ones.
    var references: [ReferenceSummary] { watch.references.filter { $0.recorded > state.wipedAt } }
    var isPlanOnWatch: Bool { plan != nil && watch.planUpdated == plan?.updated }
    var isWipePending: Bool { state.wipedAt > watch.wipedAt }
    /// iOS cannot tell whether a sleeping Watch is near, so only undelivered messages count as "away".
    var isWatchAway: Bool { presence == .notPaired || presence == .appMissing || hasUndelivered || (plan != nil && !isPlanOnWatch) }

    func set(_ id: UUID) -> WorkoutSet? { records.ledger.byID[id] }
    func reference(for movement: Movement) -> ReferenceSummary? { references.last { $0.movement == movement } }
    /// The person's own reference decides; the guide only helps until there is one.
    func targetAngle(for movement: Movement) -> Double { reference(for: movement)?.endAngle ?? movement.exercise.guide.measuredEnd }
    func reference(_ id: UUID?) -> ReferenceSummary? { id.flatMap { knownReferences[$0] } }

    /// Sets since the last visit to the physiotherapist.
    var setsSinceVisit: [WorkoutSet] { sets.filter { $0.start > lastVisit ?? .distantPast } }
    var setsToDiscuss: [WorkoutSet] { setsSinceVisit.filter { $0.outcome == .different } }

    // MARK: Decisions made on the iPhone

    func save(_ items: [PlanItem], now: Date = .now) {
        state.plan = Plan(items: items, updated: now)
        saveState()
    }

    func askForReference(_ movement: Movement, now: Date = .now) {
        state.request = PhoneState.ReferenceRequest(movement: movement, asked: now)
        saveState()
    }

    func cancelReferenceRequest() {
        state.request = nil
        saveState()
    }

    func correct(_ id: UUID, to reps: Int) {
        attempt { if let set = try records.correct(id, to: reps) { sender?.send(.corrected(set)) } }
    }

    func delete(_ id: UUID) {
        attempt {
            try records.delete(id)
            sender?.send(.deleted(id))
        }
    }

    func markDiscussed(now: Date = .now) {
        dates.lastVisit = now
        attempt { try storage.write(dates, "dates") }
    }

    func undoDiscussed(back lastVisit: Date?) {
        dates.lastVisit = lastVisit
        attempt { try storage.write(dates, "dates") }
    }

    /// Erases sets, references and the plan here at once. The Watch follows when it hears about it.
    func wipe(now: Date = .now) {
        attempt {
            try records.wipe(at: now)
            for id in knownReferences.keys { try storage.remove(referenceName(id)) }
            knownReferences = [:]
            dates = Dates()
            try storage.write(dates, "dates")
            if watch == WatchState() { watch.wipedAt = now }   // no Watch has ever reported, so there is nothing to wait for
            watch.references = []
            try storage.write(watch, "watch")
        }
        state = PhoneState(plan: nil, wipedAt: now, request: nil)
        saveState()
    }

    // MARK: Messages from the Watch

    /// - Returns: false when it could not be saved; then no receipt is sent and the Watch tries again.
    @discardableResult
    func handle(_ event: WatchEvent, now: Date = .now) -> Bool {
        attempt {
            switch event {
            case .finished(let set):
                try records.merge(set, winsTie: false)
                // Also for a set that was refused: the Watch must stop sending it.
                sender?.send(.received(id: set.id, revision: set.revision))
                if records.ledger.deleted.contains(set.id) { sender?.send(.deleted(set.id)) }
            case .deleted(let id):
                try records.delete(id)
            }
            try synced(now)
        }
    }

    func apply(_ new: WatchState, now: Date = .now) {
        attempt {
            var new = new
            new.references.removeAll { $0.recorded <= state.wipedAt }   // an older report must not bring erased data back
            guard new != watch else { return }                          // iOS repeats the last one at every launch
            try storage.write(new, "watch")
            watch = new
            for reference in references where knownReferences[reference.id] == nil {
                knownReferences[reference.id] = reference
                try storage.write(reference, referenceName(reference.id))
            }
            try synced(now)
        }
        if let request = state.request, let done = reference(for: request.movement), done.recorded > request.asked {
            cancelReferenceRequest()
        }
    }

    func publish() { sender?.publish(state) }

    // MARK: Private

    private func synced(_ now: Date) throws {
        dates.lastSync = now
        try storage.write(dates, "dates")
    }

    private func saveState() {
        attempt { try storage.write(state, "phone") }
        publish()
    }

    private func referenceName(_ id: UUID) -> String { "references/\(id.uuidString)" }

    @discardableResult
    private func attempt(_ work: () throws -> Void) -> Bool {
        do {
            try work()
            problem = nil
            return true
        } catch {
            problem = error.localizedDescription
            return false
        }
    }
}

/// All sets of one movement on one day.
nonisolated struct DaySets: Identifiable {
    struct ID: Hashable {
        let day: Date
        let movement: Movement
    }

    let id: ID
    let sets: [WorkoutSet]
    var movement: Movement { id.movement }
}

nonisolated extension Array where Element == WorkoutSet {
    /// Newest day first; within a day in the order they were done.
    func byDay(calendar: Calendar = .current) -> [(day: Date, movements: [DaySets])] {
        Dictionary(grouping: self) { calendar.startOfDay(for: $0.start) }
            .sorted { $0.key > $1.key }
            .map { day, sets in
                let groups = Dictionary(grouping: sets, by: \.movement).map { DaySets(id: .init(day: day, movement: $0), sets: $1) }
                return (day, groups.sorted { ($0.sets.first?.start ?? day) < ($1.sets.first?.start ?? day) })
            }
    }

    /// Number of sets for each day of the week that contains `date`.
    func week(of date: Date, calendar: Calendar = .current) -> [(day: Date, count: Int)] {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week.start) }
            .map { day in (day, count { calendar.isDate($0.start, inSameDayAs: day) }) }
    }
}
