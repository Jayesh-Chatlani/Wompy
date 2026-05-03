import Foundation

/// Wompy's evolving model of *who the child is*, beyond the discrete facts
/// in `KnowledgeGraph`. Captures interests, mood patterns, engagement style,
/// and recurring people. Surfaced in the system prompt under `<child_portrait>`
/// so Wompy can reference it organically ("you like dogs and the moon and
/// you talk a lot when you're excited" — never said exactly like that).
///
/// **Pedagogical purpose:** following the child's lead is the Montessori
/// principle of *sensitive periods + auto-education*. The portrait helps
/// Wompy follow that lead consistently across sessions, not just within one.
///
/// **Privacy:** the portrait is stored locally next to the knowledge graph.
/// It contains aggregated patterns, not raw transcripts. Same parental
/// wipe controls apply.
public struct ChildPortrait: Sendable, Codable, Equatable {

    /// Subjects the child has mentioned more than `interestThreshold` times.
    public var interests: [String]
    /// People the child has mentioned with their roles (when extractable).
    public var people: [String]
    /// Recent mood arc — last N sessions' average sentiment, oldest first.
    public var moodArc: [Double]
    /// Average words-per-turn from the child. Drives Wompy's reply length
    /// adaptation: chattier child = slightly longer (still short!) Wompy.
    public var averageWordsPerTurn: Double
    /// Total child turns observed across all sessions — confidence proxy.
    public var totalChildTurns: Int
    public var lastUpdatedAt: Date

    /// How many mentions a subject needs to count as an "interest."
    public static let interestThreshold = 3

    public init(
        interests: [String] = [],
        people: [String] = [],
        moodArc: [Double] = [],
        averageWordsPerTurn: Double = 0,
        totalChildTurns: Int = 0,
        lastUpdatedAt: Date = .now
    ) {
        self.interests = interests
        self.people = people
        self.moodArc = moodArc
        self.averageWordsPerTurn = averageWordsPerTurn
        self.totalChildTurns = totalChildTurns
        self.lastUpdatedAt = lastUpdatedAt
    }

    public static let empty = ChildPortrait()

    /// True when we have enough signal to surface a meaningful portrait.
    /// Below this we keep our mouth shut (Wompy doesn't speculate about
    /// children he barely knows).
    public var hasEnoughSignal: Bool {
        totalChildTurns >= 6
    }
}

/// Live builder. Owned by `ConversationLoop`; updated each turn from the
/// transcript + knowledge graph + extraction signals.
public final class ChildPortraitBuilder: @unchecked Sendable {

    public private(set) var portrait: ChildPortrait
    private let persistence: PortraitPersistence?

    /// How many recent sessions worth of mood we keep. Older sessions roll off.
    public var moodArcWindow: Int = 10

    public init(initial: ChildPortrait = .empty, persistence: PortraitPersistence? = nil) {
        self.portrait = initial
        self.persistence = persistence
    }

    public static func loaded(from persistence: PortraitPersistence) throws -> ChildPortraitBuilder {
        let p = (try? persistence.load()) ?? .empty
        return ChildPortraitBuilder(initial: p, persistence: persistence)
    }

    /// Recompute interests + average word count from the current graph + transcript.
    /// Cheap to call after each turn.
    public func observe(turn: Turn, graph: KnowledgeGraph) {
        guard turn.speaker == .child else { return }
        var p = portrait
        p.totalChildTurns += 1

        // Update average words per turn (rolling)
        let words = turn.text.split(whereSeparator: { $0.isWhitespace }).count
        p.averageWordsPerTurn = ((p.averageWordsPerTurn * Double(p.totalChildTurns - 1)) + Double(words)) / Double(p.totalChildTurns)

        // Recompute interests: subjects with reinforcementCount >= threshold
        p.interests = graph.nodes
            .filter { $0.reinforcementCount >= ChildPortrait.interestThreshold }
            .sorted(by: { $0.reinforcementCount > $1.reinforcementCount })
            .prefix(8)
            .map(\.subject)

        p.lastUpdatedAt = .now
        portrait = p
        try? persistence?.save(p)
    }

    /// At end of session, append this session's average sentiment to mood arc.
    /// `sentiment` should be -1...1; the loop computes it from the transcript
    /// (currently a stub — proper sentiment is a v0.4 task).
    public func recordSessionSentiment(_ sentiment: Double) {
        var p = portrait
        var arc = p.moodArc
        arc.append(max(-1, min(1, sentiment)))
        if arc.count > moodArcWindow { arc.removeFirst(arc.count - moodArcWindow) }
        p.moodArc = arc
        portrait = p
        try? persistence?.save(p)
    }

    /// Manually add a person Wompy has noticed (extractor-driven).
    public func notePerson(_ name: String) {
        var p = portrait
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !p.people.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) else { return }
        p.people.append(trimmed)
        portrait = p
        try? persistence?.save(p)
    }
}

/// JSON file persistence for the portrait, mirroring `Persistence` for the
/// knowledge graph.
public final class PortraitPersistence: @unchecked Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() throws -> ChildPortrait {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return .empty
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(ChildPortrait.self, from: data)
    }

    public func save(_ portrait: ChildPortrait) throws {
        let data = try JSONEncoder().encode(portrait)
        try data.write(to: url, options: [.atomic])
    }
}
