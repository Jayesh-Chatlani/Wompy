// WompyChatViewModel.swift — copy into your iOS Xcode project's app target.

import Foundation
import Observation
import WompyCore

@Observable
@MainActor
final class WompyChatViewModel {
    private let loop: ConversationLoop
    private let profileURL: URL

    private(set) var transcript: ConversationTranscript = .init()
    private(set) var portrait: ChildPortrait = .empty
    var profile: OnboardingProfile {
        didSet { try? ProfileStore.save(profile, to: profileURL); loop.profile = profile }
    }
    private(set) var isThinking: Bool = false

    init(loop: ConversationLoop, profileURL: URL) {
        self.loop = loop
        self.profileURL = profileURL
        self.profile = loop.profile
        self.transcript = loop.transcript
        self.portrait = loop.portrait
    }

    /// Fire the opener (AIDisclosureRitual on first session, otherwise
    /// MorningWonderRitual).
    func fireOpener() {
        _ = loop.opener()
        transcript = loop.transcript
    }

    /// Send a child utterance; refresh transcript + portrait on completion.
    func send(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isThinking = true
        defer { isThinking = false }
        _ = try? await loop.respond(to: trimmed)
        transcript = loop.transcript
        portrait = loop.portrait
    }

    /// Records parental consent (after they've reviewed the AI disclosure).
    func recordConsent() {
        var p = profile
        p.consentedAt = .now
        profile = p
    }

    /// Render a parent-readable session report (Markdown). Caller writes it.
    func renderReport() -> String {
        loop.renderSessionReport()
    }

    /// Wipe everything. Parent-controlled.
    func wipe() {
        loop.graph.wipeEverything()
        transcript = .init()
        portrait = .empty
    }
}
