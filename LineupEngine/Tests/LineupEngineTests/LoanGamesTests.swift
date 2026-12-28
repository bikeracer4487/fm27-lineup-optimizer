import Foundation
import Testing
@testable import LineupEngine

/// The games a loan has left, and the tier of a club's league.
@Suite struct LoanGamesTests {
    let rules = EngineParameters.fm27.loanOutRules.value
    let january = Day(iso: "2034-01-03")!
    let leagueID = 1, cupID = 2

    func day(_ iso: String) -> Day { Day(iso: iso)! }

    /// `count` matches from `first`, `every` days apart.
    func matches(_ count: Int, from first: String, every: Int = 6, kind: LoanBidFixture.Kind = .league) -> [LoanBidFixture] {
        (0..<count).map {
            LoanBidFixture(date: day(first).adding(days: $0 * every), competition: kind == .league ? leagueID : kind == .cup ? cupID : 3,
                           name: kind == .league ? "Sky Bet League One" : kind == .cup ? "EFL Trophy" : "Friendly", kind: kind)
        }
    }

    func league(_ name: String = "Sky Bet League One", nation: String? = "England", reputation: Int? = 110,
                scheduled: Bool? = true, ends: String? = "2034-05-21") -> LoanBidLeague {
        LoanBidLeague(id: leagueID, name: name, nation: nation, reputation: reputation, scheduled: scheduled,
                      ends: ends.map(day))
    }

    func club(_ league: LoanBidLeague?, fixtures: [LoanBidFixture] = [], lastSeason: [Day] = [],
              nation: String? = nil) -> LoanBidClub {
        LoanBidClub(id: 677, name: "Luton", nation: nation, league: league, fixtures: fixtures, lastSeason: lastSeason)
    }

    func bid(cups: Bool? = true, ends: String? = nil) -> LoanBid {
        LoanBid(player: 1, playerName: "A. Smith", club: 677, length: "End of season", ends: ends.map(day), canPlayInCups: cups)
    }

    func read(_ club: LoanBidClub, bid: LoanBid? = nil, playedIn: [Int]? = [], asOf: Day? = nil) -> LoanGames? {
        LoanGames.read(bid: bid ?? self.bid(), player: LoanBidPlayer(id: 1, playedIn: playedIn), club: club,
                       asOf: asOf ?? january, rules: rules)
    }

    var ordinary: LoanBidClub {
        club(league(), fixtures: matches(19, from: "2034-01-07") + matches(1, from: "2034-01-10", kind: .cup)
            + matches(1, from: "2034-01-05", kind: .friendly))
    }

    // MARK: Games left

    @Test func countsLeagueAndDrawnCupsButNotFriendlies() throws {
        let games = try #require(read(ordinary))
        #expect(games.scheduled == 20)
        #expect(games.likely == 0)
        #expect(!games.fromLastSeason)
        #expect(games.byCompetition == [.init(name: "EFL Trophy", count: 1), .init(name: "Sky Bet League One", count: 19)])
        #expect(games.notCounted.isEmpty)
        #expect(abs(games.months - 138 / 30.4375) < 1e-9)   // 3 January to 21 May
    }

    @Test func matchesBeforeTodayAreNotLeft() throws {
        let past = club(league(), fixtures: matches(2, from: "2033-12-20") + matches(3, from: "2034-01-03"))
        #expect(try #require(read(past)).scheduled == 3)
    }

    @Test func aCupHeHasPlayedInIsNotCounted() throws {
        let tied = try #require(read(ordinary, playedIn: [cupID]))
        #expect(tied.scheduled == 19)
        #expect(tied.notCounted == [.cupTied("EFL Trophy")])
        #expect(try #require(read(ordinary, playedIn: [99])).scheduled == 20)
        // His own league's number in the list rules out no league match.
        #expect(try #require(read(ordinary, playedIn: [leagueID])).scheduled == 20)
    }

    @Test func cupsCountOnlyWhenTheBidAllowsThem() throws {
        let barred = try #require(read(ordinary, bid: bid(cups: false)))
        #expect(barred.scheduled == 19 && barred.notCounted == [.notAllowed("EFL Trophy")])
        let silent = try #require(read(ordinary, bid: bid(cups: nil)))
        #expect(silent.scheduled == 19 && silent.notCounted == [.notKnown("EFL Trophy")])
    }

