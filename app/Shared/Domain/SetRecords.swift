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
        let stored = storage.readAll(WorkoutSet.self, in: "sets")
        ledger = SetLedger(sets: stored, deleted: removed.deleted, wipedAt: removed.wipedAt)
        // The app may have died between the note about a removal and the removal itself.
        for set in stored where ledger.byID[set.id] == nil { try? storage.remove(name(set.id)) }
    }

    // Everything is written before it counts, so memory never knows more than the disk.

    @discardableResult
    mutating func merge(_ set: WorkoutSet, winsTie: Bool) throws -> Bool {
        var new = ledger
        guard new.merge(set, winsTie: winsTie) else { return false }
        try storage.write(set, name(set.id))
        ledger = new
        return true
    }

    mutating func correct(_ id: UUID, to reps: Int) throws -> WorkoutSet? {
        var new = ledger
        guard let set = new.correct(id, to: reps) else { return nil }
        try storage.write(set, name(id))
        ledger = new
        return set
    }

    // The note about the removal is written first: if the app dies in between, the set still stays away.

    mutating func delete(_ id: UUID) throws {
        var new = ledger
        new.delete(id)
        try saveRemoved(new)
        ledger = new
        try storage.remove(name(id))
    }

    mutating func wipe(at date: Date) throws {
        var new = ledger
        let gone = new.wipe(at: date)
        try saveRemoved(new)
        ledger = new
        for id in gone { try storage.remove(name(id)) }
    }

    mutating func forget(_ id: UUID) throws {
        ledger.forget(id)
        try storage.remove(name(id))
    }

    private func name(_ id: UUID) -> String { "sets/\(id.uuidString)" }

    private func saveRemoved(_ ledger: SetLedger) throws {
        try storage.write(Removed(deleted: ledger.deleted, wipedAt: ledger.wipedAt), "removed")
    }
}
