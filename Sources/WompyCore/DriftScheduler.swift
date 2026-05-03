import Foundation

/// Decides when Wompy should "forget" a previously-taught fact and re-confuse
/// itself, prompting the child to teach again. This is the Montessori
/// repetition lever: the child consolidates by re-teaching, Wompy provides
/// the excuse.
///
/// **Frequency target:** roughly once every 4-6 child turns once the graph
/// has settled facts in it. Too often = annoying. Too rare = Wompy feels
/// like it doesn't grow.
///
/// **Selection rules:**
/// 1. Pick from `graph.driftEligible` — facts settled enough to be "known"
///    but not drifted on too many times in a row.
/// 2. Prefer the fact that hasn't been drifted on recently.
/// 3. Skip if there's a more contextually-relevant topic (the child just
///    brought one up) — `WrongnessEngine.pickKind` already handles this.
public struct DriftScheduler: Sendable {

    public var minTurnsBetweenDrifts: Int = 4

    public init() {}

    /// Should the next Wompy turn be a deliberate drift event?
    /// Inputs:
    /// - `graph` for the eligible-fact pool
    /// - `turnsSinceLastDrift` from the conversation loop
    /// - `currentTopicSubject` if the child is actively talking about
    ///   something else (in which case we usually defer drift unless the
    ///   topic IS one of the eligible facts)
    public func shouldDrift(
        graph: KnowledgeGraph,
        turnsSinceLastDrift: Int,
        currentTopicSubject: String?
    ) -> KnowledgeNode? {
        guard turnsSinceLastDrift >= minTurnsBetweenDrifts else { return nil }
        let pool = graph.driftEligible
        guard !pool.isEmpty else { return nil }

        // If the current topic IS one of the eligible facts, drift on it —
        // pedagogically richest because the child is already engaged.
        if let subject = currentTopicSubject,
           let node = pool.first(where: { $0.subject.caseInsensitiveCompare(subject) == .orderedSame }) {
            return node
        }

        // Otherwise, pick the least-recently-drifted fact in the pool.
        return pool.first
    }
}
