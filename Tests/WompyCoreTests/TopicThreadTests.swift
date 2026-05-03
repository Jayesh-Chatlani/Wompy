import Testing
import Foundation
@testable import WompyCore

@Suite struct TopicThreadTests {

    @Test
    func entity_topic_becomes_active_subject() {
        var thread = TopicThread()
        let resolved = thread.resolve(
            rawUtterance: "I have a dog named Luna",
            extracted: Topic(subject: "luna", kind: .entity)
        )
        #expect(resolved.subject == "luna")
        #expect(thread.activeSubject == "luna")
    }

    @Test
    func pronoun_inherits_active_subject() {
        var thread = TopicThread()
        _ = thread.resolve(rawUtterance: "I have a dog Luna", extracted: Topic(subject: "luna", kind: .entity))
        let resolved = thread.resolve(
            rawUtterance: "she barks at squirrels",
            extracted: Topic(subject: "barks", kind: .entity)
        )
        #expect(resolved.subject == "luna", "'she' should resolve to the active subject 'luna', not 'barks'")
    }

    @Test
    func thread_fades_after_max_idle() {
        var thread = TopicThread(maxIdleTurns: 2)
        _ = thread.resolve(rawUtterance: "I have a dog Luna", extracted: Topic(subject: "luna", kind: .entity))
        // Two unrelated turns with no fresh entity
        _ = thread.resolve(rawUtterance: "I'm tired", extracted: Topic(subject: "", kind: .feeling))
        _ = thread.resolve(rawUtterance: "what time is it", extracted: Topic(subject: "", kind: .unknown))
        // Now a pronoun should NOT resolve — the thread has faded
        let resolved = thread.resolve(rawUtterance: "she barks", extracted: Topic(subject: "barks"))
        #expect(thread.activeSubject == nil, "thread should have faded after maxIdleTurns")
        #expect(resolved.subject == "barks")
    }

    @Test
    func clear_resets_thread() {
        var thread = TopicThread()
        _ = thread.resolve(rawUtterance: "I have a dog", extracted: Topic(subject: "dog", kind: .entity))
        thread.clear()
        #expect(thread.activeSubject == nil)
    }
}
