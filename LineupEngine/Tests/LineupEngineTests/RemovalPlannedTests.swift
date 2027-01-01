import Foundation
import Testing
@testable import LineupEngine

/// A player in the squad plan's first eleven one season on is developed for the team, whatever his reach says
/// (docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md).
extension RemovalTests {
    /// A player of 19 whose reach is cover at best at left back, growing 5 or more a season, with 24 months left.
    func coverAtBest(_ name: String = "Young", change: (inout Player) -> Void = { _ in }) throws -> Player {
        let probe = youngster(potentialAbility: 80)
        let (his, first, _) = try ratings(of: probe.id, at: .D_L, in: try squad([probe]))
        return youngster(name, age: 19, potentialAbility: potential(reaching: 0.8 * first, his: his)) {
            $0.monthsLeft = 24
            change(&$0)
        }
    }

    @Test func thePlansFirstElevenMakesAnOutlookWorthDeveloping() throws {
        let cover = try coverAtBest()
        let a = try advice(cover, history: sixMatches(starting: cover.id, starts: 0))
        let outlook = try #require(a.outlook)
        let rules = parameters.loanOutRules.value
        try #require(outlook.level == .couldBeCover && outlook.plannedFirstAt == nil)
        #expect(!Removal.isWorthDeveloping(outlook))
        #expect(Removal.isGrowingToSell(outlook, rules: rules))

        var planned = outlook
        planned.plannedFirstAt = .D_L
        #expect(Removal.isWorthDeveloping(planned))
        #expect(!Removal.isWorthDevelopingByReach(planned))
        #expect(!Removal.isGrowingToSell(planned, rules: rules))
    }

    @Test func theOutlooksMarkOnlyThePlayersOfThePlan() throws {
        let cover = try coverAtBest()
        let other = try coverAtBest("Other")
        let away = try coverAtBest("Away") { $0.loanedTo = "Elsewhere" }
        let players = try squad([cover, other, away])
        let view = try SquadView.solve(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                       profile: profile, parameters: parameters)
        let assignments = try tactic.assignments(catalog: catalog)
        let map: [PlayerID: SlotID] = [cover.id: .D_L, away.id: .D_L]
        let here = try Development.outlooks(players: players, ownClub: "Oxford City", assignments: assignments,
                                            tiers: view.elevens.tiers, retraining: [], parameters: parameters,
                                            plannedNextSeason: map)
        #expect(here[cover.id]?.plannedFirstAt == .D_L)
        #expect(try #require(here[other.id]).plannedFirstAt == nil)
        let plain = try Development.outlooks(players: players, ownClub: "Oxford City", assignments: assignments,
                                             tiers: view.elevens.tiers, retraining: [], parameters: parameters)
        #expect(plain[cover.id]?.plannedFirstAt == nil)
        var unmarked = try #require(here[cover.id])
        unmarked.plannedFirstAt = nil
        #expect(unmarked == plain[cover.id])
        // A player out on loan is not kept at home by the plan: his outlook carries no mark.
        let onLoan = try Development.outlooksOnLoan(players: players, ownClub: "Oxford City", assignments: assignments,
                                                    tiers: view.elevens.tiers, depth: view.depth.slots, retraining: [],
                                                    parameters: parameters)
        #expect(try #require(onLoan[away.id]).plannedFirstAt == nil)
    }

    // MARK: - Player Removal

    func planned(_ players: [Player], _ map: [PlayerID: SlotID], history: [ConfirmedLineup] = []) throws -> RemovalReport {
        try Removal.report(tactic: tactic, players: players, ownClub: "Oxford City", money: .weeklyPounds,
                           history: StartHistory(history), asOf: asOf, retraining: [], catalog: catalog,
                           profile: profile, parameters: parameters, plannedNextSeason: map)
    }

    var plannedAtLeftBack: String { "In your first eleven a season on at left back (Squad plan)" }

    @Test func aPlannedPlayerIsKeptToDevelopAndNotGrownForASale() throws {
        let cover = try coverAtBest()
        let none = sixMatches(starting: cover.id, starts: 0)
        let before = try advice(cover, history: none)
        try #require(before.growingToSell != nil && before.action == .loanForMatches)
        #expect(!before.reasons.contains { $0.text.hasPrefix(plannedAtLeftBack) })

        let r = try planned(try squad([cover]), [cover.id: .D_L], history: none)
        #expect(r.plannedNextSeason == [cover.id: .D_L])
        let a = try #require(r.advice.first { $0.player == cover.id })
        // His level is what the ability rule found; the plan overrules what follows from it.
        #expect(a.outlook?.level == .couldBeCover && a.outlook?.plannedFirstAt == .D_L)
        #expect(a.growingToSell == nil && a.lastLoan == nil)
        #expect(a.level == .keep && a.action == .develop && a.keepReason == .inThePlan && a.watchReason == nil)
        #expect(a.reasons.contains(reason(plannedAtLeftBack + ", so he is developed for the team.", 0)))
        #expect(AdvisorText.why(a.action, for: a) == plannedAtLeftBack + ": keep him and play him.")
        #expect(!r.advisedToLeave.contains(cover.id))
        // The Loans advice in the same report keeps him.
        #expect(!r.loanOut.loanOut.contains { $0.player == cover.id })
        #expect(r.loanOut.betterStaying.first { $0.player == cover.id }?.stayReason == .inThePlan(slot: .D_L))
    }

