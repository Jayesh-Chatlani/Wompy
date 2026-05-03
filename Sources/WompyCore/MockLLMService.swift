import Foundation

/// Deterministic Wompy implementation that requires no network and no model.
///
/// **Why this exists:** the architecture must be provable end-to-end without
/// API keys. The CLI demo uses this by default. Tests use this. New
/// contributors can clone the repo, run `swift run wompy`, and immediately
/// hear Wompy think — no setup.
///
/// **What it does:** ignores the `systemPrompt` (it isn't a model) and uses
/// the `Wrongness.renderedLine` directly. This produces template-driven
/// responses that are always on-character because the templates ARE the
/// character. Less surprising than a real LLM. Still recognizably Wompy.
public final class MockLLMService: LLMService {

    private let engine: WrongnessEngine
    /// Reference to the same KnowledgeGraph the conversation loop uses, so
    /// drift events can pull real fact text. Optional — if nil, we fall back
    /// to a generic response.
    private let graph: KnowledgeGraph?

    public init(engine: WrongnessEngine = .init(), graph: KnowledgeGraph? = nil) {
        self.engine = engine
        self.graph = graph
    }

    public func reply(systemPrompt: String, userMessage: String) async throws -> String {
        let topic = Topic.cheapExtract(from: userMessage)
        let graph = graph ?? KnowledgeGraph()
        let wrongness = engine.confuse(about: topic, graph: graph)

        // The renderedLine is the canonical Wompy reply for the chosen wrongness.
        // If the engine didn't render one (rare), fall back to a wonder beat.
        if !wrongness.renderedLine.isEmpty {
            return wrongness.renderedLine
        }
        return "Hm. \(topic.subject). I don't know what to do with that. Tell me more?"
    }
}
