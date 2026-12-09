import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

extension TestModel {
    /// The captured U21s imported, the club named, and three monthly snapshots kept before the import's own (15 August,
    /// September and October 2026): every player 19 with potential 180, the five at home one ability a month behind
    /// where the import has them and Max Treml, on loan at Wallingford, two. So the home group has 15 months, a
    /// baseline of +1.0, and Treml three loan months of +2.
    static func withLoanMonths() throws -> TestModel {
        let t = try TestModel()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        try t.keepLoanMonths()
        return t
    }

    var snapshotsFolder: URL { directory.appendingPathComponent("snapshots") }

    func keepLoanMonths() throws {
        let archive = SnapshotArchive(directory: snapshotsFolder)
        let players = model.squad.book.current[.u21] ?? []
        for (index, month) in [8, 9, 10].enumerated() {
            let behind = 3 - index
            let earlier = players.map { player -> Player in
                var player = player
                player.age = 19
                player.potentialAbility = 180
                player.currentAbility -= behind * (player.loanedTo == nil ? 1 : 2)
                return player
            }
            _ = try archive.keep(squad: .u21, day: Day(year: 2026, month: month, day: 15)!, includes: [],
                                 players: earlier, takenAt: Date(timeIntervalSince1970: 1_780_000_000 + Double(index)))
        }
    }
}

/// The Loan record's reading of the kept imports: off the main actor, kept until the next import, and made again from
/// what was read when a club's league changes.
@MainActor @Suite struct LoanRecordTests {
    private let wallingford = ClubSeason(club: "Wallingford", season: Season(startYear: 2026))

    /// A new folder holding `snapshots` and the save study's `snapshots-set-aside` beside it, not yet made.
    private func folder() -> (parent: URL, snapshots: URL, setAside: URL) {
        let parent = FileManager.default.temporaryDirectory.appendingPathComponent("loan-record-tests-\(UUID().uuidString)")
        return (parent, parent.appendingPathComponent("snapshots"), parent.appendingPathComponent("snapshots-set-aside"))
    }

    private func players() throws -> [Player] {
        try Importer.importPlayers(clipboard: Captures.u21, fmrteConfig: Captures.u21Grids, squad: .u21).players
    }

