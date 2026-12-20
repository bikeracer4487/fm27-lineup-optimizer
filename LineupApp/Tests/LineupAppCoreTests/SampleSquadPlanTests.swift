import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The sample's squad plan: every part of the tab shows, so the pictures draw each.
@MainActor @Suite struct SampleSquadPlanTests {
    @Test func theSampleShowsEveryPart() throws {
        let model = try SampleData.modelWithSquadPlan(repositoryRoot: Captures.repositoryRoot)
        guard case .ready(let two) = model.squadPlanSheet(seasons: 2),
              case .ready(let one) = model.squadPlanSheet(seasons: 1) else {
            Issue.record("expected the plan")
            return
        }
        let headings: [String] = two.parts.map { $0.heading }
        #expect(headings == ["Start now", "Under way", "When he is back", "The elevens in two seasons",
                             "No longer in the elevens", "Turned down"])
        #expect(two.emptyText == nil && !two.notes.isEmpty)
        // The other horizon is another plan.
        #expect(one.parts != two.parts)
        #expect(one.parts.contains { $0.heading == "The elevens in one season" })
        #expect(model.training.accepted.count == 1 && model.training.planTurnedDown.count == 1)
    }

    @Test func thePlainSampleHasAPlanToo() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        guard case .ready(let content) = model.squadPlanSheet(seasons: 2) else {
            Issue.record("expected the plan")
            return
        }
        #expect(content.parts.contains { $0.heading == "The elevens in two seasons" })
    }
}
