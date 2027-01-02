import Foundation
import Testing
@testable import LineupEngine

/// The Loans advice keeps a player when staying is likely to grow him more than the league it would aim him at
/// (1 January 2027; the owner's Joe Tivey, who started 35 of 67 and was advised a loan).
extension LoanOutTests {
    static let july = Day(year: 2035, month: 7, day: 18)!

    func d(_ y: Int, _ m: Int, _ day: Int) -> Day { Day(year: y, month: m, day: day)! }

    /// 20, ability 161 of 187, Professionalism 17, in the first-team squad.
    func rotated(starts: String? = "0", squad: Squad = .firstTeam, professionalism: Int? = 17) -> Player {
        var player = lad("Rotated", age: 20, ability: 161, professionalism: professionalism ?? 17, potential: 187,
                         starts: starts, squad: squad)
        if professionalism == nil { player.attributes[.professionalism] = nil }
        return player
    }

    /// 60 competitive lineups of 2034/35, every five days from 3 August; he started the first `count`.
    func lastSeason(_ player: Player, starts count: Int) -> StartHistory {
        StartHistory((0..<60).map { n in
            ConfirmedLineup(fixture: FixtureID("s\(n)"), date: d(2034, 8, 3).adding(days: n * 5),
                            starters: [.D_L: n < count ? player.id : PlayerID(key: "other")])
        })
    }

    func stayOrGo(_ player: Player, history: StartHistory = StartHistory([]), on day: Day = LoanOutTests.july,
                  prospect: LoanOutProspect? = nil) throws -> LoanOutAdvice {
        let inputs = LoanOutInputs(entries: [:], leagues: try LoanLeagueCatalog.bundled(), history: history)
        guard case .advice(let advice) = try LoanOut.placement(
            for: player, prospect: prospect ?? developing, gettingMatches: false, firstChoiceAt: nil, neededAt: nil,
            inputs: inputs, asOf: day, rules: rules, renewAtMonthsOrFewer: 12) else {
            Issue.record("expected advice")
            throw CancellationError()
        }
        return advice
    }

    /// The 273 days from 1 August 2035 to 30 April 2036, in months.
    var season: Double { 273 / 30.4375 }

    func staying(_ player: Player, added: Double, starts: Double, months: Double? = nil) -> Double {
        LoanCandidates.grown(age: player.age, room: Double(player.potentialAbility - player.currentAbility),
                             professionalism: player.attributes[.professionalism]!, added: added,
                             perStart: rules.growth.value.perStart, startsAMonth: starts, months: months ?? season,
                             rules: rules.growth.value)
    }

