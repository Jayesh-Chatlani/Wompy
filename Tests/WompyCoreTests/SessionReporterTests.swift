import Testing
import Foundation
@testable import WompyCore

@Suite struct SessionReporterTests {

    @Test
    func report_includes_transcript_and_session_header() {
        var transcript = ConversationTranscript()
        transcript.append(Turn(speaker: .child, text: "I have a dog"))
        transcript.append(Turn(speaker: .wompy, text: "A dog! Tell me more?"))
        let g = KnowledgeGraph()
        let p = OnboardingProfile(childName: "Sam", childAge: 5)
        let report = SessionReporter.markdown(
            transcript: transcript,
            graph: g,
            portrait: .empty,
            profile: p
        )
        #expect(report.contains("# Session with Wompy"))
        #expect(report.contains("Sam"))
        #expect(report.contains("**You:** I have a dog"))
        #expect(report.contains("**Wompy:** A dog! Tell me more?"))
    }

    @Test
    func report_omits_portrait_when_no_signal() {
        let report = SessionReporter.markdown(
            transcript: ConversationTranscript(),
            graph: KnowledgeGraph(),
            portrait: .empty,
            profile: .default
        )
        #expect(!report.contains("What Wompy seems to know about you"))
    }

    @Test
    func report_includes_portrait_when_signal_present() {
        var portrait = ChildPortrait.empty
        portrait.totalChildTurns = 8
        portrait.interests = ["dogs", "the moon"]
        portrait.people = ["Luna"]
        portrait.moodArc = [0.4, 0.5]
        let report = SessionReporter.markdown(
            transcript: ConversationTranscript(),
            graph: KnowledgeGraph(),
            portrait: portrait,
            profile: OnboardingProfile(childName: "Sam", childAge: 5)
        )
        #expect(report.contains("dogs, the moon"))
        #expect(report.contains("Luna"))
    }

    @Test
    func report_surfaces_safety_flags_when_present() {
        let report = SessionReporter.markdown(
            transcript: ConversationTranscript(),
            graph: KnowledgeGraph(),
            portrait: .empty,
            profile: .default,
            safetyFlags: [.selfHarm, .scaryContent]
        )
        #expect(report.contains("Worth knowing"))
        #expect(report.contains("selfHarm"))
        #expect(report.contains("scaryContent"))
    }

    @Test
    func report_never_grades_or_praises_the_child() {
        // Per DESIGN_PRINCIPLES.md — parental dashboards that judge break trust
        let report = SessionReporter.markdown(
            transcript: ConversationTranscript(),
            graph: KnowledgeGraph(),
            portrait: .empty,
            profile: .default
        )
        let banned = ["good job", "great work", "score", "rating", "performance", "needs improvement", "compared to"]
        for word in banned {
            #expect(!report.lowercased().contains(word), "report contains forbidden judgment word: \(word)")
        }
    }
}
