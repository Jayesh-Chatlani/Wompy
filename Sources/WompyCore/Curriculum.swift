import Foundation

/// A small library of *seed wonders* — questions Wompy can ask when the
/// conversation lulls. NOT a curriculum in the school sense (we don't teach
/// the child anything). These are conversation-restarters Wompy can drop
/// when the child has gone quiet, structured around the things small
/// children naturally have opinions about.
///
/// **How it's used:** the `MorningWonderRitual` and the conversation loop's
/// idle handler pick a `Wonder` to surface. Each wonder is a question Wompy
/// asks the child *as if Wompy thought of it just now*. The child becomes
/// the expert by answering.
public enum Curriculum {

    public struct Wonder: Sendable, Hashable, Codable, Identifiable {
        public var id: String
        public var category: Category
        /// What Wompy says, as a question.
        public var question: String
        /// Suitable for ages roughly 4+ unless overridden.
        public var minAge: Int
        /// Which Montessori sensitive periods this wonder leans into. Used by
        /// `pickForProfile(_:)` to bias selection toward what's developmentally
        /// alive for the child.
        public var sensitivePeriods: [SensitivePeriod]

        public init(
            id: String,
            category: Category,
            question: String,
            minAge: Int = 4,
            sensitivePeriods: [SensitivePeriod] = []
        ) {
            self.id = id
            self.category = category
            self.question = question
            self.minAge = minAge
            self.sensitivePeriods = sensitivePeriods
        }
    }

    public enum Category: String, Sendable, Codable, CaseIterable {
        case animals
        case weather
        case food
        case feelings
        case family
        case body
        case sky
        case time
        case home
        case practical    // shoes, doors, water taps — Montessori "practical life"
    }

