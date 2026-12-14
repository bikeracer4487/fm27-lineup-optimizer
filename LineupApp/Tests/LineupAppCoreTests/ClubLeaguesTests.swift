import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// Each loan club's league by season: kept with the loan entries, read from the owner's sheet, and moved from the
/// entries' own leagues in files from before.
@MainActor @Suite struct ClubLeaguesTests {
    /// Both captured squads imported, the club named, the league tab set and the sample 4-2-3-1 its primary tactic (Max
    /// Treml is on loan at Wallingford).
    private func listing() throws -> TestModel {
        let t = try TestModel()
        try t.importFirstTeam()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        settings.fmrteLeagueTab = "Sky Bet League One"
        t.model.update(settings)
        let url = Captures.repositoryRoot
            .appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json")
        let tactic = try JSONDecoder().decode(Tactic.self, from: Data(contentsOf: url))
        let id = t.model.addTactic(named: tactic.name)
        t.model.update(StoredTactic(id: id, tactic: tactic))
        return t
    }

    /// The season of the tests' day, 13 November 2026.
    private let thisSeason = Season(startYear: 2026)
    private func at(_ club: String, _ startYear: Int) -> ClubSeason {
        ClubSeason(club: club, season: Season(startYear: startYear))
    }

    private func treml(_ model: AppModel) throws -> PlayerID {
        try #require(model.players.first { $0.name == "Max Treml" }).id
    }

    private func check(_ model: AppModel) throws -> LoanCheck {
        guard case .ready(let report) = model.adviceState else {
            Issue.record("expected advice, got \(model.adviceState)")
            throw CancellationError()
        }
        let id = try treml(model)
        return try #require(report.removal.loanOut.outOnLoan.first { $0.player == id })
    }

    private let sheet = """
        season,club,first seen,last seen,players,league
        2030/31,Barnet,1 Sep 2030,2 May 2031,2,Sky Bet League Two
        2029/30,Kelty Hearts,1 Sep 2029,1 Jan 2030,1,
        2026/27,Wallingford,13 Nov 2026,13 Nov 2026,1,Enterprise National
        2031/32,Dover,1 Aug 2031,1 Sep 2031,1,Enterprise South

        """

    @Test func aClubLeagueIsKeptAndCleared() throws {
        let t = try listing()
        t.model.setClubLeague("Sky Bet League One", for: at("Barnet", 2030))
        #expect(t.reopened().loans.clubLeagues == [at("Barnet", 2030): "Sky Bet League One"])
        let planned = t.model.timesPlanned
        t.model.setClubLeague("Sky Bet League One", for: at("Barnet", 2030))
        #expect(t.model.timesPlanned == planned)
        t.model.setClubLeague(nil, for: at("Barnet", 2030))
        #expect(t.model.timesPlanned == planned + 1)
        #expect(t.reopened().loans.clubLeagues.isEmpty)
    }

    @Test func aSheetIsReadAndMerged() throws {
        let t = try listing()
        t.model.setClubLeague("Sky Bet League One", for: at("Barnet", 2030))
        t.model.setClubLeague("Abroad: Impressive (140 to 159)", for: at("Kelty Hearts", 2029))
        t.model.setClubLeague("Sky Bet League Two", for: at("Wallingford", 2026))
        let notices = t.model.notices.count
        t.model.readClubLeagueSheet(text: sheet)
        let expected: [ClubSeason: String] = [
            at("Barnet", 2030): "Sky Bet League Two",
            // An empty league in the sheet leaves the one set.
            at("Kelty Hearts", 2029): "Abroad: Impressive (140 to 159)",
            at("Wallingford", 2026): "Enterprise National",
            at("Dover", 2031): "Enterprise South",
        ]
        #expect(t.model.loans.clubLeagues == expected)
        #expect(t.model.notices.count == notices + 1)
        #expect(t.model.notices.last?.text == "Read 3 club leagues from the sheet.")
        #expect(t.reopened().loans.clubLeagues == expected)
        // The running loan is measured against the league the sheet gave his club this season.
        #expect(try check(t.model).league?.name == "Enterprise National")
    }

