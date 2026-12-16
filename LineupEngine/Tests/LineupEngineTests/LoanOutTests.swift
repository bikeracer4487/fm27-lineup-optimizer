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

    @Test func nextSeasonGrowthIsHisReachEstimatesWhenConsideredAndNothingPastTheAge() throws {
        let parameters = EngineParameters.fm27
        let age = parameters.loanOutRules.value.considerToAge.value
        let young = lad(age: age)
        #expect(try LoanOut.nextSeasonGrowth(for: young, outlook: nil, parameters: parameters, growth: .unknown)
                == Reach.estimate(for: young, parameters: parameters).nextSeasonGrowth)
        // Too old to be considered: none is worked out, even for a player with no attributes to read.
        let old = Player.fixture(name: "Old", squad: .firstTeam, age: age + 1)
        #expect(try LoanOut.nextSeasonGrowth(for: old, outlook: nil, parameters: parameters, growth: .unknown) == 0)
    }

    func inputs(_ entries: [PlayerID: LoanOutEntry] = [:], leagues: LoanLeagueCatalog? = nil) throws -> LoanOutInputs {
        LoanOutInputs(entries: entries, leagues: try leagues ?? LoanLeagueCatalog.bundled(),
                      clubLeague: "Sky Bet League One")
    }

    let developing = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil, nextSeasonGrowth: 10)

    func place(_ player: Player, prospect: LoanOutProspect? = nil, gettingMatches: Bool = false,
               firstChoiceAt: SlotID? = nil, neededAt: SlotID? = nil, nextWhereThin: SlotID? = nil,
               entries: [PlayerID: LoanOutEntry] = [:], leagues: LoanLeagueCatalog? = nil,
               rules: LoanOutRules? = nil) throws -> LoanOutPlacement {
        LoanOut.placement(for: player, prospect: prospect ?? developing, gettingMatches: gettingMatches,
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

    /// The advice read Professionalism for the youth floor of the match-points arithmetic, which is gone: a player
    /// without it is placed as any other (the estimate behind his prospect still refuses him, where it is read).
    @Test func theAdviceNoLongerReadsProfessionalism() throws {
        var player = lad(age: 18)
        player.attributes[.professionalism] = nil
        #expect(try advice(player) == advice(lad(age: 18)))
        #expect(try advice(lad(age: 18, professionalism: 1)) == advice(lad(age: 18, professionalism: 20)))
    }

    // MARK: The leagues offered and the bar

    func league(_ name: String, games: Int, reputation: Int = 80) -> LoanLeague {
        LoanLeague(name: name, nation: "England", reputation: reputation, gamesPerSeason: games, monthsPerSeason: 10,
                   evidence: .derived, source: "test")
    }

    /// The rules with the league below the National League given `games` a season.
    func rules(belowNationalGames games: Int) -> LoanOutRules {
        var tiers = rules.tiers.value
        tiers.belowNationalLeague = league("below the National League", games: games, reputation: 60)
        var changed = rules
        changed.tiers = Parameter(tiers, .derived, source: "test")
        return changed
    }

    @Test func everyOfferedLeagueAsksTheBar() throws {
        let advice = try advice(lad())   // CA 104: comfortable tier 6, minimum 7
        #expect(advice.loanHimOut)
        #expect(advice.optimal?.tier == 6)
        // England's first, then the file's order; League Two: 0.8 × 46 ÷ 10 = 3.68 starts a month for a regular starter.
        #expect(advice.optimal?.options.prefix(2).map(\.league.name) == ["Sky Bet League Two", "Enterprise National"])
        #expect(advice.optimal?.options.allSatisfy { $0.startsNeeded == 3 && ($0.expectedStarts ?? 3) >= 3 } == true)
        #expect(abs((advice.optimal?.options.first?.expectedStarts ?? 0) - 3.68) < 0.001)
        // Then the band of the tier, with no starts figure: a league abroad's games are not known.
        #expect(advice.optimal?.options.map(\.league.name)
            == ["Sky Bet League Two", "Enterprise National", "Abroad: Decent (80 to 99)", "Abroad: Average (60 to 79)"])
        #expect(advice.optimal?.options.last?.expectedStarts == nil)
        let lines = AdvisorText.loanLines(advice, rules: rules, monthsOrFewer: 12)
        #expect(lines.contains("Optimal tier: Tier 6 · Sky Bet League Two, Enterprise National, Abroad: Decent (80 to 99), "
            + "Abroad: Average (60 to 79)"))
        #expect(lines.contains("He needs about 3 starts a month; a regular starter there gets about 3.7."))
        #expect(lines.contains("Abroad, a regular starter gets that in a league of 38 games or more over 10 months."))
        #expect(advice.minimum?.tier == 7)
        #expect(advice.minimum?.options.first?.startsNeeded == 3)
        #expect(advice.stretchTier == 5)
        #expect(!advice.englandOnly)
    }

    /// A band passes with no starts figure; with no English league in the tier it is the only option.
    @Test func aTierWithOnlyABandIsOfferedWithTheAbroadLine() throws {
        let player = lad(age: 20, ability: 152, potential: 180)   // comfortable tier 2: no English league, two bands
        let advice = try advice(player)
        #expect(advice.optimal?.tier == 2)
        #expect(advice.optimal?.options.map(\.league.name)
            == ["Abroad: Excellent (160 to 179)", "Abroad: Impressive (140 to 159)"])
        let lines = AdvisorText.loanLines(advice, rules: rules, monthsOrFewer: 12)
        #expect(lines.contains("Optimal tier: Tier 2 · Abroad: Excellent (160 to 179), Abroad: Impressive (140 to 159)"))
        #expect(lines.contains(
            "He needs about 3 starts a month; abroad, a regular starter gets that in a league of 38 games or more over 10 months."))
        // The minimum tier, Tier 3, has the Championship: its own figure follows its own line.
        #expect(advice.minimum?.options.map(\.league.name)
            == ["Sky Bet Championship", "Abroad: Impressive (140 to 159)", "Abroad: Good (120 to 139)"])
        let minimum = try #require(lines.firstIndex { $0.hasPrefix("Minimum tier: Tier 3") })
        #expect(Array(lines[(minimum + 1)...(minimum + 2)]) == [
            "He needs about 3 starts a month; a regular starter there gets about 3.7.",
            "Abroad, a regular starter gets that in a league of 38 games or more over 10 months."])
    }

    /// Tier 4, reputation 120 to 129, holds no English league and no band's middle: the Good band reaches into it, so a
    /// player of ability 130 to 139 has an optimal tier (it had none until 14 December 2026).
    @Test func aPlayerOfTierFourIsOfferedTheGoodBand() throws {
        let advice = try advice(lad(age: 20, ability: 135, potential: 180))
        #expect(advice.optimal?.tier == 4)
        #expect(advice.optimal?.options.map(\.league.name) == ["Abroad: Good (120 to 139)"])
        #expect(advice.minimum?.tier == 5)
        let lines = AdvisorText.loanLines(advice, rules: rules, monthsOrFewer: 12)
        #expect(lines.contains("Optimal tier: Tier 4 · Abroad: Good (120 to 139)"))
        #expect(lines.contains { $0.hasPrefix("Minimum tier: Tier 5 · Sky Bet League One, Abroad: Fairly Good (100 to 119)") })
        // One who must stay in England has no band, and Tier 4 no English league: his minimum tier is his only one, as
        // it was.
        let pass = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L, nextSeasonGrowth: 10)
        let home = try self.advice(lad(age: 20, ability: 135, potential: 180), prospect: pass)
        #expect(home.englandOnly)
        #expect(home.optimal == nil)
        #expect(home.minimum?.tier == 5 && home.minimum?.options.map(\.league.name) == ["Sky Bet League One"])
    }

    /// A band at his established level's step is not below it: Fairly Good is placed at 110, League One's own figure.
    @Test func aBandInTheStepOfHisEstablishedLeagueIsNotBelowIt() throws {
        let player = lad(age: 20, ability: 115)   // comfortable tier 5
        let advice = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        #expect(advice.optimal?.options.map(\.league.name)
            == ["Sky Bet League One", "Abroad: Fairly Good (100 to 119)"])
        // Established at the band, League One is at his level and the Decent band is below it.
        let abroad = try self.advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Abroad: Fairly Good (100 to 119)")])
        #expect(abroad.established?.isBand == true)
        #expect(abroad.optimal?.options.map(\.league.name)
            == ["Sky Bet League One", "Abroad: Fairly Good (100 to 119)"])
    }

    @Test func theBarIsTheParameters() throws {
        var higher = rules
        higher.startsAMonth = Parameter(3.5, .derived, source: "test")
        #expect(try advice(lad(), rules: higher).optimal?.options.first?.startsNeeded == 3.5)
    }

    @Test func aLeagueWhereARegularStarterGetsFewerThanTheBarIsNotOffered() throws {
        // 0.8 × 30 ÷ 10 = 2.4 starts a month, under the bar; 0.8 × 38 ÷ 10 = 3.04, over it.
        let thin = try advice(lad(age: 18, ability: 95), leagues: try LoanLeagueCatalog(leagues: [league("Thin League", games: 30)]),
                              rules: rules(belowNationalGames: 30))
        #expect(!thin.loanHimOut)
        #expect(thin.stayReason == .tooFewStarts)
        let enough = try advice(lad(age: 18, ability: 95), leagues: try LoanLeagueCatalog(leagues: [league("Full League", games: 38)]),
                                rules: rules(belowNationalGames: 30))
        #expect(enough.loanHimOut)
        #expect(enough.optimal?.options.map(\.league.name) == ["Full League"])
        #expect(enough.stayReason == nil)
    }

    /// Sweden's top division: 0.8 × 30 ÷ 8 is a regular starter's 3 starts a month exactly, whatever the arithmetic's
    /// last digit: a league at the bar is offered.
    @Test func aLeagueAtExactlyTheBarIsOffered() throws {
        let sweden = ReputationBand.good.league.playing(games: 30, months: 8)
        let inSweden = try #require(LoanTiers.expectedStarts(league: sweden, rules: rules))
        #expect(abs(inSweden - 3) < 1e-9)
        for (games, months) in [(30, 8), (15, 4), (45, 12)] {
            let exact = LoanLeague(name: "Exact", nation: "England", reputation: 80, gamesPerSeason: games,
                                   monthsPerSeason: months, evidence: .derived, source: "test")
            let advice = try advice(lad(age: 18, ability: 95), leagues: try LoanLeagueCatalog(leagues: [exact]),
                                    rules: rules(belowNationalGames: 30))
            #expect(advice.optimal?.options.map(\.league.name) == ["Exact"], "\(games) in \(months)")
        }
    }

    /// For a player established at a level, the reason says which leagues it speaks of: one below his level may give
    /// the starts and still not be offered.
    @Test func tooFewStartsAtHisLevelWhenALowerLeagueWouldGiveThem() throws {
        // Established at level 12; Tier 4's leagues at his level give under 3, League One below it gives 3.7.
        let high = LoanLeague(name: "High League", nation: "England", reputation: 120, gamesPerSeason: 34,
                              monthsPerSeason: 10, evidence: .derived, source: "test")
        let one = try #require(try LoanLeagueCatalog.bundled().league(named: "Sky Bet League One"))
        let player = lad(age: 20, ability: 135)
        let advice = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "High League")],
                                leagues: try LoanLeagueCatalog(leagues: [high, one]))
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .tooFewStarts)
        #expect(AdvisorText.loanStayReason(.tooFewStarts, established: advice.established, rules: rules)
            == "No league at or above High League where he would start gives a regular starter about 3 starts a month.")
    }

    @Test func aDevelopingPlayerIsNeverOfferedALeagueBelowHisEstablishedLevel() throws {
        let player = lad()
        let advice = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .belowEstablished)
        #expect(advice.established?.name == "Sky Bet League One")
    }

    /// The save showed no halving at a player's own level: he is asked what a player with no level is.
    @Test func atHisEstablishedLevelHeIsAskedTheSameBar() throws {
        let player = lad(age: 20, ability: 115)
        let established = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        let youthOnly = try advice(player)
        #expect(established.loanHimOut && youthOnly.loanHimOut)
        #expect(established.optimal?.tier == 5)
        #expect(established.optimal?.options.first?.league.name == "Sky Bet League One")
        #expect(established.optimal?.options.first?.startsNeeded == 3)
        #expect(established.optimal?.options.first == youthOnly.optimal?.options.first)
    }

    /// League One, level 11 at its measured 110, is still offered to a player of CA 110 to 129, whose comfortable tier
    /// is 5: the Tier 4/5 line moved up to level 12 with it.
    @Test func leagueOneIsStillOfferedAtCA110To129() throws {
        for ability in [110, 129] {
            let advice = try advice(lad(age: 20, ability: ability))
            #expect(advice.optimal?.tier == 5, "\(ability)")
            #expect(advice.optimal?.options.first?.league.name == "Sky Bet League One", "\(ability)")
        }
    }

    // MARK: Better staying in the U18s

    /// The owner's save: at 17 the U18s grew a player as fast as a loan with regular starts, and faster than one without.
    @Test func aPlayerOfSeventeenOrUnderInTheU18sIsBetterStaying() throws {
        for age in [16, 17] {
            let advice = try advice(lad(age: age, ability: 70, squad: .u18))
            #expect(!advice.loanHimOut, "\(age)")
            #expect(advice.stayReason == .inTheU18s(age: age), "\(age)")
            #expect(advice.optimal == nil && advice.minimum == nil, "\(age)")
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

    let notWorth = LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil, nextSeasonGrowth: 10)

    /// A loan is advised only to develop a player the club wants back (the owner's decision of 13 December 2026: a
    /// loan does not raise a player's value).
    @Test func aPlayerNotWorthDevelopingIsNotConsidered() throws {
        #expect(try place(lad(), prospect: notWorth) == .notConsidered(.notWorthDeveloping))
        guard case .advice = try place(lad()) else { Issue.record("worth developing, not considered"); return }
        // On playing time too: under 5 growth changes how a loan is judged, not whether he is considered.
        #expect(try place(lad(), prospect: LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil,
                                                           nextSeasonGrowth: 2)) == .notConsidered(.notWorthDeveloping))
    }

    /// A player not worth developing who grows 5 or more a season is grown to sell, and a loan can grow him
    /// (docs/superpowers/specs/2026-12-15-fm27-growing-to-sell-design.md).
    @Test func aPlayerGrowingToSellIsConsidered() throws {
        let growing = LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil, nextSeasonGrowth: 10,
                                      growingToSell: true)
        let found = try advice(lad(), prospect: growing)
        #expect(found.growingToSell)
        #expect(found.judgement == .developing(growth: 10))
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

    // MARK: Still developing or judged on playing time

    func growing(_ growth: Double, couldPassFirstAt: SlotID? = nil) -> LoanOutProspect {
        LoanOutProspect(worthDeveloping: true, couldPassFirstAt: couldPassFirstAt, nextSeasonGrowth: growth)
    }

    @Test func fiveOrMoreIsTakenAsStillDeveloping() throws {
        let player = lad()
        let entries = [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")]
        let advice = try advice(player, prospect: growing(5.0), entries: entries)
        #expect(advice.judgement == .developing(growth: 5.0))
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .belowEstablished)
    }

    /// The judgement and its line agree at the threshold: a growth of 5 with rounding noise below it is taken as still
    /// developing, as its line reads "5.0, 5 or more" (the final review of 9 December 2026).
    @Test func roundingNoiseUnderFiveIsJudgedAsFive() {
        #expect(LoanOut.judgement(growth: 5 - 1e-12, rules: rules) == .developing(growth: 5 - 1e-12))
        #expect(LoanOut.judgement(growth: 4.99, rules: rules) == .playingTime(growth: 4.99))
    }

    @Test func underFiveIsJudgedOnPlayingTime() throws {
        let player = lad()   // CA 104: comfortable tier 6, minimum 7
        let entries = [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")]
        let advice = try advice(player, prospect: growing(4.9), entries: entries)
        #expect(advice.judgement == .playingTime(growth: 4.9))
        #expect(advice.loanHimOut)
        #expect(advice.stayReason == nil)
        #expect(advice.optimal?.tier == 6)
        #expect(advice.optimal?.options.prefix(2).map(\.league.name) == ["Sky Bet League Two", "Enterprise National"])
        #expect(advice.optimal?.options.first?.startsNeeded == 3)
        #expect(abs((advice.optimal?.options.first?.expectedStarts ?? 0) - 3.68) < 0.001)
        #expect(advice.minimum?.tier == 7)
    }

    @Test func playingTimeIgnoresTheEstablishedLevel() throws {
        let player = lad()
        let none = try advice(player, prospect: growing(2))
        let leagueOne = try advice(player, prospect: growing(2),
                                   entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        #expect(none.optimal == leagueOne.optimal)
        #expect(none.minimum == leagueOne.minimum)
        #expect(leagueOne.loanHimOut)
    }

    @Test func playingTimeKeepsEnglandOnly() throws {
        let advice = try advice(lad(), prospect: growing(2, couldPassFirstAt: .D_L))
        #expect(advice.englandOnly)
        #expect(advice.optimal?.options.allSatisfy { $0.league.nation == "England" } == true)
    }

    @Test func noListedLeagueInHisTiersStays() throws {
        let advice = try advice(lad(ability: 150, potential: 180), prospect: growing(2), leagues: .empty)
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .noLeagueListed)
    }

    // MARK: England or abroad

    @Test func aFutureFirstElevenPlayerNotHomeGrownIsEnglandOnly() throws {
        let advice = try advice(lad(joined: "12/1/2028"),
                                prospect: LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L, nextSeasonGrowth: 10))
        #expect(advice.englandOnly)
        #expect(advice.projectedFirstAt == .D_L)
        #expect(advice.homeGrown == .no(yearsBefore21: 2))
        let leagues = (advice.optimal?.options ?? []) + (advice.minimum?.options ?? [])
        #expect(leagues.allSatisfy { $0.league.nation == "England" })
    }

    @Test func aHomeGrownFutureFirstElevenPlayerMayGoAbroad() throws {
        let advice = try advice(lad(joined: "12/1/2026"),
                                prospect: LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L, nextSeasonGrowth: 10))
        #expect(advice.homeGrown == .yes)
        #expect(!advice.englandOnly)
    }

    @Test func aBenchPlayerMayGoAbroad() throws {
        #expect(try !advice(lad(joined: "12/1/2029")).englandOnly)
    }

    @Test func noJoinDateReadsUnknownAndKeepsEnglandOnly() throws {
        let future = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L, nextSeasonGrowth: 10)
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

    @Test func anUnlistedEstablishedLeagueReadsAsNotSet() throws {
        let player = lad()
        let advice = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Vanarama North")])
        #expect(advice.established == nil)
        #expect(advice.establishedUnlisted == "Vanarama North")
        #expect(advice.loanHimOut)
    }

    // MARK: Loans running

    func check(_ player: Player, entry: LoanOutEntry? = nil, growth: Double = 10) throws -> LoanCheck {
        LoanOut.check(for: player, inputs: try inputs(entry.map { [player.id: $0] } ?? [:]), asOf: asOf, rules: rules,
                      nextSeasonGrowth: growth)
    }

    @Test func aRunningLoanNotLikelyToDevelopIsAskedTheBar() throws {
        // 3 a month; 1 September to 1 December is 3 months: 9 by now.
        let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet",
                                 loanSeen: Day(year: 2030, month: 9, day: 1), loanLeague: "Sky Bet League Two")
        let behind = try check(lad(loanedTo: "Barnet", starts: "8"), entry: entry, growth: 2)
        #expect(behind.judgement == .playingTime(growth: 2))
        #expect(behind.needed == 3)
        #expect(behind.neededByNow == 9)
        #expect(behind.state == .behind)
        #expect(!behind.belowEstablished)
        #expect(try check(lad(loanedTo: "Barnet", starts: "9"), entry: entry, growth: 2).state == .onCourse)
    }

    /// A loan below his established level is said to be, for a player still developing, and is asked the same bar.
    @Test func aRunningLoanBelowHisLevelIsSaidToBeAndAskedTheSameBar() throws {
        let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet",
                                 loanSeen: Day(year: 2030, month: 9, day: 1), loanLeague: "Sky Bet League Two")
        let check = try check(lad(loanedTo: "Barnet", starts: "9"), entry: entry, growth: 5)
        #expect(check.judgement == .developing(growth: 5))
        #expect(check.belowEstablished)
        #expect(check.needed == 3)
        #expect(check.state == .onCourse)
        #expect(try self.check(lad(loanedTo: "Barnet", starts: "8"), entry: entry, growth: 5).state == .behind)
    }

    @Test func aLoanWithNoLeagueSetIsAskedTheSameBar() throws {
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1))
        for growth in [2.0, 10] {
            let check = try check(lad(loanedTo: "Barnet", starts: "9"), entry: entry, growth: growth)
            #expect(check.leagueAssumed, "\(growth)")
            #expect(check.needed == 3 && check.neededByNow == 9, "\(growth)")
            #expect(check.seasonMonths == 3, "\(growth)")
            #expect(check.state == .onCourse, "\(growth)")
            #expect(try self.check(lad(loanedTo: "Barnet", starts: "8"), entry: entry, growth: growth).state == .behind, "\(growth)")
        }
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
