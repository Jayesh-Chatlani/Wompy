import Testing
import Foundation
@testable import WompyCore

@Suite struct ChildPortraitTests {

    @Test
    func empty_portrait_has_no_signal() {
        #expect(ChildPortrait.empty.hasEnoughSignal == false)
    }

    @Test
    func builder_observes_child_turns_only() {
        let g = KnowledgeGraph()
        let b = ChildPortraitBuilder()
        b.observe(turn: Turn(speaker: .wompy, text: "Hi"), graph: g)
        b.observe(turn: Turn(speaker: .system, text: "Ritual"), graph: g)
        #expect(b.portrait.totalChildTurns == 0, "wompy + system turns should not count")
        b.observe(turn: Turn(speaker: .child, text: "I have a dog"), graph: g)
        #expect(b.portrait.totalChildTurns == 1)
    }

    @Test
    func interests_show_after_threshold_reinforcements() {
        let g = KnowledgeGraph()
        let b = ChildPortraitBuilder()
        // Reinforce one subject above the interest threshold
        for _ in 0..<ChildPortrait.interestThreshold {
            g.recordTeaching(subject: "dog", fact: "Luna is a dog")
        }
        b.observe(turn: Turn(speaker: .child, text: "Luna is a dog"), graph: g)
        #expect(b.portrait.interests.contains("dog"))
    }

    @Test
    func mood_arc_is_clamped_and_windowed() {
        let b = ChildPortraitBuilder()
        b.moodArcWindow = 3
        b.recordSessionSentiment(0.5)
        b.recordSessionSentiment(-1.5)   // out of range, gets clamped to -1
        b.recordSessionSentiment(0.0)
        b.recordSessionSentiment(0.7)    // forces the oldest off
        let arc = b.portrait.moodArc
        #expect(arc.count == 3)
        #expect(arc[0] == -1.0, "clamping should land at -1.0; got \(arc[0])")
        #expect(arc[2] == 0.7)
    }

    @Test
    func notePerson_dedupes_case_insensitively() {
        let b = ChildPortraitBuilder()
        b.notePerson("Luna")
        b.notePerson("luna")
        b.notePerson("LUNA")
        #expect(b.portrait.people.count == 1)
    }

    @Test
    func portrait_persistence_round_trip() throws {
        let tmp = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("wompy_portrait_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tmp) }
        let p = PortraitPersistence(url: tmp)

        let b1 = ChildPortraitBuilder(persistence: p)
        b1.observe(turn: Turn(speaker: .child, text: "I like dogs"), graph: KnowledgeGraph())
        b1.recordSessionSentiment(0.4)

        let b2 = try ChildPortraitBuilder.loaded(from: p)
        #expect(b2.portrait.totalChildTurns == 1)
        #expect(b2.portrait.moodArc == [0.4])
    }
}
