import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanOutTextTests {
    let rules = LoanOutRules.fm27
    func league(_ name: String) throws -> LoanLeague { try #require(try LoanLeagueCatalog.bundled().league(named: name)) }

    @Test func theHeadingSaysWhere() {
        #expect(AdvisorText.loanHeading(englandOnly: true, growingToSell: false) == "Loan him out to develop him: England only")
        #expect(AdvisorText.loanHeading(englandOnly: false, growingToSell: false) == "Loan him out to develop him: abroad allowed")
    }

    @Test func theGrowingToSellHeading() throws {
        #expect(AdvisorText.loanHeading(englandOnly: false, growingToSell: true)
                == "Loan him out to grow him for a sale: abroad allowed")
        #expect(AdvisorText.loanHeading(englandOnly: true, growingToSell: true)
                == "Loan him out to grow him for a sale: England only")
        let growing = LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil,
                                      growingToSell: true)
        let lines = AdvisorText.loanLines(try advice(prospect: growing), rules: .fm27, monthsOrFewer: 12)
        #expect(lines.first == "Loan him out to grow him for a sale: abroad allowed")
    }

    @Test func theDevelopHeadingIsUnchanged() throws {
        let lines = AdvisorText.loanLines(try advice(), rules: .fm27, monthsOrFewer: 12)
        #expect(lines.first == "Loan him out to develop him: abroad allowed")
    }

    @Test func aimAndFallbackLinesNameTheLeaguesThenTheBands() throws {
        let one = try league("Sky Bet League One"), two = try league("Sky Bet League Two")
        let aim = TierOption(tier: 3, options: [
            LeagueOption(league: one, startsNeeded: 3, expectedStarts: 3.68),
            LeagueOption(league: ReputationBand.good.league, startsNeeded: 3, expectedStarts: nil),
            LeagueOption(league: ReputationBand.fairlyGood.league, startsNeeded: 3, expectedStarts: nil)])
        #expect(AdvisorText.loanAimLine(aim) == "Aim: Sky Bet League One, or a league abroad of Good or Fairly Good reputation.")
        let fallback = TierOption(tier: 4, options: [LeagueOption(league: two, startsNeeded: 3, expectedStarts: 3.68)])
        #expect(AdvisorText.loanFallbackLine(fallback) == "Fallback: Sky Bet League Two.")
        let north = try league("Enterprise North"), south = try league("Enterprise South")
        let six = TierOption(tier: 6, options: [
            LeagueOption(league: north, startsNeeded: 3, expectedStarts: 3.68),
            LeagueOption(league: south, startsNeeded: 3, expectedStarts: 3.68),
            LeagueOption(league: ReputationBand.average.league, startsNeeded: 3, expectedStarts: nil),
            LeagueOption(league: ReputationBand.belowAverage.league, startsNeeded: 3, expectedStarts: nil),
            LeagueOption(league: ReputationBand.poor.league, startsNeeded: 3, expectedStarts: nil)])
        #expect(AdvisorText.loanAimLine(six)
            == "Aim: Enterprise North, Enterprise South, or a league abroad of Average, Below Average or Poor reputation.")
        // The bar is said whole when it is whole.
        #expect(AdvisorText.loanStartsLine(startsNeeded: 3, expectedStarts: 3.68)
            == "He needs about 3 starts a month; a regular starter there gets about 3.7.")
        #expect(AdvisorText.loanStartsLine(startsNeeded: 3.5, expectedStarts: 3.68)
            == "He needs about 3.5 starts a month; a regular starter there gets about 3.7.")
    }

    @Test func gameLeagueLines() {
        #expect(AdvisorText.loanGameLeagueLine(ownTier: 4, rules: .fm27)
            == "The game would call him a Sky Bet League Two player (ability 95 to 104). In your save a loan a league "
                + "above the game's league grew a player of 84 or more about 0.3 ability a month more than one at it.")
        #expect(AdvisorText.loanGameLeagueLine(ownTier: 6, rules: .fm27)
            == "The game would call him an Enterprise North/South player (ability under 84).")
        #expect(AdvisorText.loanGameLeagueLine(ownTier: 1, rules: .fm27)
            == "The game would call him a Premier League player (ability 128 or more).")
        #expect(AdvisorText.loanGameLeagueLine(ownTier: 5, rules: .fm27).hasPrefix(
            "The game would call him an Enterprise National player (ability 84 to 94). In your save"))
    }

    @Test func theFixedLines() {
        #expect(AdvisorText.loanStatusLine == "Regular Starter or better, with a recall clause")
        #expect(AdvisorText.loanHomeGrownWarning
            == "Any loan, in England too, sets back his progress towards home-grown at your club.")
        #expect(AdvisorText.loanJoinDateUnknown
            == "His join date is not known, so he is taken as not yet home-grown at your club.")
        #expect(AdvisorText.loanEnglandLine(slot: .D_L)
            == "Projected to pass your first choice at left back, and not yet home-grown at your club: England only.")
        #expect(AdvisorText.loanRenewFirst(monthsOrFewer: 12) == "His contract has 12 months or fewer left: renew it before a loan.")
    }

    @Test func eachReasonToStayHasASentence() throws {
        // The save's figures are for players of 17 (it has no loans at 16): the sentence says whose they are.
        #expect(AdvisorText.loanStayReason(.inTheU18s(age: 17), rules: rules)
            == "At 17 he is in the U18s, where in your save a player of 17 grew as fast as on a loan with regular starts, "
                + "and faster than on one without: loan him only for a certain starting place.")
        #expect(AdvisorText.loanStayReason(.inTheU18s(age: 16), rules: rules)
            == "At 16 he is in the U18s, where in your save a player of 17 grew as fast as on a loan with regular starts, "
                + "and faster than on one without: loan him only for a certain starting place.")
    }

    /// No established level narrows the leagues looked at, so the sentence names none (P51, 15 December 2026).
    @Test func tooFewStartsNamesNoLevel() {
        #expect(AdvisorText.loanStayReason(.tooFewStarts, rules: .fm27)
            == "No league where he would start gives a regular starter about 3 starts a month.")
    }

    @Test func eachReasonNotConsideredHasASentence() {
        #expect(AdvisorText.loanNotConsidered(.tooOld(consideredToAge: 23))
            == "24 or over: a loan adds little growth; loan him for fitness or squad space, not development.")
        #expect(AdvisorText.loanNotConsidered(.atPotential) == "At his potential ability: a loan cannot grow him.")
        #expect(AdvisorText.loanNotConsidered(.notWorthDeveloping)
            == "Not worth developing here, and a loan does not raise his value.")
        #expect(AdvisorText.loanNotConsidered(.youthContract(loanFromAge: 17))
                == "On a youth contract, which can be loaned out only from 17; he can be sold or released.")
        #expect(AdvisorText.loanNotConsidered(.firstChoice(.D_L)) == "First choice at left back.")
        #expect(AdvisorText.loanNotConsidered(.neededAsCover(.D_L)) == "Needed as cover at left back.")
        #expect(AdvisorText.loanNotConsidered(.nextWhereThin(.M_L)) == "Next in line at left midfield, where cover is thin.")
        #expect(AdvisorText.loanNotConsidered(.gettingMatches) == "Getting his matches here.")
        #expect(AdvisorText.loanNotConsidered(.advisedToLeave) == "Player Removal advises moving him on.")
    }

    func check(_ state: LoanCheckState, starts: Int?, age: Int = 19) -> LoanCheck {
        LoanCheck(player: PlayerID(key: "a"), name: "A", age: age, club: "Barnet", league: nil, leagueUnlisted: nil,
                  leagueAssumed: false, starts: starts, needed: 4,
                  began: Day(year: 2030, month: 9, day: 1)!, beganAssumed: false, seasonMonths: 3, state: state,
                  recall: state == .behind ? .noWindowBeforeLoanEnds : nil)
    }

    @Test func eachCheckHasASentence() {
        #expect(AdvisorText.loanCheckLine(check(.onCourse, starts: 12))
            == "On course: 12 starts at Barnet, where about 12 were needed by now.")
        #expect(AdvisorText.loanCheckLine(check(.behind, starts: 7))
            == "By now he needed about 12 starts at Barnet and has 7. Raise his playing time with their manager. "
                + "No window opens before his loan ends, so he can be recalled only at the end of the season.")
        #expect(AdvisorText.loanCheckLine(check(.tooSoon, starts: 1)) == "Not a month of the season yet: too soon to say.")
        #expect(AdvisorText.loanCheckLine(check(.noStats, starts: nil)) == "No starts are shown for him at Barnet yet.")
        #expect(AdvisorText.loanLeagueAssumed
            == "His loan club's league is not set: his starts are measured against the bar, and the league is kept for "
                + "the Loan record.")
        #expect(AdvisorText.loanBeganAssumed
            == "His loan was already running at the first import that showed it, so it is counted from 1 August.")
    }

    @Test func listsAndLeaguesThatCannotBeFound() {
        #expect(AdvisorText.loanLeagueUnlisted("Vanarama North")
            == "Vanarama North is no longer in the list of leagues, so it is not used.")
    }

    func advice(age: Int = 19, ability: Int = 104, monthsLeft: Int? = 24, joined: String? = nil,
                prospect: LoanOutProspect = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil),
                squad: Squad = .u21) throws -> LoanOutAdvice {
        var player = Player.fixture(name: "Lad", squad: squad, age: age, attributes: [.professionalism: 10],
                                    currentAbility: ability, potentialAbility: 150)
        player.monthsLeft = monthsLeft
        if let joined { player.extras["JoinedClubDate"] = joined }
        let inputs = LoanOutInputs(entries: [:], leagues: try LoanLeagueCatalog.bundled())
        guard case .advice(let advice) = try LoanOut.placement(
            for: player, prospect: prospect, gettingMatches: false, firstChoiceAt: nil, neededAt: nil,
            inputs: inputs, asOf: Day(year: 2030, month: 12, day: 1)!, rules: .fm27,
            renewAtMonthsOrFewer: 12) else { throw CancellationError() }
        return advice
    }

    @Test func aLoanOutRowReadsInOrder() throws {
        let lines = AdvisorText.loanLines(try advice(ability: 100), rules: .fm27, monthsOrFewer: 12)
        #expect(lines == [
            "Loan him out to develop him: abroad allowed",
            AdvisorText.loanGameLeagueLine(ownTier: 4, rules: .fm27),
            "Aim: Sky Bet League One, or a league abroad of Good or Fairly Good reputation.",
            "Regular Starter or better, with a recall clause",
            "He needs about 3 starts a month; a regular starter there gets about 3.7.",
            "Abroad, a regular starter gets that in a league of 38 games or more over 10 months.",
            "Fallback: Sky Bet League Two, or a league abroad of Decent reputation.",
            "He needs about 3 starts a month; a regular starter there gets about 3.7.",
            "Abroad, a regular starter gets that in a league of 38 games or more over 10 months.",
            firstTeamStarts,
        ])
        #expect(!lines.contains { $0.hasPrefix("A stretch") || $0.contains("Tier ") })
    }

    @Test func anEnglandOnlyRowWarnsAndARenewalComesLast() throws {
        let lines = AdvisorText.loanLines(
            try advice(monthsLeft: 6, prospect: LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L)),
            rules: .fm27, monthsOrFewer: 12)
        #expect(lines.first == "Loan him out to develop him: England only")
        #expect(lines.suffix(4) == [
            "Projected to pass your first choice at left back, and not yet home-grown at your club: England only.",
            "Any loan, in England too, sets back his progress towards home-grown at your club.",
            "His join date is not known, so he is taken as not yet home-grown at your club.",
            "His contract has 12 months or fewer left: renew it before a loan.",
        ])
    }

    @Test func aBetterStayingRowGivesTheReasonAlone() throws {
        let lines = AdvisorText.loanLines(try advice(age: 17, squad: .u18), rules: .fm27, monthsOrFewer: 12)
        #expect(lines == [AdvisorText.loanStayReason(.inTheU18s(age: 17), rules: .fm27)])
    }

    /// A running loan says nothing of developing or of an established level (P51, 15 December 2026).
    @Test func runningLoanLinesSayNothingOfDevelopingOrEstablished() {
        for state in [LoanCheckState.onCourse, .behind, .tooSoon, .noStats] {
            let lines = AdvisorText.loanCheckLines(check(state, starts: 7, age: 17), rules: .fm27)
            #expect(!lines.contains { $0.contains("established") || $0.contains("Likely to keep developing")
                || $0.contains("Judged on playing time") }, "\(state)")
        }
    }

    // MARK: What the owner's save showed (14 December 2026)

    let fewStarts = "In your save a player of 17 or under with fewer than 3 starts a month grew less on loan than at home."
    let firstTeamStarts = "In your save one or two first-team starts a month here grew a player of his age as much as a "
        + "loan with regular starts."
    let stalled = "His growth has stalled: in your save a new loan club restarted none of 7 such players."

    /// At 17 or under (P53, 15 December 2026): at 18 a loan with 1 or 2 starts a month grew as the U21s did (D2,
    /// section 6), so the sentence is not said there.
    @Test func fewStartsSentenceFromSeventeen() {
        #expect(AdvisorText.loanFewStarts(rules: .fm27) == fewStarts)
        #expect(AdvisorText.loanCheckLines(check(.behind, starts: 7, age: 17), rules: rules)[1] == fewStarts)
        #expect(AdvisorText.loanCheckLines(check(.behind, starts: 7, age: 16), rules: rules).contains(fewStarts))
        // Not at 18, and not while he is on course or it is too soon to say.
        #expect(!AdvisorText.loanCheckLines(check(.behind, starts: 7, age: 18), rules: rules).contains(fewStarts))
        #expect(!AdvisorText.loanCheckLines(check(.onCourse, starts: 12, age: 17), rules: rules).contains(fewStarts))
        #expect(!AdvisorText.loanCheckLines(check(.tooSoon, starts: 1, age: 17), rules: rules).contains(fewStarts))
        // The age and the bar are the parameters'.
        var changed = rules
        changed.startsAMonth = Parameter(3.5, .derived, source: "test")
        changed.save = Parameter(LoanSaveRules(stayInTheU18sToAge: 17, fewStartsWorseToAge: 19, firstTeamStartsFromAge: 20,
                                               firstTeamStartsToAge: 23, leagueAboveGainPerMonth: 0.3, planStartsYoungToAge: 18, planStartsYoung: 3), .derived, source: "test")
        #expect(AdvisorText.loanCheckLines(check(.behind, starts: 7, age: 19), rules: changed)
            .contains("In your save a player of 19 or under with fewer than 3.5 starts a month grew less on loan than at home."))
    }

    @Test func stalledSaysOneOfSeven() {
        #expect(AdvisorText.loanStalled == stalled)
    }

    @Test func loanOutAdviceAtNineteenToTwentyThreeSaysWhatFirstTeamStartsHereAreWorth() throws {
        for age in [19, 23] {
            let lines = AdvisorText.loanLines(try advice(age: age), rules: rules, monthsOrFewer: 12)
            #expect(lines.contains(firstTeamStarts), "\(age)")
        }
        #expect(!AdvisorText.loanLines(try advice(age: 18), rules: rules, monthsOrFewer: 12).contains(firstTeamStarts))
        // Better staying carries no such line.
        let staying = try advice(age: 17, squad: .u18)
        #expect(!staying.loanHimOut)
        #expect(!AdvisorText.loanLines(staying, rules: rules, monthsOrFewer: 12).contains(firstTeamStarts))
    }

    @Test func aStalledPlayersLoanAdviceSaysALoanRarelyRestartsHim() throws {
        let prospect = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil, isStalled: true)
        let advice = try advice(prospect: prospect)
        #expect(advice.isStalled && advice.loanHimOut)
        #expect(AdvisorText.loanLines(advice, rules: rules, monthsOrFewer: 12).contains(stalled))
        let growing = try self.advice()
        #expect(!growing.isStalled)
        #expect(!AdvisorText.loanLines(growing, rules: rules, monthsOrFewer: 12).contains(stalled))
    }

    /// The stall is his outlook's estimate's, so Player Removal hands it through with his outlook
    /// (`LoanOutRemovalTests.aStalledYoungPlayerIsLoanedForPlayingTime`).
    @Test func aProspectTakesTheStallFromHisOutlook() {
        func outlook(stall: GrowthStall?) -> Outlook {
            let estimate = ReachEstimate(age: 19, current: 80, potential: 100, professionalism: 12, seasonGrowth: 0,
                                         bySeason: [80, 80], ceiling: 80, score: nil, likelyCaps: [], assumedFacilities: nil,
                                         stall: stall, professionalismHoldsBack: false, growthFallsLater: false)
            return Outlook(player: PlayerID(key: "a"), estimate: estimate, slots: [], best: nil, level: .couldMakeSecond,
                           average: nil)
        }
        let stall = GrowthStall(capShare: 0.85, isAtCap: true, since: Day(year: 2030, month: 5, day: 1)!)
        #expect(LoanOutProspect(outlook: outlook(stall: stall), rules: .fm27).isStalled)
        #expect(!LoanOutProspect(outlook: outlook(stall: nil), rules: .fm27).isStalled)
        #expect(!LoanOutProspect(outlook: nil, rules: .fm27).isStalled)
    }
}
