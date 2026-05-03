import Foundation

/// The orchestrator. One `ConversationLoop` per session.
///
/// On each `respond(to:)`:
///   1. Append the child's turn to the transcript
///   2. Update knowledge graph (heuristic: any non-question child utterance
///      with a clear subject is a potential teaching)
///   3. Run AhaDetector → if it fires, set pendingAhaSubject
///   4. Ask DriftScheduler → if a drift is due, set pendingDriftNode
///   5. RitualEngine.nextRitual → if a ritual wants to fire, use that turn
///   6. Otherwise call LLMService with system prompt + last child message
///   7. Append Wompy's turn, update counters, return
public final class ConversationLoop {

    public let llm: LLMService
    public let graph: KnowledgeGraph
    public let wrongnessEngine: WrongnessEngine
    public let ahaDetector: AhaDetector
    public let driftScheduler: DriftScheduler
    public let ritualEngine: RitualEngine
    public private(set) var transcript: ConversationTranscript

    private var turnsSinceLastDrift: Int = 99   // start high so a drift can fire early
    private var turnsSinceLastAha: Int = 99
    private var askedWonderIds: Set<String> = []

    public init(
        llm: LLMService,
        graph: KnowledgeGraph,
        wrongnessEngine: WrongnessEngine = .init(),
        ahaDetector: AhaDetector = .init(),
        driftScheduler: DriftScheduler = .init(),
        ritualEngine: RitualEngine = .init(),
        transcript: ConversationTranscript = .init()
    ) {
        self.llm = llm
        self.graph = graph
        self.wrongnessEngine = wrongnessEngine
        self.ahaDetector = ahaDetector
        self.driftScheduler = driftScheduler
        self.ritualEngine = ritualEngine
        self.transcript = transcript
    }

    /// First turn opener. If the transcript is empty, fire the
    /// MorningWonderRitual (or whatever opener wins). Returns the Wompy turn.
    public func opener() -> Turn? {
        let context = makeContext()
        guard let ritual = ritualEngine.nextRitual(context: context) else { return nil }
        let turns = ritual.compose(context: context)
        for turn in turns { transcript.append(turn) }
        if let wonderRitual = ritual as? MorningWonderRitual {
            // Track which wonder we just asked so we don't repeat
            if let last = turns.last,
               let wonder = Curriculum.wonders.first(where: { last.text.contains($0.question) }) {
                askedWonderIds.insert(wonder.id)
            }
            _ = wonderRitual   // shut up the unused warning if any
        }
        return turns.last
    }

    /// Process one child utterance; return Wompy's reply turn.
    public func respond(to childUtterance: String) async throws -> Turn {
        let childTurn = Turn(speaker: .child, text: childUtterance)
        transcript.append(childTurn)

        // 1. Topic extraction (cheap heuristic; replace with LLM extraction
        //    in a future PR for production-quality use)
        let topic = Topic.cheapExtract(from: childUtterance)

        // 2. Heuristic teaching capture: if the utterance looks declarative
        //    (no leading "?" mark, has a subject), record it as a fact.
        let isDeclarative = !childUtterance.trimmingCharacters(in: .whitespaces).hasSuffix("?")
        if isDeclarative, !topic.subject.isEmpty {
            graph.recordTeaching(subject: topic.subject, fact: childUtterance, topicKind: topic.kind)
        }

        // 3. Aha detection (run before counters update)
        let (_, ahaFires) = ahaDetector.evaluate(
            latestChildUtterance: childUtterance,
            recentTurns: transcript.turns,
            topic: topic,
            graph: graph,
            turnsSinceLastAha: turnsSinceLastAha
        )

        // 4. Drift scheduling
        let driftNode = driftScheduler.shouldDrift(
            graph: graph,
            turnsSinceLastDrift: turnsSinceLastDrift,
            currentTopicSubject: topic.subject
        )

        // 5. Build ritual context
        let context = RitualContext(
            graph: graph,
            transcript: transcript,
            turnsSinceLastDrift: turnsSinceLastDrift,
            turnsSinceLastAha: turnsSinceLastAha,
            pendingAhaSubject: ahaFires ? topic.subject : nil,
            pendingDriftNode: driftNode,
            askedWonderIds: askedWonderIds
        )

        let wompyTurn: Turn
        if let ritual = ritualEngine.nextRitual(context: context) {
            // Ritual wins this turn
            let turns = ritual.compose(context: context)
            for turn in turns { transcript.append(turn) }
            wompyTurn = turns.last ?? Turn(speaker: .wompy, text: "Hm. I lost my thought. Help me?")
            // Bookkeeping
            if ritual.id == "drift", let driftNode {
                graph.recordDriftUsed(forSubject: driftNode.subject)
                turnsSinceLastDrift = 0
            } else {
                turnsSinceLastDrift += 1
            }
            if ritual.id == "aha" {
                turnsSinceLastAha = 0
            } else {
                turnsSinceLastAha += 1
            }
        } else {
            // Regular LLM-generated reply
            let wrongness = wrongnessEngine.confuse(about: topic, graph: graph)
            let system = CharacterBible.systemPrompt(.init(
                wrongness: wrongness,
                graph: graph,
                recentTurns: transcript.turns
            ))
            let text: String
            do {
                text = try await llm.reply(systemPrompt: system, userMessage: childUtterance)
            } catch {
                // Graceful degradation: use the engine's pre-rendered line so
                // Wompy never falls silent.
                text = wrongness.renderedLine.isEmpty
                    ? "Hm. I don't know what to do with that. Tell me more?"
                    : wrongness.renderedLine
            }
            wompyTurn = Turn(speaker: .wompy, text: text, wrongness: wrongness)
            transcript.append(wompyTurn)
            turnsSinceLastDrift += 1
            turnsSinceLastAha += 1
        }

        return wompyTurn
    }

    private func makeContext() -> RitualContext {
        RitualContext(
            graph: graph,
            transcript: transcript,
            turnsSinceLastDrift: turnsSinceLastDrift,
            turnsSinceLastAha: turnsSinceLastAha,
            askedWonderIds: askedWonderIds
        )
    }
}
