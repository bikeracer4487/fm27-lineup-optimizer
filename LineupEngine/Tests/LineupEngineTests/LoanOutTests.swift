import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanOutTests {
    let asOf = Day(year: 2030, month: 12, day: 1)!
    let rules = LoanOutRules.fm27

    func lad(_ name: String = "Lad", age: Int = 19, ability: Int = 104, professionalism: Int = 10,
             potential: Int = 150, joined: String? = nil, monthsLeft: Int? = 24, loanedTo: String? = nil,
             starts: String? = nil, squad: Squad = .u21) -> Player {
        var player = Player.fixture(name: name, squad: squad, age: age, attributes: [.professionalism: professionalism],
                                    currentAbility: ability, potentialAbility: potential, loanedTo: loanedTo)
        player.monthsLeft = monthsLeft
        if let joined { player.extras["JoinedClubDate"] = joined }
        if let starts { player.extras["StatsContainer.OverallClub.Starts"] = starts }
        return player
    }

    func inputs(_ entries: [PlayerID: LoanOutEntry] = [:], leagues: LoanLeagueCatalog? = nil) throws -> LoanOutInputs {
        LoanOutInputs(entries: entries, leagues: try leagues ?? LoanLeagueCatalog.bundled())
    }

    let developing = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil)

    func place(_ player: Player, prospect: LoanOutProspect? = nil, gettingMatches: Bool = false,
               firstChoiceAt: SlotID? = nil, neededAt: SlotID? = nil, nextWhereThin: SlotID? = nil,
               entries: [PlayerID: LoanOutEntry] = [:], leagues: LoanLeagueCatalog? = nil,
               rules: LoanOutRules? = nil) throws -> LoanOutPlacement {
        try LoanOut.placement(for: player, prospect: prospect ?? developing, gettingMatches: gettingMatches,
                              firstChoiceAt: firstChoiceAt, neededAt: neededAt, nextWhereThin: nextWhereThin, inputs: try inputs(entries, leagues: leagues), asOf: asOf, rules: rules ?? self.rules,
                              renewAtMonthsOrFewer: 12)
    }

    func advice(_ player: Player, prospect: LoanOutProspect? = nil, entries: [PlayerID: LoanOutEntry] = [:],
                leagues: LoanLeagueCatalog? = nil, rules: LoanOutRules? = nil) throws -> LoanOutAdvice {
        guard case .advice(let advice) = try place(player, prospect: prospect, entries: entries, leagues: leagues,
                                                    rules: rules) else {
            Issue.record("expected advice")
            throw CancellationError()
        }
        return advice
    }

    // MARK: Who is considered

    @Test func playersOutsideTheAdviceAreNotConsidered() throws {
        #expect(try place(lad(age: 24)) == .notConsidered(.tooOld(consideredToAge: 23)))
        #expect(try place(lad(potential: 104)) == .notConsidered(.atPotential))
        #expect(try place(youth(age: 16)) == .notConsidered(.youthContract(loanFromAge: 17)))
        #expect(try place(lad(), firstChoiceAt: .D_L) == .notConsidered(.firstChoice(.D_L)))
        #expect(try place(lad(), neededAt: .M_C) == .notConsidered(.neededAsCover(.M_C)))
        #expect(try place(lad(), gettingMatches: true) == .notConsidered(.gettingMatches))
    }

    func youth(age: Int, monthsLeft: Int? = 24) -> Player {
        var player = lad(age: age, monthsLeft: monthsLeft)
        player.contractType = .youth
        return player
    }

    /// A youth contract bars a loan under 17 only (the owner's correction of 5 December 2026); one with 0 months left
    /// is no contract, and a full-time contract at 16 is considered.
    @Test func aYouthContractIsConsideredFrom17() throws {
        guard case .advice = try place(youth(age: 17)) else { Issue.record("not considered at 17"); return }
        guard case .advice = try place(youth(age: 16, monthsLeft: 0)) else { Issue.record("an ended contract"); return }
        guard case .advice = try place(lad(age: 16)) else { Issue.record("full-time at 16"); return }
        var later = rules
        later.youthContractLoanFromAge = Parameter(18, .derived, source: "test")
        #expect(try place(youth(age: 17), rules: later) == .notConsidered(.youthContract(loanFromAge: 18)))
    }

    @Test func aPlayerOf23IsConsideredAndOneOf24IsNot() throws {
        // The owner's decision of 13 December 2026: 24 and 25 were considered only for loans to raise value.
        guard case .advice = try place(lad(age: 23)) else { Issue.record("not considered at 23"); return }
        #expect(try place(lad(age: 24)) == .notConsidered(.tooOld(consideredToAge: 23)))
    }

    /// A player at his potential is not considered at any age; one a point below it is.
    @Test func aPlayerAtHisPotentialIsNotConsidered() throws {
        for age in [19, 23] {
            #expect(try place(lad(age: age, ability: 104, potential: 104)) == .notConsidered(.atPotential))
            #expect(try place(lad(age: age, ability: 105, potential: 104)) == .notConsidered(.atPotential))
            guard case .advice = try place(lad(age: age, ability: 103, potential: 104)) else {
                Issue.record("not considered a point below his potential at \(age)"); return
            }
        }
    }

    /// The advice reads Professionalism again since 1 January 2027, for the growth it sets a loan against staying by
    /// (from 14 December 2026 until then it read none of his attributes): a player without it is an error naming him,
    /// and at either end of it this player, who starts nothing here, is loaned all the same.
    @Test func theAdviceReadsProfessionalismForItsGrowthEstimate() throws {
        var player = lad(age: 18)
        player.attributes[.professionalism] = nil
        #expect(throws: RatingError.missingAttribute(player: "Lad", attribute: .professionalism)) { try advice(player) }
        #expect(try advice(lad(age: 18, professionalism: 1)) == advice(lad(age: 18, professionalism: 20)))
    }

    // MARK: The leagues offered and the bar

    func league(_ name: String, games: Int, reputation: Int = 80) -> LoanLeague {
        LoanLeague(name: name, nation: "England", reputation: reputation, gamesPerSeason: games, monthsPerSeason: 10,
                   evidence: .derived, source: "test")
    }

    /// The bundled table with one English league given `games` a season over `months`.
    func catalog(_ name: String, games: Int, months: Int = 10) throws -> LoanLeagueCatalog {
        try LoanLeagueCatalog(leagues: try LoanLeagueCatalog.bundled().leagues.map {
            $0.name == name ? LoanLeague(name: $0.name, nation: $0.nation, reputation: $0.reputation, gamesPerSeason: games,
                                         monthsPerSeason: months, evidence: $0.evidence, source: $0.source) : $0
        })
    }

    let englandOnly = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L)

    /// The game calls a player of 95 to 104 a League Two player: he aims at League One, a league above, with League Two
    /// as the fallback (D2, 15 December 2026).
    @Test func aPlayerOf100AimsAtLeagueOne() throws {
        let advice = try advice(lad(ability: 100))
        #expect(advice.loanHimOut && advice.ownTier == 4)
        #expect(advice.aim?.tier == 3)
        #expect(advice.aim?.options.map(\.league.name)
            == ["Sky Bet League One", "Abroad: Good (120 to 139)", "Abroad: Fairly Good (100 to 119)"])
        // League One: 0.8 × 46 ÷ 10 = 3.68 starts a month for a regular starter; a band has no starts figure.
        #expect(advice.aim?.options.allSatisfy { $0.startsNeeded == 3 } == true)
        #expect(abs((advice.aim?.options.first?.expectedStarts ?? 0) - 3.68) < 0.001)
        #expect(advice.aim?.options.last?.expectedStarts == nil)
        #expect(advice.fallback?.tier == 4)
        #expect(advice.fallback?.options.map(\.league.name) == ["Sky Bet League Two", "Abroad: Decent (80 to 99)"])
        #expect(!advice.englandOnly)
        let lines = AdvisorText.loanLines(advice, rules: rules, monthsOrFewer: 12)
        #expect(lines.contains("He needs about 3 starts a month; a regular starter there gets about 3.7."))
        #expect(lines.contains("Abroad, a regular starter gets that in a league of 38 games or more over 10 months."))
        // On the lines: 105 is a League One player, aiming at the Championship; 104 a League Two player.
        #expect(try self.advice(lad(ability: 105)).aim?.options.first?.league.name == "Sky Bet Championship")
        #expect(try self.advice(lad(ability: 104)).aim?.options.first?.league.name == "Sky Bet League One")
    }

    /// The game calls a player of 128 or more a Premier League player: there is no league above, so he aims at another
    /// Premier League club, with the Championship as the fallback (the design's call).
    @Test func aPlayerOf130AimsAtThePremierLeague() throws {
        let advice = try advice(lad(age: 20, ability: 130, potential: 180))
        #expect(advice.ownTier == 1)
        #expect(advice.aim?.tier == 1)
        #expect(advice.aim?.options.map(\.league.name)
            == ["Premier League", "Abroad: Superb (180 to 200)", "Abroad: Excellent (160 to 179)"])
        #expect(advice.fallback?.tier == 2)
        #expect(advice.fallback?.options.first?.league.name == "Sky Bet Championship")
    }

    /// Under 84 the game calls every player a North/South player: he aims there, with the leagues below as the fallback.
    @Test func aPlayerOf70AimsAtNorthAndSouth() throws {
        let advice = try advice(lad(age: 18, ability: 70))
        #expect(advice.ownTier == 6)
        #expect(advice.aim?.options.map(\.league.name)
            == ["Enterprise North", "Enterprise South", "Abroad: Average (60 to 79)", "Abroad: Below Average (40 to 59)"])
        #expect(advice.fallback?.options.map(\.league.name)
            == ["Below Enterprise North/South", "Abroad: Below Average (40 to 59)", "Abroad: Poor (20 to 39)",
                "Abroad: No Rating (under 20)"])
    }

    /// An English league is in its own tier by name, whatever its figure: North and South set far apart (72 and 50, mean
    /// 61) both stay in Tier 6, though 72 falls in Tier 5's span and 50 in Tier 7's (the final review of 15 December 2026).
    @Test func northAndSouthStayInTheirTierByName() throws {
        let apart = try LoanLeagueCatalog.bundled().settingReputations(["Enterprise North": 72, "Enterprise South": 50],
                                                                       tiers: rules.tiers.value)
        let low = try advice(lad(age: 18, ability: 70), prospect: englandOnly, leagues: apart)
        #expect(low.aim?.options.map(\.league.name) == ["Enterprise North", "Enterprise South"])
        #expect(low.fallback?.options.map(\.league.name) == ["Below Enterprise North/South"])
        let national = try advice(lad(age: 18, ability: 85), prospect: englandOnly, leagues: apart)
        #expect(national.fallback?.options.map(\.league.name) == ["Enterprise National"])
    }

    @Test func englandOnlyDropsBandsFromAimAndFallback() throws {
        let advice = try advice(lad(ability: 100), prospect: englandOnly)
        #expect(advice.englandOnly)
        #expect(advice.aim?.options.map(\.league.name) == ["Sky Bet League One"])
        #expect(advice.fallback?.options.map(\.league.name) == ["Sky Bet League Two"])
        let top = try self.advice(lad(age: 20, ability: 130, potential: 180), prospect: englandOnly)
        #expect(top.aim?.options.map(\.league.name) == ["Premier League"])
    }

    @Test func theBarIsTheParameters() throws {
        var higher = rules
        higher.startsAMonth = Parameter(3.5, .derived, source: "test")
        #expect(try advice(lad(), rules: higher).aim?.options.first?.startsNeeded == 3.5)
    }

    /// 0.8 × 30 ÷ 10 = 2.4 starts a month, under the bar: League One with 30 games is not offered to a player of 95, who
    /// must stay in England, and he falls back to League Two.
    @Test func aLeagueWhereARegularStarterGetsFewerThanTheBarIsNotOffered() throws {
        let thin = try advice(lad(age: 18, ability: 95), prospect: englandOnly,
                              leagues: try catalog("Sky Bet League One", games: 30))
        #expect(thin.loanHimOut)
        #expect(thin.aim == nil)
        #expect(thin.fallback?.options.map(\.league.name) == ["Sky Bet League Two"])
        let lines = AdvisorText.loanLines(thin, rules: rules, monthsOrFewer: 12)
        #expect(lines.contains("Fallback: Sky Bet League Two."))
        #expect(lines.contains(AdvisorText.loanStatusLine))
        let full = try advice(lad(age: 18, ability: 95), prospect: englandOnly,
                              leagues: try catalog("Sky Bet League One", games: 38))
        #expect(full.aim?.options.map(\.league.name) == ["Sky Bet League One"])
    }

    /// Sweden's top division: 0.8 × 30 ÷ 8 is a regular starter's 3 starts a month exactly, whatever the arithmetic's
    /// last digit: a league at the bar is offered.
    @Test func aLeagueAtExactlyTheBarIsOffered() throws {
        let sweden = ReputationBand.good.league.playing(games: 30, months: 8)
        let inSweden = try #require(LoanTiers.expectedStarts(league: sweden, rules: rules))
        #expect(abs(inSweden - 3) < 1e-9)
        for (games, months) in [(30, 8), (15, 4), (45, 12)] {
            let advice = try advice(lad(age: 18, ability: 95), prospect: englandOnly,
                                    leagues: try catalog("Sky Bet League One", games: games, months: months))
            #expect(advice.aim?.options.map(\.league.name) == ["Sky Bet League One"], "\(games) in \(months)")
        }
    }

    /// With no league in his tiers giving a regular starter the bar, he stays, and the reason names no level.
    @Test func tooFewStartsWhenNoLeagueInHisTiersGivesTheBar() throws {
        let thin = try catalog("Sky Bet League One", games: 30)
        let thinner = try LoanLeagueCatalog(leagues: thin.leagues.map {
            $0.name == "Sky Bet League Two" ? LoanLeague(name: $0.name, nation: $0.nation, reputation: $0.reputation,
                                                         gamesPerSeason: 30, monthsPerSeason: 10, evidence: $0.evidence,
                                                         source: $0.source) : $0
        })
        let advice = try advice(lad(age: 20, ability: 100), prospect: englandOnly, leagues: thinner)
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .tooFewStarts)
    }

    /// The tiers need every English league: a table without one is an error naming it, not a shorter ladder.
    @Test func aTableMissingATierLeagueIsAnError() throws {
        #expect(throws: LoanLeagueError.tierLeagueMissing("Premier League")) { try self.place(lad(), leagues: .empty) }
    }

    // MARK: Better staying in the U18s

    /// The owner's save: at 17 the U18s grew a player as fast as a loan with regular starts, and faster than one without.
    @Test func aPlayerOfSeventeenOrUnderInTheU18sIsBetterStaying() throws {
        for age in [16, 17] {
            let advice = try advice(lad(age: age, ability: 70, squad: .u18))
            #expect(!advice.loanHimOut, "\(age)")
            #expect(advice.stayReason == .inTheU18s(age: age), "\(age)")
            #expect(advice.aim == nil && advice.fallback == nil, "\(age)")
        }
        // At 18 there, and at 17 in the U21s or the first team, he is offered a loan as anyone is.
        #expect(try advice(lad(age: 18, ability: 70, squad: .u18)).loanHimOut)
        #expect(try advice(lad(age: 17, ability: 70, squad: .u21)).loanHimOut)
        #expect(try advice(lad(age: 17, ability: 70, squad: .firstTeam)).loanHimOut)
        // The age is the parameter's.
        var younger = rules
        var save = rules.save.value
        save.stayInTheU18sToAge = 16
        younger.save = Parameter(save, .derived, source: "test")
        #expect(try advice(lad(age: 17, ability: 70, squad: .u18), rules: younger).loanHimOut)
    }

    @Test func renewFirstAtTwelveMonthsOrFewer() throws {
        #expect(try advice(lad(monthsLeft: 12)).renewFirst)
        #expect(try advice(lad(monthsLeft: nil)).renewFirst)
        #expect(try !advice(lad(monthsLeft: 13)).renewFirst)
    }

    let notWorth = LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil)

    /// A loan is advised only to develop a player the club wants back (the owner's decision of 13 December 2026: a
    /// loan does not raise a player's value).
    @Test func aPlayerNotWorthDevelopingIsNotConsidered() throws {
        #expect(try place(lad(), prospect: notWorth) == .notConsidered(.notWorthDeveloping))
        guard case .advice = try place(lad()) else { Issue.record("worth developing, not considered"); return }
    }

    /// A player not worth developing who grows 5 or more a season is grown to sell, and a loan can grow him
    /// (docs/superpowers/specs/2026-12-15-fm27-growing-to-sell-design.md).
    @Test func aPlayerGrowingToSellIsConsidered() throws {
        let growing = LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil,
                                      growingToSell: true)
        let found = try advice(lad(), prospect: growing)
        #expect(found.growingToSell)
        #expect(!found.englandOnly)
        // A player worth developing is not growing to sell.
        #expect(try !advice(lad()).growingToSell)
    }

    @Test func notGrowingEnoughIsStillNotConsidered() throws {
        #expect(try place(lad(), prospect: notWorth) == .notConsidered(.notWorthDeveloping))
    }

    @Test func everyEarlierReasonComesBeforeNotWorthDeveloping() throws {
        #expect(try place(lad(age: 24), prospect: notWorth) == .notConsidered(.tooOld(consideredToAge: 23)))
        #expect(try place(youth(age: 16), prospect: notWorth) == .notConsidered(.youthContract(loanFromAge: 17)))
        #expect(try place(lad(), prospect: notWorth, firstChoiceAt: .D_L) == .notConsidered(.firstChoice(.D_L)))
        #expect(try place(lad(), prospect: notWorth, neededAt: .M_C) == .notConsidered(.neededAsCover(.M_C)))
        #expect(try place(lad(), prospect: notWorth, nextWhereThin: .AM_L) == .notConsidered(.nextWhereThin(.AM_L)))
        #expect(try place(lad(), prospect: notWorth, gettingMatches: true) == .notConsidered(.gettingMatches))
        #expect(try place(lad(potential: 104), prospect: notWorth) == .notConsidered(.atPotential))
    }

    // MARK: The tiers offered

    func growing(couldPassFirstAt: SlotID? = nil) -> LoanOutProspect {
        LoanOutProspect(worthDeveloping: true, couldPassFirstAt: couldPassFirstAt)
    }

    @Test func playingTimeKeepsEnglandOnly() throws {
        let advice = try advice(lad(), prospect: growing(couldPassFirstAt: .D_L))
        #expect(advice.englandOnly)
        #expect(advice.aim?.options.allSatisfy { $0.league.nation == "England" } == true)
    }

    // MARK: England or abroad

    @Test func aFutureFirstElevenPlayerNotHomeGrownIsEnglandOnly() throws {
        let advice = try advice(lad(joined: "12/1/2028"),
                                prospect: LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L))
        #expect(advice.englandOnly)
        #expect(advice.projectedFirstAt == .D_L)
        #expect(advice.homeGrown == .no(yearsBefore21: 2))
        let leagues = (advice.aim?.options ?? []) + (advice.fallback?.options ?? [])
        #expect(leagues.allSatisfy { $0.league.nation == "England" })
    }

    @Test func aHomeGrownFutureFirstElevenPlayerMayGoAbroad() throws {
        let advice = try advice(lad(joined: "12/1/2026"),
                                prospect: LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L))
        #expect(advice.homeGrown == .yes)
        #expect(!advice.englandOnly)
    }

    @Test func aBenchPlayerMayGoAbroad() throws {
        #expect(try !advice(lad(joined: "12/1/2029")).englandOnly)
    }

    @Test func noJoinDateReadsUnknownAndKeepsEnglandOnly() throws {
        let future = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L)
        let missing = try advice(lad(), prospect: future)
        #expect(missing.homeGrown == .unknown)
        #expect(missing.englandOnly)
        #expect(try advice(lad(joined: "2029-02-01"), prospect: future).homeGrown == .unknown)
    }

    @Test func homeGrownCountsYearsBeforeTwentyOne() {
        let rule = rules.homeGrown.value
        #expect(LoanOut.homeGrown(joined: "12/1/2025", age: 23, asOf: asOf, rule: rule) == .yes)
        #expect(LoanOut.homeGrown(joined: "12/1/2026", age: 23, asOf: asOf, rule: rule) == .no(yearsBefore21: 2))
        #expect(LoanOut.homeGrown(joined: "12/2/2027", age: 18, asOf: asOf, rule: rule) == .no(yearsBefore21: 2))
        #expect(LoanOut.homeGrown(joined: nil, age: 18, asOf: asOf, rule: rule) == .unknown)
    }

    // MARK: Loans running

    func check(_ player: Player, entry: LoanOutEntry? = nil) throws -> LoanCheck {
        LoanOut.check(for: player, inputs: try inputs(entry.map { [player.id: $0] } ?? [:]), asOf: asOf, rules: rules)
    }

    @Test func aRunningLoanIsAskedTheBar() throws {
        // 3 a month; 1 September to 1 December is 3 months: 9 by now.
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1),
                                 loanLeague: "Sky Bet League Two")
        let behind = try check(lad(loanedTo: "Barnet", starts: "8"), entry: entry)
        #expect(behind.needed == 3)
        #expect(behind.neededByNow == 9)
        #expect(behind.state == .behind)
        #expect(try check(lad(loanedTo: "Barnet", starts: "9"), entry: entry).state == .onCourse)
    }

    @Test func aLoanWithNoLeagueSetIsAskedTheSameBar() throws {
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1))
        let check = try check(lad(loanedTo: "Barnet", starts: "9"), entry: entry)
        #expect(check.leagueAssumed)
        #expect(check.needed == 3 && check.neededByNow == 9)
        #expect(check.seasonMonths == 3)
        #expect(check.state == .onCourse)
        #expect(try self.check(lad(loanedTo: "Barnet", starts: "8"), entry: entry).state == .behind)
    }

    @Test func aLoanJustBegunIsTooSoon() throws {
        let seen = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 11, day: 20))
        #expect(try check(lad(loanedTo: "Barnet", starts: "2"), entry: seen).state == .tooSoon)
    }

    @Test func blankStartsAreNoStats() throws {
        let seen = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1))
        #expect(try check(lad(loanedTo: "Barnet", starts: ""), entry: seen).state == .noStats)
        #expect(try check(lad(loanedTo: "Barnet"), entry: seen).state == .noStats)
    }

    @Test func aRunningLoanCountsFromAugust() throws {
        let check = try check(lad(loanedTo: "Barnet", starts: "14"))
        #expect(check.began == Day(year: 2030, month: 8, day: 1))
        #expect(check.beganAssumed)
        #expect(check.seasonMonths == 4)
        #expect(check.neededByNow == 12)
        #expect(check.state == .onCourse)
        let earlierClub = try self.check(lad(loanedTo: "Barnet", starts: "16"),
                                         entry: LoanOutEntry(loanClub: "Bradford", loanSeen: Day(year: 2030, month: 10, day: 1)))
        #expect(earlierClub.beganAssumed)
    }

    @Test func theLoanLeagueDoesNotMoveTheBar() throws {
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1),
                                 loanLeague: "Sky Bet Championship")
        let check = try check(lad(loanedTo: "Barnet", starts: "9"), entry: entry)
        #expect(check.league?.name == "Sky Bet Championship")
        #expect(check.needed == 3 && check.neededByNow == 9)
        #expect(!check.leagueAssumed)
        #expect(check.state == .onCourse)
    }

    @Test func anUnlistedLoanLeagueReadsAsNotSet() throws {
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1),
                                 loanLeague: "Vanarama North")
        let check = try check(lad(loanedTo: "Barnet", starts: "12"), entry: entry)
        #expect(check.league == nil)
        #expect(check.leagueUnlisted == "Vanarama North")
        #expect(check.leagueAssumed)
    }
}
