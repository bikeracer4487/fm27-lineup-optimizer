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
        let rate = 34.0 / 60 * 6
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
        // On 3 January 2035: 20 starts in 155 days, and the 117 days to 30 April.
        let p = rotated(starts: "20")
        let advice = try stayOrGo(p, on: d(2035, 1, 3))
        guard case .growsMoreHere(let stay, _, let starts, _, _)? = advice.stayReason else {
            Issue.record("expected to stay for his growth, got \(String(describing: advice.stayReason))")
            return
        }
        #expect(abs(starts - 20 / (155 / 30.4375)) < 1e-9)
        #expect(abs(stay - staying(p, added: rules.growth.value.atHomeFirstTeam, starts: starts, months: 117 / 30.4375)) < 1e-9)
    }

    /// The owner's choice of 1 January 2027: staying keeps him only when it is ahead by more than a point
    /// (`levelWithin`, the margin he chose for two loan clubs on 22 December 2026); within a point either way the loan
    /// is still offered and the advice says the two are about level; a loan ahead by more is offered as before.
    @Test func withinAPointTheLoanIsOfferedAndSaidToBeLevel() throws {
        let leagues = try LoanLeagueCatalog.bundled()
        var met: Set<String> = []
        for count in 0...24 {
            let p = rotated(starts: String(count))
            let advice = try stayOrGo(p, on: d(2035, 1, 3))
            let aim = try #require(try LoanOut.placement(for: rotated(starts: "0"), prospect: developing, gettingMatches: false,
                                                         firstChoiceAt: nil, neededAt: nil,
                                                         inputs: LoanOutInputs(entries: [:], leagues: leagues), asOf: d(2035, 1, 3),
                                                         rules: rules, renewAtMonthsOrFewer: 12).advice)
            let found = try #require(try LoanOut.stayingAgainstLoan(p, aim: aim.aim, fallback: aim.fallback, asOf: d(2035, 1, 3),
                                                                    inputs: LoanOutInputs(entries: [:], leagues: leagues), rules: rules))
            let ahead = found.staying - found.loan
            if ahead > 1 {
                met.insert("stays")
                #expect(!advice.loanHimOut && advice.stayOrLoan == found)
                if case .growsMoreHere? = advice.stayReason {} else { Issue.record("\(count) starts: expected to stay for his growth") }
            } else if ahead >= -1 {
                met.insert(ahead > 0 ? "level, staying ahead" : "level, loan ahead")
                #expect(advice.loanHimOut && advice.stayReason == nil && advice.stayOrLoan == found)
            } else {
                met.insert("loan")
                #expect(advice.loanHimOut && advice.stayOrLoan == nil)
            }
        }
        #expect(met == ["stays", "level, staying ahead", "level, loan ahead", "loan"])
    }

    /// With the margin at nothing a loan is offered whenever it is ahead by anything, and staying wins the rest.
    @Test func theMarginIsTheRules() throws {
        var exact = rules
        var growth = exact.growth.value
        growth.levelWithin = 0
        exact.growth = Parameter(growth, .derived, source: "test")
        let leagues = try LoanLeagueCatalog.bundled()
        func advice(_ starts: Int, _ rules: LoanOutRules) throws -> LoanOutAdvice {
            try #require(try LoanOut.placement(for: rotated(starts: String(starts)), prospect: developing, gettingMatches: false,
                                               firstChoiceAt: nil, neededAt: nil, inputs: LoanOutInputs(entries: [:], leagues: leagues),
                                               asOf: d(2035, 1, 3), rules: rules, renewAtMonthsOrFewer: 12).advice)
        }
        // Some number of starts is level by the rule of a point and a plain stay with no margin: with none, staying wins
        // whenever it is ahead by anything, and only an exact tie is level.
        let moved = try (0...24).filter { try advice($0, rules).loanHimOut && !(try advice($0, exact).loanHimOut) }
        #expect(!moved.isEmpty)
        for count in 0...24 { #expect(try advice(count, exact).stayOrLoan == nil || !(try advice(count, exact).loanHimOut)) }
    }

    @Test func theWordsForAboutLevel() throws {
        let premier = try #require(try LoanLeagueCatalog.bundled().league(named: "Premier League"))
        let level = StayOrLoan(staying: 10.52, loan: 10.9, starts: HomeStarts(aMonth: 3.42, fromLastSeason: true), league: premier, young: nil, squad: .firstTeam)
        #expect(AdvisorText.loanLevelWithStaying(level)
            == "About level with staying, so the choice is yours: about +10.5 at 3.4 starts a month here last season, against "
            + "about +10.9 as a regular starter in the Premier League (this tool's estimate, from your own loans).")
    }

    /// With nothing of last season confirmed, the Loans tab says his starts are not known, as Loan candidates does
    /// (the review's finding of 1 January 2027: it said "with no starts here counted", as for none this season).
    @Test func theLoansTabSaysWhenLastSeasonIsNotOnRecord() throws {
        let north = try #require(try LoanLeagueCatalog.bundled().league(named: "Enterprise North"))
        let unknown = StayOrLoan(staying: 12.6, loan: 13.2, starts: HomeStarts(aMonth: 0, basis: .noRecord), league: north,
                                 young: nil, squad: .u21)
        #expect(AdvisorText.loanLevelWithStaying(unknown)
            == "About level with staying, so the choice is yours: about +12.6 with no match of last season confirmed to count "
            + "his starts from, against about +13.2 as a regular starter in the Enterprise North (this tool's estimate, from your own loans).")
        // And in the lines of a player kept for his growth, whose reason holds only whether the starts were last season's.
        // 17 and in the U21s, which are worth to him about what a loan is: level, or better, with no starts at all.
        // Under 84, where the league a loan is in has made no difference.
        let kid = lad("Kid", age: 17, ability: 70, professionalism: 15, potential: 120, starts: "0", squad: .u21)
        let advice = try stayOrGo(kid)
        let found = try #require(advice.stayOrLoan)
        try #require(found.starts.basis == .noRecord)
        let lines = AdvisorText.loanLines(advice, rules: rules, monthsOrFewer: 12)
        #expect(lines.contains { $0.contains("with no match of last season confirmed to count his starts from") })
        #expect(!lines.contains { $0.contains("with no starts here counted") })
    }

    /// A player of 17 in the U21s: the comparison counts their worth to him to his 18th birthday, and says so.
    @Test func theComparisonCountsHisBirthday() throws {
        var kid = lad("Kid", age: 17, ability: 110, professionalism: 15, potential: 160, starts: "0", squad: .u21)
        kid.extras["JoinedClubDate"] = "7/1/2033"
        let leagues = try LoanLeagueCatalog.bundled()
        let two = try #require(leagues.league(named: "Sky Bet League Two"))
        let aim = TierOption(tier: 4, options: [LeagueOption(league: two, startsNeeded: 3, expectedStarts: 3.7)])
        func found(_ ages: [PlayerID: AgeSightings]) throws -> StayOrLoan {
            try #require(try LoanOut.stayingAgainstLoan(kid, aim: aim, fallback: nil, asOf: Self.july,
                                                        inputs: LoanOutInputs(entries: [:], leagues: leagues, ages: ages), rules: rules))
        }
        var born = AgeSightings()
        born.see(age: 16, on: d(2035, 2, 3)); born.see(age: 17, on: d(2035, 2, 4))
        let dated = try found([kid.id: born]), plain = try found([:])
        #expect(dated.young == .until(d(2036, 2, 4), age: 18) && plain.young == .birthdayNotKnown(age: 17))
        #expect(dated.staying < plain.staying - 0.5 && dated.loan == plain.loan)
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