    @Test func aSecondStageNotDrawnIsLikely() throws {
        let last = (0..<14).map { day("2033-02-13").adding(days: $0 * 6) }     // to 2 May 2033
        let before = [day("2033-01-20"), day("2032-10-01")]
        let two = matches(2, from: "2034-01-22", every: 7)
        let staged = try #require(read(club(league(ends: "2034-05-14"), fixtures: two, lastSeason: before + last)))
        #expect(staged.scheduled == 2 && staged.likely == 14)
        let short = try #require(read(club(league(ends: "2034-02-20"), fixtures: two, lastSeason: before + last)))
        #expect(short.likely == 0)
        // Between the stages, with nothing drawn at all.
        let between = try #require(read(club(league(ends: "2034-05-14"), lastSeason: before + last), asOf: day("2034-02-01")))
        #expect(between.scheduled == 0 && between.likely == 14 && !between.fromLastSeason)
    }

    @Test func stopsAtTheThirtiethOfJune() throws {
        let year = club(league("First Division", nation: "Brazil", ends: "2034-12-17"),
                        fixtures: matches(22, from: "2034-02-01") + matches(16, from: "2034-07-02"))
        let games = try #require(read(year))
        #expect(games.scheduled == 22)
        #expect(abs(games.months - 178 / 30.4375) < 1e-9)
    }

    @Test func gamesAfterTheLeaguesEndAddTheirMonths() throws {
        // A Brazilian club read by its state championship: the national league's games come after it.
        let state = club(league("São Paulo State", nation: "Brazil", ends: "2034-03-11"),
                         fixtures: matches(8, from: "2034-01-14") + matches(16, from: "2034-03-18", kind: .cup))
        let games = try #require(read(state))
        #expect(games.scheduled == 24)
        #expect(abs(games.months - 164 / 30.4375) < 1e-9)      // 3 January to 16 June, the last match
        // A match left out adds no months.
        #expect(abs(try #require(read(state, bid: bid(cups: false))).months - 67 / 30.4375) < 1e-9)
    }

    @Test func aBidEndingSoonerStopsTheCount() throws {
        let games = try #require(read(club(league(), fixtures: matches(19, from: "2034-01-07")), bid: bid(ends: "2034-03-01")))
        #expect(games.scheduled == 9)
        #expect(abs(games.months - 57 / 30.4375) < 1e-9)
    }

    @Test func aLeagueWithNoEndRunsToTheLastMatchAndNeverUnderAMonth() throws {
        let to = try #require(read(club(league(ends: nil), fixtures: matches(11, from: "2034-01-07", every: 10))))
        #expect(abs(to.months - 104 / 30.4375) < 1e-9)
        #expect(try #require(read(club(league(ends: nil), fixtures: matches(1, from: "2034-01-07")))).months == 1)
    }

    let wholeSeason = (0..<46).map { Day(iso: "2033-08-13")!.adding(days: $0 * 266 / 45) }   // to 6 May 2034

    @Test func aSeasonNotStartedReadsLastSeasons() throws {
        let games = try #require(read(club(league(scheduled: false, ends: nil), lastSeason: wholeSeason), asOf: day("2034-07-01")))
        #expect(games.scheduled == 46 && games.likely == 0 && games.fromLastSeason)
        #expect((8.7...8.8).contains(games.months))
    }

    @Test func inJuneTheSeasonToComeIsCounted() throws {
        let drawn = club(league(ends: nil), fixtures: matches(46, from: "2034-08-12"))      // to 9 May 2035
        let games = try #require(read(drawn, asOf: day("2034-06-20")))
        #expect(games.scheduled == 46 && !games.fromLastSeason)
        // In May the loan still ends this 30 June.
        #expect(try #require(read(drawn, asOf: day("2034-05-20"))).scheduled == 0)
    }

    @Test func theWeeksBeforeASeasonsFirstMatchAreNotMonthsOfTheLoan() throws {
        let drawn = club(league(ends: "2035-05-24"), fixtures: matches(38, from: "2034-08-12", every: 7))
        let july = try #require(read(drawn, asOf: day("2034-07-01")))
        #expect(abs(july.months - 285 / 30.4375) < 1e-9)      // 12 August to 24 May
        #expect(july.startsAMonth(share: 0.8) > 3)
        // Once it is under way, and in a winter break, the months run from today.
        let started = try #require(read(drawn, asOf: day("2034-09-01")))
        #expect(abs(started.months - 265 / 30.4375) < 1e-9)
        let winter = club(league(), fixtures: matches(15, from: "2034-02-10"))
        #expect(abs(try #require(read(winter)).months - 138 / 30.4375) < 1e-9)
    }

