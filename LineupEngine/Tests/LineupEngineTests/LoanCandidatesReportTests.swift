import Foundation
import Testing
@testable import LineupEngine

/// The best bid for each player, the clubs to fetch and who gets a club two could go to.
@Suite struct LoanCandidatesReportTests {
    let parameters = EngineParameters.fm27
    let leagues = try! LoanLeagueCatalog.bundled()
    let january = Day(iso: "2034-01-03")!
    let shape: [Position] = [.goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight,
                             .midfielderLeft, .midfielderCentral, .midfielderCentral, .midfielderRight,
                             .attackingMidCentral, .striker]

    // Ability 90 is the National League's: aimed at League Two (reputation 89), falling back on 79.
    func own(_ id: Int, _ name: String, _ positions: [Position] = [.striker], loanedTo: String? = nil) -> Player {
        var player = Player.fixture(name: name, familiarity: Dictionary(uniqueKeysWithValues: positions.map { ($0, 20) }),
                                    currentAbility: 90, potentialAbility: 140, club: "Oxford City", loanedTo: loanedTo)
        player.id = .fmrte(id)
        return player
    }

    /// Eleven men of ability 70, so he is a clear first choice; at `striker` ability 100 he is second and far behind.
    func squad(_ club: Int, striker: Int = 70, count: Int = 11) -> [Player] {
        shape.prefix(count).enumerated().map { index, position in
            var player = Player.fixture(name: "Man \(club) \(index)", familiarity: [position: 20],
                                        currentAbility: position == .striker ? striker : 70, potentialAbility: 140, club: "Club \(club)")
            player.id = .fmrte(club * 1000 + index)
            return player
        }
    }

    /// A club with `games` league matches over the 138 days to 21 May (4.534 months).
    func club(_ id: Int, reputation: Int? = 89, games: Int = 20, name: String? = nil) -> LoanBidClub {
        LoanBidClub(id: id, name: name ?? "Club \(id)",
                    league: LoanBidLeague(id: id * 10, name: "League \(id)", nation: "Germany", reputation: reputation,
                                          scheduled: true, ends: Day(iso: "2034-05-21")),
                    inPossession: [LoanBidFormation(name: "4-4-1-1", share: 100, positions: shape)],
                    fixtures: (0..<games).map {
                        LoanBidFixture(date: january.adding(days: 1 + $0 * 5), competition: id * 10, name: "League \(id)", kind: .league)
                    })
    }

    func bid(_ player: Int, _ club: Int, name: String = "A. Smith") -> LoanBid {
        LoanBid(player: player, playerName: name, club: club, length: "End of season", canPlayInCups: true)
    }

    func report(_ bids: [LoanBid], _ clubs: [LoanBidClub], squads: [Int: [Player]], own players: [Player]? = nil,
                englandOnly: Set<PlayerID> = [], levelWithin: Double? = nil, asOf: Day? = nil) throws -> LoanCandidatesReport {
        let players = players ?? [own(1, "A. Smith")]
        var parameters = parameters
        if let levelWithin {
            var rules = parameters.loanOutRules.value
            var growth = rules.growth.value
            growth.levelWithin = levelWithin
            rules.growth = Parameter(growth, .derived, source: "test")
            parameters.loanOutRules = Parameter(rules, .derived, source: "test")
        }
        return try LoanCandidates.report(
            bids: LoanBids(gameDate: january, ownClub: "Oxford City", bids: bids, players: [], clubs: clubs), squads: squads,
            own: players, ownClub: "Oxford City", englandOnly: englandOnly, leagues: leagues, asOf: asOf ?? january, parameters: parameters)
    }

    /// The estimate worked apart from the engine, with the numbers of 1 January 2027: a month at a time on the room
    /// left, counted to 40. The fixtures' players have Professionalism 10.
    func worked(age: Int, room: Double, professionalism: Int = 10, added: Double = 0, perStart: Double = 0.19,
                starts: Double, months: Double) -> Double {
        var total = 0.0, left = months
        while left > 0 {
            let roomLeft = room - total
            let month = (age <= 18 ? -0.39 : -0.64) + 0.036 * min(roomLeft, 40) + 0.056 * Double(professionalism - 13)
                + added + perStart * min(starts, 4)
            total += min(min(left, 1) * min(max(month, 0), roomLeft), roomLeft)
            left -= 1
        }
        return total
    }

    // MARK: The best bid

    @Test func theBidHeWouldGrowMostAtIsBest() throws {
        // A start is worth 0.257 a league up, 0.19 at his own and 0.123 one down; 18 games are 3.2 starts a month, 23 are 4.
        func best(_ one: LoanBidClub, _ two: LoanBidClub) throws -> Int? {
            try report([bid(1, 5), bid(1, 6)], [one, two], squads: [5: squad(5), 6: squad(6)]).players[0].best.clubs.first
        }
        // 3.2 starts a league up (0.82) beat 4 at his own (0.76).
        #expect(try best(club(5, reputation: 89, games: 18), club(6, reputation: 79, games: 23)) == 5)
        // 4 starts at a league down (0.49) lose to 3.2 at his own (0.61).
        #expect(try best(club(5, reputation: 79, games: 18), club(6, reputation: 63, games: 23)) == 5)
        // At equal starts the better league.
        #expect(try best(club(5, reputation: 63), club(6, reputation: 79)) == 6)
        // More starts at his own league than a league up gives: the more starts win.
        // 16 games are 2.8 starts: 0.73 a league up against 0.76.
        #expect(try best(club(5, reputation: 89, games: 16), club(6, reputation: 79, games: 23)) == 6)
    }

    @Test func fewerThanThreeStartsCanBeBest() throws {
        // 2.8 starts a league up (0.65 a month) beat 4 a league down (0.52).
        let clubs = [club(5, reputation: 89, games: 16), club(6, reputation: 63, games: 23)]
        let found = try report([bid(1, 5), bid(1, 6)], clubs, squads: [5: squad(5), 6: squad(6)])
        #expect(found.players[0].bids[0].startsAMonth! < 3)
        #expect(found.players[0].best.clubs.first == 5)
        // Second choice there, he starts too seldom.
        let second = try report([bid(1, 5), bid(1, 6)], clubs, squads: [5: squad(5, striker: 94), 6: squad(6)])
        #expect(second.players[0].best.clubs.first == 6)
    }

