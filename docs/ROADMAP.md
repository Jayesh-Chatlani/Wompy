# Wompy — Roadmap

## Phase 0 — The engine (this repo, v0.1)

A portable Swift library + CLI that proves the architecture works. Status: **shipping in initial commit.**

- [x] `WompyCore` library — character bible, wrongness engine, knowledge graph, rituals, LLM service protocol
- [x] `MockLLM` deterministic implementation that demonstrates the wrongness engine
- [x] `AnthropicLLM` real-LLM client (opt-in via `ANTHROPIC_API_KEY`)
- [x] `wompy` CLI — talk to Wompy in your terminal
- [x] Tests covering wrongness engine, knowledge graph, Aha detection, drift scheduling

## Phase 1 — iOS app shell

A native iOS app wrapping `WompyCore`. Voice-first. No reading required (Wompy reads aloud everything; child speaks back).

- [ ] SwiftUI app target
- [ ] STT via `SFSpeechRecognizer` (or Whisper on-device)
- [ ] TTS via `AVSpeechSynthesizer` (kid-voice tuned, slow rate, slight pitch lift)
- [ ] "Wompy's Brain" view — visible knowledge graph the child can scroll
- [ ] "Re-teach" button (one tap = "Wompy forgot, please tell again")
- [ ] Family settings — pause Wompy, wipe Wompy's brain, parent read-along
- [ ] On-device LLM via MLX (Qwen3-4B for iPhone 14+, Apple Foundation Models on-device for iOS 26+)

## Phase 2 — Hardware integration

- [ ] BT speaker plush partnership
- [ ] Audio routing through plush
- [ ] Plush-presence rituals (Wompy "wakes up" when child holds the plush)

## Phase 3 — Curiosity expansions

- [ ] **Drawing-as-teaching** — child draws something, takes photo, Wompy is delighted and gets the drawing wrong on purpose ("Is that a duck? Or a dolphin? Or a duck dolphin?")
- [ ] **Sound teaching** — child makes an animal sound, Wompy guesses
- [ ] **Reading-along** — when child is reading-able, Wompy "reads" with them and confuses words intentionally

## Phase 4 — Multi-user

- [ ] Sibling mode — two children teach Wompy together. Wompy delights in disagreement.
- [ ] Parent-child mode — parent watches without interrupting. Wompy may eventually ask the parent a question too. The parent has to play along.

## Things we are NOT building

See `DESIGN_PRINCIPLES.md` for the anti-patterns list. Streaks, badges, curriculum mode, "performance scores," and Wompy-as-tutor are all explicitly out.

## Open creative questions

- **Wompy's name backstory.** Does Wompy have a backstory? Suggested: no. Wompy doesn't remember being made. That's part of the bit.
- **Wompy's appearance.** TBD with industrial design partner. Soft. Round. Slightly off-balance physically (matches the inner). One asymmetric feature.
- **Wompy's voice.** Slightly small, breathy, slow. NOT cartoony-cute. Real-kid-shaped. Production direction in `AUDIO_DIRECTION.md` (TODO).
