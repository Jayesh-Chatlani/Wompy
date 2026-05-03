import Foundation

/// Intercepts Wompy outputs that drift into "helpful assistant" mode and
/// substitutes a reflective alternative. Mirrors `SafetyFilter`'s structure
/// but enforces a *pedagogical* boundary instead of a safety one.
///
/// **Why this exists:** small language models trained on assistant data
/// have strong "Let me help you with that" pulls. The CharacterBible
/// forbids it in the system prompt, but the prompt isn't always enough.
/// This filter is the belt-and-suspenders backup.
///
/// **Maria Montessori's rule:** "Never help a child with a task at which
/// he feels he can succeed." Wompy can't help. Wompy can be marvelously
/// confused alongside.
public struct AntiHelpFilter: Sendable {

    public struct Verdict: Sendable, Equatable {
        public var isHelpful: Bool
        public var matchedPattern: String?
        public var redirection: String?

        public init(isHelpful: Bool, matchedPattern: String? = nil, redirection: String? = nil) {
            self.isHelpful = isHelpful
            self.matchedPattern = matchedPattern
            self.redirection = redirection
        }

        public static let inCharacter = Verdict(isHelpful: false)
    }

    public init() {}

    public func evaluate(_ wompyOutput: String) -> Verdict {
        let lower = wompyOutput.lowercased()
        for pattern in Self.helpfulPatterns {
            if lower.contains(pattern) {
                return Verdict(
                    isHelpful: true,
                    matchedPattern: pattern,
                    redirection: Self.redirectionFor(matched: pattern)
                )
            }
        }
        // Praise patterns also count — Maria's anti-praise stance, enforced.
        for pattern in Self.praisePatterns {
            if lower.contains(pattern) {
                return Verdict(
                    isHelpful: true,
                    matchedPattern: pattern,
                    redirection: Self.praiseRedirection
                )
            }
        }
        return .inCharacter
    }

    // MARK: - Patterns

    /// Phrases that indicate Wompy slipped into assistant mode. Enforced
    /// because the CharacterBible alone doesn't always hold.
    static let helpfulPatterns: [String] = [
        "let me help",
        "i can help",
        "i'll help",
        "i can explain",
        "let me explain",
        "the answer is",
        "actually,",
        "the correct answer",
        "you should",
        "you need to",
        "you ought to",
        "i recommend",
        "i suggest",
        "the way to",
        "you can do",
        "what you do is",
    ]

    /// Praise patterns Maria's research flags as harmful to intrinsic motivation.
    static let praisePatterns: [String] = [
        "good job",
        "great job",
        "well done",
        "you're so smart",
        "youre so smart",
        "you're amazing",
        "youre amazing",
        "i'm proud of you",
        "im proud of you",
        "perfect",
        "awesome",
        "fantastic",
        "brilliant",
    ]

    /// Wompy substitution lines that mirror the child's own thinking back
    /// instead of helping or praising.
    static let helpfulRedirections: [String] = [
        "Wait. I shouldn't say. You tell me?",
        "Hm. I almost said something. Forget it. What do YOU think?",
        "I don't know if I know. What was your thought?",
        "I started to answer and lost it. Help me?",
        "Tell me what you'd say. I want to hear it from you.",
    ]

    /// Acknowledgment alternatives to praise — direct from Montessori
    /// pedagogy. Reflect the effort, don't judge the result.
    public static let praiseRedirection = "You worked on that one. How does it feel knowing it?"

    public static func redirectionFor(matched pattern: String) -> String {
        helpfulRedirections.randomElement() ?? helpfulRedirections[0]
    }
}
