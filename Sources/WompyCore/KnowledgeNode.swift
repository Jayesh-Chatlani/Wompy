import Foundation

/// One thing the child has taught Wompy. Persisted in `KnowledgeGraph`.
///
/// Confidence + drift count drive the `DriftScheduler` — facts the child has
/// repeatedly reinforced are "settled" (high confidence, low drift risk),
/// while older facts the child hasn't revisited get drifted on purpose so the
/// child re-teaches them.
public struct KnowledgeNode: Sendable, Hashable, Codable, Identifiable {
    public var id: UUID
    public var subject: String
    public var fact: String
    public var topicKind: Topic.Kind
    /// Wompy's confidence this fact is true / well-established. 0...1.
    /// Bumped up by repeat teaching, down by drift events that go uncorrected.
    public var confidence: Double
    public var firstTaughtAt: Date
    public var lastReinforcedAt: Date
    /// How many times the child has explicitly re-taught this fact (corrections,
    /// repeats). Reinforcement count drives the Aha → settled progression.
    public var reinforcementCount: Int
    /// How many times the `DriftScheduler` has used this fact for a charming-
    /// wrong moment. Cap so Wompy doesn't drift on the same fact every session.
    public var driftCount: Int

    public init(
        id: UUID = UUID(),
        subject: String,
        fact: String,
        topicKind: Topic.Kind = .entity,
        confidence: Double = 0.3,
        now: Date = .now
    ) {
        self.id = id
        self.subject = subject
        self.fact = fact
        self.topicKind = topicKind
        self.confidence = confidence
        self.firstTaughtAt = now
        self.lastReinforcedAt = now
        self.reinforcementCount = 1
        self.driftCount = 0
    }

    /// True once the child has reinforced enough times that the fact is part
    /// of Wompy's stable model of the world. Drift events become rarer past
    /// this point.
    public var isSettled: Bool {
        confidence >= 0.75 && reinforcementCount >= 3
    }

    /// Eligibility for a drift event. We don't drift on brand-new teachings
    /// (those need to land first) and we don't drift on facts we've already
    /// drifted twice in a row (that gets annoying).
    public var isDriftEligible: Bool {
        reinforcementCount >= 2 && driftCount < 3
    }
}

/// A small note — anything Wompy noticed about the child but isn't fact-shaped.
/// Things like "the user mentioned having a hard day" or "the user laughed at
/// the duck-dolphin bit." Used for ambient continuity, not for re-teaching.
public struct WompyMemo: Sendable, Hashable, Codable, Identifiable {
    public var id: UUID
    public var note: String
    public var createdAt: Date

    public init(id: UUID = UUID(), note: String, now: Date = .now) {
        self.id = id
        self.note = note
        self.createdAt = now
    }
}
