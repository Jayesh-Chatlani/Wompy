import Foundation

/// Period 2 of Maria Montessori's three-period lesson: **Recognition**.
///
/// Wompy plays the "show me" game. Picks a node currently at `.naming` stage,
/// asks the child to confirm: "Is dog the thing with four legs, or the one
/// with feathers?" The child either confirms (advancing the node to
/// `.recognition`) or corrects (which counts as a re-teaching and stays at
/// `.naming`).
///
/// Conservative cadence — only fires when `LessonScheduler` says it's time.
public struct RecognitionRitual: Ritual {
    public let id = "recognition"

    public init() {}

    public func shouldFire(context: RitualContext) -> Bool {
        guard let pending = context.pendingLessonAttempt else { return false }
        return pending.attempting == .recognition
    }

    public func compose(context: RitualContext) -> [Turn] {
        guard let pending = context.pendingLessonAttempt else { return [] }
        let node = pending.node

        // Pick a foil — another concrete-feeling thing the child might
        // confuse the target with. We pull from `WrongnessEngine`'s seed
        // neighbors when possible.
        let foil = pickFoil(forSubject: node.subject)
        let line = "Wait. Is \(node.subject) the thing with \(extractAttribute(from: node.fact)), or the thing with \(foil)? Help me?"
        return [Turn(speaker: .wompy, text: line)]
    }

    /// Tries to pull a noticeable attribute from the fact string. Falls back
    /// to a generic phrasing if the fact doesn't yield one.
    private func extractAttribute(from fact: String) -> String {
        // Heuristic: look for "with X" or "and X" or numeric phrases
        let lowered = fact.lowercased()
        if let range = lowered.range(of: "with ") {
            let tail = String(lowered[range.upperBound...])
            return String(tail.prefix(40))
        }
        // Pull a number-bearing phrase if any
        if lowered.contains(where: { $0.isNumber }) {
            // Pull words around the number — cheap heuristic
            let words = lowered.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            if let i = words.firstIndex(where: { $0.contains(where: { $0.isNumber }) }), i > 0 {
                return "\(words[i-1]) \(words[i])"
            }
        }
        return "the thing you said"
    }

    /// Pull a foil from the conflation seed library; fall back to a vague
    /// alternative if none exists.
    private func pickFoil(forSubject subject: String) -> String {
        if let neighbors = WrongnessEngine.conflationNeighbors[subject.lowercased()],
           let foil = neighbors.randomElement() {
            return foil
        }
        return "something else entirely"
    }
}
