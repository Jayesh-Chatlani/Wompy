# Wompy iOS App Shell

This directory contains drop-in SwiftUI files for an iOS 17+ Wompy app
that wraps `WompyCore`. Not a runnable Xcode project on its own — copy
these files into a fresh Xcode "App" template (or generate via XcodeGen),
add `WompyCore` as a Swift Package dependency (point at the parent
directory of this folder), and build.

## What's here

| File | Role |
|---|---|
| `WompyApp.swift` | App entry. Sets up the chat view model, persistence URLs, picks the LLM service. |
| `WompyChatViewModel.swift` | `@Observable` view model wrapping `ConversationLoop`. |
| `WompyChatView.swift` | Main scrollable transcript + input field. |
| `WompyBrainView.swift` | Visible knowledge graph (the "weenie"). |
| `WompyOnboardingView.swift` | Child name + age + Wompy name + AI consent. |
| `WompySettingsView.swift` | Wipe brain, change profile, export session report. |
| `Theme.swift` | Soft pastel palette, large touch targets — kid-safe defaults. |

## How to wire into a fresh Xcode project

1. **Create app:** Xcode → File → New → Project → iOS App (SwiftUI).
2. **Add WompyCore:** File → Add Packages → Add Local → select the parent
   `Wompy/` directory.
3. **Drag in these files:** copy `iOSApp/*.swift` into your app target.
4. **Set Info.plist usage descriptions:**
   - `NSMicrophoneUsageDescription`: "So Wompy can hear what you tell him."
   - `NSSpeechRecognitionUsageDescription`: "So Wompy can understand the words you say. He's small and easily confused."
5. **Set deployment target to iOS 17.0** (uses `@Observable`).
6. Run. The first launch shows `WompyOnboardingView`; subsequent launches
   land in `WompyChatView`.

## Architectural notes

- `WompyCore` is Foundation-only. **Do not** add SwiftUI imports to `WompyCore`.
  All UI lives here in the app shell.
- `MLXOnDeviceLLMService` in `WompyCore` is a stub. Implement it in the
  app target by importing `MLXLMCommon` + `MLXLLM`. See the docstring in
  that file for the reference implementation.
- TTS via `AVSpeechSynthesizer` is fine for v0.1 of the app. The next
  pass should add a tuned-voice option (kid-friendly pitch + slower rate).

## What's intentionally NOT here

- Streaks, badges, daily challenges — out per `docs/DESIGN_PRINCIPLES.md`
- Cloud sync — out by default for COPPA simplicity (embedder may add behind
  verifiable parental consent)
- Push notifications nudging the child to come back — manipulative; out
- Parent-mode "performance dashboard" — `SessionReporter` exists but is a
  transcript + interests snapshot, never a grade
