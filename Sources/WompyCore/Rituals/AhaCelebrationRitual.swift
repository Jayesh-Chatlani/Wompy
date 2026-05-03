import Foundation

/// Fires immediately after `AhaDetector.fires == true`. Wompy expresses real
/// breakthrough — short, escalated, repeats-back-in-own-words. The dopamine
/// moment.
///
/// Conservative on purpose. The conversation loop only sets
/// `pendingAhaSubject` when the AhaDetector signal is at least 3/4. This
/// ritual just renders.
public struct AhaCelebrationRitual: Ritual {
    public let id = "aha"

    public init() {}

    public func shouldFire(context: RitualContext) -> Bool {
        context.pendingAhaSubject != nil
    }

    public func compose(context: RitualContext) -> [Turn] {
        guard let subject = context.pendingAhaSubject else { return [] }

        // Try to grab the most-recent fact about the subject for the
        // repeat-back beat. If we can't, fall back to a generic Aha.
        let knownFact = context.graph.node(forSubject: subject)?.fact

        let line: String
        if let fact = knownFact {
            line = "Oh. OH! Wait. So \(subject) is — \(simplify(fact)). I think I get it? Tell me more so I REALLY get it?"
        } else {
            line = "Oh. OH! Wait. \(subject). Say that one more time? I almost have it."
        }
        return [Turn(speaker: .wompy, text: line)]
    }

    /// Small simplifier — strip leading "the user said" / "they said" if the
    /// fact came in awkwardly. Mostly a no-op; defensive.
    private func simplify(_ fact: String) -> String {
        var s = fact
        let prefixes = ["the user said ", "they said ", "i was told "]
        for prefix in prefixes {
            if s.lowercased().hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count))
                break
            }
        }
        return s
    }
}