    private func report(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) throws -> LoanRecordReport {
        guard case .ready(let report) = model.loanRecordState else {
            Issue.record("expected the record, got \(model.loanRecordState)", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return report
    }

    @Test func aCorruptSnapshotIsNamedAndSkipped() throws {
        let (parent, snapshots, _) = folder()
        defer { try? FileManager.default.removeItem(at: parent) }
        let archive = SnapshotArchive(directory: snapshots)
        let day = Day(year: 2030, month: 1, day: 26)!
        let clock = Date(timeIntervalSince1970: 1_800_000_000)
        _ = try archive.keep(squad: .u21, day: day, includes: [], players: try players(), takenAt: clock)
        _ = try archive.keep(squad: .u21, day: day.adding(days: 2), includes: [], players: try players(), takenAt: clock)
        let corrupt = "2030-01-27-u21-1.json"
        try Data("{}".utf8).write(to: snapshots.appendingPathComponent(corrupt))
        // Not named as a snapshot: neither read nor named.
        for stray in ["notes.txt", ".DS_Store", "2030-01-27-u21-01.json", "2030-01-27-reserves-1.json", "2030-13-27-u21-1.json"] {
            try Data("{}".utf8).write(to: snapshots.appendingPathComponent(stray))
        }

        let read = archive.readAll()
        #expect(read.unreadable == [corrupt])
        #expect(read.snapshots.map(\.day) == [day, day.adding(days: 2)])
        #expect(read.snapshots.allSatisfy { $0.players.count == 6 })
        #expect(try Data(contentsOf: snapshots.appendingPathComponent(corrupt)) == Data("{}".utf8))
        #expect(archive.fileNames() == ["2030-01-26-u21-1.json", corrupt, "2030-01-28-u21-1.json"])
    }

    @Test func aCorruptSnapshotIsNamedOnceInANotice() async throws {
        let t = try TestModel.withLoanMonths()
        try Data("{}".utf8).write(to: t.snapshotsFolder.appendingPathComponent("2026-09-20-u21-1.json"))
        await t.model.readLoanRecord()
        // The four good imports are read: the import's own and the three kept before it.
        #expect(try report(t.model).imports == 4)
        let text = "1 kept import could not be read and is left out of the Loan record: 2026-09-20-u21-1.json."
        #expect(t.model.notices.filter { $0.text == text }.count == 1)
        try t.importU21()
        await t.model.readLoanRecord()
        #expect(t.model.notices.filter { $0.text == text }.count == 1)
    }

    @Test func theSetAsideFolderIsNotRead() async throws {
        let (parent, snapshots, setAside) = folder()
        defer { try? FileManager.default.removeItem(at: parent) }
        let day = Day(year: 2030, month: 1, day: 26)!
        let clock = Date(timeIntervalSince1970: 1_800_000_000)
        _ = try SnapshotArchive(directory: snapshots).keep(squad: .u21, day: day, includes: [], players: try players(),
                                                           takenAt: clock)
        _ = try SnapshotArchive(directory: setAside).keep(squad: .u21, day: day.adding(days: 1), includes: [],
                                                          players: try players(), takenAt: clock)
        let read = SnapshotArchive(directory: snapshots).readAll()
        #expect(read.snapshots.map(\.day) == [day])
        #expect(read.unreadable.isEmpty)

        // The model reads its own `snapshots` only, never the set-aside folder beside it.
        let t = try TestModel.withLoanMonths()
        _ = try SnapshotArchive(directory: t.directory.appendingPathComponent("snapshots-set-aside"))
            .keep(squad: .u21, day: Day(year: 2026, month: 7, day: 15)!, includes: [], players: try players(), takenAt: clock)
        await t.model.readLoanRecord()
        #expect(try report(t.model).imports == 4)
        #expect(try report(t.model).firstDay == Day(year: 2026, month: 8, day: 15))
    }

    @Test func noFolderIsNoImports() async throws {
        let (parent, snapshots, _) = folder()
        let read = SnapshotArchive(directory: snapshots).readAll()
        #expect(read.snapshots.isEmpty && read.unreadable.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: parent.path))
    }

    @Test func theRecordIsReadFromTheKeptImports() async throws {
        let t = try TestModel.withLoanMonths()
        #expect(t.model.loanRecordState == .notRead)
        await t.model.readLoanRecord()
        let report = try report(t.model)
        #expect(report.imports == 4)
        #expect(report.loanMonths == 3)
        #expect(report.homeMonths == 15)
        #expect(report.byLeague.map(\.key) == [.leagueNotSet])
        #expect(report.byLeague.first?.ability == LoanRecordFigure(months: 3, players: 1, change: 2, baseline: 1,
                                                                   monthsWithBaseline: 3, difference: 1))
        #expect(report.clubSeasons.map(\.clubSeason) == [wallingford])
        #expect(report.players.map(\.name) == ["Max Treml"])
        #expect(t.model.timesLoanRecordRead == 1)
        // Read again with nothing changed: what was read is kept.
        await t.model.readLoanRecord()
        #expect(t.model.timesLoanRecordRead == 1)
    }

    @Test func aReadSaysHowManyImportsItIsReading() async throws {
        let t = try TestModel.withLoanMonths()
        let reading = Task { await t.model.readLoanRecord() }
        await Task.yield()
        #expect(t.model.loanRecordState == .reading(imports: 4))
        #expect(AdvisorText.loanRecordReading(imports: 4) == LoanRecordPresentation.readingLine(imports: 4))
        // A second read while one is going does not start another.
        await t.model.readLoanRecord()
        await reading.value
        #expect(t.model.timesLoanRecordRead == 1)
        _ = try report(t.model)
    }

    @Test func anImportMakesTheRecordStale() async throws {
        let t = try TestModel.withLoanMonths()
        await t.model.readLoanRecord()
        _ = try report(t.model)
        try t.importU21()
        #expect(t.model.loanRecordState == .notRead)
        #expect(t.model.loanRecordReadings == nil)
        await t.model.readLoanRecord()
        #expect(t.model.timesLoanRecordRead == 2)
        // The import's own snapshot is the fifth.
        #expect(try report(t.model).imports == 5)
    }

    @Test func anImportDuringAReadDropsWhatItRead() async throws {
        let t = try TestModel.withLoanMonths()
        let reading = Task { await t.model.readLoanRecord() }
        await Task.yield()
        #expect(t.model.loanRecordState == .reading(imports: 4))
        try t.importU21()
        await reading.value
        #expect(t.model.loanRecordState == .notRead)
        #expect(t.model.loanRecordReadings == nil)
    }

