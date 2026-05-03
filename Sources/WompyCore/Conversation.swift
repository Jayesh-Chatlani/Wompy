import Foundation

/// A single turn in a Wompy conversation. Turns alternate Wompy / Child;
/// system / ritual turns may be inserted by the engine.
public struct Turn: Sendable, Hashable, Codable, Identifiable {
    public enum Speaker: String, Sendable, Codable {
        case wompy
        case child
        case system     // ritual injection, e.g. an Aha celebration
    }

    public var id: UUID
    public var speaker: Speaker
    public var text: String
    public var createdAt: Date
    /// If this turn was generated using a specific `Wrongness`, it's recorded
    /// here so the conversation log can show "Wompy got confused via DRIFT
    /// here." Useful for debugging + parent insight.
    public var wrongness: Wrongness?

    public init(
        id: UUID = UUID(),
        speaker: Speaker,
        text: String,
        wrongness: Wrongness? = nil,
        now: Date = .now
    ) {
        self.id = id
        self.speaker = speaker
        self.text = text
        self.createdAt = now
        self.wrongness = wrongness
    }
}

/// The full transcript of a session. Persisted alongside the knowledge graph
/// so parents can read what the child and Wompy talked about.
public struct ConversationTranscript: Sendable, Codable {
    public var turns: [Turn]
    public var startedAt: Date
    public var lastTurnAt: Date

    public init(turns: [Turn] = [], now: Date = .now) {
        self.turns = turns
        self.startedAt = now
        self.lastTurnAt = now
    }

    public mutating func append(_ turn: Turn) {
        turns.append(turn)
        lastTurnAt = turn.createdAt
    }

    public var childTurns: [Turn] { turns.filter { $0.speaker == .child } }
    public var wompyTurns: [Turn] { turns.filter { $0.speaker == .wompy } }
}
