import Foundation
import Testing
@testable import LineupEngine

/// The plan favours a player the squad plan has in its first eleven one season on, from the request's
/// `plannedNextSeason` (docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md).
extension PlannerScenarioTests {
    @Test func aPlayerOfThePlansFirstElevenStartsAMediumFixtureOnTheFavour() throws {
        // A striker of 19 at 100 against the first choice's 104 with almost no room to grow: nobody's successor by his
        // reach, so the first choice starts.
        var young = successor(atOneHundred)
        young.potentialAbility = 101
        let players = try PlannerFixture.squad(first: 14, second: 12) + [young]
        let medium = fixture("m", .medium, day: 0)
        let outlooks = try planner.developmentOutlooks(for: medium, players: players, ownClub: "Oxford City",
                                                       retraining: [], growth: .unknown)
        let band = try #require(outlooks[young.id]?.slots.first { $0.slot == .ST_C }?.band)
        try #require(band == .possible || band == .notExpected)
        func request(_ planned: [PlayerID: SlotID]) -> PlanRequest {
            var request = PlanRequest(fixtures: [medium], players: players, ownClub: "Oxford City", asOf: day0,
                                      confirmed: [], retraining: [], settings: PlanSettings(savingPlayers: 0))
            request.plannedNextSeason = planned
            return request
        }
        let without = try #require(pick(try planner.plan(request([:])).fixtures[0], .ST_C))
        #expect(without.player == id(.ST_C))

        // In the squad plan's first eleven at striker, he starts on the favour.
        let with = try #require(pick(try planner.plan(request([young.id: .ST_C])).fixtures[0], .ST_C))
        #expect(with.player == young.id)
        #expect(with.reasons.contains("In your first eleven a season on at striker (Squad plan): favoured for matches there (×1.05)"))
        #expect(with.adjustments.map(\.kind) == [.successor])
        // A map that names another player changes nothing.
        let other = try #require(pick(try planner.plan(request([id(.D_L): .D_L])).fixtures[0], .ST_C))
        #expect(other.player == id(.ST_C))
    }
}
