import Foundation
import WompyCore

// CLI entry point — talk to Wompy in your terminal.
//
// Defaults: MockLLMService (deterministic, no network, no API key).
// Set ANTHROPIC_API_KEY in the environment to swap in real Claude.
// Set WOMPY_BRAIN to a file path to persist Wompy's knowledge across sessions
// (default: ./wompy_brain.json).

@main
struct WompyCLI {
    static func main() async {
        let env = ProcessInfo.processInfo.environment

        // Banner
        print(banner)

        // Persistence
        let brainPath = env["WOMPY_BRAIN"] ?? "wompy_brain.json"
        let brainURL = URL(fileURLWithPath: brainPath)
        let persistence = Persistence(url: brainURL)
        let graph: KnowledgeGraph
        do {
            graph = try KnowledgeGraph.loaded(from: persistence)
            if !graph.nodes.isEmpty {
                print("(loaded \(graph.nodes.count) thing(s) Wompy already knows from \(brainPath))\n")
            }
        } catch {
            graph = KnowledgeGraph(persistence: persistence)
            print("(starting Wompy with a fresh brain — \(brainPath) was unreadable: \(error.localizedDescription))\n")
        }

        // LLM selection
        let llm: LLMService
        let llmName: String
        if let key = env["ANTHROPIC_API_KEY"], !key.isEmpty {
            do {
                llm = try AnthropicLLMService()
                llmName = "Anthropic Claude (real)"
            } catch {
                print("(could not init AnthropicLLMService: \(error.localizedDescription) — falling back to MockLLM)")
                llm = MockLLMService(graph: graph)
                llmName = "MockLLM (deterministic)"
            }
        } else {
            llm = MockLLMService(graph: graph)
            llmName = "MockLLM (deterministic; set ANTHROPIC_API_KEY for real Claude)"
        }
        print("(running with: \(llmName))\n")

        // Conversation loop
        let loop = ConversationLoop(llm: llm, graph: graph)

        // Opener
        if let opener = loop.opener() {
            print("Wompy: \(opener.text)\n")
        }

        print("(type your reply, or one of: 'brain', 'portrait', 'report', 'wipe', 'quit')\n")

        // REPL
        while true {
            print("You: ", terminator: "")
            guard let raw = readLine() else { break }
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            switch line.lowercased() {
            case "quit", "exit", "bye":
                print("\nWompy: Wait — bye? Already? ...Okay. Bye. Tell me more next time.")
                return
            case "brain":
                printBrain(graph: graph)
                continue
            case "portrait":
                printPortrait(loop: loop)
                continue
            case "report":
                let report = loop.renderSessionReport()
                print("\n\(report)")
                continue
            case "wipe":
                graph.wipeEverything()
                print("(wiped Wompy's brain. He'll start over.)")
                continue
            default:
                break
            }
            do {
                let reply = try await loop.respond(to: line)
                print("Wompy: \(reply.text)\n")
            } catch {
                print("(error: \(error.localizedDescription))\n")
            }
        }
    }

    static func printPortrait(loop: ConversationLoop) {
        let p = loop.portrait
        print("\nWompy's portrait of you:")
        if !p.hasEnoughSignal {
            print("  (not enough signal yet — keep talking; portrait builds over ~6 turns)\n")
            return
        }
        if !p.interests.isEmpty {
            print("  Interests: \(p.interests.joined(separator: ", "))")
        }
        if !p.people.isEmpty {
            print("  People you mention: \(p.people.joined(separator: ", "))")
        }
        print("  Total turns: \(p.totalChildTurns)  ·  avg words/turn: \(String(format: "%.1f", p.averageWordsPerTurn))")
        if !p.moodArc.isEmpty {
            let avg = p.moodArc.reduce(0, +) / Double(p.moodArc.count)
            print("  Recent mood arc avg: \(String(format: "%.2f", avg))")
        }
        print("")
    }

    static let banner = """
    ─────────────────────────────────────────────────
       WOMPY  ·  he doesn't know much. teach him.
    ─────────────────────────────────────────────────
    """

    static func printBrain(graph: KnowledgeGraph) {
        let settled = graph.settled
        let recent = graph.nodes.filter { !$0.isSettled }.sorted(by: { $0.lastReinforcedAt > $1.lastReinforcedAt })
        print("\nWompy's brain:")
        if settled.isEmpty && recent.isEmpty {
            print("  (empty — teach him something!)\n")
            return
        }
        if !settled.isEmpty {
            print("  Things he really gets now:")
            for n in settled {
                print("    \(n.subject): \(n.fact)  (×\(n.reinforcementCount) taught)")
            }
        }
        if !recent.isEmpty {
            print("  Things he's still figuring out:")
            for n in recent {
                print("    \(n.subject): \(n.fact)")
            }
        }
        print("")
    }
}
