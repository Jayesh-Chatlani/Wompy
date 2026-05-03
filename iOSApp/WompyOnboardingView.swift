// WompyOnboardingView.swift — first-run flow.
//
// Three small steps:
//   1. Hello (parent reads first; child watches)
//   2. Profile (child name + age; the AI disclosure shown explicitly)
//   3. Ready (one-tap to start)

import SwiftUI
import WompyCore

struct WompyOnboardingView: View {
    @Bindable var session: WompyChatViewModel
    @State private var step: Int = 0
    @State private var draftName: String = ""
    @State private var draftAge: Int = 5

    var body: some View {
        ZStack {
            WompyTheme.background.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                content
                Spacer()
                cta
                    .padding(.bottom, 24)
            }
            .padding(.horizontal, 32)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case 0:
            VStack(spacing: 16) {
                Text("Hi.")
                    .font(.system(size: 48, weight: .heavy))
                    .foregroundStyle(WompyTheme.primaryText)
                Text("This is Wompy.")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(WompyTheme.secondaryText)
                Text("Wompy is a small AI friend who doesn't know much. Your kid will teach Wompy things — and learn from doing the teaching.")
                    .font(.body)
                    .foregroundStyle(WompyTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
            }
        case 1:
            VStack(spacing: 16) {
                Text("Tell Wompy about you")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(WompyTheme.primaryText)
                TextField("What's your name?", text: $draftName)
                    .textFieldStyle(.roundedBorder)
                    .font(.title3)
                    .padding(.horizontal)
                Stepper(value: $draftAge, in: 3...12) {
                    Text("Age: \(draftAge)")
                        .font(.title3)
                }
                .padding(.horizontal)
                Text("Wompy adapts what he wonders about based on age. You can change this anytime in Settings.")
                    .font(.footnote)
                    .foregroundStyle(WompyTheme.secondaryText)
                    .padding(.top, 8)
                    .multilineTextAlignment(.center)
            }
        case 2:
            VStack(spacing: 16) {
                Text("One thing first")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(WompyTheme.primaryText)
                Text("Wompy is an AI — not a real person. The first thing he'll say is to tell your child that. After that, he stays in character.")
                    .font(.body)
                    .foregroundStyle(WompyTheme.secondaryText)
                    .multilineTextAlignment(.center)
                Text("Everything Wompy hears stays on this phone. No cloud uploads.")
                    .font(.footnote)
                    .foregroundStyle(WompyTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
            }
        default:
            EmptyView()
        }
    }

    private var cta: some View {
        Button {
            advance()
        } label: {
            Text(ctaText)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(height: WompyTheme.largeTapTarget)
                .background(WompyTheme.accent)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: WompyTheme.cornerRadius))
        }
        .disabled(step == 1 && draftName.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    private var ctaText: String {
        switch step {
        case 0: "Continue"
        case 1: "Continue"
        case 2: "Start"
        default: ""
        }
    }

    private func advance() {
        switch step {
        case 0:
            step = 1
        case 1:
            var p = session.profile
            p.childName = draftName.trimmingCharacters(in: .whitespaces)
            p.childAge = draftAge
            session.profile = p
            step = 2
        case 2:
            session.recordConsent()
            session.fireOpener()
        default: break
        }
    }
}
