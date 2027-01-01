import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The owner's loan entries: kept in their own file, updated at each import, and handed to the advice.
@MainActor @Suite struct LoansTests {
    /// Both captured squads imported, the club named, the league tab set and the sample 4-2-3-1 its primary tactic.
    private func listing(leagueTab: String? = "Sky Bet League One") throws -> TestModel {
        let t = try TestModel()
        try t.importFirstTeam()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        settings.fmrteLeagueTab = leagueTab
        t.model.update(settings)
        let url = Captures.repositoryRoot
            .appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json")
        let tactic = try JSONDecoder().decode(Tactic.self, from: Data(contentsOf: url))
        let id = t.model.addTactic(named: tactic.name)
        t.model.update(StoredTactic(id: id, tactic: tactic))
        // Cover at defensive midfield, so the list has players to loan: Scott Pollock, 10 there in the capture, is given
        // 15. Solid cover starts at 12 since 13 December 2026 (15 for a day before), and without him both defensive midfield slots are
        // thin and the captures' two candidates are held there as cover (the engine's EndToEndTests pin that).
        t.model.changePlayers(of: .firstTeam) { players in
            for index in players.indices where players[index].name == "Scott Pollock" {
                players[index].familiarity[.defensiveMidfielder] = 15
            }
        }
        return t
    }

    private func loans(_ model: AppModel) throws -> LoanOutReport {
        guard case .ready(let report) = model.adviceState else {
            Issue.record("expected advice, got \(model.adviceState)")
            throw CancellationError()
        }
        return report.removal.loanOut
    }

    private func someone(_ model: AppModel) throws -> PlayerID {
        try #require(model.players.first { $0.name == "Brayden Daniel" }).id
    }