extension LoanOutPlacement {
    var advice: LoanOutAdvice? { if case .advice(let advice) = self { advice } else { nil } }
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

/// The app reaches Player Removal through the report that is handed the elevens already worked out
/// (`Advisors.removal`), not the one that works them out. Found on the owner's data on 1 January 2027: only the
/// second copied the confirmed lineups into the Loans advice, so in the app a player's starts here last season were
/// never read in July and his line said "with no starts here counted".
extension LoanOutRemovalTests {
    @Test func theReportHandedItsElevensReadsLastSeasonsStartsToo() throws {
        let july = Day(year: 2035, month: 7, day: 18)!
        var lad = young("Rotated", age: 20, professionalism: 17, ability: 161, potential: 187, squad: .firstTeam)
        lad.extras["StatsContainer.OverallClub.Starts"] = "0"
        // 60 competitive lineups of 2034/35, every five days from 3 August; he started 19, under a third.
        let history = StartHistory((0..<60).map { n in
            ConfirmedLineup(fixture: FixtureID("s\(n)"), date: Day(year: 2034, month: 8, day: 3)!.adding(days: n * 5),
                            starters: [.D_L: n < 19 ? lad.id : PlayerID(key: "other")])
        })
        let players = try PlannerFixture.squad() + [lad]
        let view = try SquadView.solve(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog, profile: profile,
                                       parameters: parameters)
        let leagues = try LoanLeagueCatalog.bundled()
        let report = try Removal.report(players: players, ownClub: "Oxford City", money: .weeklyPounds, history: history,
                                        asOf: july, retraining: [], assignments: try tactic.assignments(catalog: catalog),
                                        elevens: view.elevens, depth: view.depth, parameters: parameters,
                                        loans: LoanOutInputs(entries: [:], leagues: leagues))
        let advice = try #require((report.loanOut.loanOut + report.loanOut.betterStaying).first { $0.player == lad.id })
        let found = try #require(advice.stayOrLoan, "staying and the loan are not within a point, or staying is not ahead by more")
        #expect(found.starts == HomeStarts(aMonth: 19.0 / 60 * 6, basis: .lastSeason))
        // His readings and the club are handed on too: out on loan from 19 May, the two lineups after it are not
        // matches he could play in, and his 19 starts are of the other 58 (still under a third, so still short of matches).
        let away = FitnessReading(day: Day(year: 2035, month: 5, day: 19)!, jadedness: 0, condition: 100, sharpness: 100,
                                  isInjured: false, includes: [], loanedTo: "Barnet", loanKnown: true)
        let back = FitnessReading(day: Day(year: 2035, month: 6, day: 20)!, jadedness: 0, condition: 100, sharpness: 100,
                                  isInjured: false, includes: [], loanedTo: nil, loanKnown: true)
        let read = try Removal.report(players: players, ownClub: "Oxford City", money: .weeklyPounds, history: history,
                                      readings: [lad.id: [away, back]], asOf: july, retraining: [],
                                      assignments: try tactic.assignments(catalog: catalog), elevens: view.elevens,
                                      depth: view.depth, parameters: parameters, loans: LoanOutInputs(entries: [:], leagues: leagues))
        let his = try #require((read.loanOut.loanOut + read.loanOut.betterStaying).first { $0.player == lad.id }?.stayOrLoan)
        #expect(abs(his.starts.aMonth - 19.0 / 58 * 6) < 1e-9)
    }
}
