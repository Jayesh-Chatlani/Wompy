# Wompy

> A small soft creature who genuinely doesn't know much.
> The child teaches Wompy. The child learns by teaching.

Wompy is an AI toy designed around the Montessori principle that **teaching is the best form of learning**. Every other AI-for-kids product tries to teach the child. Wompy refuses. That refusal is the pedagogy.

## Status

🟢 **v0.2 — Three-Period Lesson + sensitive periods + SB 243 safety, runnable today.**
🟡 **v0.3 — iOS app shell coming next.**
⚪ **v1.0 — hardware plush integration.**

See [`docs/ROADMAP.md`](docs/ROADMAP.md), [`docs/COMPLIANCE.md`](docs/COMPLIANCE.md).

## Quickstart

```bash
git clone https://github.com/Jayesh-Chatlani/Wompy.git
cd Wompy
swift run wompy
```

That's it. No API keys required. The default `MockLLMService` is deterministic and uses the WrongnessEngine's templates directly — Wompy will talk back, on character, with no network.

To swap in real Claude:

```bash
export ANTHROPIC_API_KEY=sk-ant-...
swift run wompy
```

A typical session:

```
─────────────────────────────────────────────────
   WOMPY  ·  he doesn't know much. teach him.
─────────────────────────────────────────────────

(running with: MockLLM (deterministic; set ANTHROPIC_API_KEY for real Claude))

Wompy: Hi. Do you know any dogs? What are their names?

(type your reply, or 'brain' to see what Wompy knows, or 'quit' to leave)

You: I have a dog named Luna and she has four legs
Wompy: A dog! I think... a dog has four legs? Or eight? Eight feels like a lot.  [via conflation]

You: four legs
Wompy: Oh, dog! I remember. I have a dog named Luna and she has seven legs. Wait, that doesn't sound right. Help me?  [via drift]

You: brain

Wompy's brain:
  Things he's still figuring out:
    have: I have a dog named Luna and she has four legs
    dog: four legs
```

## Why Wompy is dumb (intelligently)

The "intelligent dumbness" isn't random — it's structured. Six categories of charming wrong, each backed by templates and LLM directives:

| Class | Example |
|---|---|
| **Conflation** | "A whale? Like a snail but bigger?" |
| **Literalism** | "Your day was a rollercoaster? Were you scared?" |
| **Wonder** | "But why does paper exist? Who decided?" |
| **Drift** | "Your dog has seven legs, right? No wait..." |
| **Inference** | "If cars need gas, do birds need gas too?" |
| **Category** | "Tuesday is a feeling, right?" |

The `WrongnessEngine` picks one category per turn based on:
- the topic's `kind` (`feeling` topics favor `wonder`, etc.)
- whether the child has previously taught Wompy something about this subject (favors `drift` — a chance to re-teach)
- a small RNG for variety

The chosen category becomes either a directly-rendered Wompy line *or* a directive sent to the LLM ("be confused via DRIFT about Luna; the user previously taught you Luna has four legs"). Small models follow shape better when the shape is named.

## Architecture

```
WompyCore/
├── Wrongness.swift              ← the 6 kinds
├── WrongnessEngine.swift        ← picks one per turn + renders/directs
├── KnowledgeNode.swift          ← one fact taught (with three-period stage)
├── KnowledgeGraph.swift         ← all facts + memos + JSON persistence
├── ThreePeriodLesson.swift      ← Maria's Naming/Recognition/Recall engine
├── SensitivePeriod.swift        ← age-keyed developmental periods + OnboardingProfile
├── SafetyFilter.swift           ← bidirectional content filter (SB 243 compliance)
├── CharacterBible.swift         ← system prompt builder (XML-tagged, no-praise enforced)
├── LLMService.swift             ← protocol (passes Wrongness through)
├── MockLLMService.swift         ← deterministic, default
├── AnthropicLLMService.swift    ← Claude API client (opt-in)
├── AhaDetector.swift            ← when has the child taught well?
├── DriftScheduler.swift         ← when should Wompy re-confuse a fact?
├── Curriculum.swift             ← seed wonders, sensitive-period biased
├── Ritual.swift                 ← ritual protocol + engine
├── Rituals/
│   ├── AIDisclosureRitual.swift   ← SB 243: first-session AI disclosure
│   ├── BreakReminderRitual.swift  ← SB 243: 3-hour break reminder
│   ├── MorningWonderRitual.swift
│   ├── RecognitionRitual.swift    ← Three-Period Period 2
│   ├── RecallRitual.swift         ← Three-Period Period 3
│   ├── RecapRitual.swift
│   ├── DriftRitual.swift
│   └── AhaCelebrationRitual.swift
├── Conversation.swift           ← turn types
└── ConversationLoop.swift       ← the orchestrator
```

## Reading order for new contributors

1. [`docs/CHARACTER_BIBLE.md`](docs/CHARACTER_BIBLE.md) — what Wompy is. Read this first.
2. [`docs/DESIGN_PRINCIPLES.md`](docs/DESIGN_PRINCIPLES.md) — *why* every system exists.
3. [`docs/ROADMAP.md`](docs/ROADMAP.md) — what's next.
4. `Sources/WompyCore/CharacterBible.swift` — the system prompt itself.
5. `Sources/WompyCore/WrongnessEngine.swift` — the engine that drives every reply.

## Testing

```bash
swift test
```

Tests cover the WrongnessEngine, KnowledgeGraph (with persistence round-trip), AhaDetector, DriftScheduler, Curriculum, and ConversationLoop. The Wompy character is the hardest thing to test — the tests cover the *machinery*; the *voice* is covered by reading [`docs/CHARACTER_BIBLE.md`](docs/CHARACTER_BIBLE.md) and the few-shot examples in `CharacterBible.swift`.

## Wrapping in an iOS app

`WompyCore` is platform-agnostic Foundation-only Swift. To embed in an iOS app:

1. Create an Xcode project (iOS App template, SwiftUI lifecycle)
2. Add this package as a Swift Package dependency (File → Add Packages → local path or Git URL)
3. In your app:

```swift
import WompyCore

@MainActor
final class WompyChat: ObservableObject {
    @Published private(set) var transcript: ConversationTranscript = .init()
    private let loop: ConversationLoop

    init() {
        let persistence = Persistence(url: URL.documentsDirectory.appending(path: "wompy_brain.json"))
        let graph = (try? KnowledgeGraph.loaded(from: persistence)) ?? KnowledgeGraph(persistence: persistence)
        let llm = (try? AnthropicLLMService()) ?? MockLLMService(graph: graph)
        loop = ConversationLoop(llm: llm, graph: graph)
        if let opener = loop.opener() { transcript = loop.transcript }
    }

    func say(_ text: String) async {
        _ = try? await loop.respond(to: text)
        transcript = loop.transcript
    }
}
```

Wire that to a SwiftUI view + `SFSpeechRecognizer` for input + `AVSpeechSynthesizer` for output and you have a v0 voice toy.

## License

TBD (likely MIT). Don't redistribute commercially yet — there's a hardware partnership in flight.

## Credits

Built by [@jayesh-chatlani](https://github.com/Jayesh-Chatlani).
Borrowed brain-architecture from [BabaruApp](https://github.com/Jayesh-Chatlani/BabaruApp), inverted at the character layer.
Pedagogical north star: Maria Montessori. Storytelling north star: Walt Disney's Imagineers + Dan Harmon's Story Circle.
