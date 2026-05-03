import Foundation

/// Maria Montessori's *sensitive periods* — developmental windows during
/// which a child is uniquely receptive to learning specific kinds of things.
/// Wompy biases the curriculum-wonder picker by the child's current period.
///
/// Sources: AMS, AMI, Mansio Geneva. Ages are approximate and overlap
/// substantially — Maria's own writings emphasize they're observational
/// patterns, not strict developmental boundaries.
public enum SensitivePeriod: String, Sendable, Codable, CaseIterable {
    /// Spoken language acquisition. Peaks 0-3, continues to 6.
    case language
    /// Routine, predictability, organization. Peaks 18mo-3yr, continues to 5.
    case order
    /// Gross then fine motor coordination. 0-4.5.
    case movement
    /// Discrimination of taste, sound, smell, sight, touch. 2-4.
    case sensesRefinement
    /// Fascination with tiny details + small things. 1-4.
    case smallObjects
    /// Practical-life skills + independence. 2.5-6.
    case practicalLife
    /// Greetings, manners, social interaction. 2.5-6.
    case graceAndCourtesy
    /// Cosmic education + abstraction (after age 6, second plane).
    case imagination

    /// Periods that are typically active for a child at the given age (years).
    /// Multiple periods overlap — that's Maria's actual observational framing.
    public static func active(forAge age: Int) -> [SensitivePeriod] {
        switch age {
        case 0...1:
            return [.language, .order, .movement, .smallObjects]
        case 2:
            return [.language, .order, .movement, .smallObjects, .sensesRefinement, .practicalLife, .graceAndCourtesy]
        case 3:
            return [.language, .order, .movement, .sensesRefinement, .smallObjects, .practicalLife, .graceAndCourtesy]
        case 4:
            return [.language, .movement, .sensesRefinement, .practicalLife, .graceAndCourtesy]
        case 5:
            return [.language, .practicalLife, .graceAndCourtesy]
        case 6:
            return [.language, .practicalLife, .graceAndCourtesy, .imagination]
        case 7...12:
            return [.imagination, .graceAndCourtesy]
        default:
            return [.language, .practicalLife]
        }
    }
}

/// Profile of the child Wompy is talking to. Set during onboarding (or
/// defaults if onboarding skipped).
public struct OnboardingProfile: Sendable, Hashable, Codable {
    public var childName: String
    public var childAge: Int
    public var wompyName: String
    public var consentedAt: Date?

    public init(childName: String = "", childAge: Int = 5, wompyName: String = "Wompy", consentedAt: Date? = nil) {
        self.childName = childName
        self.childAge = childAge
        self.wompyName = wompyName
        self.consentedAt = consentedAt
    }

    /// Sensible default for sessions where no profile has been collected.
    /// Age 5 is the median of the practical-life sensitive period; safe pick.
    public static let `default` = OnboardingProfile()

    public var activeSensitivePeriods: [SensitivePeriod] {
        SensitivePeriod.active(forAge: childAge)
    }
}
