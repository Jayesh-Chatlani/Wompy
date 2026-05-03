import Foundation

/// The orchestrator. One `ConversationLoop` per session.
///
/// Per turn:
///   1. Append the child's turn to the transcript
///   2. Safety filter on child input (flag concerns; child is never censored)
///   3. Update knowledge graph with any teaching
///   4. AhaDetector → maybe set pendingAhaSubject
///   5. LessonScheduler → maybe set pendingLessonAttempt (Recognition/Recall)
///   6. DriftScheduler → maybe set pendingDriftNode
///   7. BreakReminder timing → maybe set BreakReminderRitual.pending
///   8. RitualEngine.nextRitual → if a ritual wants to fire, use that turn
///   9. Otherwise call LLMService with system prompt (passes Wrongness through)
///  10. Safety filter on Wompy output (block + redirect if needed)
///  11. Append Wompy's turn, update counters, advance lesson stages, return
public final class ConversationLoop {

    public let llm: LLMService
    public let graph: KnowledgeGraph
    public let wrongnessEngine: WrongnessEngine
    public let ahaDetector: AhaDetector
    public let driftScheduler: DriftScheduler
    public let lessonScheduler: LessonScheduler
    public let ritualEngine: RitualEngine
    public let safety: SafetyFilter
    public let antiHelp: AntiHelpFilter
    public let abstractDetector: AbstractAnswerDetector
    public let extractor: any TeachingExtractor
    public let portraitBuilder: ChildPortraitBuilder
    public var profile: OnboardingProfile
    public private(set) var transcript: ConversationTranscript
    /// Multi-turn topic threading + anaphora resolution.
    public private(set) var thread: TopicThread = .init()
    /// Concerns flagged by SafetyFilter on either side this session — surfaced
    /// to parents via `SessionReporter`.
    public private(set) var sessionSafetyFlags: [SafetyFilter.Concern] = []

    private var turnsSinceLastDrift: Int = 99
    private var turnsSinceLastAha: Int = 99
    private var turnsSinceLastLesson: Int = 99
    private var askedWonderIds: Set<String> = []
    private var lastBreakReminderAt: Date?

    /// SB 243 break-reminder cadence: at least every 3 hours of continuous use.
    /// Public so tests / iOS app shells can override for debugging.
    public var breakReminderInterval: TimeInterval = 3 * 60 * 60

    public init(
        llm: LLMService,
        graph: KnowledgeGraph,
        wrongnessEngine: WrongnessEngine = .init(),
        ahaDetector: AhaDetector = .init(),
        driftScheduler: DriftScheduler = .init(),
        lessonScheduler: LessonScheduler = .init(),
        ritualEngine: RitualEngine = .init(),
        safety: SafetyFilter = .init(),
        antiHelp: AntiHelpFilter = .init(),
        abstractDetector: AbstractAnswerDetector = .init(),
        extractor: (any TeachingExtractor)? = nil,
        portraitBuilder: ChildPortraitBuilder? = nil,
        profile: OnboardingProfile = .default,
        transcript: ConversationTranscript = .init()
    ) {
        self.llm = llm
        self.graph = graph
        self.wrongnessEngine = wrongnessEngine
        self.ahaDetector = ahaDetector
        self.driftScheduler = driftScheduler
        self.lessonScheduler = lessonScheduler
        self.ritualEngine = ritualEngine
        self.safety = safety
        self.antiHelp = antiHelp
        self.abstractDetector = abstractDetector
        self.extractor = extractor ?? HeuristicTeachingExtractor()
        self.portraitBuilder = portraitBuilder ?? ChildPortraitBuilder()
        self.profile = profile
        self.transcript = transcript
    }

    /// First turn opener. AIDisclosureRitual usually wins on first session;
    /// otherwise MorningWonderRitual.
    public func opener() -> Turn? {
        let context = makeContext(now: .now)
        guard let ritual = ritualEngine.nextRitual(context: context) else { return nil }
        let turns = ritual.compose(context: context)
        for turn in turns { transcript.append(turn) }
        // Track the wonder if we asked one
        if let last = turns.last,
           let wonder = Curriculum.wonders.first(where: { last.text.contains($0.question) }) {
            askedWonderIds.insert(wonder.id)
        }
        return turns.last
    }

