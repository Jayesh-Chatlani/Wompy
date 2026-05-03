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

        public init(id: String, category: Category, question: String, minAge: Int = 4) {
            self.id = id
            self.category = category
            self.question = question
            self.minAge = minAge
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

        // Practical life (Montessori-favored)
        .init(id: "where-shoes-go",    category: .practical, question: "Where do shoes go at night? Do they rest?"),
        .init(id: "doors-why",         category: .practical, question: "Why do doors close? Is it because they want to?"),
        .init(id: "water-tap",         category: .practical, question: "How does water know when to come out of the tap?"),
        .init(id: "soap-bubbles",      category: .practical, question: "Why does soap make bubbles? Are the bubbles soap or are they something else?"),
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
}
