import Foundation
import Testing
@testable import LineupEngine

/// Each loan's start and a player's established level, kept up to date at every import.
@Suite struct LoanOutEntriesTests {
    let today = Day(year: 2030, month: 10, day: 3)!
    let parameters = EngineParameters.fm27

    /// `starts` and `minutes` are FMRTE's season figures for his club, as it writes them ("1,252"); `appearances` its
    /// count of every game he came on in, which establishes nobody.
    func player(_ name: String, loanedTo: String? = nil, starts: String? = nil, minutes: String? = nil,
                appearances: String? = nil) -> Player {
        var player = Player.fixture(name: name, age: 19, loanedTo: loanedTo)
        if let starts { player.extras["StatsContainer.OverallClub.Starts"] = starts }
        if let minutes { player.extras["StatsContainer.OverallClub.Minutes"] = minutes }
        if let appearances { player.extras["StatsContainer.OverallClub.Appearances"] = appearances }
        return player
    }

    /// `previous` is every player held before the import; `held` whether this squad had been imported before.
    /// `loanLeagues` is each loanee's loan club's league for the season, as the app's club leagues give it.
    func update(_ entries: [PlayerID: LoanOutEntry], _ players: [Player], previous: [Player]? = nil, held: Bool = true,
                clubLeague: String? = "Sky Bet League One", loanLeagues: [PlayerID: String] = [:]) throws -> [PlayerID: LoanOutEntry] {
        LoanOut.updatedEntries(entries, players: players,
                               previous: previous ?? players.map { var p = $0; p.loanedTo = nil; return p },
                               squadWasHeld: held, ownClub: "Oxford City", clubLeague: clubLeague, loanLeagues: loanLeagues,
                               leagues: try LoanLeagueCatalog.bundled(), today: today, parameters: parameters)
    }

    @Test func aNewLoanIsSeenToday() throws {
        let away = player("Away", loanedTo: "Barnet")
        let entry = try #require(try update([:], [away])[away.id])
        #expect(entry.loanClub == "Barnet")
        #expect(entry.loanSeen == today)
    }

    @Test func aLoanRunningBeforeTheImportCountsFromAugust() throws {
        let away = player("Away", loanedTo: "Barnet")
        let entry = try #require(try update([:], [away], previous: [away])[away.id])
        #expect(entry.loanClub == "Barnet")
        #expect(entry.loanSeen == nil)
        let check = LoanOut.check(for: away, inputs: LoanOutInputs(entries: [away.id: entry],
                                                                   leagues: try LoanLeagueCatalog.bundled(),
                                                                   clubLeague: nil),
                                  asOf: today, rules: .fm27, nextSeasonGrowth: 10)
        #expect(check.beganAssumed)
    }

    @Test func aSquadImportedForTheFirstTimeTakesItsLoansAsRunning() throws {
        let away = player("Away", loanedTo: "Barnet")
        #expect(try update([:], [away], previous: [], held: false)[away.id]?.loanSeen == nil)
        // A player new to a squad held before, already out on loan: a signing loaned at once, seen today.
        #expect(try update([:], [away], previous: [], held: true)[away.id]?.loanSeen == today)
    }

