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
        let id = try someone(t.model)
        t.model.setEstablishedLeague("Sky Bet League One", for: id)
        let url = t.directory.appendingPathComponent("loans.json")
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(!text.contains("fullGames"))
        let old = text.replacingOccurrences(of: "\"establishedLeague\"", with: "\"fullGames\" : 7.5,\n\"establishedLeague\"")
        #expect(old.contains("fullGames"))
        try old.write(to: url, atomically: true, encoding: .utf8)
        let reopened = t.reopened()
        #expect(reopened.loans.entries[id] == LoanOutEntry(establishedLeague: "Sky Bet League One"))
        #expect(!reopened.notices.contains { $0.text.contains("loans") })
    }


    @Test func theLeaguesSetAreKept() throws {
        let t = try listing()
        let id = try someone(t.model)
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        t.model.setEstablishedLeague("Sky Bet Championship", for: id)
        t.model.setLoanLeague("Sky Bet League Two", for: treml)
        let reopened = t.reopened()
        #expect(reopened.loans.entries[id]?.establishedLeague == "Sky Bet Championship")
        #expect(reopened.loans.clubLeagues[wallingford] == "Sky Bet League Two")
        t.model.setEstablishedLeague(nil, for: id)
        #expect(t.model.loans.entries[id]?.establishedLeague == nil)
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

    /// A loanee with 11 appearances at a loan club whose league is set for the season is established there at the next
    /// import; the league is the club's and the season's, kept apart from his entry, which gains no loan league.
    @Test func anImportEstablishesALoaneeAtHisLoanClubsLeague() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" })
        #expect(treml.loanedTo == "Wallingford")
        t.model.changePlayers(of: .u21) { players in
            for index in players.indices where players[index].name == "Max Treml" {
                players[index].extras["StatsContainer.OverallClub.Appearances"] = "11"
            }
        }
        let held = t.model.squad.book.current[.u21] ?? []
        // No league set for Wallingford: nothing to establish him at.
        t.model.recordLoans(of: .u21, on: t.model.settings.currentDate, previous: held, squadWasHeld: true)
        #expect(t.model.loans.entries[treml.id]?.establishedLeague == nil)
        t.model.setClubLeague("Sky Bet League Two", for: ClubSeason(club: "Wallingford", season: t.model.currentSeason))
        t.model.recordLoans(of: .u21, on: t.model.settings.currentDate, previous: held, squadWasHeld: true)
        #expect(t.model.loans.entries[treml.id]?.establishedLeague == "Sky Bet League Two")
        #expect(t.model.loans.entries[treml.id]?.loanLeague == nil)
        #expect(t.reopened().loans.entries[treml.id]?.establishedLeague == "Sky Bet League Two")
        // Another season's league for the club is not this season's.
        let other = try listing()
        other.model.changePlayers(of: .u21) { players in
            for index in players.indices where players[index].name == "Max Treml" {
                players[index].extras["StatsContainer.OverallClub.Appearances"] = "11"
            }
        }
        let earlier = Season(startYear: other.model.currentSeason.startYear - 1)
        other.model.setClubLeague("Sky Bet League Two", for: ClubSeason(club: "Wallingford", season: earlier))
        other.model.recordLoans(of: .u21, on: other.model.settings.currentDate,
                                previous: other.model.squad.book.current[.u21] ?? [], squadWasHeld: true)
        #expect(other.model.loans.entries[treml.id]?.establishedLeague == nil)
    }

    @Test func theAdviceIsHandedTheEntries() throws {
        let t = try listing()
        let id = try #require(t.model.players.first { $0.name == "Ewan Clark" }).id
        #expect(try loans(t.model).loanOut.first { $0.player == id }?.established == nil)
        t.model.setEstablishedLeague("Enterprise National", for: id)
        let report = try loans(t.model)
        let advice = try #require((report.loanOut + report.betterStaying).first { $0.player == id })
        #expect(advice.established?.name == "Enterprise National")
    }

    @Test func noLeagueTabStillGivesLoans() throws {
        let t = try listing(leagueTab: nil)
        let report = try loans(t.model)
        #expect(report.clubLeague == nil)
        #expect(!report.loanOut.isEmpty)
    }
}
