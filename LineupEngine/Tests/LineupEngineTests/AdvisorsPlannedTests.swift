import Foundation
import Testing
@testable import LineupEngine

/// The advice works the squad plan's first eleven one season on out between two passes of Player Removal, and the
/// second pass keeps its players at home (docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md).
@Suite struct AdvisorsPlannedTests {
    let fixture = AdvisorsTests()
    /// A season closes a young player's whole room, so his ability a season on is his potential.
    let parameters = EngineParameters.fm27ReachingPotential

    /// The planner's squad with nobody left to grow, and a player of 19 with every attribute 13 (its first choices have
    /// 14, its second 12), rated 1 at every position, with 24 months left and a potential of 119: he can play no slot
    /// today, and a season on his rating is 1.1 times today's (209 ÷ 190, by the offset of 90). As a natural that
    /// passes a first choice (about 144.4 × 1.1 less the price of learning, against 153.2); rated 1 it does not (about
    /// 137.8 × 1.1). So the plan has him learn a place in its first eleven, and with every place turned down he is out.
    func squad() throws -> (players: [Player], young: Player) {
        var young = Player.fixture(name: "Young", squad: .u21, age: 19, all: 13, attributes: [.professionalism: 20],
                                   currentAbility: 100, potentialAbility: 119)
        young.monthsLeft = 24
        let rest = try PlannerFixture.squad().map { player in
            var player = player
            player.potentialAbility = player.currentAbility
            return player
        }
        return (rest + [young], young)
    }

    func report(_ request: AdvisorsRequest) throws -> AdvisorsReport {
        try fixture.report(request, parameters: parameters)
    }

    /// The plan's first eleven a season on, worked out by hand from a finished report's own facts.
    func byHand(_ request: AdvisorsRequest, _ report: AdvisorsReport) throws -> [PlayerID: SlotID] {
        let contracts = try Contracts.report(
            players: request.players, ownClub: request.ownClub, marks: request.marks, removal: report.removal,
            elevens: report.elevens, depth: report.depth, tactic: request.primary,
            dismissed: request.contractsDismissed, wanted: request.renewing, today: request.today ?? request.asOf,
            catalog: fixture.catalog, profile: fixture.profile, parameters: parameters, growth: request.growth,
            withSold: report.withSold)
        let going = SquadPlan.going(players: request.players, ownClub: request.ownClub, marks: request.marks,
                                    advisedToLeave: report.removal.advisedToLeave,
                                    notBeingRenewed: contracts.notBeingRenewed)
        return try SquadPlan.firstEleven(tactic: request.primary, players: request.players, ownClub: request.ownClub,
                                         seasons: 1, going: going, accepted: request.accepted,
                                         turnedDown: request.planTurnedDown, growth: request.growth,
                                         catalog: fixture.catalog, profile: fixture.profile, parameters: parameters)
    }

    func loans(_ report: AdvisorsReport, _ player: Player) -> (out: Bool, stay: StayReason?) {
        let loans = report.removal.loanOut
        return (loans.loanOut.contains { $0.player == player.id },
                loans.betterStaying.first { $0.player == player.id }?.stayReason)
    }

    @Test func theAdviceKeepsAPlayerOfThePlansFirstElevenAtHome() throws {
        let (players, young) = try squad()
        let request = fixture.request(players)
        let report = try report(request)
        let plan = report.removal.plannedNextSeason
        let slot = try #require(plan[young.id])
        #expect(plan.count == 11)
        #expect(plan == (try byHand(request, report)))
        #expect(loans(report, young).out == false)
        #expect(loans(report, young).stay == .inThePlan(slot: slot))
        let advice = try #require(report.removal.advice.first { $0.player == young.id })
        #expect(advice.action == .develop && advice.keepReason == .inThePlan)

        // Without the plan he is loaned out: the first pass, which is Player Removal asked with no plan.
        let first = try Removal.report(
            tactic: request.primary, players: players, ownClub: request.ownClub, money: .weeklyPounds,
            history: request.history, asOf: request.asOf, retraining: [], catalog: fixture.catalog,
            profile: fixture.profile, parameters: parameters, renewing: request.renewing)
        #expect(first.loanOut.loanOut.contains { $0.player == young.id })
        // The second pass moves nobody in or out of those advised to leave.
        #expect(first.advisedToLeave == report.removal.advisedToLeave)
    }

    @Test func aPlaceTurnedDownOnThePlanLetsHimGoOnLoan() throws {
        let (players, young) = try squad()
        var request = fixture.request(players)
        request.planTurnedDown = Set(try fixture.tactic.assignments(catalog: fixture.catalog).map {
            SquadPlanChoice(player: young.id, slot: $0.slot)
        })
        let report = try report(request)
        #expect(report.removal.plannedNextSeason[young.id] == nil)
        #expect(report.removal.plannedNextSeason == (try byHand(request, report)))
        #expect(loans(report, young).out && loans(report, young).stay == nil)
    }

    @Test func aPlayerMarkedToSellIsNotInThePlan() throws {
        let (players, young) = try squad()
        var request = fixture.request(players)
        request.marks = [young.id: .toSell]
        let report = try report(request)
        #expect(report.removal.plannedNextSeason[young.id] == nil)
        #expect(report.removal.plannedNextSeason.count == 11)
    }

    @Test func thePartHoldsTheSamePlan() throws {
        let (players, _) = try squad()
        let request = fixture.request(players)
        let part = try Advisors.removalPart(request, money: .weeklyPounds, catalog: fixture.catalog,
                                            profile: fixture.profile, parameters: parameters)
        #expect(part.removal == (try report(request)).removal)
        #expect(!part.removal.plannedNextSeason.isEmpty)
    }

    @Test func theRequestsContractDayIsAsOfUnlessGiven() {
        let request = fixture.request([])
        #expect(request.today == nil && request.planTurnedDown.isEmpty && request.contractsDismissed.isEmpty)
    }
}
