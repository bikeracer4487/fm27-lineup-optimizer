import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The clubs' numbers a pasted fixture list carries since Fixture Copy 0.2.0 are kept, and the Squad screen's buttons
/// open a club by its number when it has no tab in FMRTE, read it and close it again (the owner, 1 January 2027).
@MainActor @Suite struct ClubNumbersTests {
    private let club = SampleData.clubName
    private let root = Captures.repositoryRoot

    private func sheet(_ rows: [String]) -> String {
        (["Date,Opposition,Venue,Competition,Opposition id,Club id"] + rows).joined(separator: "\n")
    }

    /// The date as the game writes it, `days` after the test's today.
    private func gameDate(_ days: Int) -> String {
        let day = TestModel.today.adding(days: days)
        let parts = day.iso.split(separator: "-").map { Int($0)! }
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))!
        let weekday = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][calendar.component(.weekday, from: date) - 1]
        return "\(weekday) \(parts[2]) \(months[parts[1] - 1]) \(parts[0])"
    }

    /// A model with a scripted FMRTE on `tabs`, the first team pasted and the club named.
    private func model(tabs: [ScriptedFMRTE.Tab]) throws -> (t: TestModel, fmrte: ScriptedFMRTE) {
        let fmrte = ScriptedFMRTE(tabs: tabs, selected: 0)
        let t = try TestModel(fmrte: fmrte)
        try t.importFirstTeam()
        var settings = t.model.settings
        settings.clubName = club
        t.model.update(settings)
        t.input.config = .data(try ScriptedFMRTE.sampleConfig(repositoryRoot: root))
        return (t, fmrte)
    }

    private func sampleTabs() throws -> [ScriptedFMRTE.Tab] { try ScriptedFMRTE.sampleTabs(repositoryRoot: root) }

    private func paste(_ rows: [String], into t: TestModel, apply: Bool = true) {
        t.input.clipboard = sheet(rows)
        t.model.pasteFixtures()
        if apply { t.model.applyPastedFixtures() }
    }

    // MARK: Keeping the numbers

    @Test func aPastedSeasonKeepsEachOpponentsNumberAndTheClubs() throws {
        let (t, _) = try model(tabs: try sampleTabs())
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900", "\(gameDate(4)),Opponent B,Away,Friendly,,900"], into: t)
        #expect(t.model.fixturePasteProblem == nil)
        #expect(t.model.fixtures.map(\.opponent) == ["Opponent A", "Opponent B"])
        #expect(t.model.fixtures.map(\.opponentID) == [11, nil])
        #expect(t.model.settings.clubID == 900)
        let again = t.reopened()
        #expect(again.fixtures.map(\.opponentID) == [11, nil] && again.settings.clubID == 900)
    }

    /// The fixtures are there already, from an older copy with no numbers: the paste changes nothing to review, and the
    /// numbers are kept all the same, at the paste.
    @Test func aPasteThatChangesNothingStillBringsTheNumbers() throws {
        let (t, _) = try model(tabs: try sampleTabs())
        t.input.clipboard = "Date,Opposition,Venue,Competition\n\(gameDate(1)),Opponent A,Home,Friendly\n\(gameDate(4)),Opponent B,Away,Friendly"
        t.model.pasteFixtures()
        t.model.applyPastedFixtures()
        try #require(t.model.fixtures.count == 2 && t.model.fixtures.allSatisfy { $0.opponentID == nil })
        let planned = t.model.timesPlanned
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900", "\(gameDate(4)),Opponent B,Away,Friendly,12,900"], into: t, apply: false)
        #expect(t.model.fixtures.map(\.opponentID) == [11, 12] && t.model.settings.clubID == 900)
        // Nothing the plan reads has changed.
        #expect(t.model.timesPlanned == planned)
        #expect(t.reopened().fixtures.map(\.opponentID) == [11, 12])
    }

    /// The number is the row's opponent's: a fixture on the day against somebody else takes none.
    @Test func aFixtureAgainstAnotherClubOnTheDayTakesNoNumber() throws {
        let (t, _) = try model(tabs: try sampleTabs())
        let id = t.model.addFixture(date: TestModel.today.adding(days: 1), opponent: "Someone Else", importance: .medium)
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900"], into: t, apply: false)
        #expect(t.model.fixtures.first { $0.id == id }?.opponentID == nil)
    }

    /// The review's findings of 1 January 2027.
    @Test func aFixtureMovedByThePasteKeepsItsRowsNumber() throws {
        let (t, _) = try model(tabs: try sampleTabs())
        paste(["\(gameDate(3)),Opponent A,Home,Friendly,,900"], into: t)
        try #require(t.model.fixtures.map(\.opponentID) == [nil])
        // The match moves two days on, and the new copy has its number.
        paste(["\(gameDate(5)),Opponent A,Home,Friendly,11,900"], into: t)
        #expect(t.model.fixtures.count == 1)
        #expect(t.model.fixtures.first?.date == TestModel.today.adding(days: 5) && t.model.fixtures.first?.opponentID == 11)
    }

    @Test func aNumberIsNotLostToASheetCopiedWithoutThem() throws {
        let (t, _) = try model(tabs: try sampleTabs())
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900"], into: t)
        t.input.clipboard = "Date,Opposition,Venue,Competition\n\(gameDate(1)),Opponent A,Home,Friendly"
        t.model.pasteFixtures()
        t.model.applyPastedFixtures()
        #expect(t.model.fixtures.map(\.opponentID) == [11] && t.model.settings.clubID == 900)
    }

    /// The number is the opponent's: with another opponent typed in, it is another club's, and is forgotten.
    @Test func editingAFixturesOpponentForgetsItsNumber() throws {
        let (t, _) = try model(tabs: try sampleTabs())
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900"], into: t)
        let fixture = try #require(t.model.fixtures.first)
        // Another day, importance or spelling of the same name keeps it.
        var draft = FixtureDraft(fixture)
        draft.date = TestModel.today.adding(days: 2)
        draft.importance = .high
        draft.opponent = " opponent a "
        #expect(t.model.save(draft) != nil)
        #expect(t.model.fixtures.first?.opponentID == 11)
        // Another club loses it.
        draft = FixtureDraft(try #require(t.model.fixtures.first))
        draft.opponent = "Opponent Z"
        #expect(t.model.save(draft) != nil)
        #expect(t.model.fixtures.first?.opponent == "Opponent Z" && t.model.fixtures.first?.opponentID == nil)
    }

    @Test func anotherSettingKeepsTheClubsNumber() throws {
        let (t, _) = try model(tabs: try sampleTabs())
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900"], into: t)
        var settings = t.model.settings
        settings.trainingFacilities = 12
        t.model.update(settings)
        #expect(t.model.settings.clubID == 900)
    }

    /// The first fixture against a club has no number and a later one has: the club is opened by the later one's.
    @Test func aClubsNumberIsTakenFromAnyOfItsFixtures() async throws {
        let (t, fmrte) = try model(tabs: Array(try sampleTabs().prefix(2)))
        fmrte.clubsByID = [11: try ScriptedFMRTE.opponentTab("Opponent A", repositoryRoot: root)]
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,,900", "\(gameDate(6)),Opponent A,Away,Friendly,11,900"], into: t)
        try #require(t.model.fixtures.map(\.opponentID) == [nil, 11])
        await t.model.fetchNextOpponents(5, editing: { nil })
        #expect(fmrte.opened == [11] && fmrte.closed == ["Opponent A"])
        #expect(t.model.fixtures.allSatisfy { $0.opponentReading != nil })
    }

    @Test func aFixtureSavedBeforeNumbersWereKeptHasNone() throws {
        let old = #"{"id":"f1","date":"2026-11-20","opponent":"Luton","importance":"medium","overrides":{},"rejected":[]}"#
        let fixture = try JSONDecoder().decode(StoredFixture.self, from: Data(old.utf8))
        #expect(fixture.opponentID == nil)
        var numbered = fixture
        numbered.opponentID = 677
        let again = try JSONDecoder().decode(StoredFixture.self, from: try JSONEncoder().encode(numbered))
        #expect(again.opponentID == 677)
    }

    @Test func anotherClubsNameForgetsTheClubsNumber() throws {
        let (t, _) = try model(tabs: try sampleTabs())
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900"], into: t)
        try #require(t.model.settings.clubID == 900)
        var settings = t.model.settings
        settings.clubName = "Another Club"
        t.model.update(settings)
        #expect(t.model.settings.clubID == nil)
    }

    // MARK: The opponents' buttons

    @Test func fetchNextOpponentsOpensAClubByItsNumberAndClosesIt() async throws {
        // Opponent A has a tab open; Opponent B has none, and its fixture carries its number.
        let tabs = Array(try sampleTabs().prefix(2)) + [try ScriptedFMRTE.opponentTab("Opponent A", repositoryRoot: root)]
        let (t, fmrte) = try model(tabs: tabs)
        fmrte.clubsByID = [12: try ScriptedFMRTE.opponentTab("Opponent B", repositoryRoot: root)]
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900", "\(gameDate(4)),Opponent B,Away,Friendly,12,900",
               "\(gameDate(8)),Opponent C,Away,Friendly,,900"], into: t)
        let before = fmrte.tabs()
        await t.model.fetchNextOpponents(5, editing: { nil })
        #expect(fmrte.opened == [12] && fmrte.closed == ["Opponent B"])
        #expect(fmrte.tabs() == before)
        #expect(t.model.fixtures.map { $0.opponentReading != nil } == [true, true, false])
        // Opponent C has neither a tab nor a number: as before.
        #expect(t.model.lastRefresh?.notFetched.contains { $0.hasPrefix("No FMRTE tab for Opponent C is open") } == true)
    }

    // MARK: Refresh from FMRTE

    @Test func refreshOpensYourOwnClubByItsNumberReadsTheThreeSquadsAndClosesIt() async throws {
        let sample = try sampleTabs()
        // The league's tab and the opponent's are open; the club's own is not.
        let (t, fmrte) = try model(tabs: Array(sample.dropFirst()))
        fmrte.clubsByID = [900: sample[0]]
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,,900"], into: t)
        let before = fmrte.tabs()
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(fmrte.opened == [900] && fmrte.closed == [club])
        #expect(fmrte.tabs() == before)
        #expect(Set(t.model.squad.importedOn.keys) == [.firstTeam, .u21, .u18])
        #expect(t.model.lastRefresh?.notFetched.contains { $0.contains(club) } != true)
    }

    @Test func refreshLeavesYourClubsTabOpenWhenItWasOpen() async throws {
        let (t, fmrte) = try model(tabs: try sampleTabs())
        fmrte.clubsByID = [900: try sampleTabs()[0]]
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,,900"], into: t)
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(fmrte.opened.isEmpty && fmrte.closed.isEmpty)
    }

    /// The number opens another club's tab (a stale number, say): nothing is read from it, it is closed, and the sentence says so.
    @Test func aTabThatIsNotYourClubsIsClosedAndNothingRead() async throws {
        let sample = try sampleTabs()
        let (t, fmrte) = try model(tabs: Array(sample.dropFirst()))
        fmrte.clubsByID = [900: try ScriptedFMRTE.opponentTab("Opponent Z", repositoryRoot: root)]
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,,900"], into: t)
        let importedBefore = t.model.squad.importedOn
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(fmrte.opened == [900] && fmrte.closed == ["Opponent Z"])
        #expect(t.model.squad.importedOn == importedBefore)
        #expect(t.model.lastRefresh?.notFetched.contains(
            "\(club) could not be opened in FMRTE, so none of the three squads was fetched. Open the club's tab there and refresh again.") == true)
    }

    @Test func refreshOpensTheOpponentByItsNumberToo() async throws {
        let sample = try sampleTabs()
        // The club's tab and the league's are open; the opponent's is not.
        let (t, fmrte) = try model(tabs: Array(sample.prefix(2)))
        fmrte.clubsByID = [11: try ScriptedFMRTE.opponentTab("Opponent A", repositoryRoot: root)]
        paste(["\(gameDate(1)),Opponent A,Home,Friendly,11,900"], into: t)
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(fmrte.opened == [11] && fmrte.closed == ["Opponent A"])
        #expect(t.model.fixtures.first?.opponentReading != nil)
    }
}
