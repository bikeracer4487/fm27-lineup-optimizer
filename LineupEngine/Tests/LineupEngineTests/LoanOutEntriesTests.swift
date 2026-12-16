import Foundation
import Testing
@testable import LineupEngine

/// Each loan's start, kept up to date at every import. The established level is no longer recorded (15 December 2026).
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
    func update(_ entries: [PlayerID: LoanOutEntry], _ players: [Player], previous: [Player]? = nil,
                held: Bool = true) throws -> [PlayerID: LoanOutEntry] {
        LoanOut.updatedEntries(entries, players: players,
                               previous: previous ?? players.map { var p = $0; p.loanedTo = nil; return p },
                               squadWasHeld: held, ownClub: "Oxford City", today: today)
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
                                                                   leagues: try LoanLeagueCatalog.bundled()),
                                  asOf: today, rules: .fm27)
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
        let earlier = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 8, day: 20),
                                   loanLeague: "Sky Bet League Two")
        #expect(try update([back.id: earlier], [back])[back.id] == nil)
    }

    /// Eleven starts, or 990 minutes, at home or on loan, no longer record a level (P51, 15 December 2026).
    @Test func elevenStartsNoLongerChangeAnEntry() throws {
        let eleven = player("Eleven", starts: "12", minutes: "1,080")
        #expect(try update([:], [eleven]).isEmpty)
        let away = player("Away", loanedTo: "Barnet", starts: "30")
        let running = LoanOutEntry(loanClub: "Barnet", loanLeague: "Sky Bet League Two")
        #expect(try update([away.id: running], [away], previous: [away])[away.id] == running)
    }

    /// A file saved before 15 December 2026 may hold an established league, and one before 14 December a full-games
    /// figure: both are passed over when read and not written back.
    @Test func entryWithEstablishedLeagueStillDecodes() throws {
        let json = #"{"establishedLeague":"Sky Bet League One","fullGames":12,"loanClub":"Bromley","loanLeague":"Sky Bet League Two"}"#
        let entry = try JSONDecoder().decode(LoanOutEntry.self, from: Data(json.utf8))
        #expect(entry == LoanOutEntry(loanClub: "Bromley", loanLeague: "Sky Bet League Two"))
        let written = String(decoding: try JSONEncoder().encode(entry), as: UTF8.self)
        #expect(!written.contains("established") && !written.contains("fullGames"))
    }

    @Test func entriesOfPlayersGoneAreKept() throws {
        let gone = PlayerID(key: "gone")
        let entry = LoanOutEntry(loanClub: "Barnet", loanLeague: "Sky Bet League Two")
        #expect(try update([gone: entry], [])[gone] == entry)
    }
}
