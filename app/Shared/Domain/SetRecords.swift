import Foundation

/// The ledger plus its files: one per set, and one for what was deleted.
nonisolated struct SetRecords {
    private struct Removed: Codable {
        var deleted: Set<UUID> = []
        var wipedAt = Date.distantPast
    }

    private(set) var ledger: SetLedger
    private let storage: Storage

    init(storage: Storage) {
        self.storage = storage
        let removed = storage.read(Removed.self, "removed") ?? Removed()
        ledger = SetLedger(sets: storage.readAll(WorkoutSet.self, in: "sets"), deleted: removed.deleted, wipedAt: removed.wipedAt)
    }

    @discardableResult
    mutating func merge(_ set: WorkoutSet, winsTie: Bool) throws -> Bool {
        guard ledger.merge(set, winsTie: winsTie) else { return false }
        try storage.write(set, name(set.id))
        return true
    }

    mutating func correct(_ id: UUID, to reps: Int) throws -> WorkoutSet? {
        guard let set = ledger.correct(id, to: reps) else { return nil }
        try storage.write(set, name(id))
        return set
    }

    // The note about the removal is written first: if the app dies in between, the set still stays away.

    mutating func delete(_ id: UUID) throws {
        ledger.delete(id)
        try saveRemoved()
        try storage.remove(name(id))
    }

    mutating func wipe(at date: Date) throws {
        let gone = ledger.wipe(at: date)
        try saveRemoved()
        for id in gone { try storage.remove(name(id)) }
    }

    mutating func forget(_ id: UUID) throws {
        ledger.forget(id)
        try storage.remove(name(id))
    }

    private func name(_ id: UUID) -> String { "sets/\(id.uuidString)" }

    private func saveRemoved() throws {
        try storage.write(Removed(deleted: ledger.deleted, wipedAt: ledger.wipedAt), "removed")
    }
}
