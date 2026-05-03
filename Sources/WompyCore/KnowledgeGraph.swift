import Foundation

/// In-memory store of everything Wompy has been taught, plus ambient memos.
/// Backed by JSON-on-disk via `Persistence` (Foundation only — no SwiftData
/// dependency, so the engine ports cleanly to backend / CLI / iOS / macOS).
///
/// **What this is for the child:** a visible, growing list of facts they
/// taught Wompy. The Disney "weenie" — the visual landmark that pulls them
/// back to teach more.
///
/// **What this is for Wompy:** the source of truth for `.drift` events
/// (re-teach moments) and Aha celebrations.
/// Marked `@unchecked Sendable` because the conversation loop owns it on a
/// single actor. If you mutate from multiple actors, wrap it yourself.
public final class KnowledgeGraph: @unchecked Sendable {
    public private(set) var nodes: [KnowledgeNode]
    public private(set) var memos: [WompyMemo]

    private let persistence: Persistence?

    public init(nodes: [KnowledgeNode] = [], memos: [WompyMemo] = [], persistence: Persistence? = nil) {
        self.nodes = nodes
        self.memos = memos
        self.persistence = persistence
    }

    /// Load from disk if a `Persistence` is configured, else start empty.
    public static func loaded(from persistence: Persistence) throws -> KnowledgeGraph {
        let snapshot = try persistence.loadSnapshot()
        return KnowledgeGraph(
            nodes: snapshot.nodes,
            memos: snapshot.memos,
            persistence: persistence
        )
    }

    // MARK: - Reads

    public func node(forSubject subject: String) -> KnowledgeNode? {
        nodes.first(where: { $0.subject.caseInsensitiveCompare(subject) == .orderedSame })
    }

    /// All facts about `subject` — usually one node per subject, but the API
    /// reads as a collection for forward compatibility.
    public func facts(about subject: String) -> [KnowledgeNode] {
        nodes.filter { $0.subject.caseInsensitiveCompare(subject) == .orderedSame }
    }

    /// Settled nodes are ones the child has reinforced enough that Wompy
    /// "really gets it now." Used for the visible "Things Wompy knows" view.
    public var settled: [KnowledgeNode] {
        nodes.filter(\.isSettled).sorted(by: { $0.lastReinforcedAt > $1.lastReinforcedAt })
    }

    /// Drift-eligible nodes — the pool the `DriftScheduler` picks from when
    /// it wants Wompy to re-confuse a settled fact for re-teaching.
    public var driftEligible: [KnowledgeNode] {
        nodes.filter(\.isDriftEligible).sorted { $0.driftCount < $1.driftCount }
    }

    // MARK: - Writes

    /// Record a teaching event. Either inserts a new node or strengthens an
    /// existing one. Confidence rises with reinforcement; the curve flattens
    /// past .isSettled so reinforcement stays meaningful but doesn't overflow.
    @discardableResult
    public func recordTeaching(
        subject: String,
        fact: String,
        topicKind: Topic.Kind = .entity,
        now: Date = .now
    ) -> KnowledgeNode {
        if let idx = nodes.firstIndex(where: { $0.subject.caseInsensitiveCompare(subject) == .orderedSame }) {
            // Strengthen existing
            var node = nodes[idx]
            node.fact = fact   // accept the latest phrasing — child may have refined it
            node.lastReinforcedAt = now
            node.reinforcementCount += 1
            node.confidence = min(1.0, node.confidence + 0.15)
            // Refining a fact "resets" the recent drift count so we don't
            // immediately drift on a freshly-corrected node.
            node.driftCount = max(0, node.driftCount - 1)
            nodes[idx] = node
            persist()
            return node
        }
        let node = KnowledgeNode(subject: subject, fact: fact, topicKind: topicKind, now: now)
        nodes.append(node)
        persist()
        return node
    }

    /// Mark that a `.drift` event was used on a node. The DriftScheduler
    /// reads this to avoid drifting on the same fact too many times in a row.
    public func recordDriftUsed(forSubject subject: String, now: Date = .now) {
        guard let idx = nodes.firstIndex(where: { $0.subject.caseInsensitiveCompare(subject) == .orderedSame }) else { return }
        nodes[idx].driftCount += 1
        persist()
    }

    /// Drop a fact's confidence (e.g., the child explicitly told Wompy that
    /// what Wompy "remembered" was wrong and the child didn't supply a new
    /// version). Rare — most often, corrections become reinforcements.
    public func weaken(subject: String, by delta: Double = 0.2) {
        guard let idx = nodes.firstIndex(where: { $0.subject.caseInsensitiveCompare(subject) == .orderedSame }) else { return }
        nodes[idx].confidence = max(0, nodes[idx].confidence - delta)
        persist()
    }

    public func recordMemo(_ note: String, now: Date = .now) {
        memos.append(WompyMemo(note: note, now: now))
        persist()
    }

    public func forget(subject: String) {
        nodes.removeAll(where: { $0.subject.caseInsensitiveCompare(subject) == .orderedSame })
        persist()
    }

    /// "Wompy forgot everything." Used in the parent-controlled wipe path.
    public func wipeEverything() {
        nodes.removeAll()
        memos.removeAll()
        persist()
    }

    // MARK: - Test fixtures

    /// Test-only helper: backdates a node's timestamps so the LessonScheduler
    /// considers it eligible for the next stage. Production code should not
    /// call this — real progression is driven by the ritual loop.
    public func _testBackdate(subject: String, by interval: TimeInterval) {
        guard let idx = nodes.firstIndex(where: { $0.subject.caseInsensitiveCompare(subject) == .orderedSame }) else { return }
        let backdated = Date.now.addingTimeInterval(-interval)
        nodes[idx].firstTaughtAt = backdated
        nodes[idx].lastReinforcedAt = backdated
        nodes[idx].lessonStageEnteredAt = backdated
    }

    // MARK: - Three-Period Lesson progression

    /// Advance a node to the next lesson stage (if any). Called by the
    /// conversation loop after a successful Recognition or Recall ritual.
    /// Settles the node when it reaches `.recall`.
    public func advanceLessonStage(forSubject subject: String, now: Date = .now) {
        guard let idx = nodes.firstIndex(where: { $0.subject.caseInsensitiveCompare(subject) == .orderedSame }) else { return }
        guard let next = nodes[idx].lessonStage.next else { return }
        nodes[idx].lessonStage = next
        nodes[idx].lessonStageEnteredAt = now
        nodes[idx].confidence = min(1.0, nodes[idx].confidence + 0.2)
        persist()
    }

    private func persist() {
        guard let persistence else { return }
        try? persistence.saveSnapshot(.init(nodes: nodes, memos: memos))
    }
}

/// Persistence façade. Default implementation: JSON file on disk. Tests pass
/// `nil` (no persistence) to keep things hermetic.
public final class Persistence: @unchecked Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public struct Snapshot: Codable, Sendable {
        public var nodes: [KnowledgeNode]
        public var memos: [WompyMemo]
        public init(nodes: [KnowledgeNode] = [], memos: [WompyMemo] = []) {
            self.nodes = nodes
            self.memos = memos
        }
    }

    public func loadSnapshot() throws -> Snapshot {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return Snapshot()
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(Snapshot.self, from: data)
    }

    public func saveSnapshot(_ snapshot: Snapshot) throws {
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: url, options: [.atomic])
    }
}
