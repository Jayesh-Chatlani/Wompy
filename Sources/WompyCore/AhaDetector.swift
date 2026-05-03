import Foundation

/// Decides whether the child has just taught Wompy *well enough* that Wompy
/// should have an Aha beat. This is the dopamine moment — Wompy "really gets
/// it now" — and it has to be earned to feel real.
///
/// **Conservative on purpose.** If Wompy says "Oh I get it!" every turn,
/// nothing means anything. Aim is roughly 1 Aha per 8-12 child turns.
///
/// Heuristics combined:
/// 1. Length signal: the child's explanation is at least N characters / words.
/// 2. Specificity signal: the explanation contains a number, a name, or a
///    domain term (more specific than the previous teaching).
/// 3. Reinforcement signal: this is the 2nd+ time the topic has been taught,
///    OR this is a brand-new topic taught with high specificity.
/// 4. Topic signal: the child appears to be actively *answering Wompy's
///    question* (recent Wompy turn ended in a question).
///
/// All four → Aha. Three → maybe (caller checks cooldown). Fewer → no Aha.
public struct AhaDetector: Sendable {

    /// Minimum cooldown between Aha events (per session). Keeps the moment scarce.
    public var minTurnsBetweenAhas: Int = 6

    public init() {}

    public struct Signal: Sendable {
        public var length: Bool
        public var specificity: Bool
        public var reinforcement: Bool
        public var answeringQuestion: Bool

        public var score: Int {
            (length ? 1 : 0) + (specificity ? 1 : 0) +
            (reinforcement ? 1 : 0) + (answeringQuestion ? 1 : 0)
        }

        public var triggers: Bool { score >= 3 }
    }

    /// Evaluate whether the latest child utterance should trigger an Aha.
    public func evaluate(
        latestChildUtterance: String,
        recentTurns: [Turn],
        topic: Topic,
        graph: KnowledgeGraph,
        turnsSinceLastAha: Int
    ) -> (signal: Signal, fires: Bool) {
        let trimmed = latestChildUtterance.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = trimmed.split(whereSeparator: { $0.isWhitespace })

        let length = words.count >= 8

        let specificity: Bool = {
            // Numbers, named entities (capitalized non-first words), or punctuated
            // domain terms are specificity proxies.
            let hasNumber = trimmed.contains(where: { $0.isNumber })
            let hasName = words.dropFirst().contains(where: { $0.first?.isUppercase == true })
            let hasDomain = trimmed.contains("because") || trimmed.contains("when") || trimmed.contains("they")
            return hasNumber || hasName || hasDomain
        }()

        let reinforcement: Bool = {
            if let node = graph.node(forSubject: topic.subject) {
                return node.reinforcementCount >= 1   // 2nd+ teaching (the new one will be 2nd)
            }
            // Brand new topic counts if it's high specificity AND lengthy
            return length && specificity
        }()

        let answeringQuestion: Bool = {
            guard let lastWompy = recentTurns.last(where: { $0.speaker == .wompy }) else { return false }
            return lastWompy.text.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("?")
        }()

        let signal = Signal(
            length: length,
            specificity: specificity,
            reinforcement: reinforcement,
            answeringQuestion: answeringQuestion
        )

        let fires = signal.triggers && turnsSinceLastAha >= minTurnsBetweenAhas
        return (signal, fires)
    }
}
