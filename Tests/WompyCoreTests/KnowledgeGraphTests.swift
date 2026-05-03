import Testing
import Foundation
@testable import WompyCore

@Suite struct KnowledgeGraphTests {

    @Test
    func recordTeaching_creates_a_node_at_low_confidence() {
        let g = KnowledgeGraph()
        let node = g.recordTeaching(subject: "luna", fact: "Luna has four legs")
        #expect(g.nodes.count == 1)
        #expect(node.confidence < 0.5)
        #expect(node.reinforcementCount == 1)
        #expect(node.isSettled == false)
    }

    @Test
    func recordTeaching_strengthens_existing_node_case_insensitively() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "Luna", fact: "Luna has four legs")
        g.recordTeaching(subject: "LUNA", fact: "Luna is a dog with four legs and brown fur")
        #expect(g.nodes.count == 1)
        let node = g.node(forSubject: "luna")!
        #expect(node.reinforcementCount == 2)
        #expect(node.confidence > 0.3)
    }

    @Test
    func node_settles_only_after_three_period_progression() {
        // Reinforcement alone is no longer enough — Maria's three-period
        // lesson requires the node to progress through Naming → Recognition
        // → Recall before it counts as truly settled. See ThreePeriodLessonTests
        // for the full coverage of the progression mechanics.
        let g = KnowledgeGraph()
        for _ in 0..<5 {
            g.recordTeaching(subject: "luna", fact: "Luna is a dog")
        }
        #expect(g.node(forSubject: "luna")?.isSettled == false,
                "reinforcement alone shouldn't settle a node")
        g.advanceLessonStage(forSubject: "luna")    // .recognition
        g.advanceLessonStage(forSubject: "luna")    // .recall
        #expect(g.node(forSubject: "luna")?.isSettled == true,
                "node should settle after recall-stage progression + reinforcement")
    }

    @Test
    func driftEligible_excludes_brand_new_and_overdrifted() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "freshone", fact: "x")
        // 1 reinforcement → not drift-eligible (need >= 2)
        #expect(g.driftEligible.isEmpty, "freshly-taught fact should not be drift-eligible")

        g.recordTeaching(subject: "freshone", fact: "x")
        #expect(g.driftEligible.count == 1)

        // Drift it 3 times → no longer eligible
        for _ in 0..<3 { g.recordDriftUsed(forSubject: "freshone") }
        #expect(g.driftEligible.isEmpty, "after 3 drifts should not be eligible")
    }

    @Test
    func recordTeaching_after_drift_decays_drift_count() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "luna", fact: "Luna has four legs")
        g.recordTeaching(subject: "luna", fact: "Luna has four legs")
        g.recordDriftUsed(forSubject: "luna")
        g.recordDriftUsed(forSubject: "luna")
        #expect(g.node(forSubject: "luna")?.driftCount == 2)
        // Re-teaching after drift should reduce driftCount (the correction
        // landed; we don't want to pile drifts on a freshly-corrected node)
        g.recordTeaching(subject: "luna", fact: "Luna has four legs and brown fur")
        #expect(g.node(forSubject: "luna")?.driftCount == 1)
    }

    @Test
    func wipeEverything_clears_all() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "a", fact: "1")
        g.recordTeaching(subject: "b", fact: "2")
        g.recordMemo("a small note")
        g.wipeEverything()
        #expect(g.nodes.isEmpty)
        #expect(g.memos.isEmpty)
    }

    @Test
    func persistence_round_trip_preserves_everything() throws {
        let tmp = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("wompy_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tmp) }

        let p1 = Persistence(url: tmp)
        let g1 = KnowledgeGraph(persistence: p1)
        g1.recordTeaching(subject: "luna", fact: "Luna has four legs")
        g1.recordTeaching(subject: "luna", fact: "Luna has four legs and brown fur")
        g1.recordMemo("user laughed at the duck-dolphin bit")

        let p2 = Persistence(url: tmp)
        let g2 = try KnowledgeGraph.loaded(from: p2)
        #expect(g2.nodes.count == 1)
        #expect(g2.node(forSubject: "luna")?.reinforcementCount == 2)
        #expect(g2.memos.count == 1)
    }
}
