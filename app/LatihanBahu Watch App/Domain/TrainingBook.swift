import Foundation
import Observation

nonisolated struct ReferenceRecording: Codable {
    let summary: ReferenceSummary
    /// Kept so it can be used again when the method changes: ax ay az wx wy wz at 50 Hz.
    let samples: [[Double]]
}

/// Everything the Watch remembers about workouts, and the rules for staying equal with the iPhone.
@Observable
final class TrainingBook {
    private struct Receipt: Codable {
        let revision: Int
        let date: Date
    }

    private static let keptAfterReceipt: TimeInterval = 7 * 24 * 3600

    private(set) var plan: Plan?
    private(set) var references: [Movement: ReferenceRecording] = [:]
    private(set) var sensor: SensorStatus
    /// Why something could not be saved.
    private(set) var problem: String?
    private var records: SetRecords
    private(set) var request: PhoneState.ReferenceRequest?
    @ObservationIgnored private var receipts: [UUID: Receipt]
    @ObservationIgnored private let storage: Storage
    @ObservationIgnored weak var phone: PhoneSender?

    var sets: [WorkoutSet] { records.ledger.sets }

    init(storage: Storage) {
        self.storage = storage
        records = SetRecords(storage: storage)
        let state = storage.read(PhoneState.self, "phone")
        plan = state?.plan
        request = state?.request
        sensor = storage.read(SensorStatus.self, "sensor") ?? .unknown
        receipts = storage.read([UUID: Receipt].self, "receipts") ?? [:]
        for reference in storage.readAll(ReferenceRecording.self, in: "references") {
            references[reference.summary.movement] = reference
        }
    }

    func set(_ id: UUID) -> WorkoutSet? { records.ledger.byID[id] }

    func today(_ now: Date) -> [WorkoutSet] { sets.on(now) }

    /// True without a reference, or when the iPhone asked for a new one.
    func wantsReference(_ movement: Movement) -> Bool {
        guard let reference = references[movement] else { return true }
        return request.map { $0.movement == movement && $0.asked > reference.summary.recorded } ?? false
    }

    // MARK: Changes made on the Watch

    /// - Returns: false when it could not be saved.
    func add(_ set: WorkoutSet) -> Bool {
        attempt { if try records.merge(set, winsTie: false) { phone?.send(.finished(set)) } }
    }

    func correct(_ id: UUID, to reps: Int) {
        attempt { if let set = try records.correct(id, to: reps) { phone?.send(.finished(set)) } }
    }

    func delete(_ id: UUID) {
        attempt {
            try records.delete(id)
            try dropReceipt(id)
            phone?.send(.deleted(id))
        }
    }

    /// The old reference stays in use until this has been written.
    /// - Returns: false when it could not be saved.
    func save(_ reference: ReferenceRecording) -> Bool {
        attempt {
            guard reference.summary.recorded > records.ledger.wipedAt else { throw Erased() }
            let movement = reference.summary.movement
            try storage.write(reference, referenceName(movement))
            references[movement] = reference
            publish()
        }
    }

    func report(_ status: SensorStatus) {
        guard status != sensor else { return }
        sensor = status
        attempt { try storage.write(status, "sensor") }
        publish()
    }

    // MARK: The set in progress, kept in case the app dies

    /// Skipped after an erase on the iPhone, so that nothing older is written again.
    func saveDraft(_ set: WorkoutSet) {
        attempt { if set.start > records.ledger.wipedAt { try storage.write(set, "draft") } }
    }
    func removeDraft() { attempt { try storage.remove("draft") } }
    func draft() -> WorkoutSet? { storage.read(WorkoutSet.self, "draft") }

    // MARK: Messages from the iPhone

    func apply(_ state: PhoneState) {
        attempt {
            if state.wipedAt > records.ledger.wipedAt {
                for (movement, reference) in references where reference.summary.recorded <= state.wipedAt {
                    try storage.remove(referenceName(movement))
                    references[movement] = nil
                }
                try storage.remove("draft")
                try storage.remove("receipts")
                receipts = [:]
                try records.wipe(at: state.wipedAt)   // last: it is what the iPhone is told
            }
            try storage.write(state, "phone")
            plan = state.plan
            request = state.request
        }
        publish()
    }

    func handle(_ event: PhoneEvent) {
        attempt {
            switch event {
            case .received(let id, let revision):
                receipts[id] = Receipt(revision: revision, date: .now)
                try storage.write(receipts, "receipts")
            case .corrected(let set):
                try records.merge(set, winsTie: true)
            case .deleted(let id):
                try records.delete(id)
                try dropReceipt(id)
            }
        }
    }

    /// Call when the connection opens. Sets without a receipt are sent again; the iPhone ignores repeats.
    func catchUp(now: Date = .now) {
        publish()
        attempt {
            for set in sets {
                guard let receipt = receipts[set.id], receipt.revision >= set.revision else {
                    phone?.send(.finished(set))
                    continue
                }
                if now.timeIntervalSince(receipt.date) > Self.keptAfterReceipt {
                    try records.forget(set.id)
                    receipts[set.id] = nil
                }
            }
            try storage.write(receipts, "receipts")
        }
    }

    private func publish() {
        phone?.publish(WatchState(references: references.values.map(\.summary).sorted { $0.recorded < $1.recorded },
                                  sensor: sensor, wipedAt: records.ledger.wipedAt, planUpdated: plan?.updated))
    }

    private func dropReceipt(_ id: UUID) throws {
        if receipts.removeValue(forKey: id) != nil { try storage.write(receipts, "receipts") }
    }

    private struct Erased: LocalizedError {
        var errorDescription: String? { "Data dihapus dari iPhone. Rekam lagi." }
    }

    private func referenceName(_ movement: Movement) -> String {
        "references/\(movement.exercise.rawValue)-\(movement.side.rawValue)"
    }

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
