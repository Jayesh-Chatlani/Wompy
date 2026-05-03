import Foundation

/// Extracts a richer Topic + a teaching signal from a child utterance.
///
/// The cheap regex extractor on `Topic.cheapExtract(...)` is fine for
/// terminal demos but loses real signal in production:
/// - "I think monkeys eat bananas" → cheap extract gives subject="think"
/// - "is it raining outside?" → cheap extract gives subject="raining"
///   (correctly a question, but cheap extract doesn't know that)
/// - "no, four legs not five" → cheap extract misses the correction
///
/// `TeachingExtractor` is a protocol so callers can swap in:
/// - `HeuristicTeachingExtractor` — improved regex, still no LLM
/// - `LLMTeachingExtractor` — uses the configured LLM service to extract
///   structured teaching signal (slower but accurate)
public protocol TeachingExtractor: Sendable {
    /// Extract topic + whether the utterance is a teaching attempt.
    func extract(from utterance: String) async throws -> TeachingExtraction
}

/// What an extractor returns.
public struct TeachingExtraction: Sendable, Codable, Equatable {
    public var topic: Topic
    /// True when this looks like a declarative claim ("Luna has four legs"),
    /// false for questions, exclamations, or non-teaching turns.
    public var isTeaching: Bool
    /// True when the utterance reads like a *correction* of a prior Wompy
    /// turn ("no, four legs"). Drives stronger reinforcement weighting.
    public var isCorrection: Bool

    public init(topic: Topic, isTeaching: Bool, isCorrection: Bool = false) {
        self.topic = topic
        self.isTeaching = isTeaching
        self.isCorrection = isCorrection
    }
}

// MARK: - Heuristic implementation

/// Improved regex/heuristic extractor. No network. No LLM. Still cheap, but
/// detects: questions, corrections, leading-pronoun anaphora candidates,
/// feeling words, and common teaching-shaped patterns ("X is Y", "X has Y").
public struct HeuristicTeachingExtractor: TeachingExtractor {

    public init() {}

    public func extract(from utterance: String) async throws -> TeachingExtraction {
        let trimmed = utterance.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        let topic = Topic.cheapExtract(from: trimmed)

        // Questions: trailing ? or leading question word
        let isQuestion = trimmed.hasSuffix("?")
            || lower.hasPrefix("what")
            || lower.hasPrefix("why")
            || lower.hasPrefix("how")
            || lower.hasPrefix("when")
            || lower.hasPrefix("where")
            || lower.hasPrefix("who")
            || lower.hasPrefix("is ")
            || lower.hasPrefix("are ")
            || lower.hasPrefix("do ")

        // Corrections: leading "no", "actually", "not X but Y"
        let isCorrection = lower.hasPrefix("no,")
            || lower.hasPrefix("no ")
            || lower.hasPrefix("actually")
            || lower.contains(" not ") && lower.contains(" but ")

        // Teaching-shaped patterns: "X is Y", "X has Y", "X does Y"
        let teachingPatterns = [" is ", " are ", " has ", " have ", " does ", " do ", " was ", " were "]
        let hasTeachingPattern = teachingPatterns.contains(where: { lower.contains($0) })

        let isTeaching = !isQuestion && !topic.subject.isEmpty && (hasTeachingPattern || isCorrection || trimmed.split(whereSeparator: { $0.isWhitespace }).count >= 3)

        return TeachingExtraction(topic: topic, isTeaching: isTeaching, isCorrection: isCorrection)
    }
}

// MARK: - LLM implementation

/// LLM-driven extractor. Uses the configured `LLMService` to ask for a
/// structured JSON extraction. Slower than the heuristic but much more
/// accurate on edge cases (mixed-grammar child speech, corrections,
/// emotional utterances). On parse failure, falls back to the heuristic.
public struct LLMTeachingExtractor: TeachingExtractor {

    public let llm: LLMService
    public let fallback = HeuristicTeachingExtractor()

    public init(llm: LLMService) {
        self.llm = llm
    }

    public func extract(from utterance: String) async throws -> TeachingExtraction {
        let prompt = """
You are an extraction tool for a children's-AI app. Read this child utterance and return a single JSON object — nothing else, no commentary, no markdown:

{
  "subject": "<the main thing the child is talking about, lowercase, one or two words; or empty if none>",
  "kind": "<one of: entity, event, feeling, concept, word, unknown>",
  "attributes": ["<short", "descriptors>"],
  "is_teaching": <true if the child is asserting a fact or correcting a previous claim, false for questions or exclamations>,
  "is_correction": <true if the child is correcting something — starts with 'no' or 'actually' or contains 'not X but Y'>
}

Utterance: "\(utterance)"
"""
        do {
            let raw = try await llm.reply(systemPrompt: prompt, userMessage: utterance)
            // Find the JSON object in the response (LLM may wrap it).
            guard let jsonRange = raw.range(of: #"\{[\s\S]*\}"#, options: .regularExpression) else {
                return try await fallback.extract(from: utterance)
            }
            let json = String(raw[jsonRange])
            guard let data = json.data(using: .utf8) else {
                return try await fallback.extract(from: utterance)
            }
            let parsed = try JSONDecoder().decode(LLMExtraction.self, from: data)
            let kind = Topic.Kind(rawValue: parsed.kind) ?? .unknown
            let topic = Topic(subject: parsed.subject, kind: kind, attributes: parsed.attributes ?? [])
            return TeachingExtraction(
                topic: topic,
                isTeaching: parsed.is_teaching,
                isCorrection: parsed.is_correction
            )
        } catch {
            return try await fallback.extract(from: utterance)
        }
    }

    private struct LLMExtraction: Decodable {
        let subject: String
        let kind: String
        let attributes: [String]?
        let is_teaching: Bool
        let is_correction: Bool
    }
}