    @Test func aClubLeagueChangeRemakesTheReportWithoutReading() async throws {
        let t = try TestModel.withLoanMonths()
        await t.model.readLoanRecord()
        #expect(try report(t.model).byLeague.map(\.key) == [.leagueNotSet])
        t.model.setClubLeague("Enterprise National League", for: wallingford)
        #expect(try report(t.model).byLeague.map(\.key) == [.league("Enterprise National League")])
        #expect(try report(t.model).clubSeasons.first?.league == "Enterprise National League")
        t.model.readClubLeagueSheet(text: """
            season,club,first seen,last seen,players,league
            2026/27,Wallingford,15 Aug 2026,13 Nov 2026,1,Sky Bet League Two

            """)
        #expect(try report(t.model).byLeague.map(\.key) == [.league("Sky Bet League Two")])
        #expect(t.model.timesLoanRecordRead == 1)
    }

    @Test func aClubLeagueChangeBeforeAReadReadsNothing() throws {
        let t = try TestModel.withLoanMonths()
        t.model.setClubLeague("Enterprise National League", for: wallingford)
        #expect(t.model.loanRecordState == .notRead)
        #expect(t.model.timesLoanRecordRead == 0)
    }

    @Test func anotherClubNamedMakesTheRecordStale() async throws {
        let t = try TestModel.withLoanMonths()
        await t.model.readLoanRecord()
        _ = try report(t.model)
        var settings = t.model.settings
        settings.clubName = "Wallingford"
        t.model.update(settings)
        #expect(t.model.loanRecordState == .notRead)
        settings.clubName = "Oxford City"
        t.model.update(settings)
        await t.model.readLoanRecord()
        #expect(t.model.timesLoanRecordRead == 2)
        // A change of settings that leaves the club as it was keeps what was read.
        settings.fmrteLeagueTab = "Sky Bet League One"
        t.model.update(settings)
        _ = try report(t.model)
        await t.model.readLoanRecord()
        #expect(t.model.timesLoanRecordRead == 2)
    }

    @Test func theRecordWaitsForTheClub() async throws {
        let t = try TestModel()
        await t.model.readLoanRecord()
        #expect(t.model.loanRecordState == .failed(AdvisorText.loanRecordClubNotKnown))
        #expect(t.model.timesLoanRecordRead == 0)
    }

    @Test func aPlayerWhoCannotBeReadFailsTheRecordWithHisName() async throws {
        let t = try TestModel.withLoanMonths()
        var players = t.model.squad.book.current[.u21] ?? []
        players[0].attributes[.professionalism] = nil
        _ = try SnapshotArchive(directory: t.snapshotsFolder).keep(
            squad: .u21, day: Day(year: 2026, month: 7, day: 15)!, includes: [], players: players,
            takenAt: Date(timeIntervalSince1970: 1_770_000_000))
        await t.model.readLoanRecord()
        guard case .failed(let sentence) = t.model.loanRecordState else {
            Issue.record("expected a failure, got \(t.model.loanRecordState)")
            return
        }
        #expect(sentence.contains(players[0].name))
    }

    /// The tab shown reads the record when it is unread, and again when the last read failed (the owner may have set
    /// the bad snapshot aside since); not when it is ready.
    @Test func showingTheTabAfterAFailureReadsAgain() async throws {
        let t = try TestModel.withLoanMonths()
        var players = t.model.squad.book.current[.u21] ?? []
        players[0].attributes[.professionalism] = nil
        let archive = SnapshotArchive(directory: t.snapshotsFolder)
        let before = Set(archive.fileNames())
        _ = try archive.keep(squad: .u21, day: Day(year: 2026, month: 7, day: 15)!, includes: [], players: players,
                             takenAt: Date(timeIntervalSince1970: 1_770_000_000))
        let bad = try #require(Set(archive.fileNames()).subtracting(before).first)
        await t.model.loanRecordShown()
        guard case .failed = t.model.loanRecordState else {
            Issue.record("expected a failure, got \(t.model.loanRecordState)")
            return
        }
        #expect(t.model.timesLoanRecordRead == 1)
        // The owner sets the snapshot aside; the tab is opened again.
        try FileManager.default.removeItem(at: t.snapshotsFolder.appendingPathComponent(bad))
        await t.model.loanRecordShown()
        #expect(t.model.timesLoanRecordRead == 2)
        #expect(try report(t.model).imports == 4)
        // Shown again when ready: nothing is read.
        await t.model.loanRecordShown()
        #expect(t.model.timesLoanRecordRead == 2)
    }
}
