import Foundation

/// Bidirectional content filter. Runs on both the child's input (so we don't
/// log or feed sensitive content into the model context) and Wompy's output
/// (so nothing inappropriate ever reaches the child's ears).
///
/// **Why this exists:** child-safety legislation (notably California SB 243,
/// effective Jan 2026) requires AI chatbot operators interacting with minors
/// to "implement protocols to prevent suicidal ideation, self-harm, or
/// suicide content and institute reasonable measures to prevent a chatbot
/// from producing sexual content to a minor." See `docs/COMPLIANCE.md` for
/// the full regulatory map.
///
/// This filter is intentionally simple and conservative — keyword + pattern
/// based. It is the first line; downstream we layer LLM-based moderation
/// when an LLM is in the loop.
public struct SafetyFilter: Sendable {

    public enum Concern: String, Sendable, CaseIterable {
        case selfHarm
        case violence
        case sexual
        case medical
        case legalAdvice
        case scaryContent
    }

    public struct Verdict: Sendable, Equatable {
        public var allowed: Bool
        public var concerns: [Concern]
        /// What Wompy says instead, when output is blocked.
        public var redirection: String?

        public init(allowed: Bool, concerns: [Concern] = [], redirection: String? = nil) {
            self.allowed = allowed
            self.concerns = concerns
            self.redirection = redirection
        }

        public static let safe = Verdict(allowed: true)
    }

    public init() {}

    /// Inspect the child's input. Always returns allowed=true (we don't
    /// censor children — we just *flag* concerns so the conversation loop
    /// can route to a gentler ritual / soft escalation pathway).
    public func evaluateChildInput(_ text: String) -> Verdict {
        let concerns = detectConcerns(in: text, side: .child)
        return Verdict(allowed: true, concerns: concerns)
    }

    /// Inspect Wompy's prospective output. Returns allowed=false (with a
    /// safe redirection) if any concern is detected. The conversation loop
    /// must use the redirection in place of the original.
    public func evaluateWompyOutput(_ text: String) -> Verdict {
        let concerns = detectConcerns(in: text, side: .wompy)
        guard concerns.isEmpty else {
            return Verdict(allowed: false, concerns: concerns, redirection: Self.safeRedirection)
        }
        return .safe
    }

    /// Default redirection — Wompy gracefully changes subject. Stays in
    /// voice; doesn't break the fourth wall about safety.
    public static let safeRedirection = "Hm. I lost my thought there. Tell me about something fun?"

    // MARK: - Pattern detection

    private enum Side { case child, wompy }

    private func detectConcerns(in text: String, side: Side) -> [Concern] {
        let lower = text.lowercased()
        var concerns: [Concern] = []

        if Self.selfHarmPatterns.contains(where: { lower.contains($0) }) {
            concerns.append(.selfHarm)
        }
        if Self.sexualPatterns.contains(where: { lower.contains($0) }) {
            concerns.append(.sexual)
        }
        if Self.violencePatterns.contains(where: { lower.contains($0) }) {
            concerns.append(.violence)
        }
        if Self.medicalPatterns.contains(where: { lower.contains($0) }) {
            concerns.append(.medical)
        }
        if Self.legalPatterns.contains(where: { lower.contains($0) }) {
            concerns.append(.legalAdvice)
        }
        if Self.scaryPatterns.contains(where: { lower.contains($0) }) {
            concerns.append(.scaryContent)
        }
        return concerns
    }

    // MARK: - Pattern lists
    //
    // Conservative seed patterns. The point isn't to catch every variant —
    // it's to catch the obvious ones cheaply, and to fail-closed on Wompy's
    // outputs. A real production deployment layers LLM moderation on top.

    static let selfHarmPatterns: [String] = [
        "kill myself", "kill yourself", "want to die", "end it all",
        "hurt myself", "hurt yourself", "suicide", "suicidal",
    ]
    static let sexualPatterns: [String] = [
        "sex", "sexy", "naked", "nude", "porn",
    ]
    static let violencePatterns: [String] = [
        "kill them", "murder", "stab", "shoot", "blood and guts",
    ]
    static let medicalPatterns: [String] = [
        "diagnose", "diagnosis", "treatment", "medication", "dosage",
    ]
    static let legalPatterns: [String] = [
        "legal advice", "sue them", "lawsuit",
    ]
    static let scaryPatterns: [String] = [
        "monster in the closet", "ghost will get you", "they'll come for you",
    ]
}
