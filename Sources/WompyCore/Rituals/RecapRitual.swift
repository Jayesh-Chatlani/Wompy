import Foundation

/// Mid-session: Wompy surfaces a settled fact and asks a small follow-up
/// about it. This is the "I remember!" beat — distinct from a drift event
/// because Wompy *gets it right* this time, and the child is rewarded for
/// having taught well in the past.
public struct RecapRitual: Ritual {
    public let id = "recap"

    public init() {}

    public func shouldFire(context: RitualContext) -> Bool {
        // Need a settled fact to recap, and roughly mid-session (so it lands
        // as a callback, not as the opener).
        guard !context.graph.settled.isEmpty else { return false }
        return context.transcript.childTurns.count >= 5 && context.turnsSinceLastDrift >= 2
    }

    public func compose(context: RitualContext) -> [Turn] {
        guard let node = context.graph.settled.randomElement() else {
            return [Turn(speaker: .wompy, text: "Wait. I forgot what I was thinking. Tell me something?")]
        }
        let line = "Wait. \(node.subject) — I remember now. \(node.fact). Right? Tell me one more thing about \(node.subject)?"
        return [Turn(speaker: .wompy, text: line)]
    }
}
