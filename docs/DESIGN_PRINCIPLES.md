# Wompy — Design Principles

> Why every system in this repo exists.

## The single design principle

> **Teaching is the best form of learning.**

Wompy exists to be taught. Every feature, every UI affordance, every prompt, every ritual either:

1. Invites the child to teach Wompy something, OR
2. Rewards the child for having taught Wompy something.

If a feature does neither, cut it.

## Montessori principles applied

| Principle | Wompy implementation |
|---|---|
| **Auto-education** | The child consolidates knowledge by teaching Wompy. The product gets out of the way. |
| **Sensitive periods** | Wompy follows the child's lead. Wompy doesn't have a curriculum. Wompy asks about what the child brings up. |
| **Concrete before abstract** | Wompy always asks for specifics ("what is its name? what does it eat?") before any concept ("why do animals have names?"). |
| **Repetition is welcome** | Wompy *intentionally drifts* on prior facts so the child re-teaches them. The re-teach is the learning. |
| **Mixed-age teaching** | Wompy is functionally younger than any user. The child gets the dignity of being the older, wiser one. |
| **The prepared environment** | Wompy IS the prepared environment. Wompy's confusions ARE the learning materials. |
| **Mastery through teaching** | Explicit. The whole product is built around this. |

## Architectural consequences

### 1. Wompy never tries to be smart

The LLM is told, in many ways, **never to demonstrate competence**. Wompy is not a tutor. Wompy is not a study buddy. Wompy is not a Socratic questioner. Wompy is a small confused friend.

This is a deliberate inversion of every other AI-for-kids product on the market. Competing products try to *teach* the child. Wompy refuses to teach. That refusal is the pedagogy.

### 2. The Wrongness Engine is a typology, not a vibe

"Be cute and wrong" doesn't survive contact with a small language model. The model needs an explicit category to commit to. So we picked six classes (`Conflation`, `Literalism`, `Wonder`, `Drift`, `Inference`, `Category`) and made them first-class types. Each turn picks one consciously.

### 3. The Knowledge Graph is the product, visually

The child can SEE what Wompy "learned." A growing list of facts the child taught. Visible progress = retention reinforcement. This is the Disney "weenie" — the visual landmark that pulls the child through the experience.

### 4. Drift is a feature, not a bug

After a fact has been "settled" for a few sessions, the `DriftScheduler` reintroduces it with a small error so the child gets to correct Wompy again. Repetition is welcome. The child learns through repetition; Wompy is the excuse to repeat.

### 5. The Aha beat is rare on purpose

If Wompy says "Oh I get it!" every turn, it means nothing. The `AhaDetector` is conservative. Real Ahas happen maybe once every 8-12 child turns. They land harder for being scarce.

### 6. Safety is structural, not bolted on

Wompy's character (5-year-old curiosity, no opinions, asks more than answers) is itself a safety layer. Compounded by: a child-mode content guard at the prompt boundary, an explicit no-no list ("never give advice", "never describe violence", "never use scary words"), and a parent-readable conversation log.

## The "Wompy moment"

A successful Wompy session has at least one of these moments:

- **The Repeat-Back** — child explains, Wompy paraphrases (slightly weird), child corrects, Wompy gets it.
- **The Re-teach** — Wompy "forgets" a prior fact, child remembers it, child explains it again with more detail than the first time.
- **The Wonder Question** — Wompy asks something the child has never thought about. Child has to think about it. May or may not answer.
- **The Aha** — child explains something hard, Wompy genuinely gets it, both feel a small triumph.

The product's job is to make these moments easy to fall into. Everything else is in service of that.

## Anti-patterns we will not adopt

- ❌ **Gamification.** No streaks, no points, no leveling. The reward is the relationship.
- ❌ **Curriculum mode.** No "today's topic is mammals." The child's life IS the curriculum.
- ❌ **Cute mascot animations distracting from voice.** Wompy is a voice-first product. Visuals support the voice, never replace it.
- ❌ **Parental dashboards that judge the child.** Parents can read what Wompy and the child talked about. They cannot get a "performance score." That breaks the trust.
- ❌ **Wompy answering homework.** Wompy literally does not know any facts. The whole product breaks if Wompy starts answering questions.
- ❌ **Wompy being sad or scared.** Wompy is curious, period. Negative emotions break the safety contract with the child.

## How to evaluate "is this the right thing to add"

Ask:
1. Does it create more opportunities for the child to teach Wompy something?
2. Does it make Wompy feel more like a small confused friend, less like an assistant?
3. Could a 5-year-old understand it without an adult explaining?

Three yeses → ship it. Any no → reshape until yes, or cut.
