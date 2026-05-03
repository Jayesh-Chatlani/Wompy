import Foundation

/// Period 3 of Maria Montessori's three-period lesson: **Recall**.
///
/// Wompy attempts to recall a fact without prompting. ("There was a thing
/// with four legs... what was that called again?") The child supplies the
/// name, advancing the node to `.recall` (settled).
///
/// This is the spaced-retrieval moment — the most pedagogically valuable in
/// the entire flow. Maria's research: mastery requires retrieval, not just
/// re-exposure. Wompy is the retrieval prompt.
public struct RecallRitual: Ritual {
    public let id = "recall"

    public init() {}

    public func shouldFire(context: RitualContext) -> Bool {
        guard let pending = context.pendingLessonAttempt else { return false }
        return pending.attempting == .recall
    }

    public func compose(context: RitualContext) -> [Turn] {
        guard let pending = context.pendingLessonAttempt else { return [] }
        let node = pending.node

        // Recall prompt: describe the thing by attribute, ask for the name.
        let attribute = extractAttribute(from: node.fact)
        let line = "Wait. There was a thing — \(attribute) — what was it called? I almost have the name. Help me?"
        return [Turn(speaker: .wompy, text: line)]
    }

    private func extractAttribute(from fact: String) -> String {
        let lowered = fact.lowercased()
        if let range = lowered.range(of: "with ") {
            let tail = String(lowered[range.upperBound...])
            return "the one with \(tail.prefix(40))"
        }
        if lowered.contains(where: { $0.isNumber }) {
            return "the one with the number in it"
        }
        return "the one we talked about"
    }
}