    /// Process one child utterance; return Wompy's reply turn.
    public func respond(to childUtterance: String, now: Date = .now) async throws -> Turn {
        // 1. Append child turn
        let childTurn = Turn(speaker: .child, text: childUtterance)
        transcript.append(childTurn)

        // 2. Safety filter on child input — never censors, just flags.
        //    Flags accumulate so SessionReporter can surface them to parents.
        let inputVerdict = safety.evaluateChildInput(childUtterance)
        sessionSafetyFlags.append(contentsOf: inputVerdict.concerns)

        // 3. Topic extraction (now richer — TeachingExtractor) + multi-turn
        //    topic threading (anaphora resolution: "she barks" → Luna).
        let extraction = (try? await extractor.extract(from: childUtterance))
            ?? TeachingExtraction(topic: Topic.cheapExtract(from: childUtterance), isTeaching: false)
        let topic = thread.resolve(rawUtterance: childUtterance, extracted: extraction.topic)

        if extraction.isTeaching, !topic.subject.isEmpty {
            graph.recordTeaching(subject: topic.subject, fact: childUtterance, topicKind: topic.kind)
        }

        // Update child portrait (interests, total turns, avg words)
        portraitBuilder.observe(turn: childTurn, graph: graph)

        // 4. Aha detection
        let (_, ahaFires) = ahaDetector.evaluate(
            latestChildUtterance: childUtterance,
            recentTurns: transcript.turns,
            topic: topic,
            graph: graph,
            turnsSinceLastAha: turnsSinceLastAha
        )

        // 5. Three-Period progression
        let pendingLesson = lessonScheduler.nextLessonNode(
            graph: graph,
            turnsSinceLastLesson: turnsSinceLastLesson,
            now: now
        )

        // 6. Drift
        let driftNode = driftScheduler.shouldDrift(
            graph: graph,
            turnsSinceLastDrift: turnsSinceLastDrift,
            currentTopicSubject: topic.subject
        )

        // 7. Break reminder (SB 243): every 3h of session time, fire once
        let sessionAge = now.timeIntervalSince(transcript.startedAt)
        let lastReminderAge = lastBreakReminderAt.map { now.timeIntervalSince($0) } ?? .greatestFiniteMagnitude
        if sessionAge >= breakReminderInterval && lastReminderAge >= breakReminderInterval {
            BreakReminderRitual.pending = true
        }

        // 8. Build context + pick a ritual
        let context = RitualContext(
            graph: graph,
            transcript: transcript,
            turnsSinceLastDrift: turnsSinceLastDrift,
            turnsSinceLastAha: turnsSinceLastAha,
            pendingAhaSubject: ahaFires ? topic.subject : nil,
            pendingDriftNode: driftNode,
            askedWonderIds: askedWonderIds,
            pendingLessonAttempt: pendingLesson,
            profile: profile
        )

        let wompyTurn: Turn
        if let ritual = ritualEngine.nextRitual(context: context) {
            let turns = ritual.compose(context: context)
            for turn in turns { transcript.append(turn) }
            let candidate = turns.last ?? Turn(speaker: .wompy, text: "Hm. I lost my thought. Help me?")
            wompyTurn = applySafetyAndAppend(candidate, now: now)

            // Bookkeeping based on which ritual fired
            switch ritual.id {
            case "drift":
                if let driftNode { graph.recordDriftUsed(forSubject: driftNode.subject) }
                turnsSinceLastDrift = 0
            case "aha":
                turnsSinceLastAha = 0
                // Aha implicitly counts as engaging the recalled subject
                if let subj = context.pendingAhaSubject {
                    graph.advanceLessonStage(forSubject: subj, now: now)
                }
            case "recognition", "recall":
                turnsSinceLastLesson = 0
                if let attempt = pendingLesson {
                    graph.advanceLessonStage(forSubject: attempt.node.subject, now: now)
                }
            case "break-reminder":
                lastBreakReminderAt = now
            default:
                turnsSinceLastDrift += 1
                turnsSinceLastAha += 1
                turnsSinceLastLesson += 1
            }
        } else {
            // 9. Regular LLM-generated reply, with chosen wrongness in flight
            let wrongness = wrongnessEngine.confuse(about: topic, graph: graph)
            let system = CharacterBible.systemPrompt(.init(
                wrongness: wrongness,
                graph: graph,
                recentTurns: transcript.turns
            ))
            let text: String
            do {
                text = try await llm.reply(systemPrompt: system, userMessage: childUtterance, wrongness: wrongness)
            } catch {
                text = wrongness.renderedLine.isEmpty
                    ? "Hm. I don't know what to do with that. Tell me more?"
                    : wrongness.renderedLine
            }
            let candidate = Turn(speaker: .wompy, text: text, wrongness: wrongness)
            // Note: we don't append the candidate here — applySafetyAndAppend does it after filtering.
            // But we already removed the "transcript.append(turn)" from the ritual path above; for the
            // LLM path we hand the raw candidate straight in and let applySafetyAndAppend do its thing.
            wompyTurn = applySafetyAndAppend(candidate, now: now)
            turnsSinceLastDrift += 1
            turnsSinceLastAha += 1
            turnsSinceLastLesson += 1
        }

        return wompyTurn
    }

    /// Run Wompy's prospective output through layered filters and append.
    /// Order: Safety (legal) → AntiHelp (pedagogical). Safety wins ties.
    private func applySafetyAndAppend(_ candidate: Turn, now: Date) -> Turn {
        let safetyVerdict = safety.evaluateWompyOutput(candidate.text)
        sessionSafetyFlags.append(contentsOf: safetyVerdict.concerns)
        let safeText: String
        if !safetyVerdict.allowed {
            safeText = safetyVerdict.redirection ?? SafetyFilter.safeRedirection
        } else {
            // Safety passed → check anti-help / anti-praise
            let helpVerdict = antiHelp.evaluate(candidate.text)
            safeText = helpVerdict.isHelpful
                ? (helpVerdict.redirection ?? candidate.text)
                : candidate.text
        }
        let final = Turn(speaker: .wompy, text: safeText, wrongness: candidate.wrongness, now: now)
        if let lastIdx = transcript.turns.indices.last,
           transcript.turns[lastIdx].id == candidate.id {
            transcript.turns[lastIdx] = final
        } else {
            transcript.append(final)
        }
        return final
    }

    private func makeContext(now: Date) -> RitualContext {
        RitualContext(
            graph: graph,
            transcript: transcript,
            turnsSinceLastDrift: turnsSinceLastDrift,
            turnsSinceLastAha: turnsSinceLastAha,
            askedWonderIds: askedWonderIds,
            profile: profile
        )
    }

    /// Render a parent-readable session report. Caller writes the file.
    public func renderSessionReport(now: Date = .now) -> String {
        SessionReporter.markdown(
            transcript: transcript,
            graph: graph,
            portrait: portraitBuilder.portrait,
            profile: profile,
            safetyFlags: sessionSafetyFlags,
            now: now
        )
    }

    /// Snapshot of the child portrait. Surfaced in CLI + iOS app shell.
    public var portrait: ChildPortrait { portraitBuilder.portrait }
}
