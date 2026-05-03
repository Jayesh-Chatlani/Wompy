import Foundation

/// Real-LLM implementation of `LLMService` backed by Anthropic's Claude API.
/// Activated when `ANTHROPIC_API_KEY` is present in the environment.
///
/// **Default model:** `claude-haiku-4-5-20251001` — fast, cheap, on-character
/// for short replies. Override with `WOMPY_MODEL` env var if you want to
/// experiment with Sonnet/Opus.
public final class AnthropicLLMService: LLMService {

    public let apiKey: String
    public let model: String
    public let baseURL: URL
    public let urlSession: URLSession

    /// Init with API key from env. Throws if not configured.
    public init(
        apiKey: String? = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"],
        model: String? = ProcessInfo.processInfo.environment["WOMPY_MODEL"],
        baseURL: URL = URL(string: "https://api.anthropic.com")!,
        urlSession: URLSession = .shared
    ) throws {
        guard let apiKey, !apiKey.isEmpty else {
            throw LLMServiceError.missingAPIKey
        }
        self.apiKey = apiKey
        self.model = model ?? "claude-haiku-4-5-20251001"
        self.baseURL = baseURL
        self.urlSession = urlSession
    }

    public func reply(systemPrompt: String, userMessage: String) async throws -> String {
        var req = URLRequest(url: baseURL.appendingPathComponent("v1/messages"))
        req.httpMethod = "POST"
        req.addValue("application/json", forHTTPHeaderField: "content-type")
        req.addValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.addValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 200,             // Wompy is short by design
            "temperature": 0.9,            // characterful, not robotic
            "system": systemPrompt,
            "messages": [
                ["role": "user", "content": userMessage]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await urlSession.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw LLMServiceError.decodingFailed("non-HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw LLMServiceError.httpError(
                statusCode: http.statusCode,
                body: String(data: data, encoding: .utf8) ?? ""
            )
        }
        return try Self.extractText(from: data)
    }

    /// Parses Anthropic's response JSON into Wompy's reply text.
    /// Response shape: `{ content: [{ type: "text", text: "..." }, ...], ... }`
    static func extractText(from data: Data) throws -> String {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]] else {
            throw LLMServiceError.decodingFailed("missing content array")
        }
        let text = content.compactMap { block -> String? in
            guard (block["type"] as? String) == "text" else { return nil }
            return block["text"] as? String
        }.joined()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LLMServiceError.empty }
        return trimmed
    }
}