    @Test func aPlannedPlayerGettingHisMatchesIsKeptToPlay() throws {
        let cover = try coverAtBest()
        let two = sixMatches(starting: cover.id, starts: 2)
        let r = try planned(try squad([cover]), [cover.id: .D_L], history: two)
        let a = try #require(r.advice.first { $0.player == cover.id })
        try #require(a.matchesHere?.isEnough == true)
        #expect(a.action == .play && a.keepReason == nil)
        #expect(!(r.loanOut.loanOut + r.loanOut.betterStaying).contains { $0.player == cover.id })
    }

    @Test func aPlannedPlayerNeededForCoverIsStillWatchedForIt() throws {
        let probe = try needed(20, age: 19, all: 9)
        let (his, _, second) = try ratings(of: probe.young.id, at: .D_L, in: probe.players)
        let (players, young) = try needed(14, age: 19, all: 9, potentialAbility: potential(reaching: second, his: his),
                                          months: 24)
        let a = try #require(try planned(players, [young.id: .D_L]).advice.first { $0.player == young.id })
        #expect(a.action == .monitor && a.watchReason == .neededForCover && a.keepReason == nil)
    }

    @Test func aPlayerWorthDevelopingByHisReachGetsNoLineForThePlan() throws {
        // His reach passes the first choice: the plan only keeps him from a loan.
        let probe = youngster(potentialAbility: 80)
        let (his, first, _) = try ratings(of: probe.id, at: .D_L, in: try squad([probe]))
        let star = youngster(age: 19, potentialAbility: potential(reaching: 1.1 * first, his: his)) { $0.monthsLeft = 24 }
        let none = sixMatches(starting: star.id, starts: 0)
        let before = try advice(star, history: none)
        try #require(before.outlook?.level == .couldPassFirst && before.action == .loanForMatches)
        let a = try #require(try planned(try squad([star]), [star.id: .D_L], history: none).advice
            .first { $0.player == star.id })
        #expect(a.action == .develop && a.keepReason == .inThePlan)
        #expect(!a.reasons.contains { $0.text.hasPrefix(plannedAtLeftBack) })
    }

    @Test func thePlanSparesAReachThatWouldSellHim() throws {
        // Markedly lower and growing about 1 a season: his reach's points sell him. In the plan's first eleven they
        // are not counted, and he is kept (his youth contract bars a loan until 17).
        let slow = growing(potential: 52)
        let before = try advice(slow)
        try #require(before.outlook?.level == .markedlyLower && before.level == .high && before.action == .sell)
        let r = try planned(try squad([slow]), [slow.id: .D_L])
        let a = try #require(r.advice.first { $0.player == slow.id })
        #expect(a.level == .keep && a.action == .develop && a.keepReason == .youthContract)
        #expect(!r.advisedToLeave.contains(slow.id))
        let line = try #require(a.reasons.first { $0.text.hasSuffix(": not counted against him, as the squad plan has him in your first eleven") })
        #expect(line.points == 0)
    }

    @Test func aMapThatNamesOthersChangesNothing() throws {
        let cover = try coverAtBest()
        let none = sixMatches(starting: cover.id, starts: 0)
        let players = try squad([cover])
        let plain = try report(players, history: none)
        #expect(plain.plannedNextSeason.isEmpty)
        let r = try planned(players, [PlannerFixture.id(.D_L, "first"): .D_L], history: none)
        #expect(r.advice == plain.advice && r.loanOut == plain.loanOut && r.advisedToLeave == plain.advisedToLeave)
    }

    @Test func thePlansWordsForKeepingHim() {
        #expect(AdvisorText.whyDevelop(.inThePlan, nil, plannedAt: .ST_C)
                == "In your first eleven a season on at striker (Squad plan): keep him and play him.")
        #expect(AdvisorText.whyDevelop(.stayingBetter, nil, plannedAt: .ST_C) == "Staying is better for his growth: see Loans.")
    }

    /// The review's finding of 1 January 2027: the second pass must never advise a player of the plan's eleven to
    /// leave. One with no growth left, paid 2.5 times his wage limit, is sold for it; in the eleven he is not.
    @Test func aPlannedPlayerIsNotSoldForHisWage() throws {
        let paid = target("Prospect", age: 17, attributes: [.professionalism: 15], currentAbility: 100, potentialAbility: 100) { p in
            p.monthsLeft = 40
            p.wagePerWeek = 2.5 * WageLimit.perWeek(ability: 100, age: 17, rules: self.parameters.wageLimitRules.value)!
        }
        func report(_ map: [PlayerID: SlotID]) throws -> RemovalReport {
            try Removal.report(tactic: tactic, players: try settled([paid]), ownClub: "Oxford City",
                               money: MoneyStyle(symbol: "$", period: .yearly), history: StartHistory([]), asOf: asOf,
                               retraining: [], catalog: catalog, profile: profile, parameters: parameters,
                               league: "Premier League", plannedNextSeason: map)
        }
        let without = try report([:])
        let sold = try #require(without.advice.first { $0.player == paid.id })
        try #require(sold.action == .sell && without.advisedToLeave.contains(paid.id))

        let with = try report([paid.id: .D_L])
        let kept = try #require(with.advice.first { $0.player == paid.id })
        #expect(kept.action != .sell && !with.advisedToLeave.contains(paid.id))
        let line = try #require(kept.reasons.first { $0.text.contains("2.5 times his wage limit") })
        #expect(line.points == 0)
        #expect(line.text.hasSuffix(": not counted against him, as the squad plan has him in your first eleven"))
    }
}