    @Test func aSeasonNotDrawnIsNoSecondStageThoughItsEndIsKnown() throws {
        let games = try #require(read(club(league(ends: "2035-05-05"), lastSeason: wholeSeason), asOf: day("2034-07-01")))
        #expect(games.scheduled == 46 && games.likely == 0 && games.fromLastSeason)
    }

    @Test func aLeagueNotRunningHasNoGames() {
        // Relegated into it: league games last season, none arranged by January.
        #expect(read(club(league(scheduled: false, ends: nil), lastSeason: wholeSeason)) == nil)
        #expect(read(club(league(scheduled: false, ends: nil), lastSeason: []), asOf: day("2034-07-01")) == nil)
        #expect(read(club(nil, fixtures: matches(3, from: "2034-01-07", kind: .cup), lastSeason: wholeSeason)) == nil)
        // Cup matches alone are no season.
        #expect(read(club(league(scheduled: false, ends: nil), fixtures: matches(2, from: "2034-01-18", kind: .cup))) == nil)
    }

    // MARK: A club the game gives no league

    @Test func anEnglishClubWithNoLeagueIsAssumedItsGames() throws {
        let july = try #require(read(club(nil, nation: "England"), asOf: day("2034-07-08")))
        #expect(july.assumed != nil && july.scheduled == 0 && !july.fromLastSeason && july.byCompetition.isEmpty)
        #expect(abs(july.months - 272 / 30.4375) < 1e-9)      // 1 August to 30 April
        // A clear first choice starts 4 a month, others in proportion.
        #expect(abs(july.startsAMonth(share: 0.8) - 4) < 1e-9 && abs(july.startsAMonth(share: 0.4) - 2) < 1e-9)
        // Its cups, friendlies and last season in a league that ran change nothing.
        #expect(read(club(nil, fixtures: matches(3, from: "2034-08-07", kind: .cup), lastSeason: wholeSeason, nation: "England"),
                     asOf: day("2034-07-08")) == july)
        #expect(read(club(nil, nation: "England"), asOf: day("2034-06-10")) == july)
    }

    @Test func theAssumedGamesRunFromTodayToTheLoansEnd() throws {
        #expect(abs(try #require(read(club(nil, nation: "England"))).months - 117 / 30.4375) < 1e-9)      // 3 January to 30 April
        #expect(abs(try #require(read(club(nil, nation: "England"), bid: bid(ends: "2034-03-01"))).months - 57 / 30.4375) < 1e-9)
        #expect(read(club(nil, nation: "England"), asOf: day("2034-05-10")) == nil)
    }

    @Test func onlyAnEnglishClubIsAssumedItsGames() {
        #expect(read(club(nil, nation: "Spain"), asOf: day("2034-07-08")) == nil)
        #expect(read(club(nil), asOf: day("2034-07-08")) == nil)
        // A league the game names, but does not run, is no assumption.
        #expect(read(club(league(scheduled: false, ends: nil), nation: "England")) == nil)
    }

    // MARK: Its tier

    @Test func anEnglishClubWithNoLeagueIsBelowNorthAndSouth() throws {
        func tier(_ club: LoanBidClub) throws -> Int? { try LoanCandidates.tier(of: club, leagues: leagues, rules: rules) }
        #expect(try tier(club(nil, nation: "England")) == 7)
        #expect(rules.tiers.value.tierLeagues[6] == [LeagueNames.belowNorthAndSouth])
        #expect(try tier(club(nil, nation: "Spain")) == nil && tier(club(nil)) == nil)
        #expect(try tier(club(league(), nation: "England")) == 3)
    }

    let leagues = try! LoanLeagueCatalog.bundled()

    @Test func aLeagueOfAnEnglishNameAbroadIsNotTheEnglishOne() throws {
        #expect(try LoanCandidates.tier(of: league("Premier League", nation: "Portugal", reputation: 140), leagues: leagues, rules: rules) == 2)
        #expect(try LoanCandidates.tier(of: league("Premier League", reputation: 140), leagues: leagues, rules: rules) == 1)
        #expect(try LoanCandidates.tier(of: league("Unknown", nation: nil, reputation: nil), leagues: leagues, rules: rules) == nil)
    }
}
