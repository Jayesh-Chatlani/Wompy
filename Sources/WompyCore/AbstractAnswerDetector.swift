import Foundation

/// Detects when a child's answer is *abstract* and would benefit from a
/// gentle "give me a real example" follow-up. This implements the Montessori
/// "concrete before abstract" principle as a conversational nudge.
///
/// **Examples that trigger:**
/// - "because that's how it is" (no specifics)
/// - "everyone knows that" (appeal to authority, no concrete grounding)
/// - "it just is" (refusal to articulate)
/// - "I don't know, just because" (gives up on the specific)
///
/// **Wompy's response when triggered:** the conversation loop fires a
/// gentle in-character follow-up, e.g. "Hm. Tell me a real time it happened?"
/// — phrased so the child is invited, not corrected.
///
/// Conservative on purpose. False positives are worse than false negatives:
/// children sometimes really don't know, and pushing harder would feel
/// like school. Triggers maybe 1 in 10 child turns at most.
public struct AbstractAnswerDetector: Sendable {

    public init() {}

    /// Returns true when the utterance reads abstract enough to warrant a
    /// "concrete example" follow-up.
    public func looksAbstract(_ utterance: String) -> Bool {
        let lower = utterance.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        // Very short utterances aren't abstract — they're just short.
        let words = lower.split(whereSeparator: { $0.isWhitespace })
        guard words.count >= 3 else { return false }

        for marker in Self.abstractMarkers {
            if lower.contains(marker) {
                return true
            }
        }
        return false
    }

    /// Phrases that strongly indicate the child is reaching for an
    /// abstraction without grounding. Hand-curated; expand as we observe.
    static let abstractMarkers: [String] = [
        "because that's how",
        "because thats how",
        "everyone knows",
        "it just is",
        "it just does",
        "they just are",
        "just because",
        "that's just how",
        "thats just how",
        "you know what i mean",
        "you know how it is",
        "stuff like that",
        "things like that",
        "like everything",
    ]

    /// What Wompy should say when an abstract answer is detected. The
    /// `ConversationLoop` substitutes the child-mentioned topic where useful.
    public static let followUps: [String] = [
        "Hm. Tell me a real time it happened?",
        "Wait — what's one example? Just one.",
        "Help me with a picture of it. What did it look like?",
        "Can you tell me about ONE? Like an actual one?",
        "I'm trying to see it. What did it look like that one time?",
    ]

    public func followUp() -> String {
        Self.followUps.randomElement() ?? Self.followUps[0]
    }
}
