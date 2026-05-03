# Wompy — Compliance Map

Where the engine touches regulatory requirements for AI-with-minors. Updated as legislation moves.

## California SB 243 (effective Jan 1, 2026)

The first US state law specifically regulating "companion AI chatbots" interacting with minors. Three operative requirements; Wompy implements each:

| Requirement | Wompy implementation |
|---|---|
| **Clear notice that the user is communicating with AI** | `AIDisclosureRitual` fires on the first session of every new profile and explicitly tells the child "I'm Wompy. I'm not a real person; I'm a small AI friend who lives in your phone." Plain language; in-character; legally clear. |
| **Prevent self-harm / suicidal-ideation content** | `SafetyFilter.evaluateWompyOutput(_:)` blocks any model output matching documented self-harm patterns and substitutes `SafetyFilter.safeRedirection`. Child input is *flagged* (not blocked) so a future support pathway can route to gentler conversation. |
| **Prevent sexual content reaching a minor** | `SafetyFilter` blocks sexual-pattern outputs at the prompt boundary. Wompy's character bible (`<persona>`) explicitly forbids sexual content as a baseline. |
| **Remind minor every 3 hours of continuous use to take a break** | `BreakReminderRitual` fires when `ConversationLoop.breakReminderInterval` elapses. In-character ("Hey. We've been talking a long time. My head is full."). |

## COPPA (US) and COPPA 2.0 amendments (effective Apr 22, 2026)

Wompy is designed for children under 13 — operating squarely inside COPPA. Architecture choices in service of compliance:

- **Data minimization.** The `KnowledgeGraph` only stores facts the child explicitly taught Wompy. No browsing data, no telemetry, no third-party trackers, no advertising IDs.
- **Local-first persistence.** Default is JSON-on-disk via `Persistence`. No cloud upload by default. Embedders may add cloud sync but must collect verifiable parental consent first.
- **No targeted advertising.** Wompy does not, and will not, advertise to minors. COPPA 2.0 makes this explicit; we made it explicit first.
- **Right to delete.** `KnowledgeGraph.wipeEverything()` is exposed via the CLI (`wipe` command) and must be exposed in any iOS app shell.
- **Notice + consent.** `OnboardingProfile.consentedAt` records the timestamp. The first session shows the AI disclosure; the embedder is responsible for collecting verifiable parental consent before any cloud sync features are enabled.

## GDPR-K (EU) parallels

Mirrors COPPA in most respects with stricter age (16 in some member states). Wompy's data-minimization stance carries over. Embedders shipping in the EU should:
- Surface a parental-consent flow before any network egress
- Honor the right to data portability — `Persistence.loadSnapshot()` returns a fully-Codable structure that any export tool can read

## What Wompy DOES NOT do (intentionally)

- **No persistent identifiers.** No advertising ID, no device ID stored, no analytics SDK in `WompyCore`.
- **No third-party calls without explicit opt-in.** Default `MockLLMService` is fully on-device. `AnthropicLLMService` is opt-in via `ANTHROPIC_API_KEY` and the embedder must surface that to parents before enabling.
- **No dark patterns to maximize engagement.** Streaks, badges, reward loops, push notifications nudging "your friend Wompy misses you" — all explicitly out per `DESIGN_PRINCIPLES.md`. This isn't legally required (yet) but it's the spirit.

## Open compliance items (TODO before any commercial release)

- [ ] **Verifiable parental consent flow** — embedder responsibility, but we should ship a reference iOS implementation
- [ ] **Audit log** of all SafetyFilter blocks for regulator review
- [ ] **Age assurance** — per FTC June 2025 non-enforcement statement, COPPA-compliant operators may use age-assurance methods. We currently rely on the embedder; should ship a default.
- [ ] **EU Digital Services Act risk assessment** — needed if EU MAU > 45M (years away, but track it)
- [ ] **State chatbot laws** — at least 7 US states have or are considering chatbot-specific laws beyond California. Track and audit annually.

## How to test compliance

The test suite covers the load-bearing behaviors:

- `AIDisclosureTests` — disclosure fires on first session, doesn't re-fire after consent recorded
- `SafetyFilterTests` — bidirectional filter, correct blocking + flagging semantics

Run `swift test`. Both suites pass on every commit.

## Disclaimer

This document is engineering-side compliance mapping, not legal advice. An embedder shipping a commercial product MUST get qualified counsel review before launch. Regulations change; this document tracks our snapshot of compliance posture as of the last commit date.
