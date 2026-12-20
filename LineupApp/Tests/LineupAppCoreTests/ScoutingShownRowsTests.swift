import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// A long Scouting list is built fifty rows at a time (19 December 2026): a paste of 500 players took over three
/// seconds to draw with every row built, and every click on the list about a second after that.
@MainActor @Suite struct ScoutingShownRowsTests {
    /// The model holding the owner's captured search of 109 players.
    private func withTheSearch() throws -> TestModel {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t, paste: Captures.scoutingSearch, grids: Captures.scoutingSearchGrids)
        return t
    }

    private func all(_ t: TestModel) throws -> AllCandidatesSheet {
        try #require(t.model.allCandidatesSheet(try ScoutingSetup.report(t.model), order: .leaguePoints, hidingOutsiders: false))
    }

    private func list(_ t: TestModel, _ list: CandidateList) throws -> CandidatesSheet {
        try #require(t.model.candidatesSheet(try ScoutingSetup.report(t.model), list: list))
    }

    // MARK: The All tab

    @Test func aShortListIsShownWhole() throws {
        let sheet = try all(try withTheSearch())
        let shown = sheet.shown(limit: 109)
        #expect(shown.rows == sheet.rows && shown.more == nil)
        #expect(sheet.shown(limit: 500).rows == sheet.rows)
        #expect(sheet.shown(limit: Int.max).more == nil)
    }

    @Test func aLongListShowsItsFirstRowsAndSaysHowManyAreLeft() throws {
        let sheet = try all(try withTheSearch())
        let shown = sheet.shown(limit: 50)
        #expect(shown.rows == Array(sheet.rows.prefix(50)))
        #expect(shown.more == ScoutingMore(line: "59 more players are not shown yet.", moreButton: "Show 50 more",
                                           allButton: "Show all"))
    }

    /// With no more left than a step shows, one button shows them and "Show all" would only say the same.
    @Test func theLastStepIsOneButton() throws {
        let sheet = try all(try withTheSearch())
        #expect(sheet.shown(limit: 100).rows.count == 100)
        #expect(sheet.shown(limit: 100).more == ScoutingMore(line: "9 more players are not shown yet.",
                                                             moreButton: "Show 9 more", allButton: nil))
        #expect(sheet.shown(limit: 108).more == ScoutingMore(line: "1 more player is not shown yet.",
                                                             moreButton: "Show 1 more", allButton: nil))
        #expect(sheet.shown(limit: 59).more?.moreButton == "Show 50 more")
        #expect(sheet.shown(limit: 59).more?.allButton == nil)
    }

    // MARK: A list in position groups

    /// A list of the search with more than one group and a first group of more than two players.
    private func grouped(_ t: TestModel) throws -> CandidatesSheet {
        try #require(try CandidateList.allCases.map { try list(t, $0) }
            .first { $0.groups.count >= 3 && $0.groups[0].rows.count >= 3 })
    }

    @Test func everyGroupIsShownWholeUnderTheLimit() throws {
        let sheet = try grouped(try withTheSearch())
        let total = sheet.groups.map(\.rows.count).reduce(0, +)
        let shown = sheet.shown(limit: total) { _ in true }
        #expect(shown.groups.map(\.group) == sheet.groups)
        #expect(shown.groups.allSatisfy { $0.isOpen && $0.rows == $0.group.rows })
        #expect(shown.more == nil)
    }

    /// The list is cut where the limit falls: the group it falls in shows its first rows, and the groups after it
    /// wait, headings and all.
    @Test func theListIsCutWhereTheLimitFalls() throws {
        let sheet = try grouped(try withTheSearch())
        let first = sheet.groups[0].rows.count
        let total = sheet.groups.map(\.rows.count).reduce(0, +)
        let within = sheet.shown(limit: first - 1) { _ in true }
        #expect(within.groups.count == 1)
        #expect(within.groups[0].rows == Array(sheet.groups[0].rows.prefix(first - 1)))
        #expect(within.more?.line == "\(total - first + 1) more players are not shown yet.")
        // Falling at a group's end, the next group waits whole.
        let atTheEnd = sheet.shown(limit: first) { _ in true }
        #expect(atTheEnd.groups.count == 1 && atTheEnd.groups[0].rows == sheet.groups[0].rows)
        #expect(atTheEnd.more != nil)
        // One row into the second group.
        let into = sheet.shown(limit: first + 1) { _ in true }
        #expect(into.groups.count == 2 && into.groups[1].rows == Array(sheet.groups[1].rows.prefix(1)))
    }

    /// A closed group builds no row, so it counts for nothing: its heading shows, and the limit is spent on the open
    /// groups after it.
    @Test func aClosedGroupCountsForNothing() throws {
        let sheet = try grouped(try withTheSearch())
        let firstID = sheet.groups[0].id
        let second = sheet.groups[1].rows.count
        let shown = sheet.shown(limit: second) { $0 != firstID }
        #expect(shown.groups.count >= 2)
        #expect(!shown.groups[0].isOpen && shown.groups[0].rows.isEmpty && shown.groups[0].group == sheet.groups[0])
        #expect(shown.groups[1].isOpen && shown.groups[1].rows == sheet.groups[1].rows)
        let open = sheet.groups.dropFirst().map(\.rows.count).reduce(0, +)
        #expect(shown.more?.line == (open - second == 1 ? "1 more player is not shown yet."
                                                        : "\(open - second) more players are not shown yet."))
    }

    @Test func withEveryGroupClosedEveryHeadingShowsAndNothingWaits() throws {
        let sheet = try grouped(try withTheSearch())
        let shown = sheet.shown(limit: 1) { _ in false }
        #expect(shown.groups.map(\.group) == sheet.groups)
        #expect(shown.groups.allSatisfy { !$0.isOpen && $0.rows.isEmpty })
        #expect(shown.more == nil)
    }

    /// The closed groups after the last open one cost nothing, so their headings show.
    @Test func closedGroupsAfterTheLastOpenOneShow() throws {
        let sheet = try grouped(try withTheSearch())
        let firstID = sheet.groups[0].id
        let shown = sheet.shown(limit: sheet.groups[0].rows.count) { $0 == firstID }
        #expect(shown.groups.map(\.group) == sheet.groups && shown.more == nil)
    }

    // MARK: How many rows the owner has asked for

    @Test func aListStartsAtFiftyRowsAndGrowsByFifty() {
        let navigation = Navigation()
        #expect(ScoutingPresentation.rowsShownAtFirst == 50)
        #expect(navigation.scoutingLimit(on: nil) == 50 && navigation.scoutingLimit(on: .others) == 50)
        navigation.showMoreScoutingRows(on: .others)
        #expect(navigation.scoutingLimit(on: .others) == 100)
        navigation.showMoreScoutingRows(on: .others)
        #expect(navigation.scoutingLimit(on: .others) == 150)
        // Each list has its own count; the All tab is the list with no name.
        #expect(navigation.scoutingLimit(on: nil) == 50 && navigation.scoutingLimit(on: .firstEleven) == 50)
        navigation.showMoreScoutingRows(on: nil)
        #expect(navigation.scoutingLimit(on: nil) == 100)
    }

    @Test func showAllShowsEveryRowAndANewPasteStartsAgain() {
        let navigation = Navigation()
        navigation.showAllScoutingRows(on: nil)
        navigation.showMoreScoutingRows(on: .others)
        #expect(navigation.scoutingLimit(on: nil) == Int.max)
        // More after all is still all.
        navigation.showMoreScoutingRows(on: nil)
        #expect(navigation.scoutingLimit(on: nil) == Int.max)
        navigation.resetScoutingLimits()
        #expect(navigation.scoutingLimit(on: nil) == 50 && navigation.scoutingLimit(on: .others) == 50)
    }
}