    @Test func aPlayerWhoStartsHereStaysWhenThatGrowsHimMore() throws {
        let p = rotated()
        let advice = try stayOrGo(p, history: lastSeason(p, starts: 34))
        #expect(!advice.loanHimOut && advice.aim == nil && advice.fallback == nil)
        guard case .growsMoreHere(let stay, let loan, let starts, let lastSeason, let league)? = advice.stayReason else {
            Issue.record("expected to stay for his growth, got \(String(describing: advice.stayReason))")
            return
        }
        let rate = 34 / (303 / 30.4375)
        #expect(abs(starts - rate) < 1e-9 && lastSeason)
        #expect(abs(stay - staying(p, added: rules.growth.value.atHomeFirstTeam, starts: rate)) < 1e-9)
        // The Premier League is his own league: a regular starter's starts there, at 0.19 each.
        let premier = try #require(try LoanLeagueCatalog.bundled().league(named: "Premier League"))
        let expected = try #require(LoanTiers.expectedStarts(league: premier, rules: rules))
        #expect(league == premier)
        #expect(abs(loan - LoanCandidates.growth(age: 20, ability: 161, potential: 187, professionalism: 17, tier: 1,
                                                 startsAMonth: expected, months: season, rules: rules).ability) < 1e-9)
        #expect(stay > loan)
    }

    @Test func aPlayerWhoDoesNotStartHereIsStillLoaned() throws {
        // No start last season, and in the U21s, which add almost nothing from 18: the loan grows him more.
        let p = rotated(squad: .u21)
        let advice = try stayOrGo(p, history: lastSeason(p, starts: 0))
        #expect(advice.loanHimOut && advice.aim != nil && advice.stayReason == nil)
        // In the first-team squad without a start it is the loan too.
        let q = rotated()
        #expect(try stayOrGo(q, history: lastSeason(q, starts: 0)).loanHimOut)
    }

    @Test func theReasonsToStayThatExistedComeFirst() throws {
        var kid = lad(age: 17, ability: 90, squad: .u18)
        kid.attributes[.professionalism] = 13
        #expect(try stayOrGo(kid).stayReason == .inTheU18s(age: 17))
        let p = rotated()
        var planned = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil)
        planned.plannedFirstAt = .M_CR
        #expect(try stayOrGo(p, history: lastSeason(p, starts: 34), prospect: planned).stayReason == .inThePlan(slot: .M_CR))
    }

    /// In May the season's loan months are over: the season to come is compared, not the days left.
    @Test func inMayTheComingSeasonIsCompared() throws {
        // FMRTE still holds the season's 34 starts: over the 282 days from 1 August to 10 May.
        let p = rotated(starts: "34")
        let advice = try stayOrGo(p, on: d(2035, 5, 10))
        guard case .growsMoreHere(let stay, let loan, let starts, let lastSeason, _)? = advice.stayReason else {
            Issue.record("expected to stay for his growth, got \(String(describing: advice.stayReason))")
            return
        }
        let rate = 34 / (282 / 30.4375)
        #expect(abs(starts - rate) < 1e-9 && !lastSeason)
        #expect(abs(stay - staying(p, added: rules.growth.value.atHomeFirstTeam, starts: rate)) < 1e-9)
        #expect(loan > 5)
        // A player who does not start is still loaned in May: not everybody is better staying.
        #expect(try stayOrGo(rotated(starts: "0", squad: .u21), on: d(2035, 5, 10)).loanHimOut)
    }

    /// On 30 April itself nothing is left of the season's loan months: the coming season is compared, so a player who
    /// does not start here is still loaned and nobody is kept on a tie of nothing against nothing (the review's finding).
    @Test func onTheLastDayOfTheLoanMonthsTheComingSeasonIsCompared() throws {
        #expect(try stayOrGo(rotated(starts: "0", squad: .u21), on: d(2035, 4, 30)).loanHimOut)
        // And one who starts here is kept on a real comparison: a season's worth on each side, not nothing.
        guard case .growsMoreHere(let stay, let loan, _, _, _)? = try stayOrGo(rotated(starts: "34"), on: d(2035, 4, 30)).stayReason else {
            Issue.record("expected to stay for his growth")
            return
        }
        #expect(stay > 5 && loan > 5)
    }

    @Test func midSeasonTheMonthsLeftAreCompared() throws {
        // On 3 January 2035: 12 starts in 155 days, and the 117 days to 30 April.
        let p = rotated(starts: "12")
        let advice = try stayOrGo(p, on: d(2035, 1, 3))
        guard case .growsMoreHere(let stay, _, let starts, _, _)? = advice.stayReason else {
            Issue.record("expected to stay for his growth, got \(String(describing: advice.stayReason))")
            return
        }
        #expect(abs(starts - 12 / (155 / 30.4375)) < 1e-9)
        #expect(abs(stay - staying(p, added: rules.growth.value.atHomeFirstTeam, starts: starts, months: 117 / 30.4375)) < 1e-9)
        // With 10 starts, under two a month, the Premier League loan is ahead by a little and he is loaned.
        #expect(try stayOrGo(rotated(starts: "10"), on: d(2035, 1, 3)).loanHimOut)
    }

    @Test func aBandWithNoFigureCountsTheBar() throws {
        let band = try #require(try LoanLeagueCatalog.bundled().leagues.first { $0.isBand })
        let only = TierOption(tier: 2, options: [LeagueOption(league: band, startsNeeded: 3, expectedStarts: nil)])
        let p = rotated(squad: .u21)
        let found = try #require(try LoanOut.stayingAgainstLoan(p, aim: only, fallback: nil, asOf: Self.july,
                                                                inputs: LoanOutInputs(entries: [:], leagues: try LoanLeagueCatalog.bundled()),
                                                                rules: rules))
        #expect(found.league == band)
        #expect(abs(found.loan - LoanCandidates.growth(age: 20, ability: 161, potential: 187, professionalism: 17, tier: 2,
                                                       startsAMonth: 3, months: season, rules: rules).ability) < 1e-9)
        #expect(try LoanOut.stayingAgainstLoan(p, aim: nil, fallback: nil, asOf: Self.july,
                                               inputs: LoanOutInputs(entries: [:], leagues: try LoanLeagueCatalog.bundled()),
                                               rules: rules) == nil)
    }

    @Test func aPlayerWithoutProfessionalismIsAnErrorNamingHim() throws {
        let p = rotated(professionalism: nil)
        #expect(throws: RatingError.missingAttribute(player: "Rotated", attribute: .professionalism)) {
            try stayOrGo(p, history: lastSeason(p, starts: 34))
        }
    }

    @Test func theWordsForStayingToGrow() throws {
        let premier = try #require(try LoanLeagueCatalog.bundled().league(named: "Premier League"))
        let band = try #require(try LoanLeagueCatalog.bundled().leagues.first { $0.isBand })
        let estimate = "(this tool's estimate, from your own loans)."
        #expect(AdvisorText.loanStayReason(.growsMoreHere(staying: 10.52, loan: 8.49, startsHere: 3.42, lastSeason: true, league: premier), rules: rules)
            == "Staying is likely to grow him more: about +10.5 at 3.4 starts a month here last season, against about +8.5 as a "
            + "regular starter in the Premier League \(estimate)")
        #expect(AdvisorText.loanStayReason(.growsMoreHere(staying: 9.2, loan: 8.5, startsHere: 2, lastSeason: false, league: premier), rules: rules)
            == "Staying is likely to grow him more: about +9.2 at 2.0 starts a month here, against about +8.5 as a regular "
            + "starter in the Premier League \(estimate)")
        #expect(AdvisorText.loanStayReason(.growsMoreHere(staying: 6, loan: 5.5, startsHere: 0, lastSeason: false, league: band), rules: rules)
            == "Staying is likely to grow him more: about +6.0 with no starts here counted, against about +5.5 as a regular "
            + "starter in \(AdvisorText.inSentence(band)) \(estimate)")
    }
}

