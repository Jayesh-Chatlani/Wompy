import Foundation

/// Surfaces a drift event scheduled by `DriftScheduler`. Wompy "remembers"
/// a previously-taught fact wrong, prompting a re-teach. The fact's `driftCount`
/// is bumped by the conversation loop after the ritual fires.
public struct DriftRitual: Ritual {
    public let id = "drift"

    public init() {}

    public func shouldFire(context: RitualContext) -> Bool {
        context.pendingDriftNode != nil
    }

    public func compose(context: RitualContext) -> [Turn] {
        guard let node = context.pendingDriftNode else { return [] }
        let mangled = mangle(fact: node.fact)
        let line = "Oh, \(node.subject). I remember. \(mangled). Wait. That doesn't feel right. Help me?"
        let wrongness = Wrongness(kind: .drift, topic: Topic(subject: node.subject, kind: node.topicKind), renderedLine: line)
        return [Turn(speaker: .wompy, text: line, wrongness: wrongness)]
    }

    /// Same mangler logic as `WrongnessEngine.mangle`. Local copy so the
    /// ritual is self-contained; if it diverges, that's fine — they're
    /// allowed to feel different in the wild.
    private func mangle(fact: String) -> String {
        var s = fact
        let pairs: [(String, String)] = [
            ("one", "seven"), ("two", "eight"), ("three", "nine"),
            ("four", "seven"), ("five", "two"), ("six", "twelve"),
            ("1", "7"), ("2", "8"), ("3", "9"), ("4", "7"), ("5", "2"),
        ]
        for (orig, rep) in pairs {
            if let range = s.range(of: orig, options: .caseInsensitive) {
                s.replaceSubrange(range, with: rep)
                return s
            }
        }
        return "\(s), but probably backwards"
    }
}
