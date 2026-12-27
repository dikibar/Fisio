import Foundation

nonisolated enum SensorStatus: String, Codable {
    case unknown, working, denied, missing
}

/// Latest state from the iPhone. Only the newest one matters.
nonisolated struct PhoneState: Codable, Equatable {
    struct ReferenceRequest: Codable, Equatable {
        let movement: Movement
        let asked: Date
    }

    var plan: Plan?
    var wipedAt = Date.distantPast
    /// The user asked to record a new reference for this movement.
    var request: ReferenceRequest?
}

/// Latest state from the Watch.
nonisolated struct WatchState: Codable, Equatable {
    var references: [ReferenceSummary] = []
    var sensor = SensorStatus.unknown
    /// The newest erase that the Watch has carried out.
    var wipedAt = Date.distantPast
    /// `updated` of the plan in use, so the iPhone knows it arrived.
    var planUpdated: Date?
}

/// Things that must all arrive, in order.
nonisolated enum WatchEvent: Codable, Equatable {
    case finished(WorkoutSet)
    case deleted(UUID)
}

nonisolated enum PhoneEvent: Codable, Equatable {
    case received(id: UUID, revision: Int)
    case corrected(WorkoutSet)
    case deleted(UUID)
}

/// WatchConnectivity carries dictionaries, so messages travel as JSON under one key.
nonisolated enum Envelope {
    private static let key = "latihan"

    static func pack(_ message: some Encodable) throws -> [String: Any] {
        [key: try JSONEncoder().encode(message)]
    }

    static func open<Message: Decodable>(_ type: Message.Type, _ content: [String: Any]) -> Message? {
        (content[key] as? Data).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }
}

/// Keeps events in order until the connection between the devices is open.
/// shortcut: only in memory, for the moment between opening the app and activation; store it if events still get lost.
struct Outbox<Event> {
    private var waiting: [Event] = []

    mutating func send(_ event: Event, isOpen: Bool, with transfer: @MainActor (Event) -> Void) {
        waiting.append(event)
        if isOpen { flush(with: transfer) }
    }

    mutating func flush(with transfer: @MainActor (Event) -> Void) {
        waiting.forEach(transfer)
        waiting = []
    }
}
