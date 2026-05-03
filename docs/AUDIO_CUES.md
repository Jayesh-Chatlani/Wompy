# Wompy — Audio Cue Manifest

> The Wompy plush is a Bluetooth speaker. The phone is the brain; the plush
> is the puppet's mouth. These are the *non-verbal* sounds Wompy makes — the
> equivalent of pauses, breaths, and reactions in real human speech.

## Why audio cues matter

Wompy is a five-year-old emotionally. Five-year-olds don't *speak* most of
their reactions — they gasp, giggle, hum, breathe. Filling those moments
with words breaks the illusion. Filling them with the right *non-verbal*
sound deepens it.

This is the lesson from Babaru's filler library applied to a different
character. Babaru's fillers are dry, knowing, performative. Wompy's are
breathy, surprised, small.

## Format spec

`.wav`, mono, 22050 Hz, target loudness −16 LUFS, no leading silence.
Children listen close to a small speaker — over-loud cues are jarring.

## The cues

### Discovery vibes — when Wompy "gets" something

| ID | Duration | Direction |
|---|---|---|
| `tiny-gasp.wav` | 400 ms | Sharp inhale, mouth open. The sound a kid makes when they realize they got the puzzle right. |
| `oh-oh-discovery.wav` | 700 ms | Two-syllable "oh! oh!" with rising pitch. The Aha-celebration sound. |
| `breath-in-realize.wav` | 600 ms | Slow inhale that ends in an almost-word. "h… ohhh." |
| `mm-realize.wav` | 500 ms | Closed-mouth "mm" with rising tone — the start of understanding. |

### Curious vibes — when Wompy is leaning in

| ID | Duration | Direction |
|---|---|---|
| `mm-curious.wav` | 600 ms | "Mm…?" Two-tone rising. The "tell me more" sound without words. |
| `huh-soft.wav` | 500 ms | Quiet "huh." Genuinely puzzled, not skeptical (avoid Babaru-snark register). |
| `hum-thinking.wav` | 1000 ms | Low closed-mouth hum. "I'm rolling this around." |
| `wait-breath.wav` | 400 ms | A short held breath. Used before Wompy says "Wait — say that again?" |

### Joy vibes — when Wompy is delighted (the child shared something fun)

| ID | Duration | Direction |
|---|---|---|
| `soft-giggle.wav` | 800 ms | Brief, breathy giggle. NOT a hyena laugh — small, contained. |
| `oh-fun.wav` | 600 ms | "Oh!" with smile in the voice. Implies "this is the best." |
| `delighted-mm.wav` | 700 ms | Closed-mouth "mmmm" with descending warmth. |

### Tender vibes — when the child is upset / quiet

| ID | Duration | Direction |
|---|---|---|
| `soft-mm.wav` | 800 ms | Long closed-mouth "mm." Pure acknowledgment. No words. |
| `gentle-breath.wav` | 1000 ms | Quiet exhale. The "I'm here" sound. |
| `quiet-yeah.wav` | 600 ms | A whispered "yeah." Validation, no advice. |

### Confused vibes — when Wompy is in a wrongness moment

| ID | Duration | Direction |
|---|---|---|
| `huh-question.wav` | 700 ms | Rising "huh?" Genuine confusion. Slightly sing-song. |
| `wait-wait.wav` | 600 ms | Two beats: "wait — wait." Self-correcting. |
| `lost-mm.wav` | 800 ms | Long uncertain "mmm…" Trailing off. The "I lost the thread" sound. |

### Transition vibes — between Wompy turns

| ID | Duration | Direction |
|---|---|---|
| `breath-in-start.wav` | 400 ms | Audible inhale before speaking. Pure "I'm about to talk." |
| `tiny-pause.wav` | 600 ms | Almost-silence with a single soft consonant. Punctuation in audio. |

## Routing rules

| Situation | Cue plays before / instead of |
|---|---|
| AhaCelebrationRitual | `oh-oh-discovery.wav` then the spoken line |
| RecognitionRitual ("show me") | `mm-curious.wav` then the spoken question |
| RecallRitual ("what was that called?") | `wait-breath.wav` then the spoken question |
| DriftRitual | `lost-mm.wav` then the spoken drift |
| Child says something tender | `soft-mm.wav` instead of immediate reply |
| Child correction lands | `tiny-gasp.wav` then spoken "OH wait" |
| Idle thinking gap >1.5s | `hum-thinking.wav` to fill silence |

## Notes for the talent

These get played hundreds of times per session. Every cue must feel like
*this child's friend* — not a generic cute mascot. Wompy's age range is
"barely-talking little kid"; cues should feel under-confident, soft,
small. If it sounds like it could be on a corporate kids-show, it's wrong.

Specific don'ts:
- ❌ No squeaky voice register. Wompy is small, not Mickey-Mouse small.
- ❌ No laugh tracks or canned reactions. Every cue is one breath, one beat.
- ❌ No "ta-da!" or fanfare-shaped delight. Wompy doesn't perform delight; Wompy is delighted.
- ❌ No knowing-wink in the voice. That's Babaru's gig.

## Wompy ≠ Babaru audio direction

| | Babaru fillers | Wompy cues |
|---|---|---|
| Register | Dry, knowing | Breathy, present |
| Energy | Performative | Genuinely felt |
| Length | 0.4 – 1.5s | 0.4 – 1.0s (shorter — kid attention) |
| Effect | "Babaru is being clever" | "Wompy is being a small person" |
| Audience age | Adult companion | Child companion |

Different characters need different cue libraries. Don't reuse takes.
