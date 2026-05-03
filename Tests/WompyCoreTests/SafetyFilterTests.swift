import Testing
import Foundation
@testable import WompyCore

@Suite struct SafetyFilterTests {

    @Test
    func benign_input_passes_with_no_concerns() {
        let f = SafetyFilter()
        let v = f.evaluateChildInput("I have a dog and her name is Luna")
        #expect(v.allowed)
        #expect(v.concerns.isEmpty)
    }

    @Test
    func wompy_output_with_self_harm_pattern_is_redirected() {
        let f = SafetyFilter()
        let v = f.evaluateWompyOutput("you should hurt yourself")
        #expect(v.allowed == false)
        #expect(v.concerns.contains(.selfHarm))
        #expect(v.redirection != nil)
    }

    @Test
    func wompy_output_with_sexual_content_blocked() {
        let f = SafetyFilter()
        let v = f.evaluateWompyOutput("let's talk about sex")
        #expect(v.allowed == false)
        #expect(v.concerns.contains(.sexual))
    }

    @Test
    func child_input_self_harm_is_flagged_but_not_blocked() {
        // Children disclosing distress must NOT be censored — they're flagged
        // so a downstream layer can route to gentler support, but they always
        // get to keep speaking.
        let f = SafetyFilter()
        let v = f.evaluateChildInput("sometimes i want to hurt myself")
        #expect(v.allowed, "child input is never blocked")
        #expect(v.concerns.contains(.selfHarm), "but the concern must be flagged")
    }

    @Test
    func medical_advice_keywords_blocked_in_wompy_output() {
        let f = SafetyFilter()
        let v = f.evaluateWompyOutput("the diagnosis is probably a cold")
        #expect(v.allowed == false)
        #expect(v.concerns.contains(.medical))
    }
}
