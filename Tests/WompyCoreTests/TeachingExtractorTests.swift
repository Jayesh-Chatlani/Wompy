import Testing
import Foundation
@testable import WompyCore

@Suite struct HeuristicTeachingExtractorTests {

    @Test
    func declarative_with_pattern_is_teaching() async throws {
        let e = HeuristicTeachingExtractor()
        let r = try await e.extract(from: "Luna is a dog with four legs")
        #expect(r.isTeaching)
        #expect(r.isCorrection == false)
    }

    @Test
    func question_is_not_teaching() async throws {
        let e = HeuristicTeachingExtractor()
        let r = try await e.extract(from: "what is breakfast for?")
        #expect(r.isTeaching == false)
    }

    @Test
    func leading_question_word_is_question() async throws {
        let e = HeuristicTeachingExtractor()
        let r = try await e.extract(from: "why do birds sing")
        #expect(r.isTeaching == false)
    }

    @Test
    func leading_no_is_correction() async throws {
        let e = HeuristicTeachingExtractor()
        let r = try await e.extract(from: "no, four legs not five")
        #expect(r.isCorrection)
        #expect(r.isTeaching)
    }

    @Test
    func actually_is_correction() async throws {
        let e = HeuristicTeachingExtractor()
        let r = try await e.extract(from: "actually he is six years old")
        #expect(r.isCorrection)
        #expect(r.isTeaching)
    }

    @Test
    func short_one_word_is_not_teaching() async throws {
        let e = HeuristicTeachingExtractor()
        let r = try await e.extract(from: "yeah")
        #expect(r.isTeaching == false)
    }
}