    @Test func aLeagueTwoAboveIsNotTakenToGrowHimMore() throws {
        // As his own league: 4 starts there beat 3.2 in his own, and tie the same starts.
        let clubs = [club(5, reputation: 110, games: 20), club(6, reputation: 79, games: 20), club(7, reputation: 89, games: 20)]
        let found = try report([bid(1, 5), bid(1, 6), bid(1, 7)], clubs, squads: [5: squad(5), 6: squad(6), 7: squad(7)])
        #expect(found.players[0].bids.map(\.club.id) == [7, 5, 6])
        #expect(found.players[0].bids[1].growth?.ability == found.players[0].bids[2].growth?.ability)
    }

    @Test func aLeagueNotKnownHasNoGrowthAndComesLast() throws {
        let clubs = [club(5, reputation: nil, games: 23), club(6, reputation: 63, games: 18)]
        let found = try report([bid(1, 5), bid(1, 6)], clubs, squads: [5: squad(5), 6: squad(6)])
        #expect(found.players[0].bids.map(\.club.id) == [6, 5])
        #expect(found.players[0].bids[1].growth == nil && found.players[0].bids[1].startsAMonth != nil)
    }

    @Test func squadsNotFetchedAreListedByWhatAStartIsWorth() throws {
        let clubs = [club(5, reputation: 63), club(6, reputation: 79), club(7, reputation: 89), club(8, reputation: nil)]
        let found = try report(clubs.map { bid(1, $0.id) }, clubs, squads: [:])
        #expect(found.players[0].bids.map(\.club.id) == [7, 6, 5, 8])
        #expect(found.players[0].bids.allSatisfy { $0.growth == nil })
    }

    // MARK: How much he would grow

    func growth(age: Int = 20, ability: Int = 100, potential: Int = 140, professionalism: Int = 13, tier: Int = 4,
                starts: Double = 3, months: Double = 5) -> LoanGrowth {
        LoanCandidates.growth(age: age, ability: ability, potential: potential, professionalism: professionalism, tier: tier,
                              startsAMonth: starts, months: months, rules: parameters.loanOutRules.value)
    }

    @Test func growthIsHisOwnPartAndHisStarts() {
        // 100 is League Two's, tier 4. From 19: -0.64, and 0.036 a point of room to 40 (`LoanGrowthTests` has the figures).
        func his(age: Int = 20, perStart: Double = 0.19) -> Double {
            worked(age: age, room: 40, professionalism: 13, perStart: perStart, starts: 3, months: 5)
        }
        #expect(abs(growth().ability - his()) < 1e-9)
        #expect(abs(growth(age: 18).ability - his(age: 18)) < 1e-9)
        #expect(abs(growth(tier: 3).ability - his(perStart: 0.19 + 0.067)) < 1e-9)
        #expect(abs(growth(tier: 5).ability - his(perStart: 0.19 - 0.067)) < 1e-9)
        #expect(abs(growth(tier: 6).ability - his(perStart: 0.19 - 2 * 0.067)) < 1e-9)
        #expect(abs(growth(professionalism: 17).ability - worked(age: 20, room: 40, professionalism: 17, starts: 3, months: 5)) < 1e-9)
        #expect(growth(tier: 7).perStart == growth(tier: 6).perStart)
        #expect(growth(tier: 2).perStart == growth(tier: 4).perStart)
    }

    @Test func growthStopsAtFourStartsAtHisPotentialAndAtNothing() {
        #expect(growth(starts: 5).ability == growth(starts: 4).ability)
        #expect(growth(starts: 4).ability > growth(starts: 3.5).ability)
        #expect(abs(growth(age: 17, potential: 101, months: 10).ability - 1) < 1e-9)
        #expect(growth(potential: 105, starts: 0).ability == 0)
        #expect(growth(ability: 100, potential: 100).ability == 0)
    }

    @Test func theLeagueMakesNoDifferenceBelowTheNationalLeague() {
        // 70 is North/South's, tier 6, the lowest the game names.
        let own = growth(ability: 70, tier: 6)
        #expect(growth(ability: 70, tier: 7) .perStart == own.perStart && growth(ability: 70, tier: 5).perStart == own.perStart)
        #expect(own.level == .notMeasured)
    }

    @Test func theWordsForGrowth() {
        #expect(AdvisorText.loanGrowthFigure(3.14) == "+3.1" && AdvisorText.loanGrowthFigure(0.02) == "0.0")
        func line(_ tier: Int, ability: Int = 100) -> String {
            AdvisorText.loanGrowth(growth(ability: ability, potential: ability + 40, tier: tier))
        }
        // 1.37 in the first month, then less as his 40 points of room shrink: 6.37.
        #expect(line(4) == "Likely growth: about +6.4 ability over 5.0 months. Each start is worth about 0.19, in a league at his own level.")
        #expect(line(3).hasSuffix("about 0.26, in a league a level above his own."))
        #expect(line(5).hasSuffix("about 0.12, in a league a level below his own."))
        #expect(line(6).hasSuffix("about 0.06, in a league two or more levels below his own."))
        #expect(line(2).hasSuffix("about 0.19, as in his own league: too few loans two levels up to say more."))
        #expect(line(7, ability: 70).hasSuffix("about 0.19. For a player of his ability the league has made no clear difference."))
    }

    @Test func equalStartsGoToTheHigherReputationThenTheName() throws {
        let clubs = [club(5, reputation: 86, name: "Alpha"), club(6, reputation: 90, name: "Beta"), club(7, reputation: 90, name: "Aston")]
        let found = try report([bid(1, 5), bid(1, 6), bid(1, 7)], clubs, squads: [5: squad(5), 6: squad(6), 7: squad(7)])
        #expect(found.players[0].bids.map(\.club.id) == [7, 6, 5])
    }

    @Test func itIsOnlyTheBestSoFarUntilEverySuitableSquadIsFetched() throws {
        // These clubs are within a point of staying, which since 1 January 2027 is about level and not ruled out
        // (`aClubWithinAPointOfStayingIsLevelNotRuledOut`): the margin is set to nothing here to keep the rule in view.
        let clubs = [club(5), club(6), club(7, reputation: 20)]
        let bids = [bid(1, 5), bid(1, 6), bid(1, 7)]
        let some = try report(bids, clubs, squads: [5: squad(5)], levelWithin: 0)
        #expect(some.players[0].best == .bestSoFar([5]))
        #expect(some.clubsToFetch == [5, 6])   // not the club ruled out
        #expect(try report(bids, clubs, squads: [5: squad(5), 6: squad(6)], levelWithin: 0).players[0].best == .recommended([5, 6]))
        #expect(try report(bids, clubs, squads: [:], levelWithin: 0).players[0].best == .nothingFetched)
        #expect(try report([bid(1, 7)], clubs, squads: [:], levelWithin: 0).players[0].best == .noneSuitable)
    }

