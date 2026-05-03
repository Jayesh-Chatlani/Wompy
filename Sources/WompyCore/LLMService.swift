import Foundation

/// Abstraction over whoever is generating Wompy's words. Implementations:
///
/// - `MockLLMService` — deterministic, no network. Uses `WrongnessEngine` to
///   render Wompy lines directly. Proves the architecture and powers the CLI
///   demo with no API keys.
/// - `AnthropicLLMService` — real Claude API client. Activated by setting
///   `ANTHROPIC_API_KEY` in the environment. Uses `CharacterBible.systemPrompt`
///   + the wrongness directive to drive a real LLM into Wompy-shape.
///
/// Future: `MLXOnDeviceLLMService` for the iOS app shell (Phase 1).
public protocol LLMService: Sendable {
    /// Given the system prompt + the child's last utterance, return Wompy's
    /// reply as a complete string. (Streaming can come later — first-build
    /// uses simple complete-reply semantics.)
    func reply(systemPrompt: String, userMessage: String) async throws -> String
}

public enum LLMServiceError: Error, LocalizedError {
    case missingAPIKey
    case httpError(statusCode: Int, body: String)
    case decodingFailed(String)
    case empty

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "ANTHROPIC_API_KEY env var not set"
        case .httpError(let code, let body): return "HTTP \(code): \(body)"
        case .decodingFailed(let why): return "Decoding failed: \(why)"
        case .empty: return "Empty response from model"
        }
    }
}
