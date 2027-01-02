import Foundation
import Testing
@testable import LineupEngine

/// Friendlies are left out of the matches a young player's starts are counted over (the owner, 1 January 2027: "don't
/// count friendlies"): in pre-season he was judged on friendlies beside the end of last season.
extension DevelopmentTests {
    func matchesHere(_ player: Player, _ tiers: SquadTiers, _ lineups: [ConfirmedLineup],
                     friendlies: Set<FixtureID>) throws -> MatchesHere {
        try Development.matchesHere(for: player, assignments: assignments, tiers: tiers, history: StartHistory(lineups),
                                    asOf: day, parameters: parameters, friendlies: friendlies)
    }

    @Test func friendliesHeDidNotStartDoNotCountAgainstHim() throws {
        let p = player("Backup", slots: [.D_L])
        let t = tiers(ratings: [(p, .D_L, 50)])
        // Two friendlies this week and last, not started; before them six matches, two started.
        let friendlies = weekly(2, newest: 1, player: p, started: [])
        let season = weekly(6, newest: 15, player: p, started: [0, 1])
        let lineups = friendlies + season
        // Counted, they make it 2 of 8: too few.
        #expect(try matchesHere(p, t, lineups, friendlies: []) == MatchesHere(starts: 2, matches: 8, basis: .startedTooFew))
        #expect(try matchesHere(p, t, lineups, friendlies: Set(friendlies.map(\.fixture)))
                == MatchesHere(starts: 2, matches: 6, basis: .startedEnough))
        // A set that names none of his matches changes nothing.
        #expect(try matchesHere(p, t, lineups, friendlies: [FixtureID("elsewhere")])
                == (try matchesHere(p, t, lineups, friendlies: [])))
    }

    @Test func friendliesHeStartedDoNotCountForHim() throws {
        let p = player("Backup", slots: [.D_L])
        let t = tiers(ratings: [(p, .D_L, 50)])
        // Pre-season: four friendlies in the window, all started; the season's last six before it, none started.
        let friendlies = weekly(4, newest: 1, player: p, started: [0, 1, 2, 3])
        let season = weekly(6, newest: 61, player: p, started: [])
        let lineups = friendlies + season
        // Counted, the window holds four, so the last six are taken: the four friendlies and two of the season's.
        let august = Day(year: 2026, month: 8, day: 1)!
        #expect(try matchesHere(p, t, lineups, friendlies: []) == MatchesHere(starts: 4, matches: 6, basis: .startedEnough))
        // Left out, the window holds none: the last six are the season's, and so is the whole season, which is said.
        #expect(try matchesHere(p, t, lineups, friendlies: Set(friendlies.map(\.fixture)))
                == MatchesHere(starts: 0, matches: 6, basis: .startedTooFew, since: august))
    }

    @Test func withOnlyFriendliesConfirmedNothingIsCounted() throws {
        let p = player("Second", slots: [.D_L])
        let t = tiers(second: [.D_L: p], ratings: [(p, .D_L, 50)])
        let friendlies = weekly(6, newest: 1, player: p, started: [])
        let result = try matchesHere(p, t, friendlies, friendlies: Set(friendlies.map(\.fixture)))
        #expect(result.matches == 0 && !result.isCounted)
    }

    @Test func theHistoryLeavesOutTheFixturesNamed() {
        let p = player("Backup", slots: [.D_L])
        let lineups = weekly(8, newest: 1, player: p, started: [])
        let history = StartHistory(lineups)
        let out: Set<FixtureID> = [lineups[0].fixture, lineups[3].fixture]
        #expect(history.lineups(inDays: 60, endingOn: day, atLeast: 6, leavingOut: []).count == 8)
        #expect(history.lineups(inDays: 60, endingOn: day, atLeast: 6, leavingOut: out).map(\.fixture)
                == lineups.reversed().map(\.fixture).filter { !out.contains($0) })
        // A thin window counts back over those that are left.
        let thin = history.lineups(inDays: 10, endingOn: day, atLeast: 3, leavingOut: [lineups[0].fixture])
        #expect(thin.map(\.fixture) == [lineups[3], lineups[2], lineups[1]].map(\.fixture))
    }
}

