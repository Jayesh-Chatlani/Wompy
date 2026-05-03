import Testing
import Foundation
@testable import WompyCore

@Suite struct MLXOnDeviceLLMServiceStubTests {

    @Test
    func default_configuration_uses_recommended_qwen3_4b() {
        let cfg = MLXOnDeviceLLMService.Configuration.default
        #expect(cfg.modelRepoId.contains("Qwen3-4B"))
        #expect(cfg.maxTokens > 0)
        #expect(cfg.temperature > 0)
    }

    @Test
    func stub_throws_until_real_impl_is_wired() async {
        let s = MLXOnDeviceLLMService()
        do {
            _ = try await s.reply(systemPrompt: "x", userMessage: "y")
            #expect(Bool(false), "stub should throw")
        } catch {
            // expected — the stub deliberately throws to signal "wire me"
            #expect(error.localizedDescription.contains("stub") == true)
        }
    }
}
