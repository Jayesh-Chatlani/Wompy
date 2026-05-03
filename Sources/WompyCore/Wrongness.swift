import Foundation

/// One specific instance of Wompy being charmingly wrong about a `Topic`.
/// Produced by `WrongnessEngine.confuse(about:graph:)`. Either rendered
/// directly into a Wompy turn, or passed to the LLM as a directive
/// ("be wrong about this in this specific way").
public struct Wrongness: Sendable, Hashable, Codable {
    /// What kind of wrong this is. Drives both the direct-render template AND
    /// the LLM directive. See `CharacterBible` and `WrongnessEngine`.
    public enum Kind: String, Sendable, Codable, CaseIterable {
        /// Mix two similar things together. ("A whale? Like a snail but bigger?")
        case conflation
        /// Take a metaphor literally. ("Your day was a rollercoaster? Were you scared?")
        case literalism
        /// Get philosophical inappropriately. ("But why does paper exist? Who decided?")
        case wonder
        /// Half-remember a prior fact, slightly off. ("Your dog has seven legs, right?")
        case drift
        /// Extrapolate one step too far. ("If cars need gas, do birds need gas?")
        case inference
        /// Misidentify what kind of thing something is. ("Tuesday is a feeling, right?")
        case category
    }

    public var kind: Kind
    public var topic: Topic
    /// Pre-rendered Wompy line. May be empty if the engine deferred rendering
    /// to the LLM and only produced a directive.
    public var renderedLine: String
    /// Directive string for the LLM, e.g. "Be confused via DRIFT about: Luna
    /// (dog). The user previously taught you 'four legs.' Get the leg count
    /// slightly wrong."
    public var llmDirective: String

    public init(kind: Kind, topic: Topic, renderedLine: String = "", llmDirective: String = "") {
        self.kind = kind
        self.topic = topic
        self.renderedLine = renderedLine
        self.llmDirective = llmDirective
    }
}
