import Foundation

/// Whatever the child is currently telling Wompy about. Extracted from the
/// child's most recent utterance — could be an entity ("my dog Luna"), an
/// event ("we went to the beach"), a feeling ("I'm sad"), or a concept
/// ("Tuesday").
///
/// `Topic` is the input to `WrongnessEngine.confuse(about:)` and to
/// `KnowledgeGraph.recordTeaching(...)`. It is intentionally simple — a
/// `subject` string plus a coarse `kind`. The LLM does the heavy lifting of
/// extracting it; the engine reasons about it as a value.
public struct Topic: Sendable, Hashable, Codable {
    public enum Kind: String, Sendable, Codable, CaseIterable {
        case entity        // a noun: dog, school, dad
        case event         // something that happened: we went to the beach
        case feeling       // sad, excited, scared
        case concept       // tuesday, breakfast, fairness
        case word          // a word the child used that Wompy doesn't know
        case unknown       // catch-all when extraction fails
    }

    public var subject: String
    public var kind: Kind
    /// Optional descriptors the child supplied — Wompy uses these to ground
    /// guesses. ("dog", attributes: ["four legs", "barks"])
    public var attributes: [String]

    public init(subject: String, kind: Kind = .unknown, attributes: [String] = []) {
        self.subject = subject
        self.kind = kind
        self.attributes = attributes
    }

    /// Quick-and-dirty extractor for environments without an LLM (CLI demo,
    /// tests). Splits the utterance, picks a likely subject, guesses the kind.
    /// Production should use the LLM-driven extractor in `Conversation`.
    public static func cheapExtract(from utterance: String) -> Topic {
        let trimmed = utterance.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return Topic(subject: "", kind: .unknown) }

        let lower = trimmed.lowercased()
        let stopwords: Set<String> = ["i", "im", "i'm", "my", "the", "a", "an", "to", "and", "of", "in", "is", "was", "with", "we", "it", "this", "that", "have"]

        // Feeling probe — quick keyword match
        let feelings: Set<String> = ["sad", "happy", "scared", "angry", "tired", "excited", "lonely", "frustrated", "mad", "bored"]
        for word in lower.split(whereSeparator: { !$0.isLetter }).map(String.init) {
            if feelings.contains(word) {
                return Topic(subject: word, kind: .feeling)
            }
        }

        // Event probe — past-tense markers
        if lower.contains("went") || lower.contains("did") || lower.contains("saw") || lower.contains("had") {
            return Topic(subject: trimmed, kind: .event)
        }

        // Default: take the first non-stopword as the entity subject
        let words = lower
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)
            .filter { !stopwords.contains($0) }
        if let head = words.first {
            return Topic(subject: head, kind: .entity)
        }
        return Topic(subject: trimmed, kind: .unknown)
    }
}