    @Test func aBadSheetChangesNothingAndSaysWhy() throws {
        let t = try listing()
        t.model.setClubLeague("Sky Bet League One", for: at("Barnet", 2030))
        let before = t.model.loans
        let planned = t.model.timesPlanned
        let bad = sheet.replacingOccurrences(of: "Enterprise South", with: "Vanarama South")
        t.model.readClubLeagueSheet(text: bad)
        #expect(t.model.loans == before)
        #expect(t.model.timesPlanned == planned)
        #expect(t.model.notices.last?.text
            == ErrorDescriptions.describe(ClubLeagueSheetError.unknownLeague(row: 5, name: "Vanarama South")))
        t.model.readClubLeagueSheet(text: "club,league\nBarnet,Sky Bet League One\n")
        #expect(t.model.loans == before)
        #expect(t.model.notices.last?.text == ErrorDescriptions.describe(ClubLeagueSheetError.missingColumn("season")))
    }

    /// Writes `loans.json` holding `state`; `old`: as written before the club leagues, with no `clubLeagues` key.
    private func writeLoansFile(_ t: TestModel, _ state: LoansState, old: Bool) throws {
        let url = t.directory.appendingPathComponent("loans.json")
        try Store(directory: t.directory).save(state, to: .loans)
        guard old else { return }
        var root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var value = try #require(root["value"] as? [String: Any])
        value.removeValue(forKey: "clubLeagues")
        root["value"] = value
        try JSONSerialization.data(withJSONObject: root).write(to: url)
    }

    @Test func anOldLoanLeagueMovesToTheClubLeagues() throws {
        let t = try listing()
        let treml = try treml(t.model)
        let other = PlayerID(key: "someone on loan")
        let unchanged = PlayerID(key: "someone established")
        var state = t.model.loans
        state.entries[treml] = LoanOutEntry(loanClub: "Wallingford", loanLeague: "Sky Bet League Two")
        state.entries[other] = LoanOutEntry(loanClub: "Barnet", loanLeague: "Sky Bet League One")
        state.entries[unchanged] = LoanOutEntry(establishedLeague: "Sky Bet League One")
        try writeLoansFile(t, state, old: true)

        let reopened = t.reopened()
        #expect(reopened.loans.clubLeagues == [at("Wallingford", 2026): "Sky Bet League Two",
                                               at("Barnet", 2026): "Sky Bet League One"])
        #expect(reopened.loans.entries.count == state.entries.count)
        #expect(reopened.loans.entries[treml]?.loanLeague == nil)
        #expect(reopened.loans.entries[treml]?.loanClub == "Wallingford")
        #expect(reopened.loans.entries[other] == LoanOutEntry(loanClub: "Barnet"))
        #expect(reopened.loans.entries[unchanged] == LoanOutEntry(establishedLeague: "Sky Bet League One"))
        // Saved at once: the file itself no longer holds an entry's league.
        let onDisk = Store(directory: t.directory).load(.loans, as: LoansState.self, otherwise: LoansState())
        #expect(onDisk.value == reopened.loans)
        #expect(onDisk.value.entries.values.allSatisfy { $0.loanLeague == nil })
        #expect(try check(reopened).league?.name == "Sky Bet League Two")
    }

    /// An entry with a league and no club of its own: the club the squads show him at takes the league.
    @Test func anOldLoanLeagueWithNoClubInItsEntryGoesToTheSquadsClub() throws {
        let t = try listing()
        let treml = try treml(t.model)
        var state = t.model.loans
        state.entries[treml] = LoanOutEntry(loanLeague: "Sky Bet League Two")
        try writeLoansFile(t, state, old: true)
        let reopened = t.reopened()
        #expect(reopened.loans.clubLeagues == [at("Wallingford", 2026): "Sky Bet League Two"])
        #expect(reopened.loans.entries[treml] == nil)
        #expect(try check(reopened).league?.name == "Sky Bet League Two")
    }

    /// An entry with a league whose club is known nowhere keeps it, unsaved, until a squad shows his club: the
    /// owner's choice is never dropped.
    @Test func anOldLoanLeagueWithNoClubKnownIsKept() throws {
        let t = try listing()
        let nobody = PlayerID(key: "someone in no squad")
        var state = t.model.loans
        state.entries[nobody] = LoanOutEntry(loanLeague: "Sky Bet League One")
        try writeLoansFile(t, state, old: true)
        let reopened = t.reopened()
        #expect(reopened.loans.clubLeagues.isEmpty)
        #expect(reopened.loans.entries[nobody] == LoanOutEntry(loanLeague: "Sky Bet League One"))
        let onDisk = Store(directory: t.directory).load(.loans, as: LoansState.self, otherwise: LoansState())
        #expect(onDisk.value.entries[nobody] == LoanOutEntry(loanLeague: "Sky Bet League One"))
    }

    @Test func aClubLeagueSetIsNotWrittenOverByAnEntrysLeague() throws {
        let t = try listing()
        let treml = try treml(t.model)
        var state = t.model.loans
        state.clubLeagues[at("Wallingford", 2026)] = "Sky Bet League One"
        state.entries[treml] = LoanOutEntry(loanClub: "Wallingford", loanLeague: "Sky Bet League Two")
        try writeLoansFile(t, state, old: false)
        let reopened = t.reopened()
        #expect(reopened.loans.clubLeagues == [at("Wallingford", 2026): "Sky Bet League One"])
        #expect(reopened.loans.entries[treml] == LoanOutEntry(loanClub: "Wallingford"))
    }

    /// Names stored before the game's own were known (a club league, an entry's established league and its loan league)
    /// move to the game's names once, at load, and the file is written.
    @Test func oldLeagueNamesMoveToTheGamesNames() throws {
        let t = try listing()
        let treml = try treml(t.model)
        let other = PlayerID(key: "someone established")
        var state = t.model.loans
        state.clubLeagues[at("Barnet", 2029)] = "Liga Portugal 2"
        state.entries[treml] = LoanOutEntry(loanClub: "Wallingford", loanLeague: "Liga Portugal 2")
        state.entries[other] = LoanOutEntry(establishedLeague: "Enterprise National League")
        try writeLoansFile(t, state, old: false)

        let reopened = t.reopened()
        // A league abroad reads as the reputation band its figure fell in (14 December 2026).
        #expect(reopened.loans.clubLeagues[at("Barnet", 2029)] == "Abroad: Fairly Good (100 to 119)")
        // The old loan league lands in the club leagues under its new name.
        #expect(reopened.loans.clubLeagues[at("Wallingford", 2026)] == "Abroad: Fairly Good (100 to 119)")
        #expect(reopened.loans.entries[treml]?.loanLeague == nil)
        #expect(reopened.loans.entries[other]?.establishedLeague == "Enterprise National")
        let onDisk = Store(directory: t.directory).load(.loans, as: LoansState.self, otherwise: LoansState())
        #expect(onDisk.value == reopened.loans)
    }

    /// The owner's three choices abroad, as his file held them on 14 December 2026, and an established league.
    @Test func aLeagueAbroadSavedByNameReadsAsItsBand() throws {
        let t = try listing()
        let established = PlayerID(key: "someone established")
        var state = t.model.loans
        state.clubLeagues[at("Kelty Hearts", 2029)] = "William Hill League 1"
        state.clubLeagues[at("Vizela", 2030)] = "Second League (Portugal)"
        state.clubLeagues[at("Bristol City", 2031)] = "Super League (Türkiye)"
        state.entries[established] = LoanOutEntry(establishedLeague: "Serie A")
        try writeLoansFile(t, state, old: false)
        let reopened = t.reopened()
        #expect(reopened.loans.clubLeagues[at("Kelty Hearts", 2029)] == "Abroad: Average (60 to 79)")
        #expect(reopened.loans.clubLeagues[at("Vizela", 2030)] == "Abroad: Fairly Good (100 to 119)")
        #expect(reopened.loans.clubLeagues[at("Bristol City", 2031)] == "Abroad: Impressive (140 to 159)")
        #expect(reopened.loans.entries[established]?.establishedLeague == "Abroad: Superb (180 to 200)")
        // Every name now read is one the table holds, so the menus show it.
        for name in Array(reopened.loans.clubLeagues.values) + ["Abroad: Superb (180 to 200)"] {
            #expect(reopened.loanLeagues.league(named: name) != nil, "\(name)")
        }
        let onDisk = Store(directory: t.directory).load(.loans, as: LoansState.self, otherwise: LoansState())
        #expect(onDisk.value == reopened.loans)
    }

    @Test func aFileWithCurrentNamesIsNotWritten() throws {
        let t = try listing()
        var state = t.model.loans
        state.clubLeagues[at("Barnet", 2029)] = "Abroad: Fairly Good (100 to 119)"
        state.entries[PlayerID(key: "someone established")] = LoanOutEntry(establishedLeague: "Enterprise National")
        try writeLoansFile(t, state, old: false)
        let url = t.directory.appendingPathComponent("loans.json")
        let written = try Data(contentsOf: url)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 0)], ofItemAtPath: url.path)
        let reopened = t.reopened()
        #expect(reopened.loans == state)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        #expect(attributes[.modificationDate] as? Date == Date(timeIntervalSince1970: 0))
        #expect(try Data(contentsOf: url) == written)
    }

    @Test func anUnknownNameStays() throws {
        var state = LoansState()
        state.clubLeagues[at("Barnet", 2029)] = "Some League Of Mine"
        state.entries[PlayerID(key: "x")] = LoanOutEntry(establishedLeague: "Some League Of Mine")
        let changed = state.renameLeagues()
        #expect(!changed)
        #expect(state.clubLeagues[at("Barnet", 2029)] == "Some League Of Mine")
        #expect(state.entries[PlayerID(key: "x")]?.establishedLeague == "Some League Of Mine")
    }

    @Test func anUnreadableLoansFileIsNotWrittenOverByTheMove() throws {
        let t = try listing()
        let fm = FileManager.default
        let url = t.directory.appendingPathComponent("loans.json")
        let unreadable = Data("not json".utf8)
        try unreadable.write(to: url)
        // A folder the app cannot change: the file can be neither read nor moved aside, so it is left unread.
        try fm.setAttributes([.posixPermissions: 0o555], ofItemAtPath: t.directory.path)
        defer { try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: t.directory.path) }
        let reopened = t.reopened()
        #expect(reopened.loans == LoansState())
        #expect(try Data(contentsOf: url) == unreadable)
    }

    @Test func aFileWithNothingToMoveIsNotWritten() throws {
        let t = try listing()
        t.model.setClubLeague("Sky Bet League One", for: at("Barnet", 2030))
        let url = t.directory.appendingPathComponent("loans.json")
        let written = try Data(contentsOf: url)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 0)], ofItemAtPath: url.path)
        let reopened = t.reopened()
        #expect(reopened.loans.clubLeagues == [at("Barnet", 2030): "Sky Bet League One"])
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        #expect(attributes[.modificationDate] as? Date == Date(timeIntervalSince1970: 0))
        #expect(try Data(contentsOf: url) == written)
    }

    /// The sheet chosen with "Read leagues from a sheet…": read as UTF-8, a spreadsheet's byte-order mark dropped; a
    /// file that cannot be opened, or is not text, changes nothing and says so.
    @Test func aSheetIsReadFromItsFile() throws {
        let t = try listing()
        let folder = t.directory.appendingPathComponent("chosen")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("leagues.csv")
        try (Data([0xEF, 0xBB, 0xBF]) + Data(sheet.utf8)).write(to: file)
        t.model.readClubLeagueSheet(file: file)
        #expect(t.model.loans.clubLeagues[at("Barnet", 2030)] == "Sky Bet League Two")
        #expect(t.model.notices.last?.text == "Read 3 club leagues from the sheet.")

        let binary = folder.appendingPathComponent("leagues.xlsx")
        try Data([0x50, 0x4B, 0x03, 0x04, 0xFF, 0xFE, 0xC3]).write(to: binary)
        let before = t.model.loans
        t.model.readClubLeagueSheet(file: binary)
        #expect(t.model.notices.last?.text
            == "The sheet leagues.xlsx is not text in UTF-8: save it from the spreadsheet as CSV UTF-8. Nothing was read.")
        t.model.readClubLeagueSheet(file: folder.appendingPathComponent("gone.csv"))
        #expect(t.model.notices.last?.text == "The sheet gone.csv could not be opened; nothing was read.")
        #expect(t.model.loans == before)
    }
}
