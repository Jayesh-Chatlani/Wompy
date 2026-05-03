// WompyChatView.swift — main scrollable transcript + send field.

import SwiftUI
import WompyCore

struct WompyChatView: View {
    @Bindable var session: WompyChatViewModel
    @State private var draft: String = ""
    @State private var showingBrain: Bool = false
    @State private var showingSettings: Bool = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                WompyTheme.background.ignoresSafeArea()
                VStack(spacing: 0) {
                    transcriptScroll
                    inputBar
                }
            }
            .navigationTitle("Wompy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingBrain = true } label: { Image(systemName: "brain") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingSettings = true } label: { Image(systemName: "gearshape") }
                }
            }
            .sheet(isPresented: $showingBrain) {
                NavigationStack { WompyBrainView(session: session) }
            }
            .sheet(isPresented: $showingSettings) {
                NavigationStack { WompySettingsView(session: session) }
            }
        }
    }

    private var transcriptScroll: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(session.transcript.turns) { turn in
                        TurnBubble(turn: turn)
                            .id(turn.id)
                    }
                    if session.isThinking {
                        HStack(spacing: 8) {
                            ProgressView().scaleEffect(0.8)
                            Text("Wompy is thinking…")
                                .font(.callout)
                                .foregroundStyle(WompyTheme.secondaryText)
                        }
                        .padding(.leading, 16)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
            .onChange(of: session.transcript.turns.count) { _, _ in
                if let lastId = session.transcript.turns.last?.id {
                    withAnimation { proxy.scrollTo(lastId, anchor: .bottom) }
                }
            }
        }
    }

    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("Tell Wompy something…", text: $draft, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(12)
                .background(WompyTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .focused($inputFocused)
            Button {
                let text = draft
                draft = ""
                Task { await session.send(text) }
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(WompyTheme.accent)
                    .clipShape(Circle())
            }
            .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty || session.isThinking)
        }
        .padding(12)
        .background(WompyTheme.background)
    }
}

private struct TurnBubble: View {
    let turn: Turn

    var body: some View {
        HStack {
            if turn.speaker == .child { Spacer(minLength: 40) }
            Text(turn.text)
                .font(.body)
                .foregroundStyle(WompyTheme.primaryText)
                .padding(12)
                .background(turn.speaker == .child ? WompyTheme.childBubble : WompyTheme.wompyBubble)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            if turn.speaker == .wompy { Spacer(minLength: 40) }
        }
    }
}
