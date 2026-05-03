import Foundation

/// California SB 243 (effective Jan 1, 2026) requires AI chatbots that may
/// interact with minors to "clearly notify underage users that they are
/// communicating with AI." This ritual fires once per profile, on the first
/// session, and records consent. Stays in Wompy's voice (no legalese).
///
/// We do this in-character because the alternative — a modal alert with
/// terms of service text — would feel hostile to a child and erode trust.
/// The legal requirement is *clear notification*; clarity does not have to
/// look like a lawyer wrote it.
public struct AIDisclosureRitual: Ritual {
    public let id = "ai-disclosure"

    public init() {}

    public func shouldFire(context: RitualContext) -> Bool {
        // Only on the very first turn, and only if the profile hasn't
        // already recorded consent.
        context.transcript.childTurns.isEmpty && context.profile.consentedAt == nil
    }

    public func compose(context: RitualContext) -> [Turn] {
        let line = "Hi. Quick thing first — I'm Wompy. I'm not a real person; I'm a small AI friend who lives in your phone. I don't know much. You'll teach me. Is that okay?"
        return [Turn(speaker: .wompy, text: line)]
    }
}