/// Player Removal follows the Loans advice: a young player who would grow more by staying is kept to develop.
extension LoanOutRemovalTests {
    @Test func aPlayerWhoGrowsMoreHereIsKeptToDevelop() throws {
        // 20, ability 161 of 187 in the first-team squad, in neither eleven. On 14 November 2026, 105 days into the season.
        func rotated(starts: String) -> Player {
            var player = young("Rotated", age: 20, professionalism: 17, ability: 161, potential: 187, squad: .firstTeam)
            player.extras["StatsContainer.OverallClub.Starts"] = starts
            return player
        }
        // With no start here the loan grows him more: loaned for matches, as before.
        let unused = rotated(starts: "0")
        let before = try report([unused])
        #expect(try advice(unused.id, in: before).action == .loanForMatches)
        #expect(before.loanOut.loanOut.contains { $0.player == unused.id })
        // With 12 starts, three and a half a month, staying grows him more than a Premier League loan would.
        let playing = rotated(starts: "12")
        let after = try report([playing])
        let kept = try advice(playing.id, in: after)
        #expect(kept.action == .develop && kept.keepReason == .stayingBetter)
        let loan = try #require(after.loanOut.betterStaying.first { $0.player == playing.id })
        guard case .growsMoreHere(let staying, let away, _, false, _)? = loan.stayReason else {
            Issue.record("expected to stay for his growth, got \(String(describing: loan.stayReason))")
            return
        }
        #expect(staying > away && !after.loanOut.loanOut.contains { $0.player == playing.id })
    }
}
