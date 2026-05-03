// WompyApp.swift — copy into your iOS Xcode project's app target.
//
// Drop-in SwiftUI app entry. Expects WompyCore as a Swift Package dependency.

import SwiftUI
import WompyCore

@main
struct WompyApp: App {
    @State private var session: WompyChatViewModel

    init() {
        // Persistence URLs in the app's documents directory
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let brainURL = docs.appendingPathComponent("wompy_brain.json")
        let portraitURL = docs.appendingPathComponent("wompy_portrait.json")
        let profileURL = docs.appendingPathComponent("wompy_profile.json")

        let persistence = Persistence(url: brainURL)
        let portraitPersistence = PortraitPersistence(url: portraitURL)
        let graph = (try? KnowledgeGraph.loaded(from: persistence)) ?? KnowledgeGraph(persistence: persistence)
        let portraitBuilder = (try? ChildPortraitBuilder.loaded(from: portraitPersistence))
            ?? ChildPortraitBuilder(persistence: portraitPersistence)
        let profile = (try? ProfileStore.load(from: profileURL)) ?? .default

        // LLM selection: prefer real Anthropic if API key is in the keychain
        // (you'd plug a Keychain wrapper here in production); else MockLLM.
        let llm: LLMService = (try? AnthropicLLMService()) ?? MockLLMService(graph: graph)

        let loop = ConversationLoop(
            llm: llm,
            graph: graph,
            extractor: HeuristicTeachingExtractor(),
            portraitBuilder: portraitBuilder,
            profile: profile
        )
        _session = State(initialValue: WompyChatViewModel(loop: loop, profileURL: profileURL))
    }

    var body: some Scene {
        WindowGroup {
            RootView(session: session)
                .preferredColorScheme(.light)   // Wompy is a daytime friend
        }
    }
}

private struct RootView: View {
    @Bindable var session: WompyChatViewModel

    var body: some View {
        if !session.profile.hasConsented {
            WompyOnboardingView(session: session)
        } else {
            WompyChatView(session: session)
        }
    }
}

/// Minimal JSON profile store — equivalent of `Persistence` for the
/// `OnboardingProfile`. Lives in the app target only because the engine
/// stays profile-agnostic.
enum ProfileStore {
    static func load(from url: URL) throws -> OnboardingProfile {
        guard FileManager.default.fileExists(atPath: url.path) else { return .default }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(OnboardingProfile.self, from: data)
    }

    static func save(_ profile: OnboardingProfile, to url: URL) throws {
        let data = try JSONEncoder().encode(profile)
        try data.write(to: url, options: [.atomic])
    }
}

extension OnboardingProfile {
    /// True when the AIDisclosureRitual has already fired and the parent
    /// recorded consent.
    var hasConsented: Bool { consentedAt != nil }
}
