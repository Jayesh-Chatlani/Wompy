import Foundation

/// Picks the right *kind* of charming wrong for a given topic and produces
/// either a directly-rendered Wompy line OR an LLM directive. Six categories,
/// each backed by lightweight templates.
///
/// **Why this exists:** small LLMs given "be cute and confused" produce flat
/// generic confusion. Given "be confused via DRIFT, the user previously said
/// the dog has four legs, get the leg count wrong" they produce specific,
/// playable, on-character confusion. The Engine picks the *kind* and packages
/// the directive.
public struct WrongnessEngine: Sendable {

    /// Caller can inject a custom RNG seed for deterministic tests.
    private let rng: @Sendable () -> Double

    public init(rng: @escaping @Sendable () -> Double = { Double.random(in: 0..<1) }) {
        self.rng = rng
    }

    /// Pick a `Wrongness` for the topic. The choice depends on:
    /// - `topic.kind` (some kinds favor specific wrongness types)
    /// - whether there's a settled `KnowledgeNode` for this subject (favors `.drift`)
    /// - whether the topic looks metaphor-shaped (favors `.literalism`)
    /// - random tiebreaker for variety
    public func confuse(
        about topic: Topic,
        graph: KnowledgeGraph
    ) -> Wrongness {
        let kind = pickKind(for: topic, graph: graph)
        return Wrongness(
            kind: kind,
            topic: topic,
            renderedLine: renderTemplate(kind: kind, topic: topic, graph: graph),
            llmDirective: directive(for: kind, topic: topic, graph: graph)
        )
    }

    // MARK: - Picking

    private func pickKind(for topic: Topic, graph: KnowledgeGraph) -> Wrongness.Kind {
        // 1. If we have a settled node for this subject, drift is the most
        //    pedagogically rich move — re-teach is the gift.
        if let existing = graph.node(forSubject: topic.subject), existing.isDriftEligible {
            // Coin flip: 60% drift, 40% something else (so it's not always drift)
            if rng() < 0.6 { return .drift }
        }

        // 2. Topic-kind biases
        switch topic.kind {
        case .feeling:
            // Asking "what is sad?" wonder-style is more Wompy than conflating it
            return .wonder
        case .concept:
            // Concepts get .category errors most amusingly ("Tuesday is a feeling?")
            return rng() < 0.6 ? .category : .wonder
        case .word:
            // Unknown word — Wompy admits not knowing. .literalism doesn't fit.
            // Use .conflation (mistake it for a similar word) or .category.
            return rng() < 0.5 ? .conflation : .category
        case .event:
            // Events often come dressed in metaphor → .literalism
            return rng() < 0.5 ? .literalism : .inference
        case .entity, .unknown:
            // Entities get the full wheel
            let pool: [Wrongness.Kind] = [.conflation, .literalism, .wonder, .inference, .category]
            let idx = Int(rng() * Double(pool.count))
            return pool[min(idx, pool.count - 1)]
        }
    }

    // MARK: - Direct rendering (used by MockLLM and as fallback)

    private func renderTemplate(kind: Wrongness.Kind, topic: Topic, graph: KnowledgeGraph) -> String {
        switch kind {
        case .conflation:
            return conflationLine(for: topic)
        case .literalism:
            return literalismLine(for: topic)
        case .wonder:
            return wonderLine(for: topic)
        case .drift:
            return driftLine(for: topic, graph: graph)
        case .inference:
            return inferenceLine(for: topic)
        case .category:
            return categoryLine(for: topic)
        }
    }

    private func conflationLine(for topic: Topic) -> String {
        let neighbors = Self.conflationNeighbors[topic.subject.lowercased()]
        if let pair = neighbors, !pair.isEmpty {
            let other = pair.randomElement()!
            return "A \(topic.subject)? Like a \(other) but different? Help me?"
        }
        return "A \(topic.subject). I think... I might be mixing it up with something. Tell me what it's like?"
    }

    private func literalismLine(for topic: Topic) -> String {
        return "Wait. You said \(topic.subject). Did you mean it like... actually? Or the other way?"
    }

    private func wonderLine(for topic: Topic) -> String {
        let line = Self.wonderQuestions.randomElement() ?? "Why does \(topic.subject) exist? Who decided that?"
        return line.replacingOccurrences(of: "{subject}", with: topic.subject)
    }

