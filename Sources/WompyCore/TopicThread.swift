import Foundation

/// Tracks the *current subject of conversation* across multiple turns and
/// resolves anaphoric references ("she", "it", "that one") back to the most
/// recently established subject.
///
/// **Why this exists:** without threading, every child utterance is
/// extracted in isolation. So "I have a dog named Luna" → topic "dog",
/// then "she barks at squirrels" → topic "barks" (or "she", which Wompy
/// doesn't know). With threading, the second utterance correctly attaches
/// to "Luna/dog" and Wompy's drift/reinforcement signals work properly.
///
/// **Algorithm (intentionally cheap):**
/// 1. If the new utterance starts with a pronoun ("she", "he", "it", "they",
///    "that"), inherit the previous active subject.
/// 2. If a fresh entity-shaped subject is detected, become the new active
///    subject.
/// 3. After N turns of no fresh subject, the thread "fades" — anaphora
///    resolution stops working and Wompy treats the next utterance as a
///    new topic. Pedagogically: Wompy is small. Wompy doesn't hold a
///    thread forever.
public struct TopicThread: Sendable, Codable {

    /// The subject Wompy is currently treating as "what we're talking about."
    /// `nil` means no active thread.
    public var activeSubject: String?
    /// The kind of the active subject, for context.
    public var activeKind: Topic.Kind
    /// Turns since the active subject was last referenced. Resets to 0 on
    /// each anaphora resolution; bumps by 1 on each unrelated turn.
    public var turnsSinceLastReference: Int

    /// How long a thread persists without reinforcement before it fades.
    /// 3 turns is short on purpose — Wompy is roughly 5; attention is short.
    public var maxIdleTurns: Int = 3

    public init(activeSubject: String? = nil, activeKind: Topic.Kind = .unknown, turnsSinceLastReference: Int = 0, maxIdleTurns: Int = 3) {
        self.activeSubject = activeSubject
        self.activeKind = activeKind
        self.turnsSinceLastReference = turnsSinceLastReference
        self.maxIdleTurns = maxIdleTurns
    }

    /// Anaphoric pronouns Wompy resolves. Cheap regex — not a real NLP
    /// solution; just enough to handle the most common cases in child speech.
    static let anaphoricMarkers: Set<String> = [
        "she", "her", "hers",
        "he", "him", "his",
        "it", "its",
        "they", "them", "their",
        "that", "this",
    ]

    /// Process a fresh extracted topic + the raw child utterance against the
    /// current thread state. Returns the topic Wompy should treat as the
    /// "real" subject for this turn (which may inherit the active subject).
    public mutating func resolve(
        rawUtterance: String,
        extracted: Topic
    ) -> Topic {
        let lowered = rawUtterance.lowercased()
        let firstWord = lowered
            .split(whereSeparator: { !$0.isLetter })
            .first
            .map(String.init) ?? ""

        // 1. Pronoun-leading utterance → inherit thread if active
        if Self.anaphoricMarkers.contains(firstWord), let active = activeSubject, turnsSinceLastReference < maxIdleTurns {
            turnsSinceLastReference = 0
            // Build a topic that wraps the original utterance text but
            // points at the threaded subject.
            return Topic(subject: active, kind: activeKind, attributes: extracted.attributes)
        }

        // 2. Fresh entity → new active subject
        if !extracted.subject.isEmpty,
           extracted.kind == .entity || extracted.kind == .word {
            activeSubject = extracted.subject
            activeKind = extracted.kind
            turnsSinceLastReference = 0
            return extracted
        }

        // 3. No fresh subject + active thread still warm → keep thread but bump idle
        if let _ = activeSubject {
            turnsSinceLastReference += 1
            if turnsSinceLastReference >= maxIdleTurns {
                activeSubject = nil
                activeKind = .unknown
            }
        }
        return extracted
    }

    /// Manually clear the thread — useful when `MorningWonderRitual` or
    /// other openers fire and effectively change the topic.
    public mutating func clear() {
        activeSubject = nil
        activeKind = .unknown
        turnsSinceLastReference = 0
    }
}
