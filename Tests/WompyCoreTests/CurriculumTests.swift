import Testing
import Foundation
@testable import WompyCore

@Suite struct CurriculumTests {

    @Test
    func every_wonder_has_a_question_and_unique_id() {
        let ids = Curriculum.wonders.map(\.id)
        #expect(Set(ids).count == ids.count, "wonder ids must be unique")
        for w in Curriculum.wonders {
            #expect(!w.question.isEmpty, "\(w.id) has empty question")
            #expect(w.question.contains("?"), "\(w.id) doesn't end in a question — wonders must invite a reply")
        }
    }

    @Test
    func every_category_has_at_least_one_wonder() {
        let cats = Set(Curriculum.wonders.map(\.category))
        for c in Curriculum.Category.allCases {
            #expect(cats.contains(c), "category \(c.rawValue) has no wonders")
        }
    }

    @Test
    func freshWonder_excludes_asked() {
        let allIds = Set(Curriculum.wonders.map(\.id))
        // Mark all but one as asked → should pick the remaining one
        let lastId = Curriculum.wonders.last!.id
        let asked = allIds.subtracting([lastId])
        let picked = Curriculum.freshWonder(excluding: asked)
        #expect(picked?.id == lastId, "freshWonder should pick the one fresh wonder left")
    }

    @Test
    func randomWonder_in_category_returns_in_category() {
        for c in Curriculum.Category.allCases {
            let pick = Curriculum.randomWonder(in: c)
            #expect(pick?.category == c, "randomWonder(in: \(c)) returned wrong category")
        }
    }
}