    @Test func aLoanSeenBeforeIsKept() throws {
        let away = player("Away", loanedTo: "Barnet")
        let earlier = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 8, day: 20),
                                   loanLeague: "Sky Bet League Two")
        #expect(try update([away.id: earlier], [away])[away.id] == earlier)
    }

    @Test func aLoanToAnotherClubStartsAgain() throws {
        let away = player("Away", loanedTo: "Bradford")
        let earlier = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 8, day: 20),
                                   loanLeague: "Sky Bet League Two")
        let entry = try #require(try update([away.id: earlier], [away])[away.id])
        #expect(entry.loanClub == "Bradford")
        #expect(entry.loanSeen == today)
        #expect(entry.loanLeague == nil)
    }

    @Test func anEndedLoanIsClearedAndTheRestKept() throws {
        let back = player("Back")
        let earlier = LoanOutEntry(establishedLeague: "Enterprise National", loanClub: "Barnet",
                                   loanSeen: Day(year: 2030, month: 8, day: 20), loanLeague: "Sky Bet League Two")
        #expect(try update([back.id: earlier], [back])[back.id] == LoanOutEntry(establishedLeague: "Enterprise National"))
    }

    @Test func elevenStartsSetTheClubsLeagueAndTenDoNot() throws {
        let eleven = player("Eleven", starts: "11"), ten = player("Ten", starts: "10")
        let entries = try update([:], [eleven, ten])
        #expect(entries[eleven.id]?.establishedLeague == "Sky Bet League One")
        #expect(entries[ten.id] == nil)
    }

    /// Eleven full games' worth of minutes establish him too, however few he started: the owner's Finn Inglethorpe had
    /// 10 starts and 23 substitute appearances in a Championship season, 1,252 minutes (14 December 2026).
    @Test func nineHundredAndNinetyMinutesSetTheClubsLeagueAndFewerDoNot() throws {
        let enough = player("Enough", starts: "0", minutes: "990"), short = player("Short", starts: "10", minutes: "989")
        let his = player("His", starts: "10", minutes: "1,252", appearances: "33")
        let entries = try update([:], [enough, short, his])
        #expect(entries[enough.id]?.establishedLeague == "Sky Bet League One")
        #expect(entries[short.id] == nil)
        #expect(entries[his.id]?.establishedLeague == "Sky Bet League One")
        // Eleven starts are enough with few minutes, or with none imported.
        let offEarly = player("Off early", starts: "11", minutes: "700"), noMinutes = player("No minutes", starts: "11", minutes: "")
        let started = try update([:], [offEarly, noMinutes])
        #expect(started[offEarly.id]?.establishedLeague == "Sky Bet League One")
        #expect(started[noMinutes.id]?.establishedLeague == "Sky Bet League One")
    }

    /// The owner's report of 14 December 2026: Rafferty Eales was established in the Premier League on 11 appearances
    /// from the bench, 49 minutes in all, and Finn Inglethorpe on 17 appearances, one start and 335 minutes. Appearances
    /// establish nobody.
    @Test func substituteAppearancesDoNotEstablishAPlayer() throws {
        let eales = player("Eales", starts: "0", minutes: "49", appearances: "11")
        let inglethorpe = player("Inglethorpe", starts: "1", minutes: "335", appearances: "17")
        let unread = player("Unread", appearances: "40")
        #expect(try update([:], [eales, inglethorpe, unread]).isEmpty)
        // Nor at a loan club.
        let away = player("Away", loanedTo: "Barnet", starts: "2", minutes: "400", appearances: "23")
        #expect(try update([away.id: LoanOutEntry(loanClub: "Barnet")], [away], previous: [away],
                           loanLeagues: [away.id: "Sky Bet League Two"])[away.id]?.establishedLeague == nil)
    }

    @Test func aHigherEstablishedLeagueIsNeverLowered() throws {
        let eleven = player("Eleven", starts: "30")
        let higher = LoanOutEntry(establishedLeague: "Sky Bet Championship")
        #expect(try update([eleven.id: higher], [eleven])[eleven.id] == higher)
        let lower = LoanOutEntry(establishedLeague: "Sky Bet League Two")
        #expect(try update([eleven.id: lower], [eleven])[eleven.id]?.establishedLeague == "Sky Bet League One")
    }

    @Test func noClubLeagueSetsNothing() throws {
        let eleven = player("Eleven", starts: "30")
        #expect(try update([:], [eleven], clubLeague: nil).isEmpty)
        #expect(try update([:], [eleven], clubLeague: "Vanarama North").isEmpty)
    }

    /// A loanee's starts and minutes are his loan club's (FMRTE's counts start again at each club: the owner's imports
    /// show a player's 11 appearances at home blank on the first day of his loan and 1 after his first game there): they
    /// never set his own club's league, and they set his loan club's when the owner has named it for the season (14 December 2026).
    @Test func aLoaneesStartsSetHisLoanClubsLeagueWhenItIsNamedAndNeverTheClubs() throws {
        let away = player("Away", loanedTo: "Barnet", starts: "11")
        let running = [away.id: LoanOutEntry(loanClub: "Barnet")]
        #expect(try update(running, [away], previous: [away])[away.id]?.establishedLeague == nil)
        let named = [away.id: "Sky Bet League Two"]
        #expect(try update(running, [away], previous: [away], loanLeagues: named)[away.id]?.establishedLeague
                == "Sky Bet League Two")
        // On the first import that shows the loan too: the league is his club's for the season, whoever set it.
        #expect(try update([:], [away], loanLeagues: named)[away.id]?.establishedLeague == "Sky Bet League Two")
        // Minutes at the loan club do too.
        let minutes = player("Away", loanedTo: "Barnet", starts: "10", minutes: "1,154")
        #expect(try update(running, [minutes], previous: [minutes], loanLeagues: named)[minutes.id]?.establishedLeague
                == "Sky Bet League Two")
        // Ten starts do not, nor a league the table does not hold.
        let ten = player("Away", loanedTo: "Barnet", starts: "10")
        #expect(try update(running, [ten], previous: [ten], loanLeagues: named)[ten.id]?.establishedLeague == nil)
        #expect(try update(running, [away], previous: [away], loanLeagues: [away.id: "Vanarama North"])[away.id]?
            .establishedLeague == nil)
        // Another player's loan league is not his.
        #expect(try update(running, [away], previous: [away], loanLeagues: [PlayerID(key: "other"): "Sky Bet League Two"])[away.id]?
            .establishedLeague == nil)
    }

    @Test func aLoanSeasonNeverLowersHisEstablishedLeague() throws {
        let away = player("Away", loanedTo: "Barnet", starts: "30")
        let named = [away.id: "Sky Bet League Two"]
        let higher = [away.id: LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet")]
        #expect(try update(higher, [away], previous: [away], loanLeagues: named)[away.id]?.establishedLeague == "Sky Bet League One")
        let lower = [away.id: LoanOutEntry(establishedLeague: "Enterprise National", loanClub: "Barnet")]
        #expect(try update(lower, [away], previous: [away], loanLeagues: named)[away.id]?.establishedLeague == "Sky Bet League Two")
    }

    /// A file saved before 14 December 2026 may hold a full-games figure, which the advice no longer reads.
    @Test func anEntrySavedWithFullGamesIsStillRead() throws {
        let data = Data(#"{"fullGames": 12, "establishedLeague": "Sky Bet League One"}"#.utf8)
        let entry = try JSONDecoder().decode(LoanOutEntry.self, from: data)
        #expect(entry == LoanOutEntry(establishedLeague: "Sky Bet League One"))
        #expect(String(decoding: try JSONEncoder().encode(entry), as: UTF8.self).contains("fullGames") == false)
    }

    @Test func entriesOfPlayersGoneAreKept() throws {
        let gone = PlayerID(key: "gone")
        let entry = LoanOutEntry(establishedLeague: "Enterprise National")
        #expect(try update([gone: entry], [])[gone] == entry)
    }
}