    // MARK: Clubs the game gives no league

    func noLeague(_ id: Int, nation: String?) -> LoanBidClub {
        var one = club(id, games: 0)
        one.league = nil
        one.nation = nation
        return one
    }

    /// Ability 70 is the lowest league's the game names, in whose loans the league made no difference.
    func low(age: Int = 17, squad: Squad = .u21) -> Player {
        var player = own(1, "A. Smith")
        player.currentAbility = 70; player.potentialAbility = 110; player.age = age; player.squad = squad
        return player
    }

    @Test func anEnglishClubWithNoLeagueIsJudgedByGrowth() throws {
        // These clubs are within a point of staying, which since 1 January 2027 is about level and not ruled out
        // (`aClubWithinAPointOfStayingIsLevelNotRuledOut`): the margin is set to nothing here to keep the rule in view.
        let clubs = [noLeague(5, nation: "England")]
        let unread = try report([bid(1, 5)], clubs, squads: [:], own: [low(age: 18)], levelWithin: 0)
        #expect(unread.players[0].bids[0].unsuitable == nil && unread.clubsToFetch == [5])
        // At 17 the U21s grow him as a loan would (P57): over the longer time at home he would grow more by staying.
        let seventeen = try report([bid(1, 5)], clubs, squads: [:], own: [low(age: 17)], levelWithin: 0).players[0].bids[0]
        guard case .growsLessThanStaying? = seventeen.unsuitable else { Issue.record("a 17-year-old in the U21s stays"); return }
        let weaker = squad(5).map { man in var man = man; man.currentAbility = 50; return man }
        let one = try report([bid(1, 5)], clubs, squads: [5: weaker], own: [low(age: 18)], levelWithin: 0).players[0]
        #expect(one.best == .recommended([5]) && one.bids[0].tier == 7)
        #expect(abs(one.bids[0].startsAMonth! - 4) < 1e-9)
        #expect(abs(one.bids[0].growth!.ability - worked(age: 18, room: 40, starts: 4, months: 117 / 30.4375)) < 1e-9)
        #expect(!one.bids[0].isOutsideEngland)
    }

    @Test func anEnglishClubWithNoLeagueIsStillRuledOutWhenStayingIsBetter() throws {
        // At 17 the U18s grow him 0.75 a month without a start, and go on to the end of May.
        let one = try report([bid(1, 5)], [noLeague(5, nation: "England")], squads: [:], own: [low(squad: .u18)]).players[0].bids[0]
        guard case .growsLessThanStaying(_, _, true)? = one.unsuitable else { Issue.record("Staying grows him more"); return }
    }

    @Test func aClubWithNoLeagueAbroadOrOfNoKnownNationIsRuledOut() throws {
        func reason(_ nation: String?) throws -> LoanUnsuitable? {
            try report([bid(1, 5)], [noLeague(5, nation: nation)], squads: [:], own: [low()]).players[0].bids[0].unsuitable
        }
        #expect(try reason("Spain") == .noRecordAbroad)
        #expect(try reason(nil) == .nationNotKnown)
        let abroad = try report([bid(1, 5)], [noLeague(5, nation: "Spain")], squads: [:], own: [low()], englandOnly: [.fmrte(1)])
        #expect(abroad.players[0].bids[0].isOutsideEngland)
    }

