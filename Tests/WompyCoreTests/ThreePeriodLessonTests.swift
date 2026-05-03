import Testing
import Foundation
@testable import WompyCore

@Suite struct ThreePeriodLessonTests {

    @Test
    func lesson_stage_progression_advances_one_step() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "luna", fact: "Luna has four legs")
        #expect(g.node(forSubject: "luna")?.lessonStage == .naming)

        g.advanceLessonStage(forSubject: "luna")
        #expect(g.node(forSubject: "luna")?.lessonStage == .recognition)

        g.advanceLessonStage(forSubject: "luna")
        #expect(g.node(forSubject: "luna")?.lessonStage == .recall)
    }

    @Test
    func recall_is_terminal_no_further_advancement() {
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "x", fact: "y")
        g.advanceLessonStage(forSubject: "x")
        g.advanceLessonStage(forSubject: "x")
        g.advanceLessonStage(forSubject: "x")  // still .recall
        g.advanceLessonStage(forSubject: "x")  // no-op
        #expect(g.node(forSubject: "x")?.lessonStage == .recall)
    }

    @Test
    func node_only_settled_at_recall_with_enough_reinforcement() {
        let g = KnowledgeGraph()
        for _ in 0..<5 { g.recordTeaching(subject: "x", fact: "x") }
        // Lots of reinforcement but still at .naming → not settled
        #expect(g.node(forSubject: "x")?.isSettled == false)

        g.advanceLessonStage(forSubject: "x")  // .recognition
        #expect(g.node(forSubject: "x")?.isSettled == false)

        g.advanceLessonStage(forSubject: "x")  // .recall
        #expect(g.node(forSubject: "x")?.isSettled == true, "recall + reinforcement should settle")
    }

    @Test
    func scheduler_respects_min_turns_between_lessons() {
        let scheduler = LessonScheduler()
        let g = KnowledgeGraph()
        g.recordTeaching(subject: "x", fact: "y with four")
        // Below cooldown → no lesson regardless of state
        let result = scheduler.nextLessonNode(graph: g, turnsSinceLastLesson: 1, now: .now)
        #expect(result == nil)
    }

    @Test
    func scheduler_promotes_recall_over_recognition() {
        // Force rng to always pick (rng < 0.6)
        let scheduler = LessonScheduler(rng: { 0.1 })
        let g = KnowledgeGraph()

        // One node ready for recognition (just taught >60s ago)
        g.recordTeaching(subject: "fresh", fact: "freshfact")
        g._testBackdate(subject: "fresh", by: 120)

        // One node ready for recall (already at .recognition >120s ago)
        g.recordTeaching(subject: "recallable", fact: "recallfact")
        g.advanceLessonStage(forSubject: "recallable")
        g._testBackdate(subject: "recallable", by: 200)

        let result = scheduler.nextLessonNode(graph: g, turnsSinceLastLesson: 99, now: .now)
        #expect(result?.attempting == .recall, "should pick recall over recognition when both are ready")
        #expect(result?.node.subject == "recallable")
    }
}
