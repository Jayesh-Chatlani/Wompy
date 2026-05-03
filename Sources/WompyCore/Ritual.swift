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

    public init(
        graph: KnowledgeGraph,
        transcript: ConversationTranscript,
        turnsSinceLastDrift: Int = 0,
        turnsSinceLastAha: Int = 0,
        pendingAhaSubject: String? = nil,
        pendingDriftNode: KnowledgeNode? = nil,
        askedWonderIds: Set<String> = []
    ) {
        self.graph = graph
        self.transcript = transcript
        self.turnsSinceLastDrift = turnsSinceLastDrift
        self.turnsSinceLastAha = turnsSinceLastAha
        self.pendingAhaSubject = pendingAhaSubject
        self.pendingDriftNode = pendingDriftNode
        self.askedWonderIds = askedWonderIds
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
            AhaCelebrationRitual(),   // highest priority — fires immediately on Aha
            DriftRitual(),            // pre-empts regular reply if scheduler says so
            MorningWonderRitual(),    // session opener
            RecapRitual(),            // mid-session "remember when"
        ]
    }

    /// Returns the first ritual that wants to fire, in priority order.
    public func nextRitual(context: RitualContext) -> (any Ritual)? {
        rituals.first(where: { $0.shouldFire(context: context) })
    }
}
