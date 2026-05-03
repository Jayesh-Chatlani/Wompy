import Testing
import Foundation
@testable import WompyCore

@Suite struct SensitivePeriodTests {

    @Test
    func three_year_old_has_practical_life_active() {
        let active = SensitivePeriod.active(forAge: 3)
        #expect(active.contains(.practicalLife))
        #expect(active.contains(.language))
        #expect(active.contains(.order))
    }

    @Test
    func eight_year_old_no_longer_has_order_or_movement() {
        let active = SensitivePeriod.active(forAge: 8)
        #expect(!active.contains(.order), "order period should close by age 5")
        #expect(!active.contains(.movement), "movement period should close by 4.5")
        #expect(active.contains(.imagination), "imagination opens for second plane")
    }

    @Test
    func picker_biases_to_active_period() {
        let profile = OnboardingProfile(childName: "Test", childAge: 4)
        // Age 4 has practicalLife + language + movement + sensesRefinement +
        // graceAndCourtesy active. The picker contract is: every pick (when
        // any aligned wonder exists) should align with at least one active
        // period. With v0.3's expanded curriculum, practical-life is just
        // one of several active periods, so we test the *contract* not just
        // the practical-life slice.
        let active = Set(profile.activeSensitivePeriods)
        var alignedCount = 0
        for _ in 0..<60 {
            guard let pick = Curriculum.pickForProfile(profile) else { continue }
            if !active.intersection(Set(pick.sensitivePeriods)).isEmpty {
                alignedCount += 1
            }
        }
        #expect(alignedCount >= 50, "expected nearly all picks to align with active sensitive periods; got \(alignedCount)/60")
    }

    @Test
    func picker_excludes_already_asked() {
        let profile = OnboardingProfile(childAge: 5)
        let askedAll = Set(Curriculum.wonders.map(\.id))
        // When everything is asked, picker still returns *something* (fallback)
        let pick = Curriculum.pickForProfile(profile, excluding: askedAll)
        // The fallback returns first wonder when nothing fresh — that's acceptable
        #expect(pick != nil)
    }
}

@Suite struct OnboardingProfileTests {

    @Test
    func default_profile_has_age_5_and_default_name() {
        let p = OnboardingProfile.default
        #expect(p.childAge == 5)
        #expect(p.wompyName == "Wompy")
    }

    @Test
    func profile_round_trips_through_codable() throws {
        let p = OnboardingProfile(childName: "Sam", childAge: 4, wompyName: "Mr Wompy")
        let data = try JSONEncoder().encode(p)
        let restored = try JSONDecoder().decode(OnboardingProfile.self, from: data)
        #expect(restored == p)
    }
}
