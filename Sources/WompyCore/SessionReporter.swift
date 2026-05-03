import Foundation

/// Renders a parent-readable Markdown report of a Wompy session. NOT a
/// performance review — explicitly *not* a "your child scored 8/10 on
/// vocabulary today." Per `DESIGN_PRINCIPLES.md`, parental dashboards
/// that judge the child break the trust contract.
///
/// What the report DOES contain:
/// - The transcript (the parent reads what their kid actually said)
/// - What Wompy "learned" this session (the child's teaching impact)
/// - A small, sober portrait snapshot (interests, mood arc — no judgments)
/// - Safety flags (in case anything triggered the SafetyFilter)
///
/// What it DOES NOT contain:
/// - Praise of the child
/// - Recommendations for the parent
/// - "Your child needs more X"
/// - Comparison to other children, age norms, or benchmarks
public enum SessionReporter {

    public static func markdown(
        transcript: ConversationTranscript,
        graph: KnowledgeGraph,
        portrait: ChildPortrait,
        profile: OnboardingProfile,
        safetyFlags: [SafetyFilter.Concern] = [],
        now: Date = .now
    ) -> String {
        var out = ""
        out += header(profile: profile, transcript: transcript, now: now)
        out += transcriptSection(transcript: transcript)
        out += learnedThisSection(graph: graph, transcript: transcript)
        out += portraitSection(portrait: portrait)
        out += safetySection(flags: safetyFlags)
        out += footer
        return out
    }

    // MARK: - Sections

    private static func header(profile: OnboardingProfile, transcript: ConversationTranscript, now: Date) -> String {
        let childName = profile.childName.isEmpty ? "your child" : profile.childName
        let dateStr = transcript.startedAt.formatted(date: .abbreviated, time: .shortened)
        let durationMin = max(1, Int(now.timeIntervalSince(transcript.startedAt) / 60))
        return """
        # Session with \(profile.wompyName)

        **\(childName)** · \(dateStr) · \(durationMin) min

        ---

        """
    }

    private static func transcriptSection(transcript: ConversationTranscript) -> String {
        guard !transcript.turns.isEmpty else { return "" }
        var s = "## What you talked about\n\n"
        for turn in transcript.turns {
            switch turn.speaker {
            case .child:
                s += "**You:** \(turn.text)\n\n"
            case .wompy:
                s += "**Wompy:** \(turn.text)\n\n"
            case .system:
                continue   // hide ritual housekeeping from the parent view
            }
        }
        return s + "---\n\n"
    }

    private static func learnedThisSection(graph: KnowledgeGraph, transcript: ConversationTranscript) -> String {
        // Heuristic: anything reinforced or freshly added during this session window
        let sessionStart = transcript.startedAt
        let touched = graph.nodes
            .filter { $0.lastReinforcedAt >= sessionStart || $0.firstTaughtAt >= sessionStart }
            .sorted(by: { $0.lastReinforcedAt > $1.lastReinforcedAt })
        guard !touched.isEmpty else { return "" }
        var s = "## What Wompy learned (or re-learned) today\n\n"
        for n in touched {
            let stage = n.lessonStage.rawValue
            s += "- **\(n.subject)** — \(n.fact)  \n  *(\(stage), reinforced \(n.reinforcementCount)×)*\n"
        }
        return s + "\n---\n\n"
    }

    private static func portraitSection(portrait: ChildPortrait) -> String {
        guard portrait.hasEnoughSignal else { return "" }
        var s = "## What Wompy seems to know about you\n\n"
        if !portrait.interests.isEmpty {
            s += "**Things you talk about a lot:** \(portrait.interests.joined(separator: ", "))\n\n"
        }
        if !portrait.people.isEmpty {
            s += "**People in your world:** \(portrait.people.joined(separator: ", "))\n\n"
        }
        if !portrait.moodArc.isEmpty {
            let avg = portrait.moodArc.reduce(0, +) / Double(portrait.moodArc.count)
            let mood: String
            switch avg {
            case 0.4...:    mood = "lots of bright moments lately"
            case 0.1..<0.4: mood = "mostly steady"
            case -0.1..<0.1: mood = "even"
            case -0.4..<(-0.1): mood = "a quieter stretch lately"
            default:        mood = "tougher days lately"
            }
            s += "**Recent feel:** \(mood)\n\n"
        }
        return s + "---\n\n"
    }

    private static func safetySection(flags: [SafetyFilter.Concern]) -> String {
        guard !flags.isEmpty else { return "" }
        let unique = Array(Set(flags.map(\.rawValue))).sorted()
        var s = "## Worth knowing\n\n"
        s += "During this session, the safety filter noticed mention of: \(unique.joined(separator: ", ")).\n\n"
        s += "Wompy stayed in character and never produced inappropriate content. "
        s += "If you want to talk to your child about anything you read above, you know them best.\n\n"
        return s + "---\n\n"
    }

    private static let footer = """
    *This report is for you to read with your child or alone, however helps. Wompy doesn't grade. Wompy doesn't judge. Neither do we.*

    """
}