    @Test func theWordsForAClubWithNoLeague() throws {
        #expect(AdvisorText.loanUnsuitable(.noRecordAbroad)
            == "The game gives it no league, and there is no record of how players grow at such clubs outside England.")
        #expect(AdvisorText.loanUnsuitable(.nationNotKnown)
            == "The game gives it no league, and the bids do not say its nation. Gather them again with Loan Scout 0.1.3 or later.")
        let one = try report([bid(1, 5)], [noLeague(5, nation: "England")], squads: [:], own: [low()]).players[0].bids[0]
        let games = try #require(one.games)
        #expect(AdvisorText.loanLeague(one) == "Below Enterprise North/South")
        #expect(AdvisorText.loanGamesLeft(games) == "assumed")
        #expect(AdvisorText.loanGamesByCompetition(games) == "The game gives no matches for its league. A clear first choice is "
            + "assumed to start 4.0 a month, over 3.8 months, as your players have at this level.")
        #expect(AdvisorText.loanGamesNote(games) == nil)
        let named = try report([bid(1, 5), bid(1, 6)], [club(5), club(6, reputation: nil)], squads: [:]).players[0].bids
        #expect(named.map(AdvisorText.loanLeague) == ["League 5, 89", "League 6"])
        let abroad = try report([bid(1, 5)], [noLeague(5, nation: "Spain")], squads: [:]).players[0].bids[0]
        #expect(AdvisorText.loanLeague(abroad) == nil)
    }

    // MARK: Staying

    @Test func aClubThatWouldGrowHimLessThanStayingIsRuledOut() throws {
        // These clubs are within a point of staying, which since 1 January 2027 is about level and not ruled out
        // (`aClubWithinAPointOfStayingIsLevelNotRuledOut`): the margin is set to nothing here to keep the rule in view.
        // Staying in the first-team squad without a start, for the 148 days to 31 May.
        let staying = worked(age: 25, room: 50, added: 0.18, starts: 0, months: 148 / 30.4375)
        let found = try report([bid(1, 5), bid(1, 6)], [club(5), club(6)], squads: [5: squad(5), 6: squad(6, striker: 100)], levelWithin: 0)
        let kept = found.players[0].bids[0], out = found.players[0].bids[1]
        #expect(kept.club.id == 5 && kept.unsuitable == nil && abs(kept.staying!.ability - staying) < 1e-9)
        #expect(out.unsuitable == .growsLessThanStaying(likely: out.growth!.ability, staying: out.staying!.ability, asFirstChoice: false))
        #expect(found.players[0].best == .recommended([5]) && found.clubsToFetch == [5])
        // The only club: nobody is recommended.
        #expect(try report([bid(1, 6)], [club(6)], squads: [6: squad(6, striker: 100)], levelWithin: 0).players[0].best == .noneSuitable)
    }

    /// The owner's choice of 1 January 2027: a club is ruled out only when staying is ahead by more than a point
    /// (`levelWithin`). Within a point either way it stays a choice and is marked about level with staying.
    @Test func aClubWithinAPointOfStayingIsLevelNotRuledOut() throws {
        let clubs = [club(5), club(6)], squads = [5: squad(5), 6: squad(6, striker: 100)]
        // With no margin: club 5 is ahead of staying and club 6 behind it, by these amounts.
        let exact = try report([bid(1, 5), bid(1, 6)], clubs, squads: squads, levelWithin: 0).players[0]
        let ahead = exact.bids[0].growth!.ability - exact.bids[0].staying!.ability
        let behind = exact.bids[1].staying!.ability - exact.bids[1].growth!.ability
        #expect(ahead > 0 && behind > 0 && exact.bids.map(\.level) == [nil, nil])
        #expect(exact.bids[1].unsuitable != nil && exact.best == .recommended([5]))

        // A margin just short of the gap leaves club 6 ruled out; one just past it makes it a level choice.
        let short = try report([bid(1, 5), bid(1, 6)], clubs, squads: squads, levelWithin: behind - 0.01).players[0]
        #expect(short.bids.first { $0.club.id == 6 }?.unsuitable != nil)
        let past = try report([bid(1, 5), bid(1, 6)], clubs, squads: squads, levelWithin: behind + 0.01).players[0]
        let six = try #require(past.bids.first { $0.club.id == 6 })
        #expect(six.unsuitable == nil)
        #expect(six.level == LoanLevel(likely: six.growth!.ability, staying: six.staying!.ability, asFirstChoice: false))

        // A club ahead of staying by less than the margin is level too; one ahead by more is not.
        func five(_ margin: Double) throws -> LoanCandidate {
            try #require(try report([bid(1, 5)], [club(5)], squads: [5: squad(5)], levelWithin: margin).players[0].bids.first)
        }
        #expect(try five(ahead - 0.01).level == nil)
        #expect(try five(ahead + 0.01).level != nil && five(ahead + 0.01).unsuitable == nil)
    }

    /// A club not fetched is judged on a first choice's growth, and is level on that.
    @Test func aClubNotFetchedCanBeLevelAsFirstChoice() throws {
        let exact = try report([bid(1, 5)], [club(5, games: 4)], squads: [:], levelWithin: 0).players[0].bids[0]
        guard case .growsLessThanStaying(let likely, let staying, true)? = exact.unsuitable else { Issue.record("4 games are too few"); return }
        let level = try report([bid(1, 5)], [club(5, games: 4)], squads: [:], levelWithin: staying - likely + 0.01).players[0].bids[0]
        #expect(level.unsuitable == nil && level.level == LoanLevel(likely: likely, staying: staying, asFirstChoice: true))
    }

    @Test func theWordsForAboutLevelWithStaying() {
        #expect(AdvisorText.loanLevel(LoanLevel(likely: 14.71, staying: 15.04, asFirstChoice: false))
            == "About level with staying: +14.7 against +15.0. The choice is yours.")
        #expect(AdvisorText.loanLevel(LoanLevel(likely: 16.8, staying: 16.8, asFirstChoice: true))
            == "As first choice he would be about level with staying: +16.8 against +16.8. The choice is yours.")
        let level = AdvisorText.LoanAccepted(club: "Carshalton", growth: 14.71, isOutsideEngland: false, isLevel: true)
        let clear = AdvisorText.LoanAccepted(club: "Stevenage", growth: 17.0, isOutsideEngland: false)
        #expect(AdvisorText.loanBest(.recommended([5]), clubs: [level], staying: 15.04)
            == "About level with staying, so the choice is yours: Carshalton +14.7. Staying: +15.0.")
        #expect(AdvisorText.loanBest(.bestSoFar([5]), clubs: [level], staying: 15.04)
            == "About level with staying so far: Carshalton +14.7. Staying: +15.0.")
        #expect(AdvisorText.loanBest(.recommended([6, 5]), clubs: [clear, level], staying: 15.04)
            == "Accept: Stevenage +17.0, Carshalton +14.7 (about level with staying). Staying: +15.0.")
    }

    @Test func aClubNotFetchedIsRuledOutWhenEvenAFirstChoiceWouldGrowLess() throws {
        // These clubs are within a point of staying, which since 1 January 2027 is about level and not ruled out
        // (`aClubWithinAPointOfStayingIsLevelNotRuledOut`): the margin is set to nothing here to keep the rule in view.
        let found = try report([bid(1, 5), bid(1, 6)], [club(5, games: 4), club(6)], squads: [:], levelWithin: 0)
        #expect(found.players[0].bids.map(\.club.id) == [6, 5])
        guard case .growsLessThanStaying(_, _, true)? = found.players[0].bids[1].unsuitable else { Issue.record("4 games are too few"); return }
        #expect(found.clubsToFetch == [6])
    }

    @Test func lastSeasonsGamesGrowHimNoLongerThanThisSeasonHasLeft() throws {
        // Nothing arranged in January: 38 games over last season's 259 days, but only to 31 May this season.
        var undrawn = club(5, games: 0)
        undrawn.league?.ends = nil
        undrawn.lastSeason = (0..<38).map { Day(iso: "2032-08-10")!.adding(days: $0 * 7) }
        let one = try report([bid(1, 5)], [undrawn], squads: [5: squad(5)]).players[0].bids[0]
        #expect(one.games!.fromLastSeason && one.games!.months > 8)
        #expect(one.growth?.months == one.staying?.months)
    }

    @Test func aWeakLeagueIsJudgedByGrowthAlone() throws {
        // These clubs are within a point of staying, which since 1 January 2027 is about level and not ruled out
        // (`aClubWithinAPointOfStayingIsLevelNotRuledOut`): the margin is set to nothing here to keep the rule in view.
        // Two levels below his own: ruled out for a player who grows at home, not for one who does not start and hardly would.
        #expect(try report([bid(1, 5)], [club(5, reputation: 45, games: 23)], squads: [:], levelWithin: 0).players[0].bids[0].unsuitable != nil)
        var old = own(1, "A. Smith")
        old.potentialAbility = 105
        #expect(try report([bid(1, 5)], [club(5, reputation: 45, games: 23)], squads: [:], own: [old], levelWithin: 0).players[0].bids[0].unsuitable == nil)
    }

    /// One without Professionalism has no estimate, his bids say why, and the other players' bids are rated all the same.
    @Test func aPlayerWithoutProfessionalismIsNamedAndTheRestAreRated() throws {
        var bare = own(1, "A. Smith")
        bare.attributes[.professionalism] = nil
        let other = own(2, "B. Jones")
        let found = try report([bid(1, 5), bid(2, 5, name: "B. Jones")], [club(5)], squads: [5: squad(5)], own: [bare, other])
        let his = try #require(found.players.first { $0.id == 1 }?.bids.first)
        #expect(his.problem == ErrorDescriptions.describe(RatingError.missingAttribute(player: "A. Smith", attribute: .professionalism)))
        #expect(his.growth == nil && his.staying == nil)
        let theirs = try #require(found.players.first { $0.id == 2 }?.bids.first)
        #expect(theirs.growth != nil && theirs.staying != nil && theirs.problem == nil)
    }

    @Test func stayingCountsHisSquadAndHisStartsSoFar() throws {
        func staying(_ squad: Squad, starts: String? = nil, joined: String? = nil, asOf: Day? = nil, ends: Day? = nil,
                     age: Int = 20, loanedTo: String? = nil) -> LoanStaying {
            var player = own(1, "A. Smith", loanedTo: loanedTo)
            player.squad = squad
            player.age = age
            player.extras["StatsContainer.OverallClub.Starts"] = starts
            player.extras["JoinedClubDate"] = joined
            var one = bid(1, 5)
            one.ends = ends
            return try! LoanCandidates.staying(player, bid: one, asOf: asOf ?? january, rules: parameters.loanOutRules.value)
        }
        let months = 148 / 30.4375
        func his(age: Int = 20, added: Double, starts: Double = 0) -> Double {
            worked(age: age, room: 50, added: added, starts: starts, months: months)
        }
        #expect(abs(staying(.u21).ability - his(added: 0.02)) < 1e-9)
        // The youth squads are worth more to a player of 17 or under.
        #expect(abs(staying(.u21, age: 17).ability - his(age: 17, added: 0.63)) < 1e-9)
        #expect(abs(staying(.u18, age: 17).ability - his(age: 17, added: 1.01)) < 1e-9)
        #expect(staying(.u18, age: 18).ability == staying(.u21, age: 18).ability)
        #expect(abs(staying(.u21, age: 18).ability - his(age: 18, added: 0.02)) < 1e-9)
        // 10 starts from 1 August to 3 January, 155 days.
        let rate = 10 / (155 / 30.4375)
        #expect(abs(staying(.firstTeam, starts: "10").startsAMonth - rate) < 1e-9)
        #expect(abs(staying(.firstTeam, starts: "10").ability - his(added: 0.18, starts: rate)) < 1e-9)
        // Joined on 4 November: over 60 days.
        #expect(abs(staying(.firstTeam, starts: "4", joined: "11/4/2033").startsAMonth - 4 / (60 / 30.4375)) < 1e-9)
        // His starts on loan are not starts here.
        #expect(staying(.firstTeam, starts: "10", loanedTo: "Luton").startsAMonth == 0)
        // A loan that ends sooner is set against staying as long.
        #expect(abs(staying(.u21, ends: january.adding(days: 60)).months - 60 / 30.4375) < 1e-9)
        // In summer, the season to come from 1 August.
        #expect(abs(staying(.u21, asOf: Day(iso: "2034-07-10")).months - 303 / 30.4375) < 1e-9)
        #expect(staying(.u21, asOf: Day(iso: "2034-06-10")).months == staying(.u21, asOf: Day(iso: "2034-07-10")).months)
        #expect(staying(.firstTeam, starts: "30", asOf: Day(iso: "2034-07-10")).startsAMonth == 0)
    }

    @Test func startsAMonthAreTheShareOfTheGames() throws {
        let found = try report([bid(1, 5)], [club(5)], squads: [5: squad(5)])
        let candidate = found.players[0].bids[0]
        #expect(abs(candidate.startsAMonth! - 0.8 * 20 / (138 / 30.4375)) < 1e-9)
        #expect(candidate.tier == 4 && candidate.unsuitable == nil)
    }

    @Test func aBidFromAbroadIsFlaggedForAPlayerKeptInEngland() throws {
        let flagged = try report([bid(1, 5)], [club(5)], squads: [5: squad(5)], englandOnly: [.fmrte(1)]).players[0]
        #expect(flagged.bids[0].isOutsideEngland && flagged.bids[0].unsuitable == nil && flagged.best == .recommended([5]))
        #expect(try !report([bid(1, 5)], [club(5)], squads: [5: squad(5)]).players[0].bids[0].isOutsideEngland)
        var english = club(5), unknown = club(5)
        english.league?.nation = "England"; unknown.league?.nation = nil
        for one in [english, unknown] {
            #expect(try !report([bid(1, 5)], [one], squads: [:], englandOnly: [.fmrte(1)]).players[0].bids[0].isOutsideEngland)
        }
    }

    @Test func aClubWhoseMainFormationHasNoPlaceForHimIsFlagged() throws {
        let narrow = shape.map { $0 == .striker ? Position.attackingMidCentral : $0 }
        func flag(_ forms: [LoanBidFormation], squads: [Int: [Player]] = [:]) throws -> LoanNoPlace? {
            var one = club(5)
            one.inPossession = forms
            return try report([bid(1, 5)], [one], squads: squads).players[0].bids[0].noPlace
        }
        let without = LoanBidFormation(name: "Narrow", share: 40, positions: narrow, started: 20)
        let with = LoanBidFormation(name: "Wide", share: 60, positions: shape, started: 0)
        let expected = LoanNoPlace(formation: "Narrow", weight: 100, started: LoanStarted(games: 20, of: 20))
        // Before its squad is fetched as after, and by starts rather than minutes.
        #expect(try flag([with, without]) == expected)
        #expect(try flag([with, without], squads: [5: squad(5)]) == expected)
        var often = with
        often.started = 21
        #expect(try flag([without, often]) == nil)
        // With no starts to go by, the most minutes.
        var a = without, b = with
        a.started = nil; b.started = nil
        #expect(try flag([a, b]) == nil)
        a.share = 71; b.share = 29
        #expect(try flag([a, b]) == LoanNoPlace(formation: "Narrow", weight: 71, started: nil))
        #expect(try flag([]) == nil)
    }

    @Test func theWordsForNoPlaceInItsMainFormation() {
        #expect(AdvisorText.loanNoPlace(LoanNoPlace(formation: "4-4-2 Diamond Narrow", weight: 100, started: LoanStarted(games: 20, of: 20)))
            == "No place for him in 4-4-2 Diamond Narrow, the formation it starts in most (20 of 20 games).")
        #expect(AdvisorText.loanNoPlace(LoanNoPlace(formation: "4-4-2 Diamond Narrow", weight: 71.4, started: nil))
            == "No place for him in 4-4-2 Diamond Narrow, the formation it uses most (71% of its minutes).")
    }

    // MARK: What cannot be judged

    @Test func aBidOnAPlayerNotHeldIsListed() throws {
        let found = try report([bid(1, 5), bid(77, 5, name: "Z. Gone")], [club(5)], squads: [5: squad(5)])
        #expect(found.players.map(\.name) == ["A. Smith", "Z. Gone"])
        #expect(found.players[1].player == nil && found.players[1].best == .notHeld)
        #expect(found.players[1].bids[0].share == nil)
    }

    @Test func aPlayerKnownOnlyByNameIsFound() throws {
        var named = own(1, "A. Smith")
        named.id = PlayerID(key: "a. smith")
        #expect(try report([bid(1, 5)], [club(5)], squads: [5: squad(5)], own: [named]).players[0].player?.id == named.id)
    }

    @Test func oneBadSquadLeavesTheRest() throws {
        let found = try report([bid(1, 5), bid(1, 6)], [club(5), club(6)], squads: [5: squad(5, count: 9), 6: squad(6)])
        let bad = try #require(found.players[0].bids.first { $0.club.id == 5 })
        #expect(bad.problem == ErrorDescriptions.describe(LoanFitError.tooFewPlayers(9)))
        #expect(bad.startsAMonth == nil)
        #expect(found.players[0].best == .recommended([6]))
    }

    @Test func theOrderOfTheFileChangesNothing() throws {
        let clubs = [club(5), club(6), club(7, reputation: 79)]
        let bids = [bid(1, 5), bid(1, 6), bid(2, 6, name: "B. Jones"), bid(1, 7), bid(2, 7, name: "B. Jones")]
        let players = [own(1, "A. Smith"), own(2, "B. Jones")]
        let squads = [5: squad(5), 6: squad(6), 7: squad(7)]
        #expect(try report(bids, clubs, squads: squads, own: players)
            == report(bids.reversed(), clubs.reversed(), squads: squads, own: players.reversed()))
    }

    // MARK: Which to accept

    @Test func everyClubWithinOneOfTheBestIsRecommended() throws {
        // 14 games are 2.5 starts a month: about 5.7 a league up, 5.0 at his own, 4.2 a league down.
        let clubs = [club(5, games: 14), club(6, reputation: 79, games: 14), club(7, reputation: 63, games: 14)]
        let one = try report(clubs.map { bid(1, $0.id) }, clubs, squads: [5: squad(5), 6: squad(6), 7: squad(7)]).players[0]
        #expect(one.best == .recommended([5, 6]))
        #expect(one.bids.map(\.isRecommended) == [true, true, false])
        #expect(one.bids.allSatisfy { $0.keptFor.isEmpty })
    }

    @Test func aClubGoesToOneOfTwoOfAPosition() throws {
        // Jones has only club 5; Smith has 6 too, so together they grow most with 5 for Jones.
        let players = [own(1, "A. Smith"), own(2, "B. Jones")]
        // 14 games each, so the two clubs are within one point of growth of each other.
        let clubs = [club(5, games: 14), club(6, reputation: 79, games: 14)]
        let bids = [bid(1, 5), bid(1, 6), bid(2, 5, name: "B. Jones")]
        let found = try report(bids, clubs, squads: [5: squad(5), 6: squad(6)], own: players)
        #expect(found.players.map(\.best) == [.recommended([6]), .recommended([5])])
        let kept = try #require(found.players[0].bids.first { $0.club.id == 5 })
        #expect(kept.keptFor == [LoanShared(name: "B. Jones", positions: [.striker])] && kept.unsuitable == nil)
        #expect(found.leftOut == [LoanLeftOut(club: 5, player: "A. Smith", others: kept.keptFor, alreadyThere: false)])
        // Of different positions, both may go.
        let apart = try report(bids, clubs, squads: [5: squad(5), 6: squad(6)], own: [players[0], own(2, "B. Jones", [.defenderCentral])])
        #expect(apart.players.map(\.best) == [.recommended([5, 6]), .recommended([5])] && apart.leftOut.isEmpty)
    }

    @Test func aPlayerMayBeLeftWithNone() throws {
        let found = try report([bid(1, 5), bid(2, 5, name: "B. Jones")], [club(5)], squads: [5: squad(5)],
                               own: [own(1, "A. Smith"), own(2, "B. Jones")])
        #expect(found.players.map(\.best) == [.recommended([5]), .noneLeft])
    }

    /// A club ruled out because another of his players is already there is not also called level with staying (the
    /// review's finding of 1 January 2027: its row said both).
    @Test func aClubRuledOutForAManAlreadyThereIsNotAlsoLevel() throws {
        let there = own(3, "C. Brown", loanedTo: "Club 5")
        // A margin wide enough that every club is level with staying.
        let alone = try report([bid(1, 5)], [club(5)], squads: [:], levelWithin: 100).players[0].bids[0]
        try #require(alone.level != nil && alone.unsuitable == nil)
        let shared = try report([bid(1, 5)], [club(5)], squads: [:], own: [own(1, "A. Smith"), there], levelWithin: 100).players[0].bids[0]
        #expect(shared.unsuitable == .alreadyThere([LoanShared(name: "C. Brown", positions: [.striker])]))
        #expect(shared.level == nil)
    }

    @Test func aClubWithAManOfHisPositionOnLoanIsLeftOut() throws {
        let there = own(3, "C. Brown", loanedTo: "Club 5")
        let found = try report([bid(1, 5), bid(1, 6)], [club(5), club(6, reputation: 79)], squads: [:], own: [own(1, "A. Smith"), there])
        let out = try #require(found.players[0].bids.first { $0.club.id == 5 })
        #expect(out.unsuitable == .alreadyThere([LoanShared(name: "C. Brown", positions: [.striker])]))
        #expect(found.clubsToFetch == [6])
        #expect(found.leftOut.map(\.alreadyThere) == [true])
        // Another position, another club, or himself: no matter.
        for other in [own(3, "C. Brown", [.goalkeeper], loanedTo: "Club 5"), own(3, "C. Brown", loanedTo: "Club 9")] {
            #expect(try report([bid(1, 5)], [club(5)], squads: [:], own: [own(1, "A. Smith"), other]).players[0].bids[0].unsuitable == nil)
        }
    }

    /// The owner's request of 1 January 2027: the game's Transfer Activity keeps the offers for a player for a while after
    /// he has gone on loan (38 of his 302 bids on 19 July 2035 were for five players away already), so they are left out.
    @Test func aPlayerAwayOnLoanIsLeftOutWithHisBids() throws {
        let away = own(1, "A. Smith", loanedTo: "Club 9"), home = own(2, "B. Jones")
        let bids = [bid(1, 5), bid(1, 6), bid(2, 5, name: "B. Jones")]
        let found = try report(bids, [club(5), club(6, reputation: 79)], squads: [5: squad(5)], own: [away, home])
        #expect(found.players.map(\.name) == ["B. Jones"])
        #expect(found.away == [LoanAway(name: "A. Smith", club: "Club 9", bids: 2)])
        // The club bidding for him alone is not fetched, and the club both wanted is not kept from the other for him.
        #expect(found.clubsToFetch == [5])
        #expect(found.players[0].best == .recommended([5]) && found.leftOut.isEmpty)
        // At home he is judged as before, and so is a player the app does not hold.
        let atHome = try report(bids, [club(5), club(6, reputation: 79)], squads: [5: squad(5)], own: [own(1, "A. Smith"), home])
        #expect(atHome.players.map(\.name) == ["A. Smith", "B. Jones"] && atHome.away.isEmpty && atHome.clubsToFetch == [5, 6])
        let notHeld = try report(bids, [club(5), club(6, reputation: 79)], squads: [:], own: [home])
        #expect(notHeld.players.map(\.best).first == .notHeld && notHeld.away.isEmpty)
    }

    /// A loan running in June ends before one agreed then begins, so his offers then are for the season to come.
    @Test func inJuneAPlayerAwayOnLoanKeepsHisBids() throws {
        let away = own(1, "A. Smith", loanedTo: "Club 9")
        let june = try #require(Day(iso: "2034-06-10"))
        let found = try report([bid(1, 5)], [club(5)], squads: [:], own: [away], asOf: june)
        #expect(found.players.map(\.name) == ["A. Smith"] && found.away.isEmpty)
    }

    @Test func thoseAwayOnLoanAreNamedInOneSentence() {
        let smith = LoanAway(name: "A. Smith", club: "Club 9", bids: 2), jones = LoanAway(name: "B. Jones", club: "Luton", bids: 1)
        let brown = LoanAway(name: "C. Brown", club: "Farnham", bids: 13)
        let why = " The game keeps listing a player's offers for a while after he has gone."
        #expect(AdvisorText.loanAway([jones]) == "Left out, already away on loan: B. Jones at Luton (1 bid)." + why)
        #expect(AdvisorText.loanAway([smith, jones, brown])
            == "Left out, already away on loan: A. Smith at Club 9 (2 bids), B. Jones at Luton (1 bid) and C. Brown at Farnham (13 bids)." + why)
    }

    @Test func clubsAreSharedOutForTheMostGrowthTogether() {
        func offers(_ gains: [(Int, Double)]) -> [LoanAllocation.Offer] { gains.map { .init(club: $0.0, growth: $0.1, gain: $0.1) } }
        func clubs(_ all: [([Position], [(Int, Double)])]) -> [Set<Int>] {
            LoanAllocation.clubs(for: all.map { .init(positions: Set($0.0), offers: offers($0.1)) }, within: 1)
        }
        // The first gives up 0.5 so that the second does not lose 3.
        #expect(clubs([([.striker], [(1, 5), (2, 4.5)]), ([.striker], [(1, 4), (3, 1)])]) == [[2], [1]])
        // A chain: the middle man shares a position with each, who share none, so they may both have club 1.
        #expect(clubs([([.striker], [(1, 5)]), ([.striker, .goalkeeper], [(1, 6), (2, 3)]), ([.goalkeeper], [(1, 5)])]) == [[1], [2], [1]])
        // A club to spare goes to the one who loses least by it.
        #expect(clubs([([.striker], [(1, 5), (3, 4.2)]), ([.striker], [(2, 5), (3, 4.8)])]) == [[1], [2, 3]])
        // Exactly 1 under is not within 1.
        #expect(clubs([([.striker], [(1, 5), (2, 4)])]) == [[1]])
        // Twenty of one position for eight clubs ends, and gives each club once.
        let many = clubs((0..<20).map { one in ([.striker], (0..<8).map { ($0, 8 - Double($0) * 0.1 + Double(one) * 0.01) }) })
        #expect(many.flatMap { $0 }.sorted() == Array(0..<8))
    }

    // MARK: The words

    @Test func theWords() {
        #expect(AdvisorText.loanUnsuitable(.leagueNotRunning) == "Its league is not running in your save.")
        #expect(AdvisorText.loanUnsuitable(.growsLessThanStaying(likely: 1.24, staying: 2.03, asFirstChoice: false))
            == "Likely growth +1.2, less than the +2.0 of staying with you.")
        #expect(AdvisorText.loanUnsuitable(.growsLessThanStaying(likely: 1.24, staying: 2.03, asFirstChoice: true))
            == "Even as first choice his likely growth is +1.2, less than the +2.0 of staying with you.")
        #expect(AdvisorText.loanStaying(LoanStaying(ability: 2.03, startsAMonth: 1.5, months: 4.9))
            == "Staying with you: about +2.0 ability over 4.9 months, at 1.5 starts a month for you so far this season.")
        #expect(AdvisorText.loanStaying(LoanStaying(ability: 2.03, startsAMonth: 0, months: 4.9))
            == "Staying with you: about +2.0 ability over 4.9 months, with no starts for you counted this season.")
        func games(_ scheduled: Int, likely: Int = 0, last: Bool = false) -> LoanGames {
            LoanGames(scheduled: scheduled, likely: likely, fromLastSeason: last, months: 4, byCompetition: [], notCounted: [])
        }
        #expect(AdvisorText.loanGamesLeft(games(20)) == "20")
        #expect(AdvisorText.loanGamesLeft(games(2, likely: 14)) == "2 (14 more likely)")
        #expect(AdvisorText.loanGamesLeft(games(46, last: true)) == "46 (from last season)")
        #expect(AdvisorText.loanCupNotCounted(.cupTied("FA Cup")) == "FA Cup not counted: he has already played in it this season.")
        #expect(AdvisorText.loanCupNotCounted(.notAllowed("FA Cup")) == "FA Cup not counted: the bid does not let him play in cups.")
        #expect(AdvisorText.loanCupNotCounted(.notKnown("FA Cup")) == "FA Cup not counted: the bid does not say whether he can play in cups.")
    }

    @Test func theWordsForAClubLeftOut() {
        let brown = LoanShared(name: "C. Brown", positions: [.defenderCentral]), green = LoanShared(name: "D. Green", positions: [.striker])
        #expect(AdvisorText.loanUnsuitable(.alreadyThere([brown])) == "C. Brown is already on loan there at centre-back.")
        #expect(AdvisorText.loanKept(for: [brown, green]) == "Kept for C. Brown and D. Green at centre-back and striker.")
        #expect(AdvisorText.loanLeftOut(LoanLeftOut(club: 5, player: "A. Smith", others: [brown], alreadyThere: false), club: "Stevenage")
            == "Stevenage is left out for A. Smith. Kept for C. Brown at centre-back.")
        #expect(AdvisorText.loanLeftOut(LoanLeftOut(club: 5, player: "A. Smith", others: [brown], alreadyThere: true), club: "Stevenage")
            == "Stevenage is left out for A. Smith. C. Brown is already on loan there at centre-back.")
    }

    @Test func theWordsForAFormation() throws {
        var striker = club(5)
        striker.leagueGamesPlayed = 27
        striker.starts = [LoanBidStarter(id: 5010, name: "Man 5 10", league: 20)]
        let share = try #require(try report([bid(1, 5)], [striker], squads: [5: squad(5)]).players[0].bids[0].share)
        #expect(AdvisorText.loanReading(share.readings[0])
            == "4-4-1-1, 100% in possession: Likely first choice at striker, 20 ahead of Man 5 10, who would take his place.")
        #expect(AdvisorText.loanStep(share.readings[0], games: 27)
            == "Man 5 10 has started 20 of the club's 27 league games, so he is put a step lower.")
        striker.inPossession[0].started = 20
        let started = try #require(try report([bid(1, 5)], [striker], squads: [5: squad(5)]).players[0].bids[0].share)
        #expect(AdvisorText.loanReading(started.readings[0]).hasPrefix("4-4-1-1, started in 20 of 20 games, in possession: Likely first"))
        striker.starts[0].league = 15
        let kept = try #require(try report([bid(1, 5)], [striker], squads: [5: squad(5)]).players[0].bids[0].share)
        #expect(AdvisorText.loanStep(kept.readings[0], games: 27) == nil)
    }

    @Test func theWordsForTheOrderAndTheGames() throws {
        var striker = club(5)
        striker.starts = [LoanBidStarter(id: 5010, name: "Man 5 10", league: 1)]
        let share = try #require(try report([bid(1, 5)], [striker], squads: [5: squad(5)]).players[0].bids[0].share)
        #expect(AdvisorText.loanOrder(share.readings[0].report.charts[0], starts: ["Man 5 10": 1])
            == "At striker, 1 place: 1. A. Smith 90, 2. Man 5 10 70 (1 start).")
        #expect(AdvisorText.loanOrder(share.readings[0].report.charts[0], starts: [:]).hasSuffix("2. Man 5 10 70 (starts not known)."))
        let games = LoanGames(scheduled: 21, likely: 14, fromLastSeason: false, months: 4.53,
                              byCompetition: [.init(name: "FA Cup", count: 1), .init(name: "League Two", count: 20)], notCounted: [])
        #expect(AdvisorText.loanGamesByCompetition(games) == "Games counted: FA Cup 1, League Two 20, over 4.5 months.")
        #expect(AdvisorText.loanGamesNote(games)?.contains("played 14 more games") == true)
    }

    @Test func theWordsForTheTerms() {
        var one = bid(1, 5)
        #expect(AdvisorText.loanTerms(one, ends: nil) == "End of season.")
        one.status = "Star Player"; one.fee = "$5K p/m"; one.wageShare = 90
        #expect(AdvisorText.loanTerms(one, ends: "30 Jun 2034") == "End of season, to 30 Jun 2034. Playing time promised: "
            + "Star Player. Fee: $5K p/m. Pays 90% of his wages.")
    }

    @Test func theWordsForTheBest() {
        let two = [AdvisorText.LoanAccepted(club: "Stevenage", growth: 3.14, isOutsideEngland: false),
                   AdvisorText.LoanAccepted(club: "Ajax", growth: 2.5, isOutsideEngland: true)]
        #expect(AdvisorText.loanBest(.recommended([5, 6]), clubs: two, staying: 1.2)
            == "Accept: Stevenage +3.1, Ajax +2.5 (not in England). Staying: +1.2.")
        #expect(AdvisorText.loanBest(.recommended([5]), clubs: [
            .init(club: "Thun", growth: 1, isOutsideEngland: true, hasNoPlace: true),
            .init(club: "Ajax", growth: 1, isOutsideEngland: false, hasNoPlace: true)], staying: nil)
            == "Accept: Thun +1.0 (not in England, no place in its main formation), Ajax +1.0 (no place in its main formation).")
        #expect(AdvisorText.loanBest(.bestSoFar([5]), clubs: [two[0]], staying: 1.2) == "Accept so far: Stevenage +3.1. Staying: +1.2.")
        #expect(AdvisorText.loanBest(.nothingFetched, clubs: [], staying: nil) == "Fetch a squad to see how much he would grow.")
        #expect(AdvisorText.loanBest(.noneSuitable, clubs: [], staying: nil) == "No club here suits him better than staying.")
        #expect(AdvisorText.loanBest(.noneLeft, clubs: [], staying: nil) == "Every club that suits him is kept for another of your players.")
        #expect(AdvisorText.loanBest(.notHeld, clubs: [], staying: nil) == "Refresh your squads to judge these bids.")
        #expect(AdvisorText.loanNotInEngland == "Not in England: the Loans tab says to loan him in England only.")
    }
}
