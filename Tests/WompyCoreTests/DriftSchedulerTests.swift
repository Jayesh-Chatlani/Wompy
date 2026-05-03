import Testing
import Foundation
@testable import WompyCore

@Suite struct DriftSchedulerTests {

    @Test
    func empty_graph_never_drifts() {
        let scheduler = DriftScheduler()
        let result: KnowledgeNode? = scheduler.shouldDrift(graph: KnowledgeGraph(), turnsSinceLastDrift: 99, currentTopicSubject: nil)
        #expect(result == nil)
    }

    @Test
    func cooldown_blocks_drift_even_with_eligible_facts() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "luna", fact: "Luna has four legs")
        g.recordTeaching(subject: "luna", fact: "Luna has four legs")
        var scheduler = DriftScheduler()
        scheduler.minTurnsBetweenDrifts = 4
        let result: KnowledgeNode? = scheduler.shouldDrift(graph: g, turnsSinceLastDrift: 2, currentTopicSubject: nil)
        #expect(result == nil)
    }

    @Test
    func eligible_fact_drifts_after_cooldown() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "luna", fact: "x")
        g.recordTeaching(subject: "luna", fact: "y")   // 2 reinforcements → eligible
        let scheduler = DriftScheduler()
        let node = scheduler.shouldDrift(graph: g, turnsSinceLastDrift: 99, currentTopicSubject: nil)
        #expect(node?.subject == "luna")
    }

    @Test
    func current_topic_match_wins_over_other_eligible() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "luna", fact: "x")
        g.recordTeaching(subject: "luna", fact: "y")
        g.recordTeaching(subject: "monday", fact: "is hard")
        g.recordTeaching(subject: "monday", fact: "is hard again")
        // Force monday to be checked first by drift count: both eligible, sort by driftCount asc → tie
        let scheduler = DriftScheduler()
        let node = scheduler.shouldDrift(graph: g, turnsSinceLastDrift: 99, currentTopicSubject: "monday")
        #expect(node?.subject == "monday", "current topic match should win the pick")
    }
}
