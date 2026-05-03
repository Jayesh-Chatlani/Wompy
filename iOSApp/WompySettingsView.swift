// WompySettingsView.swift — wipe brain, change profile, export session report.

import SwiftUI
import WompyCore

struct WompySettingsView: View {
    @Bindable var session: WompyChatViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingWipeConfirm: Bool = false
    @State private var reportText: String? = nil
    @State private var showingShareSheet: Bool = false

    var body: some View {
        Form {
            Section("Profile") {
                LabeledContent("Name") { Text(session.profile.childName.isEmpty ? "—" : session.profile.childName) }
                Stepper(value: Binding(
                    get: { session.profile.childAge },
                    set: { newAge in
                        var p = session.profile
                        p.childAge = newAge
                        session.profile = p
                    }
                ), in: 3...12) {
                    Text("Age: \(session.profile.childAge)")
                }
            }
            Section("Session") {
                Button("Export this session as a report") {
                    reportText = session.renderReport()
                    showingShareSheet = reportText != nil
                }
            }
            Section {
                Button(role: .destructive) {
                    showingWipeConfirm = true
                } label: {
                    Text("Wompy forgets everything")
                }
            } footer: {
                Text("Removes every fact, person, and memo. The conversation transcript clears too. There's no undo.")
            }
            Section("About") {
                LabeledContent("Wompy version") { Text("0.3 (huge upgrade)") }
                NavigationLink("Privacy") { PrivacyExplainerView() }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
            }
        }
        .confirmationDialog("Wompy forgets everything?", isPresented: $showingWipeConfirm) {
            Button("Forget everything", role: .destructive) { session.wipe() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Every fact your child taught Wompy will be gone. Wompy will start over with an empty notebook. Are you sure?")
        }
        .sheet(isPresented: $showingShareSheet) {
            if let reportText { ReportShareView(text: reportText) }
        }
    }
}

private struct PrivacyExplainerView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Privacy")
                    .font(.largeTitle.bold())
                Group {
                    Text("Everything Wompy hears stays on this phone.")
                        .font(.headline)
                    Text("No cloud uploads. No analytics. No advertising trackers. The local LLM runs on-device by default. The Anthropic API path (if enabled) sends only the current turn to Anthropic's servers and stores nothing client-side.")
                }
                Group {
                    Text("Wompy is for kids.")
                        .font(.headline)
                        .padding(.top)
                    Text("Wompy operates under COPPA-aware design: data minimization, local-first, no targeted ads, ever. See \"COMPLIANCE.md\" in the source repo for the full regulatory map (CA SB 243, COPPA 2.0, GDPR-K).")
                }
                Group {
                    Text("Wipe at any time.")
                        .font(.headline)
                        .padding(.top)
                    Text("Settings → Wompy forgets everything wipes facts, episodes, people, and the portrait. There's no recovery — that's the point.")
                }
            }
            .padding(20)
        }
    }
}

private struct ReportShareView: View {
    let text: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(text)
                    .font(.system(.body, design: .monospaced))
                    .padding()
            }
            .navigationTitle("Session report")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
            }
        }
    }
}
