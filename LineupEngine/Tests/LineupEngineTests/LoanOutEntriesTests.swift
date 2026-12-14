import Foundation
import Testing
@testable import LineupEngine

/// Each loan's start and a player's established level, kept up to date at every import.
@Suite struct LoanOutEntriesTests {
    let today = Day(year: 2030, month: 10, day: 3)!
    let parameters = EngineParameters.fm27

    func player(_ name: String, loanedTo: String? = nil, appearances: String? = nil) -> Player {
        var player = Player.fixture(name: name, age: 19, loanedTo: loanedTo)
        if let appearances { player.extras["StatsContainer.OverallClub.Appearances"] = appearances }
        return player
    }

    /// `previous` is every player held before the import; `held` whether this squad had been imported before.
    func update(_ entries: [PlayerID: LoanOutEntry], _ players: [Player], previous: [Player]? = nil, held: Bool = true,
                clubLeague: String? = "Sky Bet League One") throws -> [PlayerID: LoanOutEntry] {
        LoanOut.updatedEntries(entries, players: players,
                               previous: previous ?? players.map { var p = $0; p.loanedTo = nil; return p },
                               squadWasHeld: held, ownClub: "Oxford City", clubLeague: clubLeague,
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

    @Test func elevenAppearancesSetTheClubsLeagueAndTenDoNot() throws {
        let eleven = player("Eleven", appearances: "11"), ten = player("Ten", appearances: "10")
        let entries = try update([:], [eleven, ten])
        #expect(entries[eleven.id]?.establishedLeague == "Sky Bet League One")
        #expect(entries[ten.id] == nil)
    }

    @Test func aHigherEstablishedLeagueIsNeverLowered() throws {
        let eleven = player("Eleven", appearances: "30")
        let higher = LoanOutEntry(establishedLeague: "Sky Bet Championship")
        #expect(try update([eleven.id: higher], [eleven])[eleven.id] == higher)
        let lower = LoanOutEntry(establishedLeague: "Sky Bet League Two")
        #expect(try update([eleven.id: lower], [eleven])[eleven.id]?.establishedLeague == "Sky Bet League One")
    }

    @Test func noClubLeagueSetsNothing() throws {
        let eleven = player("Eleven", appearances: "30")
        #expect(try update([:], [eleven], clubLeague: nil).isEmpty)
        #expect(try update([:], [eleven], clubLeague: "Vanarama North").isEmpty)
    }

    /// A loanee's appearances are his loan club's: they never set his own club's league, and they set his loan club's
    /// when the owner has named it (14 December 2026).
    @Test func aLoaneesAppearancesSetHisLoanLeagueWhenItIsNamedAndNeverTheClubs() throws {
        let away = player("Away", loanedTo: "Barnet", appearances: "11")
        let unnamed = [away.id: LoanOutEntry(loanClub: "Barnet")]
        #expect(try update(unnamed, [away], previous: [away])[away.id]?.establishedLeague == nil)
        let named = [away.id: LoanOutEntry(loanClub: "Barnet", loanLeague: "Sky Bet League Two")]
        #expect(try update(named, [away], previous: [away])[away.id]?.establishedLeague == "Sky Bet League Two")
        // Ten appearances do not, nor a league the table does not hold.
        let ten = player("Away", loanedTo: "Barnet", appearances: "10")
        #expect(try update(named, [ten], previous: [ten])[ten.id]?.establishedLeague == nil)
        let gone = [away.id: LoanOutEntry(loanClub: "Barnet", loanLeague: "Vanarama North")]
        #expect(try update(gone, [away], previous: [away])[away.id]?.establishedLeague == nil)
    }

    @Test func aLoanSeasonNeverLowersHisEstablishedLeague() throws {
        let away = player("Away", loanedTo: "Barnet", appearances: "30")
        let higher = [away.id: LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet", loanLeague: "Sky Bet League Two")]
        #expect(try update(higher, [away], previous: [away])[away.id]?.establishedLeague == "Sky Bet League One")
        let lower = [away.id: LoanOutEntry(establishedLeague: "Enterprise National", loanClub: "Barnet", loanLeague: "Sky Bet League Two")]
        #expect(try update(lower, [away], previous: [away])[away.id]?.establishedLeague == "Sky Bet League Two")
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
