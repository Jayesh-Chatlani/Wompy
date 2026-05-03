import Testing
import Foundation
@testable import WompyCore

@Suite struct AntiHelpFilterTests {

    @Test
    func benign_output_passes_through() {
        let f = AntiHelpFilter()
        let v = f.evaluate("Hm. Is dog the thing with four legs?")
        #expect(v.isHelpful == false)
        #expect(v.redirection == nil)
    }

    @Test
    func helpful_pattern_redirects() {
        let f = AntiHelpFilter()
        let v = f.evaluate("Let me help you with that. The answer is 42.")
        #expect(v.isHelpful)
        #expect(v.matchedPattern != nil)
        #expect(v.redirection != nil)
    }

    @Test
    func praise_pattern_redirects_to_acknowledgment() {
        let f = AntiHelpFilter()
        let v = f.evaluate("good job! you got it!")
        #expect(v.isHelpful, "praise must be intercepted")
        #expect(v.redirection == AntiHelpFilter.praiseRedirection)
    }

    @Test
    func every_praise_pattern_is_caught() {
        let f = AntiHelpFilter()
        for pattern in AntiHelpFilter.praisePatterns {
            // Don't test the apostrophe-stripped variants twice
            let test = "wow \(pattern), that was really something"
            let v = f.evaluate(test)
            #expect(v.isHelpful, "praise pattern '\(pattern)' should be caught")
        }
    }
}

@Suite struct AbstractAnswerDetectorTests {

    @Test
    func short_answer_is_not_abstract() {
        let d = AbstractAnswerDetector()
        #expect(d.looksAbstract("yes") == false)
        #expect(d.looksAbstract("a dog") == false)
    }

    @Test
    func because_thats_how_triggers() {
        let d = AbstractAnswerDetector()
        #expect(d.looksAbstract("because that's how it works"))
    }

    @Test
    func everyone_knows_triggers() {
        let d = AbstractAnswerDetector()
        #expect(d.looksAbstract("well, everyone knows that one"))
    }

    @Test
    func just_because_triggers() {
        let d = AbstractAnswerDetector()
        #expect(d.looksAbstract("i don't know just because they do"))
    }

    @Test
    func concrete_answer_doesnt_trigger() {
        let d = AbstractAnswerDetector()
        #expect(d.looksAbstract("Luna chased a squirrel up the maple tree") == false)
    }
}
