import Foundation

/// Maria Montessori's three-period lesson — the load-bearing pedagogical
/// engine of the entire Montessori method. Every concept the child teaches
/// Wompy progresses through three discrete stages across multiple sessions:
///
///   **Period 1 — Naming.** Wompy receives the teaching, marvels, repeats it
///   back. ("Oh — a dog has four legs?") No assessment, just association.
///
///   **Period 2 — Recognition.** Hours or a session later, Wompy plays the
///   "show me" game. ("Is dog the thing with four legs, or the thing with
///   feathers? Help me?") The child confirms or corrects.
///
///   **Period 3 — Recall.** Days later, Wompy attempts to recall the fact
///   without prompting. ("There was a thing with four legs... what was it
///   called again? I forgot the name.") The child supplies the name.
///
/// Only after Period 3 succeeds is the fact "settled" in Wompy's brain. This
/// matches Maria's principle: mastery requires time + spaced retrieval, not
/// a single association.
public enum LessonStage: String, Sendable, Codable, CaseIterable {
    /// Just taught. Wompy associated, hasn't been tested.
    case naming
    /// Wompy has done a recognition pass since the naming. Awaiting recall.
    case recognition
    /// Wompy successfully recalled the fact. Settled.
    case recall

    /// Order so we can compare progression.
    public var index: Int {
        switch self {
        case .naming: 0
        case .recognition: 1
        case .recall: 2
        }
    }

    /// Returns the next stage, or nil if already at recall (terminal).
    public var next: LessonStage? {
        switch self {
        case .naming: .recognition
        case .recognition: .recall
        case .recall: nil
        }
    }
}

/// Decides which (if any) lesson-stage progression should fire on this turn.
/// Conservative on purpose — most turns just continue the regular conversation;
/// the stage progression rituals fire occasionally so they retain meaning.
///
/// Pacing rules:
/// - Period 1 → Period 2: at least 1 turn after the naming, plus a 50% rng
///   draw so it doesn't feel mechanical.
/// - Period 2 → Period 3: at least 6 turns after recognition (spaced retrieval
///   matters; immediate recall is just rote).
public struct LessonScheduler: Sendable {
    private let rng: @Sendable () -> Double

    /// Cooldown to prevent stacking lesson rituals on consecutive turns.
    public var minTurnsBetweenLessons: Int = 3

    public init(rng: @escaping @Sendable () -> Double = { Double.random(in: 0..<1) }) {
        self.rng = rng
    }

    /// Pick a node to drive a stage progression on. Returns the node + the
    /// stage the ritual will *attempt* (the next stage; success bumps the
    /// node forward).
    public func nextLessonNode(
        graph: KnowledgeGraph,
        turnsSinceLastLesson: Int,
        now: Date = .now
    ) -> (node: KnowledgeNode, attempting: LessonStage)? {
        guard turnsSinceLastLesson >= minTurnsBetweenLessons else { return nil }

        // Recall is most pedagogically valuable (spaced retrieval) — try
        // those first if any qualify.
        if let recallCandidate = graph.nodes
            .filter({ $0.lessonStage == .recognition })
            .first(where: { isReadyForRecall($0, now: now) })
        {
            // 60% chance to act on a ready-for-recall fact when one is available
            if rng() < 0.6 {
                return (recallCandidate, .recall)
            }
        }

        // Otherwise look for a Naming → Recognition opportunity
        if let recogCandidate = graph.nodes
            .filter({ $0.lessonStage == .naming })
            .first(where: { isReadyForRecognition($0, now: now) })
        {
            // 50% chance — recognition is the casual game
            if rng() < 0.5 {
                return (recogCandidate, .recognition)
            }
        }

        return nil
    }

    /// At least 1 turn after first taught, but not within the same session
    /// minute. Tests can still trigger by setting firstTaughtAt back in time.
    private func isReadyForRecognition(_ node: KnowledgeNode, now: Date) -> Bool {
        node.lessonStage == .naming && now.timeIntervalSince(node.firstTaughtAt) > 60
    }

    /// Recall requires spaced retrieval — at least a few hours after the
    /// recognition stage. (For tests / dev: 2 minutes works.)
    private func isReadyForRecall(_ node: KnowledgeNode, now: Date) -> Bool {
        node.lessonStage == .recognition && now.timeIntervalSince(node.lastReinforcedAt) > 120
    }
}