    /// A file saved before 14 December 2026 may hold a full-games figure: it still opens, and the figure is not kept.
    @Test func aFileSavedWithFullGamesStillOpensWithoutTheFigure() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        let url = t.directory.appendingPathComponent("loans.json")
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(!text.contains("fullGames") && !text.contains("establishedLeague"))
        #expect(text.contains("\"loanClub\""))
        // As written before 15 December 2026: an established league and a full-games figure beside the loan club.
        let old = text.replacingOccurrences(of: "\"loanClub\"",
                                            with: "\"fullGames\" : 7.5,\n\"establishedLeague\" : \"Sky Bet League One\",\n\"loanClub\"")
        #expect(old.contains("fullGames") && old.contains("establishedLeague"))
        try old.write(to: url, atomically: true, encoding: .utf8)
        let reopened = t.reopened()
        #expect(reopened.loans.entries[treml] == t.model.loans.entries[treml])
        #expect(!reopened.notices.contains { $0.text.contains("loans") })
    }


    // MARK: What Loan candidates expected (P62)

    private func expectation(_ club: String, abilityAtStart: Int? = nil) -> LoanExpectation {
        LoanExpectation(club: club, startsAMonth: 3.4, growth: 9, staying: 4, months: 9, day: TestModel.today,
                        abilityAtStart: abilityAtStart)
    }

    @Test func aLoansFileFromBeforeExpectationsOpensWithNone() throws {
        let state = try JSONDecoder().decode(LoansState.self, from: Data(#"{"clubLeagues":[]}"#.utf8))
        #expect(state.waitingExpectations.isEmpty && state.expectations.isEmpty && state.entries.isEmpty)
        // And the file a model saved before holds its entries as it did.
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        #expect(t.reopened().loans.entries[treml] == t.model.loans.entries[treml])
    }

    @Test func expectationsAreSavedAndReadBack() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        t.model.loans.waitingExpectations = [treml: [expectation("Luton"), expectation("Crewe")]]
        t.model.loans.expectations = [treml: [ClubSeason(club: "Wallingford", season: Season(startYear: 2026)):
                                                expectation("Wallingford", abilityAtStart: 60)]]
        t.model.save(.loans)
        let reopened = t.reopened()
        #expect(reopened.loans == t.model.loans)
        #expect(!reopened.notices.contains { $0.text.contains("loans") })
    }

    @Test func theLeaguesSetAreKept() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        t.model.setLoanLeague("Sky Bet League Two", for: treml)
        let reopened = t.reopened()
        #expect(reopened.loans.clubLeagues[wallingford] == "Sky Bet League Two")
    }

    /// Wallingford in the season of the tests' day, 13 November 2026.
    private let wallingford = ClubSeason(club: "Wallingford", season: Season(startYear: 2026))

    @Test func theLoanLeagueIsTheClubsForTheSeason() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        #expect(try loans(t.model).outOnLoan.first { $0.player == treml }?.leagueAssumed == true)
        t.model.setLoanLeague("Sky Bet League Two", for: treml)
        #expect(t.model.loans.clubLeagues[wallingford] == "Sky Bet League Two")
        // One store: the entry keeps no league of its own.
        #expect(t.model.loans.entries[treml]?.loanLeague == nil)
        let check = try #require(try loans(t.model).outOnLoan.first { $0.player == treml })
        #expect(check.league?.name == "Sky Bet League Two")
        #expect(!check.leagueAssumed)
        t.model.setLoanLeague(nil, for: treml)
        #expect(t.model.loans.clubLeagues[wallingford] == nil)
        #expect(try loans(t.model).outOnLoan.first { $0.player == treml }?.leagueAssumed == true)
    }

    @Test func aClubLeagueForAnotherSeasonIsNotTheLoans() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        t.model.setClubLeague("Sky Bet League Two",
                              for: ClubSeason(club: "Wallingford", season: Season(startYear: 2025)))
        #expect(try loans(t.model).outOnLoan.first { $0.player == treml }?.leagueAssumed == true)
        t.model.setClubLeague("Sky Bet League One", for: wallingford)
        #expect(try loans(t.model).outOnLoan.first { $0.player == treml }?.league?.name == "Sky Bet League One")
    }

    @Test func aLoanLeagueWithNoLoanClubSetsNothing() throws {
        let t = try listing()
        let id = try someone(t.model)
        let planned = t.model.timesPlanned
        t.model.setLoanLeague("Sky Bet League Two", for: id)
        #expect(t.model.loans.clubLeagues.isEmpty)
        #expect(t.model.timesPlanned == planned)
    }

    @Test func aLoanInASquadsFirstImportIsTakenAsRunning() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        #expect(t.model.loans.entries[treml]?.loanClub == "Wallingford")
        #expect(t.model.loans.entries[treml]?.loanSeen == nil)
    }

    @Test func aLoanRunningBeforeTheImportIsTakenAsRunning() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        // An entry file from before the loan was recorded, and the squad as held before showing him on loan already.
        t.model.loans.entries = [:]
        try t.importU21()
        #expect(t.model.loans.entries[treml]?.loanClub == "Wallingford")
        #expect(t.model.loans.entries[treml]?.loanSeen == nil)
    }

    @Test func aNewLoanIsSeenOnTheImportsDay() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        t.model.changePlayers(of: .u21) { players in
            for index in players.indices where players[index].id == treml { players[index].loanedTo = nil }
        }
        t.model.loans.entries = [:]
        try t.importU21()
        #expect(t.model.loans.entries[treml]?.loanSeen == TestModel.today)
    }

    @Test func anUnreadableLoansFileStartsFresh() throws {
        let t = try listing()
        try Data("not json".utf8).write(to: t.directory.appendingPathComponent("loans.json"))
        let reopened = t.reopened()
        #expect(reopened.loans.entries.isEmpty)
        #expect(reopened.notices.contains { $0.text.contains("loans.unreadable-1.json") })
    }

    /// Starts at home or on loan no longer record a level (P51, 15 December 2026).
    @Test func importNoLongerRecordsAnEstablishedLeague() throws {
        let t = try listing()
        t.model.setClubLeague("Sky Bet League Two", for: ClubSeason(club: "Wallingford", season: t.model.currentSeason))
        t.model.changePlayers(of: .u21) { players in
            for index in players.indices { players[index].extras["StatsContainer.OverallClub.Starts"] = "12" }
        }
        let held = t.model.squad.book.current[.u21] ?? []
        let before = t.model.loans.entries
        t.model.recordLoans(of: .u21, on: t.model.settings.currentDate, previous: held, squadWasHeld: true)
        #expect(t.model.loans.entries == before)
        let text = try String(contentsOf: t.directory.appendingPathComponent("loans.json"), encoding: .utf8)
        #expect(!text.contains("establishedLeague"))
    }

    /// Settings' reputations typed out of order mid-season: the bundled table is used, with the engine's sentence.
    @Test func loansFallBackWhenReputationsAreOutOfOrder() throws {
        var settings = AppSettings(currentDate: TestModel.today)
        settings.englishLeagueReputations = ["Sky Bet League Two": 78]
        let bundled = try LoanLeagueCatalog.bundled()
        let found = AppModel.loanLeagues(bundled: bundled, settings: settings)
        #expect(found.table == bundled)
        #expect(found.problem == "Sky Bet League Two's reputation, 78, must be above Enterprise National's, 79.")
    }

    @Test func noLeagueTabStillGivesLoans() throws {
        let t = try listing(leagueTab: nil)
        #expect(!(try loans(t.model)).loanOut.isEmpty)
    }
}