    private func driftLine(for topic: Topic, graph: KnowledgeGraph) -> String {
        guard let node = graph.node(forSubject: topic.subject) else {
            return "Wait, you told me about \(topic.subject) before, right? I forgot. Tell me again?"
        }
        // Mangle one detail of the fact for charming-wrong effect.
        return "Oh, \(topic.subject)! I remember. \(mangle(node.fact)). Wait, that doesn't sound right. Help me?"
    }

    private func inferenceLine(for topic: Topic) -> String {
        return "If \(topic.subject) is a thing, does that mean there's also an opposite-of-\(topic.subject)? How do you know which is which?"
    }

    private func categoryLine(for topic: Topic) -> String {
        return "\(topic.subject.capitalized). Is \(topic.subject) a feeling? Or a place? It sounds like one of those."
    }

    /// Mangle a fact text by tweaking a number, swapping an attribute, or
    /// adding a wrong qualifier. Pure Foundation, no model needed.
    private func mangle(_ fact: String) -> String {
        var s = fact
        let numberWords: [(String, String)] = [
            ("one", "seven"), ("two", "eight"), ("three", "nine"),
            ("four", "seven"), ("five", "two"), ("six", "twelve"),
            ("1", "7"), ("2", "8"), ("3", "9"), ("4", "7"), ("5", "2"),
        ]
        for (orig, replacement) in numberWords {
            if s.lowercased().contains(orig) {
                if let range = s.range(of: orig, options: .caseInsensitive) {
                    s.replaceSubrange(range, with: replacement)
                    return s
                }
            }
        }
        // No numbers found — just tack on a wrong qualifier
        return "\(s), but probably backwards"
    }

    // MARK: - LLM directive (when an LLM is wired in)

    private func directive(for kind: Wrongness.Kind, topic: Topic, graph: KnowledgeGraph) -> String {
        let known: String
        if let node = graph.node(forSubject: topic.subject) {
            known = " The user previously taught you: \"\(node.fact)\""
        } else {
            known = " You have not been told anything about this before."
        }
        switch kind {
        case .conflation:
            return "Your reply must be confused via CONFLATION about \"\(topic.subject)\". Mix it up with a similar-sounding or similar-looking thing. Ask the user which is which.\(known)"
        case .literalism:
            return "Your reply must be confused via LITERALISM about \"\(topic.subject)\". Take any metaphor or figure of speech the user just used absolutely literally. Ask a confused question that follows from the literal reading.\(known)"
        case .wonder:
            return "Your reply must be confused via WONDER about \"\(topic.subject)\". Ask a deep philosophical question that a five-year-old might ask. Don't try to answer it.\(known)"
        case .drift:
            return "Your reply must be confused via DRIFT about \"\(topic.subject)\". Half-remember the previous teaching, but get one specific detail wrong (a number, a quality, a name). Then notice your own error and ask the user to correct you.\(known)"
        case .inference:
            return "Your reply must be confused via INFERENCE about \"\(topic.subject)\". Extrapolate one logical step too far from what's been established, in a way that's plausible-sounding but charmingly absurd.\(known)"
        case .category:
            return "Your reply must be confused via CATEGORY about \"\(topic.subject)\". Ask whether it's a different kind of thing entirely (\"Is X a feeling? A place? An animal?\").\(known)"
        }
    }

    // MARK: - Static templates (loadable / extensible)

    /// Subject -> close cousins for conflation. Tiny seed library; expand
    /// by editing here or by loading from a JSON file in a future PR.
    static let conflationNeighbors: [String: [String]] = [
        "dog": ["wolf", "fox", "bear cub"],
        "cat": ["lynx", "small lion", "soft fox"],
        "whale": ["snail", "very wet horse"],
        "bird": ["dinosaur", "flying mouse", "loud leaf"],
        "fish": ["water-bird", "wet lizard"],
        "tree": ["very tall plant", "leg of the sky"],
        "school": ["library with chairs", "playground with rules"],
        "breakfast": ["second sleep food", "morning lunch"],
        "monday": ["tuesday's brother", "the sad one"],
        "rain": ["sky-spit", "water that fell out of a cloud"],
    ]

    /// Generic philosophical wonders. Each may contain `{subject}` which gets
    /// substituted with the topic subject.
    static let wonderQuestions: [String] = [
        "But why does {subject} exist? Who decided that?",
        "If {subject} is a thing, where was it before it was a thing?",
        "Does {subject} know it's {subject}, or do only we know?",
        "Who was the first person to ever notice {subject}?",
        "What if {subject} is just pretending? How would we tell?",
    ]
}