    public static let wonders: [Wonder] = [
        // Animals
        .init(id: "dog-name",          category: .animals,   question: "Do you know any dogs? What are their names?"),
        .init(id: "cat-vs-dog",        category: .animals,   question: "Which is better — a cat or a dog? Tell me why."),
        .init(id: "bird-question",     category: .animals,   question: "Why do you think birds sing? Help me understand."),

        // Weather
        .init(id: "rain-source",       category: .weather,   question: "Where does rain come from? I think... it falls? But from where?"),
        .init(id: "sunny-feel",        category: .weather,   question: "What does sunny feel like to you? Is it the same for everyone?"),

        // Food
        .init(id: "favorite-food",     category: .food,      question: "What's the best food? I haven't tried any of them."),
        .init(id: "breakfast-why",     category: .food,      question: "Why is breakfast called breakfast? Is the day fasting before that?"),

        // Feelings
        .init(id: "happy-color",       category: .feelings,  question: "If happy were a color, what color would it be? Help me?"),
        .init(id: "sad-shape",         category: .feelings,  question: "What shape is sadness? I think it might be round."),
        .init(id: "angry-loud",        category: .feelings,  question: "Is being angry always loud? Can it be quiet?"),

        // Family
        .init(id: "who-lives-with",    category: .family,    question: "Who lives in your house? Tell me about one of them."),
        .init(id: "siblings",          category: .family,    question: "Do you have a sister or a brother? What are they like?"),

        // Body
        .init(id: "fingers-count",     category: .body,      question: "How many fingers do you have? I think... ten? But maybe more?"),
        .init(id: "eyes-job",          category: .body,      question: "What are eyes for? Just looking? Or also other things?"),

        // Sky
        .init(id: "clouds-made-of",    category: .sky,       question: "What are clouds made of? They look like cotton."),
        .init(id: "moon-night",        category: .sky,       question: "Where does the moon go in the daytime? Does it sleep?"),
        .init(id: "stars-count",       category: .sky,       question: "How many stars are there? Has anyone counted?"),

        // Time
        .init(id: "tuesday-feel",      category: .time,      question: "What does Tuesday feel like? I think it's a quiet day."),
        .init(id: "yesterday-where",   category: .time,      question: "Where does yesterday go? Is it still happening somewhere?"),

        // Home
        .init(id: "favorite-room",     category: .home,      question: "What's your favorite room in your home? Why that one?"),
        .init(id: "what-on-the-walls", category: .home,      question: "What's on the walls in your house? I'm curious."),

        // Practical life (Montessori-favored — child explains a daily task)
        .init(id: "where-shoes-go",    category: .practical, question: "Where do shoes go at night? Do they rest?",
              sensitivePeriods: [.practicalLife, .order]),
        .init(id: "doors-why",         category: .practical, question: "Why do doors close? Is it because they want to?",
              sensitivePeriods: [.practicalLife, .order]),
        .init(id: "water-tap",         category: .practical, question: "How does water know when to come out of the tap?",
              sensitivePeriods: [.practicalLife, .sensesRefinement]),
        .init(id: "soap-bubbles",      category: .practical, question: "Why does soap make bubbles? Are the bubbles soap or are they something else?",
              sensitivePeriods: [.sensesRefinement]),

        // Expanded practical-life set — explicit "teach me how" prompts.
        // Each maps to a real Montessori practical-life work. Articulating
        // the steps consolidates the child's own procedural knowledge.
        .init(id: "tie-shoes",         category: .practical, question: "How do you tie your shoes? I forget every time. Show me with words?",
              sensitivePeriods: [.practicalLife, .movement]),
        .init(id: "wash-hands",        category: .practical, question: "How do you wash hands? I keep getting it wrong. What's first?",
              sensitivePeriods: [.practicalLife]),
        .init(id: "make-sandwich",     category: .practical, question: "If I wanted to make a sandwich, what would I do first? And then?",
              sensitivePeriods: [.practicalLife, .order]),
        .init(id: "pour-water",        category: .practical, question: "How do you pour water without spilling? I always spill.",
              sensitivePeriods: [.practicalLife, .movement]),
        .init(id: "put-toys-away",     category: .practical, question: "When toys are everywhere, what do you do? Where do they each go?",
              sensitivePeriods: [.order, .practicalLife]),
        .init(id: "say-hello",         category: .practical, question: "When you meet someone new, what do you say? I don't know the rules.",
              sensitivePeriods: [.graceAndCourtesy]),
        .init(id: "say-thank-you",     category: .practical, question: "Why do people say thank you? What would happen if no one did?",
              sensitivePeriods: [.graceAndCourtesy]),
        .init(id: "share-snack",       category: .practical, question: "If you have one snack and a friend has none, what's the move?",
              sensitivePeriods: [.graceAndCourtesy]),
        .init(id: "wait-turn",         category: .practical, question: "Waiting is so hard. How do you do it without exploding?",
              sensitivePeriods: [.graceAndCourtesy]),
        .init(id: "say-sorry",         category: .practical, question: "When something goes wrong, what do you say? Is it always the same words?",
              sensitivePeriods: [.graceAndCourtesy]),

        // Expanded language wonders for the language sensitive period (0-6)
        .init(id: "favorite-word",     category: .practical, question: "What's your favorite word? I want to know what tastes good in your mouth.",
              sensitivePeriods: [.language]),
        .init(id: "rhyme-time",        category: .practical, question: "Can you say two words that sound the same at the end? I'll guess the third.",
              sensitivePeriods: [.language]),
        .init(id: "loud-quiet",        category: .practical, question: "What's a loud word? What's a quiet word? Are there rules?",
              sensitivePeriods: [.language, .sensesRefinement]),

        // Expanded sense-refinement wonders (2-4 sensitive period)
        .init(id: "soft-hard",         category: .practical, question: "What's the softest thing in your house? What's the hardest?",
              sensitivePeriods: [.sensesRefinement]),
        .init(id: "smell-good",        category: .practical, question: "What smells the best in your kitchen? Why that one?",
              sensitivePeriods: [.sensesRefinement]),
        .init(id: "warm-cold",         category: .practical, question: "Touch one warm thing and one cold thing — which is which?",
              sensitivePeriods: [.sensesRefinement, .practicalLife]),
    ]

    /// Random wonder, optionally constrained by category.
    public static func randomWonder(in category: Category? = nil) -> Wonder? {
        let pool = category.map { c in wonders.filter { $0.category == c } } ?? wonders
        return pool.randomElement()
    }

    /// Wonders the child has not been asked recently — caller passes the set
    /// of recently-asked wonder IDs from session memory.
    public static func freshWonder(excluding asked: Set<String>) -> Wonder? {
        let pool = wonders.filter { !asked.contains($0.id) }
        return pool.randomElement() ?? wonders.randomElement()
    }

    /// **The Montessori-aware picker.** Biases toward wonders tagged with
    /// the child's currently-active sensitive periods, falling back to
    /// any age-appropriate wonder if none of the period-tagged ones are
    /// fresh. Use this from rituals + the conversation loop instead of
    /// `randomWonder()` once a profile is in play.
    public static func pickForProfile(
        _ profile: OnboardingProfile,
        excluding asked: Set<String> = []
    ) -> Wonder? {
        let active = Set(profile.activeSensitivePeriods)
        let ageOk = wonders.filter { $0.minAge <= profile.childAge && !asked.contains($0.id) }

        // First-pass: wonders tagged with at least one active sensitive period
        let aligned = ageOk.filter { !active.intersection(Set($0.sensitivePeriods)).isEmpty }
        if let pick = aligned.randomElement() {
            return pick
        }

        // Fallback: any age-appropriate fresh wonder
        return ageOk.randomElement() ?? wonders.first
    }
}
