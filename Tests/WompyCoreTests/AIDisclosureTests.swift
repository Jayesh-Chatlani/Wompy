import Testing
import Foundation
@testable import WompyCore

@Suite struct AIDisclosureTests {

    @Test
    func disclosure_fires_on_first_session() {
        let ritual = AIDisclosureRitual()
        let profile = OnboardingProfile.default
        let context = RitualContext(
            graph: KnowledgeGraph(),
            transcript: ConversationTranscript(),
            profile: profile
        )
        #expect(ritual.shouldFire(context: context))
        let turns = ritual.compose(context: context)
        #expect(!turns.isEmpty)
        // Must mention being an AI / not real (per SB 243)
        let text = turns[0].text.lowercased()
        #expect(text.contains("ai") || text.contains("not a real person") || text.contains("not real"))
    }

    @Test
    func disclosure_does_not_fire_after_consent_recorded() {
        let ritual = AIDisclosureRitual()
        let profile = OnboardingProfile(consentedAt: .now)
        let context = RitualContext(
            graph: KnowledgeGraph(),
            transcript: ConversationTranscript(),
            profile: profile
        )
        #expect(ritual.shouldFire(context: context) == false)
    }

    @Test
    func disclosure_does_not_fire_mid_session() {
        let ritual = AIDisclosureRitual()
        var transcript = ConversationTranscript()
        transcript.append(Turn(speaker: .child, text: "hi"))
        let context = RitualContext(
            graph: KnowledgeGraph(),
            transcript: transcript,
            profile: .default
        )
        #expect(ritual.shouldFire(context: context) == false)
    }
}
