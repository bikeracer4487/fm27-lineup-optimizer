import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// A club with no tab open in FMRTE is opened by its id, read and closed again; one already open is left open
/// (docs/superpowers/specs/2027-01-01-fm27-open-clubs-in-fmrte-design.md).
@Suite struct OpenClubsFetcherTests {
    private let root = Captures.repositoryRoot

    /// The club's own tab and the league's, with "Opponent A" open, and clubs 11 ("Opponent B") and 12 ("Opponent C")
    /// that FMRTE can open by id.
    private func fmrte(open: [String] = ["Opponent A"]) throws -> ScriptedFMRTE {
        let sample = try ScriptedFMRTE.sampleTabs(repositoryRoot: root)
        let tabs = Array(sample.prefix(2)) + (try open.map { try ScriptedFMRTE.opponentTab($0, repositoryRoot: root) })
        let fmrte = ScriptedFMRTE(tabs: tabs, selected: 1)
        fmrte.clubsByID = [11: try ScriptedFMRTE.opponentTab("Opponent B", repositoryRoot: root),
                           12: try ScriptedFMRTE.opponentTab("Opponent C", repositoryRoot: root)]
        return fmrte
    }

    private func fetch(_ clubs: [OpponentToFetch], from fmrte: ScriptedFMRTE,
                       sourceLocation: SourceLocation = #_sourceLocation) throws -> OpponentCopies {
        guard case .fetched(let copies) = RefreshFetcher.fetchOpponents(clubs, from: fmrte, progress: { _, _ in }) else {
            Issue.record("expected copies", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return copies
    }

    private let a = OpponentToFetch(club: "Opponent A", date: nil, clubID: 10)
    private let b = OpponentToFetch(club: "Opponent B", date: nil, clubID: 11)
    private let c = OpponentToFetch(club: "Opponent C", date: nil, clubID: 12)

    @Test func aClubNotOpenIsOpenedReadAndClosed() throws {
        let fmrte = try fmrte()
        let before = fmrte.tabs()
        let copies = try fetch([b], from: fmrte)
        #expect(copies.texts["Opponent B"] == fmrte.clubsByID[11]?.squads[0].copy)
        #expect(copies.failures.isEmpty && copies.warnings.isEmpty)
        #expect(fmrte.opened == [11] && fmrte.closed == ["Opponent B"])
        // FMRTE is as it was: the same tabs, and the one that was showing.
        #expect(fmrte.tabs() == before && fmrte.selected == 1)
    }

    @Test func aClubAlreadyOpenIsLeftOpen() throws {
        let fmrte = try fmrte()
        let before = fmrte.tabs()
        let copies = try fetch([a], from: fmrte)
        #expect(copies.texts["Opponent A"] != nil)
        #expect(fmrte.opened.isEmpty && fmrte.closed.isEmpty)
        #expect(fmrte.tabs() == before)
    }

    @Test func eachClubIsOpenedAndClosedInTurn() throws {
        let fmrte = try fmrte()
        let before = fmrte.tabs()
        let copies = try fetch([a, b, c], from: fmrte)
        #expect(Set(copies.texts.keys) == ["Opponent A", "Opponent B", "Opponent C"])
        #expect(fmrte.opened == [11, 12] && fmrte.closed == ["Opponent B", "Opponent C"])
        // Never more than one tab open beyond those there at the start.
        #expect(fmrte.mostTabsOpen == before.count + 1)
        #expect(fmrte.tabs() == before && fmrte.selected == 1)
    }

    @Test func aClubThatWillNotOpenFailsAloneAndTheRestGoOn() throws {
        let fmrte = try fmrte()
        fmrte.clubsThatWillNotOpen = [11]
        let copies = try fetch([b, c], from: fmrte)
        #expect(copies.failures["Opponent B"] == RefreshText.clubNotOpened("Opponent B"))
        #expect(copies.failures["Opponent B"]
                == "Opponent B could not be opened in FMRTE. Open the club's tab there, then fetch again.")
        #expect(copies.texts["Opponent C"] != nil)
        #expect(fmrte.closed == ["Opponent C"])
    }

    @Test func aReadThatFailsStillClosesTheTab() throws {
        let fmrte = try fmrte()
        let before = fmrte.tabs()
        fmrte.copyNeverArrives = ["Opponent B"]
        let copies = try fetch([b], from: fmrte)
        #expect(copies.texts["Opponent B"] == nil && copies.failures["Opponent B"] != nil)
        #expect(fmrte.opened == [11] && fmrte.closed == ["Opponent B"])
        #expect(fmrte.tabs() == before)
    }

    @Test func aTabThatWillNotCloseKeepsTheCopyWithAWarning() throws {
        let fmrte = try fmrte()
        fmrte.tabsThatWillNotClose = ["Opponent B"]
        let copies = try fetch([b], from: fmrte)
        #expect(copies.texts["Opponent B"] != nil)
        #expect(copies.warnings["Opponent B"] == RefreshText.tabNotClosed("Opponent B"))
        #expect(copies.warnings["Opponent B"] == "Opponent B's tab in FMRTE could not be closed: close it there.")
        #expect(fmrte.tabs().contains("Opponent B"))
    }

    @Test func withNoIdAClubNotOpenIsNotOpened() throws {
        let fmrte = try fmrte()
        let copies = try fetch([OpponentToFetch(club: "Opponent B", date: nil)], from: fmrte)
        #expect(copies.failures["Opponent B"] == RefreshText.noLoanClubTab("Opponent B"))
        #expect(fmrte.opened.isEmpty)
    }

    @Test func anIdFMRTEDoesNotKnowOpensNothing() throws {
        let fmrte = try fmrte()
        let copies = try fetch([OpponentToFetch(club: "Nowhere", date: nil, clubID: 99)], from: fmrte)
        #expect(copies.failures["Nowhere"] == RefreshText.clubNotOpened("Nowhere"))
        #expect(fmrte.opened.isEmpty && fmrte.closed.isEmpty)
    }

    @Test func noFMRTEOpensAndClosesNothing() {
        #expect(NoFMRTE().openClub(id: 1) == nil)
        #expect(!NoFMRTE().closeTab(at: 0))
    }

    // MARK: - The review's findings of 1 January 2027

    /// The tab FMRTE opens may carry a name a tab of the owner's already has: the one opened is closed, by which of
    /// the two it is, and his is left.
    @Test func anOpenedTabThatSharesANameIsTheOneClosed() throws {
        let fmrte = try fmrte()
        fmrte.clubsByID[11] = try ScriptedFMRTE.opponentTab("Opponent A", repositoryRoot: root)
        let before = fmrte.tabs()
        let copies = try fetch([b], from: fmrte)
        #expect(copies.texts["Opponent B"] != nil)
        #expect(fmrte.closedIndices == [3])
        #expect(fmrte.tabs() == before)
    }

    /// A tab of the owner's closes while the club is read, so every index after it moves: the tab opened is still the
    /// one closed.
    @Test func theOpenedTabIsClosedThoughTheIndicesMoved() throws {
        let fmrte = try fmrte()
        let league = fmrte.tabs()[1]
        fmrte.closeTab = (named: league, afterCopies: 1)
        let copies = try fetch([b], from: fmrte)
        #expect(copies.texts["Opponent B"] != nil && copies.warnings.isEmpty)
        #expect(fmrte.closed == ["Opponent B"] && fmrte.closedIndices == [2])
        #expect(fmrte.tabs() == [SampleData.clubName, "Opponent A"])
    }

    /// The owner closes the opened tab himself before the run does: it is gone, which is what was wanted.
    @Test func aTabAlreadyGoneIsNotSaidToBeStuck() throws {
        let fmrte = try fmrte()
        fmrte.closeTab = (named: "Opponent B", afterCopies: 1)
        let copies = try fetch([b], from: fmrte)
        #expect(copies.texts["Opponent B"] != nil && copies.warnings.isEmpty)
        #expect(fmrte.closed.isEmpty)
    }

    @Test func aReadThatFailsWithATabThatWillNotCloseSaysBoth() throws {
        let fmrte = try fmrte()
        fmrte.copyNeverArrives = ["Opponent B"]
        fmrte.tabsThatWillNotClose = ["Opponent B"]
        let copies = try fetch([b], from: fmrte)
        let failure = try #require(copies.failures["Opponent B"])
        #expect(failure.hasSuffix(" " + RefreshText.tabNotClosed("Opponent B")))
        #expect(failure.count > RefreshText.tabNotClosed("Opponent B").count + 1)
    }

    @Test func aCountWarningAndATabNotClosedAreBothSaid() throws {
        let fmrte = try fmrte()
        fmrte.playerCountsShown = ["Opponent B": [99]]
        fmrte.tabsThatWillNotClose = ["Opponent B"]
        let warning = try #require(try fetch([b], from: fmrte).warnings["Opponent B"])
        #expect(warning.hasSuffix(" " + RefreshText.tabNotClosed("Opponent B")))
        #expect(warning.count > RefreshText.tabNotClosed("Opponent B").count + 1)
    }

    /// FMRTE stops opening clubs (an update moved its search, say): after three in a row the clubs left with no tab
    /// are not tried, so a run of 150 does not wait on each; one with a tab open is still read.
    @Test func afterThreeClubsInARowThatWillNotOpenTheRestAreNotTried() throws {
        let fmrte = try fmrte()
        for id in 21...25 { fmrte.clubsByID[id] = try ScriptedFMRTE.opponentTab("Club \(id)", repositoryRoot: root) }
        fmrte.clubsThatWillNotOpen = [21, 22, 23, 24, 25]
        let clubs = (21...25).map { (id: Int) in OpponentToFetch(club: "Club \(id)", date: nil, clubID: id) } + [a]
        let copies = try fetch(clubs, from: fmrte)
        #expect(fmrte.openAttempts == [21, 22, 23])
        for id in 21...23 { #expect(copies.failures["Club \(id)"] == RefreshText.clubNotOpened("Club \(id)")) }
        let stopped = "FMRTE did not open 3 clubs in a row, so the clubs left with no tab open were not tried. "
            + "Open their tabs in FMRTE, or fetch again."
        #expect(RefreshText.openingStopped(after: 3) == stopped)
        #expect(copies.failures["Club 24"] == stopped && copies.failures["Club 25"] == stopped)
        #expect(copies.texts["Opponent A"] != nil)
    }

    /// Two that will not open, then one that does: the count starts again, and nothing is stopped.
    @Test func aClubThatOpensStartsTheCountAgain() throws {
        let fmrte = try fmrte()
        for id in 21...24 { fmrte.clubsByID[id] = try ScriptedFMRTE.opponentTab("Club \(id)", repositoryRoot: root) }
        fmrte.clubsThatWillNotOpen = [21, 22, 23, 24]
        let clubs = [21, 22].map { (id: Int) in OpponentToFetch(club: "Club \(id)", date: nil, clubID: id) } + [b]
            + [23, 24].map { (id: Int) in OpponentToFetch(club: "Club \(id)", date: nil, clubID: id) }
        let copies = try fetch(clubs, from: fmrte)
        #expect(fmrte.openAttempts == [21, 22, 11, 23, 24])
        #expect(copies.texts["Opponent B"] != nil)
        #expect(copies.failures["Club 24"] == RefreshText.clubNotOpened("Club 24"))
    }

    /// Tabs that will not close would pile up, which is what closing them is for: after two, no more clubs are opened.
    @Test func afterTwoTabsThatWillNotCloseNoMoreAreOpened() throws {
        let fmrte = try fmrte()
        for id in 21...24 { fmrte.clubsByID[id] = try ScriptedFMRTE.opponentTab("Club \(id)", repositoryRoot: root) }
        fmrte.tabsThatWillNotClose = ["Club 21", "Club 22", "Club 23", "Club 24"]
        let clubs = (21...24).map { (id: Int) in OpponentToFetch(club: "Club \(id)", date: nil, clubID: id) } + [a]
        let copies = try fetch(clubs, from: fmrte)
        #expect(fmrte.openAttempts == [21, 22])
        #expect(copies.texts["Club 21"] != nil && copies.texts["Club 22"] != nil)
        let stopped = "2 tabs would not close in FMRTE, so the clubs left with no tab open were not tried: each would "
            + "leave another tab open. Close them there, then fetch again."
        #expect(RefreshText.closingStopped(after: 2) == stopped)
        #expect(copies.failures["Club 23"] == stopped && copies.failures["Club 24"] == stopped)
        #expect(copies.texts["Opponent A"] != nil)
    }

    // MARK: - Which tab FMRTE opened

    @Test func theTabOpenedIsTheOneWhoseRemovalGivesTheStripAsItWas() {
        // The new tab is the last, as FMRTE adds it.
        #expect(FMRTEText.openedTab(before: ["A", "B"], after: ["A", "B", "C"], showing: 2) == 2)
        // In the middle, were FMRTE to put it there.
        #expect(FMRTEText.openedTab(before: ["A", "B"], after: ["A", "C", "B"], showing: 1) == 1)
        // Two of one name side by side: either fits, and the one showing is taken; with neither showing, the later.
        #expect(FMRTEText.openedTab(before: ["A", "B"], after: ["A", "B", "B"], showing: 1) == 1)
        #expect(FMRTEText.openedTab(before: ["A", "B"], after: ["A", "B", "B"], showing: 0) == 2)
        #expect(FMRTEText.openedTab(before: ["A", "B"], after: ["A", "B", "B"], showing: nil) == 2)
        // The strip changed otherwise (a tab of the owner's went as one came): no tab is taken as the club's.
        #expect(FMRTEText.openedTab(before: ["A", "B"], after: ["A", "C"], showing: 1) == nil)
        #expect(FMRTEText.openedTab(before: ["A", "B"], after: ["A", "B"], showing: 1) == nil)
        #expect(FMRTEText.openedTab(before: ["A", "B"], after: ["B", "C", "D"], showing: 2) == nil)
    }
}
