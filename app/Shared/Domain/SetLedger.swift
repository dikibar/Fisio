import Foundation

/// Both devices keep one. The same rules on both sides make them end up with the same sets, in any order of arrival.
nonisolated struct SetLedger {
    private(set) var byID: [UUID: WorkoutSet] = [:] {
        didSet { if !isLoading { sort() } }
    }
    private(set) var deleted: Set<UUID> = []
    /// Everything started up to this moment was erased by the user.
    private(set) var wipedAt = Date.distantPast

    /// Oldest first. Kept, because the screens read it many times for each change.
    private(set) var sets: [WorkoutSet] = []
    private var isLoading = false

    init(sets: [WorkoutSet] = [], deleted: Set<UUID> = [], wipedAt: Date = .distantPast) {
        self.deleted = deleted
        self.wipedAt = wipedAt
        isLoading = true      // sorts once, not after every set
        for set in sets { merge(set, winsTie: false) }
        isLoading = false
        sort()
    }

    private mutating func sort() {
        sets = byID.values.sorted { ($0.start, $0.id.uuidString) < ($1.start, $1.id.uuidString) }
    }

    /// - Parameter winsTie: true when an equal revision from the other side replaces ours. The iPhone's version wins.
    /// - Returns: false when nothing changed.
    @discardableResult
    mutating func merge(_ set: WorkoutSet, winsTie: Bool) -> Bool {
        guard set.start > wipedAt, !deleted.contains(set.id) else { return false }
        if let own = byID[set.id], own == set || set.revision < own.revision || (set.revision == own.revision && !winsTie) {
            return false
        }
        byID[set.id] = set
        return true
    }

    /// - Returns: the changed set, or nil when it does not exist.
    mutating func correct(_ id: UUID, to reps: Int) -> WorkoutSet? {
        guard var set = byID[id] else { return nil }
        set.corrected = reps == set.counted ? nil : reps
        set.revision += 1
        byID[id] = set
        return set
    }

    /// Remembers the id, so a late delivery cannot bring the set back.
    mutating func delete(_ id: UUID) {
        byID[id] = nil
        deleted.insert(id)
    }

    /// Frees space on the Watch. Unlike `delete`, this is not a decision about the data.
    mutating func forget(_ id: UUID) {
        byID[id] = nil
    }

    /// - Returns: the ids that were removed.
    mutating func wipe(at date: Date) -> [UUID] {
        guard date > wipedAt else { return [] }
        wipedAt = date
        let gone = byID.values.filter { $0.start <= date }.map(\.id)
        gone.forEach { byID[$0] = nil }
        return gone
    }
}
