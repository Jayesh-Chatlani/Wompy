import Foundation

/// A scripted moment Wompy can perform that's *not* a regular LLM-generated
/// reply. Same protocol pattern as Babaru's RitualEngine, but tuned for
/// Wompy's voice: rituals are short, child-paced, and always invite a child
/// reply.
///
/// Starter rituals:
/// - `MorningWonderRitual` — first interaction of the day, Wompy asks a
///   curriculum wonder
/// - `RecapRitual` — surfaces a recent memo / settled fact and asks a
///   follow-up
/// - `DriftRitual` — surfaces a drift event scheduled by `DriftScheduler`
/// - `AhaCelebrationRitual` — fires immediately after `AhaDetector.fires`
///   evaluates true
public protocol Ritual: Sendable {
    var id: String { get }
    /// Ritual chooses whether it should fire given current context.
    func shouldFire(context: RitualContext) -> Bool
    /// Render the ritual as a Wompy turn (or two).
    func compose(context: RitualContext) -> [Turn]
}

/// Context bundle passed to every ritual. Not Sendable — carries a reference
/// to the KnowledgeGraph (a class). Rituals are invoked synchronously by the
/// conversation loop on whichever actor owns it.
public struct RitualContext {
    public var graph: KnowledgeGraph
    public var transcript: ConversationTranscript
    public var turnsSinceLastDrift: Int
    public var turnsSinceLastAha: Int
    public var pendingAhaSubject: String?
    public var pendingDriftNode: KnowledgeNode?
    public var askedWonderIds: Set<String>
    /// If `LessonScheduler` says it's time to drive a Three-Period progression
    /// this turn, the chosen node + the stage we're attempting to advance to.
    /// Read by `RecognitionRitual` and `RecallRitual`.
    public var pendingLessonAttempt: (node: KnowledgeNode, attempting: LessonStage)?
    /// Profile of the child Wompy is talking to (age, name). Drives sensitive-
    /// period curriculum bias and onboarding-aware behavior.
    public var profile: OnboardingProfile

    public init(
        graph: KnowledgeGraph,
        transcript: ConversationTranscript,
        turnsSinceLastDrift: Int = 0,
        turnsSinceLastAha: Int = 0,
        pendingAhaSubject: String? = nil,
        pendingDriftNode: KnowledgeNode? = nil,
        askedWonderIds: Set<String> = [],
        pendingLessonAttempt: (node: KnowledgeNode, attempting: LessonStage)? = nil,
        profile: OnboardingProfile = .default
    ) {
        self.graph = graph
        self.transcript = transcript
        self.turnsSinceLastDrift = turnsSinceLastDrift
        self.turnsSinceLastAha = turnsSinceLastAha
        self.pendingAhaSubject = pendingAhaSubject
        self.pendingDriftNode = pendingDriftNode
        self.askedWonderIds = askedWonderIds
        self.pendingLessonAttempt = pendingLessonAttempt
        self.profile = profile
    }
}

/// Composable engine that picks the right ritual for the moment, if any.
public struct RitualEngine: Sendable {

    public var rituals: [any Ritual]

    public init(rituals: [any Ritual] = Self.defaultRituals) {
        self.rituals = rituals
    }

    public static var defaultRituals: [any Ritual] {
        [
            AIDisclosureRitual(),       // legal: SB 243 — first session must disclose AI
            BreakReminderRitual(),      // legal: SB 243 — every 3h continuous use
            AhaCelebrationRitual(),     // highest pedagogical priority on success
            RecallRitual(),             // Three-Period Period 3 (highest pedagogy)
            RecognitionRitual(),        // Three-Period Period 2
            DriftRitual(),              // re-teach moment for settled facts
            MorningWonderRitual(),      // session opener
            RecapRitual(),              // mid-session "remember when"
        ]
    }

    /// Returns the first ritual that wants to fire, in priority order.
    public func nextRitual(context: RitualContext) -> (any Ritual)? {
        rituals.first(where: { $0.shouldFire(context: context) })
    }
}
