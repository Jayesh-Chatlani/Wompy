import Testing
import Foundation
@testable import WompyCore

@Suite struct ConversationLoopTests {

    @Test
    func opener_fires_morning_wonder_on_empty_transcript() async {
        let graph = KnowledgeGraph()
        let loop = ConversationLoop(llm: MockLLMService(graph: graph), graph: graph)
        let opener = loop.opener()
        #expect(opener != nil)
        #expect(opener?.text.hasPrefix("Hi") == true, "opener should greet")
        #expect(opener?.text.contains("?") == true, "opener should be a question")
    }

    @Test
    func declarative_child_utterance_records_teaching() async throws {
        let graph = KnowledgeGraph()
        let loop = ConversationLoop(llm: MockLLMService(graph: graph), graph: graph)
        _ = loop.opener()
        _ = try await loop.respond(to: "I have a dog named Luna")
        let recordedSubjects: Set<String> = Set(graph.nodes.map(\.subject))
        let expectedAnyOf: Set<String> = ["have", "dog", "luna", "named"]
        let intersection = recordedSubjects.intersection(expectedAnyOf)
        #expect(!intersection.isEmpty, "declarative utterance should record at least one teaching subject; got \(recordedSubjects)")
    }

    @Test
    func wompy_always_replies_even_with_failing_llm() async throws {
        // A failing LLM should not silence Wompy — engine must fall back to template.
        struct FailingLLM: LLMService {
            func reply(systemPrompt: String, userMessage: String) async throws -> String {
                throw LLMServiceError.empty
            }
        }
        let graph = KnowledgeGraph()
        let loop = ConversationLoop(llm: FailingLLM(), graph: graph)
        _ = loop.opener()
        let reply = try await loop.respond(to: "I have a dog")
        #expect(!reply.text.isEmpty, "Wompy must always say something, even on LLM failure")
    }
}
