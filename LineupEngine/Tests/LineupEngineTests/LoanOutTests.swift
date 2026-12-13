import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanOutTests {
    let asOf = Day(year: 2030, month: 12, day: 1)!
    let rules = LoanOutRules.fm27

    func lad(_ name: String = "Lad", age: Int = 19, ability: Int = 104, professionalism: Int = 10,
             potential: Int = 150, joined: String? = nil, monthsLeft: Int? = 24, loanedTo: String? = nil,
             starts: String? = nil) -> Player {
        var player = Player.fixture(name: name, squad: .u21, age: age, attributes: [.professionalism: professionalism],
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

    @Test func aMissingProfessionalismNamesThePlayer() throws {
        var player = lad(age: 18)
        player.attributes[.professionalism] = nil
        #expect(throws: RatingError.missingAttribute(player: "Lad", attribute: .professionalism)) { try place(player) }
    }

    // MARK: Staying against a loan

    @Test func anEighteenYearOldLoansWhereHeWouldStartEveryWeek() throws {
        let advice = try advice(lad(age: 18, ability: 95, professionalism: 16))
        #expect(advice.loanHimOut)
        #expect(advice.staying.floorBand == 4)
        #expect(advice.optimal?.tier == 6)
        #expect(advice.optimal?.options.first?.league.name == "Sky Bet League Two")
        #expect(advice.optimal?.options.first?.monthly == 139)
    }

    @Test func aYouthWhoseLeaguesFallShortStays() throws {
        let thin = LoanLeague(name: "Thin League", nation: "England", reputation: 80, gamesPerSeason: 30,
                              monthsPerSeason: 10, evidence: .derived, source: "test")
        var tiers = rules.tiers.value
        tiers.belowNationalLeague = LoanLeague(name: "below the National League", nation: "England", reputation: 60,
                                               gamesPerSeason: 30, monthsPerSeason: 10, evidence: .derived, source: "test")
        var thinRules = rules
        thinRules.tiers = Parameter(tiers, .derived, source: "test")
        let advice = try advice(lad(age: 18, ability: 95, professionalism: 16),
                                leagues: try LoanLeagueCatalog(leagues: [thin]), rules: thinRules)
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .floorAtLeast(band: 4))
    }

    @Test func aNineteenYearOldOfCA104LoansToTierSixAndSeven() throws {
        let advice = try advice(lad())
        #expect(advice.loanHimOut)
        #expect(advice.optimal?.tier == 6)
        // Tier 6's leagues abroad fall short: William Hill League 1, level 7, 36 games in 9 months: 0.8 × 36 ÷ 9 = 3.2
        // starts at 37 a match, 118 a month; National, 0.8 × 32 ÷ 10 = 2.56 at 37, 94; both under 125.
        #expect(advice.optimal?.options.map(\.league.name) == ["Sky Bet League Two", "Enterprise National"])
        #expect(advice.optimal?.options.map(\.monthly) == [139, 136])
        #expect(advice.minimum?.tier == 7)
        #expect(advice.minimum?.options.first?.monthly == 132)
        #expect(advice.stretchTier == 5)
        #expect(advice.staying.monthly == 15)
        #expect(advice.staying.band == -1)
        #expect(!advice.staying.fromOwner)
        #expect(!advice.englandOnly)
    }

    @Test func anEstablishedLeagueOnePlayerIsNeverSentBelow() throws {
        let player = lad()
        let advice = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .belowEstablished)
        #expect(advice.established?.name == "Sky Bet League One")
    }

    @Test func atHisEstablishedLevelTheBonusIsOneSeason() throws {
        let player = lad(age: 20, ability: 115)
        let established = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        #expect(!established.loanHimOut)
        #expect(established.stayReason == .noTierReaches)
        let youthOnly = try advice(player)
        #expect(youthOnly.loanHimOut)
        #expect(youthOnly.optimal?.tier == 5)
        #expect(youthOnly.optimal?.options.first?.league.name == "Sky Bet League One")
        // League One at 110 is level 11; Tier 5's F is (110 ÷ 10 + 11 + 5098 ÷ 500) ÷ 40 + 0.5 = (11 + 11 + 10) ÷ 40
        // + 0.5 = 1.3, at a youth's ratio of 2.0: floor(1.3 × 2.0 × 18) = floor(46.8) = 46.
        #expect(youthOnly.optimal?.options.first?.perMatch == 46)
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

    @Test func aStayingBandOfFiveNeedsTheBandAbove() throws {
        // 50 full games a season is 125 points a month here: a loan must reach 150, which League Two's 139 does not.
        let player = lad(age: 20)
        let advice = try advice(player, entries: [player.id: LoanOutEntry(fullGames: 50)])
        #expect(advice.staying.band == 5)
        #expect(!(advice.optimal?.options.contains { $0.league.name == "Sky Bet League Two" } ?? false))
    }

    @Test func ownersFullGamesReplaceTheDefault() throws {
        let player = lad(age: 20)
        let advice = try advice(player, entries: [player.id: LoanOutEntry(fullGames: 20)])
        #expect(advice.staying.monthly == 50)
        #expect(advice.staying.band == 1)
        #expect(advice.staying.fromOwner)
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

    @Test func everyEarlierReasonComesBeforeNotWorthDeveloping() throws {
        #expect(try place(lad(age: 24), prospect: notWorth) == .notConsidered(.tooOld(consideredToAge: 23)))
        #expect(try place(youth(age: 16), prospect: notWorth) == .notConsidered(.youthContract(loanFromAge: 17)))
        #expect(try place(lad(), prospect: notWorth, firstChoiceAt: .D_L) == .notConsidered(.firstChoice(.D_L)))
        #expect(try place(lad(), prospect: notWorth, neededAt: .M_C) == .notConsidered(.neededAsCover(.M_C)))
        #expect(try place(lad(), prospect: notWorth, nextWhereThin: .AM_L) == .notConsidered(.nextWhereThin(.AM_L)))
        #expect(try place(lad(), prospect: notWorth, gettingMatches: true) == .notConsidered(.gettingMatches))
        #expect(try place(lad(potential: 104), prospect: notWorth) == .notConsidered(.atPotential))
    }

    // MARK: Judged on match points or playing time

    func growing(_ growth: Double, couldPassFirstAt: SlotID? = nil) -> LoanOutProspect {
        LoanOutProspect(worthDeveloping: true, couldPassFirstAt: couldPassFirstAt, nextSeasonGrowth: growth)
    }

    @Test func fiveOrMoreIsJudgedOnMatchPoints() throws {
        let player = lad()
        let entries = [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")]
        let advice = try advice(player, prospect: growing(5.0), entries: entries)
        #expect(advice.judgement == .matchPoints(growth: 5.0))
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .belowEstablished)
    }

    /// The judgement and its line agree at the threshold: a growth of 5 with rounding noise below it is judged on match
    /// points, as its line reads "5.0, 5 or more" (the final review of 9 December 2026).
    @Test func roundingNoiseUnderFiveIsJudgedAsFive() {
        #expect(LoanOut.judgement(growth: 5 - 1e-12, rules: rules) == .matchPoints(growth: 5 - 1e-12))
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
        #expect(advice.optimal?.options.first?.perMatch == nil)
        #expect(advice.optimal?.options.first?.monthly == nil)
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

    @Test func aRunningLoanNotLikelyToDevelopNeedsARegularStartersStarts() throws {
        // League Two: 0.8 × 46 ÷ 10 = 3.68 a month; 1 September to 1 December is 3 months: 12 by now.
        let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet",
                                 loanSeen: Day(year: 2030, month: 9, day: 1), loanLeague: "Sky Bet League Two")
        let behind = try check(lad(loanedTo: "Barnet", starts: "11"), entry: entry, growth: 2)
        #expect(behind.judgement == .playingTime(growth: 2))
        #expect(abs(behind.needed - 3.68) < 0.001)
        #expect(behind.neededByNow == 12)
        #expect(behind.state == .behind)
        #expect(!behind.belowEstablished)
        #expect(try check(lad(loanedTo: "Barnet", starts: "12"), entry: entry, growth: 2).state == .onCourse)
    }

    @Test func aRunningLoanStillGrowingIsMeasuredOnPoints() throws {
        let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet",
                                 loanSeen: Day(year: 2030, month: 9, day: 1), loanLeague: "Sky Bet League Two")
        let check = try check(lad(loanedTo: "Barnet", starts: "12"), entry: entry, growth: 5)
        #expect(check.judgement == .matchPoints(growth: 5))
        #expect(check.belowEstablished)
        #expect(check.state == .behind)
    }

    @Test func aPlayingTimeLoanWithNoLeagueSetIsMeasuredAtTierSeven() throws {
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1))
        let check = try check(lad(loanedTo: "Barnet", starts: "12"), entry: entry, growth: 2)
        #expect(check.leagueAssumed)
        #expect(abs(check.needed - 3.68) < 0.001)
        #expect(check.state == .onCourse)
    }

    @Test func aLoanOnCourseAndOneBehind() throws {
        let seen = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1))
        // No league set: measured against the league below Enterprise National, 36 a match, 125 ÷ 36 a month.
        let onCourse = try check(lad(loanedTo: "Barnet", starts: "11"), entry: seen)
        #expect(onCourse.seasonMonths == 3)
        #expect(abs(onCourse.needed - 125.0 / 36) < 0.001)
        #expect(onCourse.neededByNow == 11)
        #expect(onCourse.leagueAssumed)
        #expect(onCourse.state == .onCourse)
        #expect(try check(lad(loanedTo: "Barnet", starts: "10"), entry: seen).state == .behind)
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
        #expect(check.neededByNow == 14)
        #expect(check.state == .onCourse)
        let earlierClub = try self.check(lad(loanedTo: "Barnet", starts: "16"),
                                         entry: LoanOutEntry(loanClub: "Bradford", loanSeen: Day(year: 2030, month: 10, day: 1)))
        #expect(earlierClub.beganAssumed)
    }

    @Test func theLoanLeagueSetsTheStartsNeeded() throws {
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1),
                                 loanLeague: "Sky Bet Championship")
        let check = try check(lad(loanedTo: "Barnet", starts: "8"), entry: entry)
        #expect(check.league?.name == "Sky Bet Championship")
        #expect(abs(check.needed - 125.0 / 51) < 0.001)
        #expect(check.neededByNow == 8)
        #expect(!check.leagueAssumed)
        #expect(check.state == .onCourse)
    }

    @Test func aRegularStarterInTheLeagueRecommendedIsOnCourse() throws {
        // League Two as recommended: a regular starter's 3.68 starts a month for 4 months is 14.7, over the 14 needed.
        let entry = LoanOutEntry(loanClub: "Barnet", loanLeague: "Sky Bet League Two")
        let check = try check(lad(loanedTo: "Barnet", starts: "14"), entry: entry)
        #expect(check.neededByNow == 14)
        #expect(check.state == .onCourse)
    }

    @Test func aLoanBelowHisLevelIsMeasuredAtHalfTheWorth() throws {
        let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet",
                                 loanSeen: Day(year: 2030, month: 9, day: 1), loanLeague: "Sky Bet League Two")
        let check = try check(lad(loanedTo: "Barnet", starts: "12"), entry: entry)
        #expect(check.belowEstablished)
        #expect(abs(check.needed - 125.0 / 19) < 0.001)
        #expect(check.state == .behind)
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
