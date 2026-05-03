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
        try await reply(systemPrompt: systemPrompt, userMessage: userMessage, wrongness: nil)
    }

    public func reply(systemPrompt: String, userMessage: String, wrongness: Wrongness?) async throws -> String {
        // If the loop already chose a wrongness, use its rendered line so
        // the labeled kind matches the spoken kind. Otherwise compute one
        // ourselves from the cheap topic extract.
        if let w = wrongness, !w.renderedLine.isEmpty {
            return w.renderedLine
        }
        let topic = Topic.cheapExtract(from: userMessage)
        let g = graph ?? KnowledgeGraph()
        let computed = engine.confuse(about: topic, graph: g)
        if !computed.renderedLine.isEmpty {
            return computed.renderedLine
        }
        return "Hm. \(topic.subject). I don't know what to do with that. Tell me more?"
    }
}
