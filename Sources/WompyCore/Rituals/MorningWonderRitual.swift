import Foundation

/// First interaction of a session — Wompy opens by asking a curriculum
/// wonder. Sets the tone immediately: Wompy is curious, the child is the
/// expert.
public struct MorningWonderRitual: Ritual {
    public let id = "morning-wonder"

    public init() {}

    public func shouldFire(context: RitualContext) -> Bool {
        // Fire only at the very start of a session — before any child turn
        context.transcript.childTurns.isEmpty
    }

    public func compose(context: RitualContext) -> [Turn] {
        let wonder = Curriculum.freshWonder(excluding: context.askedWonderIds) ?? Curriculum.wonders[0]
        return [Turn(speaker: .wompy, text: "Hi. \(wonder.question)")]
    }
}