extension RemovalTests {
    @Test func playerRemovalLeavesFriendliesOutOfHisMatches() throws {
        // A solid second-choice left back of 19 who started two of the six matches, then none of two friendlies.
        let probe = youngster(potentialAbility: 80)
        let (his, first, _) = try ratings(of: probe.id, at: .D_L, in: try squad([probe]))
        let young = youngster(age: 19, potentialAbility: potential(reaching: 1.1 * first, his: his)) { $0.monthsLeft = 24 }
        let season = sixMatches(starting: young.id, starts: 2)
        let friendlies = ["2026-11-10", "2026-11-12"].map {
            ConfirmedLineup(fixture: FixtureID("friendly \($0)"), date: Day(iso: $0)!, starters: [:])
        }
        func advised(_ out: Set<FixtureID>) throws -> RemovalAdvice {
            let r = try Removal.report(tactic: tactic, players: try squad([young]), ownClub: "Oxford City", money: .weeklyPounds,
                                       history: StartHistory(season + friendlies), asOf: asOf, retraining: [],
                                       catalog: catalog, profile: profile, parameters: parameters, friendlies: out)
            return try #require(r.advice.first { $0.player == young.id })
        }
        let counted = try advised([])
        #expect(counted.matchesHere == MatchesHere(starts: 2, matches: 8, basis: .startedTooFew))
        #expect(counted.action == .loanForMatches)
        let left = try advised(Set(friendlies.map(\.fixture)))
        #expect(left.matchesHere == MatchesHere(starts: 2, matches: 6, basis: .startedEnough))
        #expect(left.action == .play)
    }
}

extension LoanRecallToSquadTests {
    /// The second-choice left back started three of six, then none of six friendlies: counted, that is 3 of 12 and the
    /// place would not give a recalled player his games; left out, it is 3 of 6 and it does.
    @Test func aRecallLeavesFriendliesOutOfTheHoldersMatches() throws {
        let p = try loanee(13)
        let friendlies = (6...11).map { ConfirmedLineup(fixture: FixtureID("friendly \($0)"), date: Day(year: 2026, month: 11, day: $0)!, starters: [:]) }
        let season = (0..<6).map { index in
            ConfirmedLineup(fixture: FixtureID("f\(index)"), date: Day(year: 2026, month: 10, day: index + 1)!,
                            starters: index < 3 ? [.D_L: PlannerFixture.id(.D_L, "second")] : [:])
        }
        func recalled(_ out: Set<FixtureID>) throws -> LoanRecall? {
            try LoanOut.recalls(tactic: tactic, players: try PlannerFixture.squad() + [p], ownClub: "Oxford City",
                                history: StartHistory(season + friendlies), asOf: asOf, catalog: catalog, profile: profile,
                                parameters: .fm27, friendlies: out)[p.id]
        }
        #expect(try recalled([]) == nil)
        #expect(try recalled(Set(friendlies.map(\.fixture)))?.eleven == .second)
    }
}

extension AdvisorsPlannedTests {
    @Test func theRequestsFriendliesReachPlayerRemoval() throws {
        let (players, young) = try squad()
        // Nothing turned down is needed here: he is judged on his matches before the plan is read.
        let friendly = ConfirmedLineup(fixture: FixtureID("friendly"), date: fixture.asOf.adding(days: -1), starters: [:])
        var request = fixture.request(players, history: [friendly])
        func counted(_ request: AdvisorsRequest) throws -> Int? {
            try report(request).removal.advice.first { $0.player == young.id }?.matchesHere?.matches
        }
        #expect(try counted(request) == 1)
        request.friendlies = [friendly.fixture]
        #expect(try counted(request) == 0)
    }
}
