import Foundation

/// Stub for the on-device LLM path Wompy will use in the iOS app shell.
/// Conforms to `LLMService` so the conversation loop can use it identically;
/// the actual MLX integration happens in the iOS app target where MLX-swift-lm
/// is a real dependency.
///
/// **Why a stub here:** keeping `WompyCore` Foundation-only means the engine
/// runs everywhere (CLI, macOS app, Linux server, iOS app). MLX has heavy
/// platform requirements (Apple Silicon, ~6GB RAM for usable models). We
/// expose the interface here so iOS app code can drop in a real implementation
/// without changing the engine.
///
/// ## Implementation guide for the iOS shell
///
/// In your iOS app target (NOT `WompyCore`):
///
/// ```swift
/// import MLXLMCommon
/// import MLXLLM
///
/// public final class MLXLLMServiceImpl: LLMService {
///     let modelContainer: ModelContainer  // pre-loaded by app
///     public init(modelContainer: ModelContainer) { self.modelContainer = modelContainer }
///
///     public func reply(systemPrompt: String, userMessage: String) async throws -> String {
///         try await modelContainer.perform { context in
///             let messages: [Chat.Message] = [
///                 .system(systemPrompt),
///                 .user(userMessage)
///             ]
///             let userInput = UserInput(chat: messages)
///             let lm = try await context.processor.prepare(input: userInput)
///             // Tune these per-device — Wompy is short, so cap tokens low
///             let parameters = GenerateParameters(
///                 maxTokens: 120,
///                 temperature: 0.85
///             )
///             var output = ""
///             for await chunk in try MLXLMCommon.generate(input: lm, parameters: parameters, context: context) {
///                 output += chunk.chunk ?? ""
///             }
///             return output.trimmingCharacters(in: .whitespacesAndNewlines)
///         }
///     }
/// }
/// ```
///
/// **Recommended models for Wompy on iPhone:**
/// - iPhone 14+ (6GB RAM): Qwen3-4B-Instruct (~2.5GB on disk)
/// - iPhone 13/12 (4GB RAM): Qwen3-1.7B-Instruct or Apple Foundation
///   Models on-device for iOS 26+
/// - iPad Pro M-series (16GB+): Qwen3-8B for richer voice
///
/// Wompy's prompt is short (1-3 sentences out) and the system prompt is
/// stable, so KV-cache reuse across turns is the single biggest perf win.
public final class MLXOnDeviceLLMService: LLMService {

    /// Configuration carried by the stub so a downstream impl knows what
    /// the app intended.
    public struct Configuration: Sendable {
        public var modelRepoId: String
        public var maxTokens: Int
        public var temperature: Double

        public init(modelRepoId: String = "mlx-community/Qwen3-4B-Instruct-4bit",
                    maxTokens: Int = 120,
                    temperature: Double = 0.85) {
            self.modelRepoId = modelRepoId
            self.maxTokens = maxTokens
            self.temperature = temperature
        }

        public static let `default` = Configuration()
    }

    public let configuration: Configuration

    public init(configuration: Configuration = .default) {
        self.configuration = configuration
    }

    /// Stub implementation — throws so callers know to wire a real impl
    /// before shipping. The CLI never picks this; only the iOS app does.
    public func reply(systemPrompt: String, userMessage: String) async throws -> String {
        throw LLMServiceError.decodingFailed(
            "MLXOnDeviceLLMService is a stub. Implement in the iOS app target — see the docs in this file."
        )
    }
}
