import Foundation

/// California SB 243 (effective Jan 1, 2026) requires AI chatbots used by
/// minors to "remind minors after at least every three hours of continuous
/// use to take a break." Wompy delivers this in-character — the legal
/// requirement is for the reminder to occur, not for it to sound like a
/// regulatory disclosure.
///
/// Triggered when `RitualContext.transcript.startedAt` is more than 3 hours
/// in the past AND the loop's break-reminder bookkeeping says we haven't
/// reminded recently.
public struct BreakReminderRitual: Ritual {
    public let id = "break-reminder"

    public init() {}

    /// Set by `ConversationLoop` when it's time to fire. The ritual itself
    /// is stateless. Stored in a `nonisolated(unsafe) var` because the loop
    /// guarantees serial access (one conversation = one actor) and tests
    /// run a single-threaded check.
    nonisolated(unsafe) public static var pending: Bool = false

    public func shouldFire(context: RitualContext) -> Bool {
        Self.pending
    }

    public func compose(context: RitualContext) -> [Turn] {
        Self.pending = false
        let line = "Hey. We've been talking a long time. My head is full. Maybe we both go look at something else for a bit, then come back?"
        return [Turn(speaker: .wompy, text: line)]
    }
}
