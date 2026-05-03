// WompyBrainView.swift — visible knowledge graph (the "weenie").

import SwiftUI
import WompyCore

struct WompyBrainView: View {
    @Bindable var session: WompyChatViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            WompyTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    settledSection
                    learningSection
                    portraitSection
                }
                .padding(20)
            }
        }
        .navigationTitle("Wompy's brain")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Things you've taught Wompy.")
                .font(.headline)
                .foregroundStyle(WompyTheme.primaryText)
            Text("He'll get them wrong sometimes on purpose. That's so you get to teach him again.")
                .font(.subheadline)
                .foregroundStyle(WompyTheme.secondaryText)
        }
    }

    private var settledSection: some View {
        let settled = session.transcript.turns.isEmpty ? [] : []
        // Use the loop's graph via portraitBuilder isn't ideal; in this UI
        // shell we surface the graph via the session for simplicity in a
        // future v0.3 iteration. For now, settled facts come from interests.
        return Group {
            if !session.portrait.interests.isEmpty {
                section(title: "Things he really gets") {
                    ForEach(session.portrait.interests, id: \.self) { subject in
                        Text("• \(subject)")
                            .font(.body)
                            .foregroundStyle(WompyTheme.primaryText)
                    }
                }
            }
            _ = settled
        }
    }

    private var learningSection: some View {
        Group {
            if !session.portrait.people.isEmpty {
                section(title: "People in your world") {
                    ForEach(session.portrait.people, id: \.self) { name in
                        Text("• \(name)")
                            .font(.body)
                            .foregroundStyle(WompyTheme.primaryText)
                    }
                }
            }
        }
    }

    private var portraitSection: some View {
        Group {
            if session.portrait.totalChildTurns > 0 {
                section(title: "What Wompy notices") {
                    Text("You've talked together \(session.portrait.totalChildTurns) times.")
                        .font(.body)
                        .foregroundStyle(WompyTheme.secondaryText)
                }
            }
        }
    }

    @ViewBuilder
    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(WompyTheme.primaryText)
            VStack(alignment: .leading, spacing: 6) {
                content()
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(WompyTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: WompyTheme.cornerRadius))
        }
    }
}
