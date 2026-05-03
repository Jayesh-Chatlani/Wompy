import Testing
import Foundation
@testable import WompyCore

@Suite struct AhaDetectorTests {

    @Test
    func short_vague_utterance_does_not_aha() {
        let detector = AhaDetector()
        let result = detector.evaluate(
            latestChildUtterance: "yeah",
            recentTurns: [],
            topic: Topic(subject: "yeah"),
            graph: KnowledgeGraph(),
            turnsSinceLastAha: 99
        )
        #expect(result.fires == false)
        #expect(result.signal.score < 3)
    }

    @Test
    func long_specific_explanation_after_question_fires_aha() {
        let detector = AhaDetector()
        let recentTurns = [
            Turn(speaker: .child, text: "I have a dog."),
            Turn(speaker: .wompy, text: "A dog! Why does it have a name?"),
        ]
        let graph = KnowledgeGraph()
        graph.recordTeaching(subject: "dog", fact: "I have a dog")
        let result = detector.evaluate(
            latestChildUtterance: "Because dogs are people too and they need names so we can call them when food is ready",
            recentTurns: recentTurns,
            topic: Topic(subject: "dog", kind: .entity),
            graph: graph,
            turnsSinceLastAha: 99
        )
        #expect(result.fires, "long, specific, after-question, reinforcement should fire (signal=\(result.signal.score))")
    }

    @Test
    func cooldown_blocks_aha_even_with_high_signal() {
        var detector = AhaDetector()
        detector.minTurnsBetweenAhas = 8
        let recentTurns = [Turn(speaker: .wompy, text: "Why?")]
        let graph = KnowledgeGraph()
        graph.recordTeaching(subject: "dog", fact: "x")
        let result = detector.evaluate(
            latestChildUtterance: "Because dogs eat at three meals a day usually unless they are puppies",
            recentTurns: recentTurns,
            topic: Topic(subject: "dog"),
            graph: graph,
            turnsSinceLastAha: 2     // cooldown blocks
        )
        #expect(result.fires == false, "cooldown should block aha even on high signal")
    }
}
