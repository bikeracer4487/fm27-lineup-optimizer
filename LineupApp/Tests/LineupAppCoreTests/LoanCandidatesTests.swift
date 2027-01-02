import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Loan candidates tab's bids, read from the plugin's file, and the squads fetched from FMRTE for the clubs bidding.
@MainActor @Suite struct LoanCandidatesTests {
    private let names = ["Scott Pollock", "Josh Ashby"]

    /// The first team pasted and the club named, with a scripted FMRTE showing the club's tab, the league's and one for
    /// each club named, and `bids` in the plugin's file.
    private func model(_ bids: LoanBids?, open clubs: [String] = ["Luton", "Stevenage"]) throws -> (t: TestModel, fmrte: ScriptedFMRTE) {
        let root = Captures.repositoryRoot
        let fmrte = ScriptedFMRTE(tabs: Array(try ScriptedFMRTE.sampleTabs(repositoryRoot: root).prefix(2))
                                    + (try clubs.map { try ScriptedFMRTE.opponentTab($0, repositoryRoot: root) }), selected: 0)
        let t = try TestModel(fmrte: fmrte)
        try t.importFirstTeam()
        var settings = t.model.settings
        settings.clubName = SampleData.clubName
        t.model.update(settings)
        t.input.config = .data(try ScriptedFMRTE.sampleConfig(repositoryRoot: root))
        try put(bids, in: t, at: 100)
        return (t, fmrte)
    }

    private func put(_ bids: LoanBids?, in t: TestModel, at seconds: TimeInterval) throws {
        t.input.loanBids = try bids.map { (try SampleData.loanBidsFile($0), Date(timeIntervalSince1970: seconds)) }
    }

    private func club(_ id: Int, _ name: String, games: Int = 28, nation: String = "England", running: Bool = true) -> LoanBidClub {
        let today = TestModel.today
        return LoanBidClub(
            id: id, name: name,
            league: LoanBidLeague(id: 900, name: "Sky Bet League Two", nation: nation, reputation: 89, scheduled: running,
                                  ends: Day(iso: "2027-05-08")),
            leagueGamesPlayed: 16,
            inPossession: [LoanBidFormation(name: "4-4-2", share: 100, positions: SampleData.fourFourTwo)],
            fixtures: (0..<(running ? games : 0)).map {
                LoanBidFixture(date: today.adding(days: 1 + $0 * 6), competition: 900, name: "Sky Bet League Two", kind: .league)
            })
    }

    private func bids(_ pairs: [(player: Int, club: Int)], _ clubs: [LoanBidClub], day: Day = TestModel.today,
                      own: String = SampleData.clubName) -> LoanBids {
        LoanBids(gameDate: day, ownClub: own,
                 bids: pairs.map { LoanBid(player: $0.player, playerName: names[$0.player - 1], club: $0.club,
                                           length: "End of season", canPlayInCups: true) },
                 players: [], clubs: clubs)
    }

    private var two: LoanBids { bids([(1, 5), (2, 5), (1, 6)], [club(5, "Luton"), club(6, "Stevenage")]) }

    // MARK: Reading the file

    @Test func readingJudgesTheBids() throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        #expect(t.model.loanCandidatesProblem == nil)
        let report = try #require(t.model.loanCandidatesReport)
        #expect(report.players.map(\.name) == ["Josh Ashby", "Scott Pollock"])
        #expect(report.players.allSatisfy { $0.player != nil })
        #expect(t.reopened().loanCandidates == t.model.loanCandidates)
    }

    /// In July FMRTE shows no starts for the new season: staying is set against a bid at the starts he had in the
    /// club's confirmed lineups of the season just ended (1 January 2027).
    @Test func inJulyStayingCountsLastSeasonsConfirmedStarts() throws {
        let july = Day(iso: "2027-07-10")!
        let (t, _) = try model(bids([(1, 5)], [club(5, "Luton")], day: july))
        let pollock = try #require(t.model.players.first { $0.name == "Scott Pollock" })
        // Twenty lineups of 2026/27, a week apart from 15 August, every one started by him.
        t.model.history = (0..<20).map { n in
            ConfirmedRecord(lineup: ConfirmedLineup(fixture: FixtureID("s\(n)"), date: Day(iso: "2026-08-15")!.adding(days: 7 * n),
                                                    starters: [.D_L: pollock.id]),
                            names: [:], tacticName: "4-2-3-1")
        }
        let found = try t.model.judgeLoanCandidates(bids([(1, 5)], [club(5, "Luton")], day: july), englandOnly: []).get()
        let staying = try #require(found.players.first?.bids.first?.staying)
        #expect(staying.startsFromLastSeason)
        // His share of the matches he could play in, all 20, times the club's four a month over the five months they fall in.
        #expect(abs(staying.startsAMonth - 4) < 1e-9)
    }

    // MARK: What was expected of each bid (P62)

    @Test func aRatedBidsExpectationWaitsInTheLoansFile() async throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        // No squad is fetched yet, so no bid has a figure of its own.
        #expect(t.model.loans.waitingExpectations.isEmpty)
        await t.model.fetchAllLoanSquads()
        let report = try #require(t.model.loanCandidatesReport)
        let rated = LoanExpectations.rated(report, on: TestModel.today)
        #expect(!rated.isEmpty)
        #expect(t.model.loans.waitingExpectations == rated)
        #expect(t.reopened().loans.waitingExpectations == rated)
    }

    /// Reading the bids as the app comes to the front must not work the whole report out: on the owner's data that
    /// takes seconds (the review's finding of 1 January 2027). Expectations are kept when squads are fetched, and
    /// before the bids are replaced from a report already worked out.
    @Test func readingTheBidsDoesNotWorkTheReportOut() async throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        #expect(t.model.loanCandidatesCache == nil)
        await t.model.fetchAllLoanSquads()
        #expect(!t.model.loans.waitingExpectations.isEmpty)
        try put(bids([(2, 5)], [club(5, "Luton")]), in: t, at: 200)
        t.model.readLoanBidsIfNewer()
        #expect(t.model.loanCandidatesCache == nil)
    }

    /// A report the owner has looked at since the last fetch is kept from before the bids are replaced.
    @Test func aReportAlreadyWorkedOutIsKeptFromBeforeTheBidsAreReplaced() async throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        await t.model.fetchAllLoanSquads()
        t.model.loans.waitingExpectations = [:]
        let report = try #require(t.model.loanCandidatesReport)
        try put(bids([(2, 5)], [club(5, "Luton")]), in: t, at: 200)
        t.model.readLoanBids()
        #expect(t.model.loans.waitingExpectations == LoanExpectations.rated(report, on: TestModel.today))
    }

    @Test func theLoanTakesItsExpectationThoughTheBidsWereReadAgainFirst() async throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        await t.model.fetchAllLoanSquads()
        let pollock = try #require(t.model.players.first { $0.name == "Scott Pollock" })
        let waiting = try #require(t.model.loans.waitingExpectations[pollock.id]?.first { $0.club == "Luton" })
        // He accepts Luton; the bids are gathered again without him before the refresh that shows the loan.
        try put(bids([(2, 5)], [club(5, "Luton")]), in: t, at: 200)
        t.model.readLoanBids()
        #expect(t.model.loans.waitingExpectations[pollock.id]?.contains { $0.club == "Luton" } == true)
        let before = t.model.squad.book.current[.firstTeam] ?? []
        t.model.changePlayers(of: .firstTeam) { players in
            for index in players.indices where players[index].id == pollock.id { players[index].loanedTo = "Luton" }
        }
        t.model.recordLoans(of: .firstTeam, on: TestModel.today, previous: before, squadWasHeld: true)
        var kept = waiting
        kept.abilityAtStart = pollock.currentAbility
        let key = ClubSeason(club: "Luton", season: Season(containing: TestModel.today))
        #expect(t.model.loans.expectations[pollock.id] == [key: kept])
        #expect(t.model.loans.waitingExpectations[pollock.id] == nil)
        #expect(t.reopened().loans.expectations == t.model.loans.expectations)
    }

    @Test func aLoanNobodyRatedKeepsNothing() throws {
        let (t, _) = try model(nil)
        let pollock = try #require(t.model.players.first { $0.name == "Scott Pollock" })
        let before = t.model.squad.book.current[.firstTeam] ?? []
        t.model.changePlayers(of: .firstTeam) { players in
            for index in players.indices where players[index].id == pollock.id { players[index].loanedTo = "Luton" }
        }
        t.model.recordLoans(of: .firstTeam, on: TestModel.today, previous: before, squadWasHeld: true)
        #expect(t.model.loans.entries[pollock.id]?.loanClub == "Luton")
        #expect(t.model.loans.expectations.isEmpty && t.model.loans.waitingExpectations.isEmpty)
    }

    @Test func readingKeepsSquadsStillBidding() async throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        await t.model.fetchAllLoanSquads()
        #expect(Set(t.model.loanCandidates.squads.keys) == [5, 6])
        try put(bids([(1, 6)], [club(6, "Stevenage")]), in: t, at: 200)
        t.model.readLoanBids()
        #expect(Set(t.model.loanCandidates.squads.keys) == [6])
        #expect(t.model.loanCandidates.bids?.bids.count == 1)
    }

    @Test func anotherClubsFileIsRefused() throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        let held = t.model.loanCandidates
        try put(bids([(1, 5)], [club(5, "Luton")], own: "Reading"), in: t, at: 200)
        t.model.readLoanBids()
        #expect(t.model.loanCandidates == held)
        #expect(t.model.loanCandidatesProblem == AdvisorText.loanBidsOtherClub("Reading", own: SampleData.clubName))
        try put(two, in: t, at: 300)
        t.model.readLoanBids()
        #expect(t.model.loanCandidatesProblem == nil)
    }

    @Test func anUnreadableFileKeepsWhatWasHeld() throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        let held = t.model.loanCandidates
        t.input.loanBids = (Data("{".utf8), Date(timeIntervalSince1970: 200))
        t.model.readLoanBids()
        #expect(t.model.loanCandidates == held)
        #expect(t.model.loanCandidatesProblem != nil)
    }

    @Test func noFile() throws {
        let (t, _) = try model(nil)
        // Coming to the front says nothing; the button does.
        t.model.readLoanBidsIfNewer()
        #expect(t.model.loanCandidatesProblem == nil)
        t.model.readLoanBids()
        #expect(t.model.loanCandidatesProblem == "Press Gather bids on Transfer Activity in the game first.")
        #expect(t.model.loanCandidatesReport == nil)
    }

    @Test func onlyANewerFileIsRead() throws {
        let (t, _) = try model(two)
        t.model.readLoanBidsIfNewer()
        let held = t.model.loanCandidates
        #expect(held.bids == two)
        try put(bids([(1, 6)], [club(6, "Stevenage")]), in: t, at: 100)
        t.model.readLoanBidsIfNewer()
        #expect(t.model.loanCandidates == held)
        try put(bids([(1, 6)], [club(6, "Stevenage")]), in: t, at: 101)
        t.model.readLoanBidsIfNewer()
        #expect(t.model.loanCandidates.bids?.bids.count == 1)
    }

    // MARK: Fetching

    @Test func fetchAllAsksEachClubOnce() async throws {
        // Both players at Luton; Espinho's league is not running, so it suits nobody. (Until 1 January 2027 it was a
        // club with two games left, ruled out as growing him less than staying: within a point of staying, that is
        // now about level, and fetched.)
        let (t, fmrte) = try model(bids([(1, 5), (2, 5), (1, 6), (1, 7)],
                                        [club(5, "Luton"), club(6, "Stevenage"), club(7, "Espinho", running: false)]),
                                   open: ["Luton", "Stevenage", "Espinho"])
        t.model.readLoanBids()
        #expect(t.model.loanClubsLeftToFetch == [5, 6])
        await t.model.fetchLoanSquad(club: 6)
        #expect(fmrte.totalCopies == 1)
        #expect(t.model.loanClubsLeftToFetch == [5])
        await t.model.fetchAllLoanSquads()
        #expect(fmrte.totalCopies == 2)
        #expect(Set(t.model.loanCandidates.squads.keys) == [5, 6])
        #expect(t.model.loanClubsLeftToFetch.isEmpty)
        #expect(t.model.lastRefresh?.heading == "Loan clubs fetched from FMRTE, dated Fri 13 Nov")
        #expect(t.model.lastRefresh?.fetched == ["Luton: \(t.model.loanCandidates.squads[5]!.players.count) players"])
        #expect(!t.model.isRefreshing && fmrte.clipboardRestored)
        // Nothing left: nothing copied. One ruled out can still be fetched by its own button.
        await t.model.fetchAllLoanSquads()
        #expect(fmrte.totalCopies == 2)
        await t.model.fetchLoanSquad(club: 7)
        #expect(t.model.loanCandidates.squads[7] != nil)
        #expect(t.model.loanCandidatesReport?.players.last?.bids.contains { $0.startsAMonth != nil } == true)
    }

    @Test func aSquadFetchedOnAnEarlierDayIsFetchedAgain() async throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        await t.model.fetchAllLoanSquads()
        var later = two
        later.gameDate = TestModel.today.adding(days: 3)
        try put(later, in: t, at: 200)
        t.model.readLoanBids()
        // The squads are kept and still judged, and the later day's are wanted.
        #expect(t.model.loanCandidatesReport?.players.last?.bids.first?.share != nil)
        #expect(t.model.loanClubsLeftToFetch == [5, 6])
        await t.model.fetchLoanSquad(club: 5)
        #expect(t.model.loanCandidates.squads[5]?.day == later.gameDate)
    }

    /// FMRTE's search does not find Luton by its id, and it has no tab: the rest are still read.
    @Test func oneClubMissingLeavesTheRest() async throws {
        let (t, fmrte) = try model(two, open: ["Stevenage"])
        t.model.readLoanBids()
        await t.model.fetchAllLoanSquads()
        #expect(Set(t.model.loanCandidates.squads.keys) == [6])
        #expect(t.model.lastRefresh?.notFetched
                == ["Luton could not be opened in FMRTE. Open the club's tab there, then fetch again."])
        #expect(fmrte.opened.isEmpty && fmrte.closed.isEmpty)
    }

    /// The owner's request of 1 January 2027: a club with no tab open is opened by its id, read and closed again, and
    /// one already open is left open.
    @Test func fetchAllOpensTheClubsNotOpenAndClosesThem() async throws {
        let (t, fmrte) = try model(two, open: ["Stevenage"])
        fmrte.clubsByID = [5: try ScriptedFMRTE.opponentTab("Luton", repositoryRoot: Captures.repositoryRoot)]
        let before = fmrte.tabs()
        t.model.readLoanBids()
        await t.model.fetchAllLoanSquads()
        #expect(Set(t.model.loanCandidates.squads.keys) == [5, 6])
        #expect(t.model.lastRefresh?.notFetched == [])
        #expect(fmrte.opened == [5] && fmrte.closed == ["Luton"])
        #expect(fmrte.tabs() == before && fmrte.selected == 0)
    }

    /// The tab opened holds rows that do not read as the club's (here the owner's own squad), and will not close: the
    /// squad is not kept, and the tab left open in FMRTE is still said.
    @Test func aTabLeftOpenIsSaidThoughItsCopyWasNotKept() async throws {
        let (t, fmrte) = try model(two, open: ["Stevenage"])
        var own = try ScriptedFMRTE.sampleTabs(repositoryRoot: Captures.repositoryRoot)[0]
        own.name = "Luton"
        fmrte.clubsByID = [5: own]
        fmrte.tabsThatWillNotClose = ["Luton"]
        t.model.readLoanBids()
        await t.model.fetchAllLoanSquads()
        #expect(Set(t.model.loanCandidates.squads.keys) == [6])
        #expect(t.model.lastRefresh?.warnings.contains("Luton's tab in FMRTE could not be closed: close it there.") == true)
    }

    @Test func oneClubsFetchOpensItToo() async throws {
        let (t, fmrte) = try model(two, open: [])
        let root = Captures.repositoryRoot
        fmrte.clubsByID = [5: try ScriptedFMRTE.opponentTab("Luton", repositoryRoot: root),
                           6: try ScriptedFMRTE.opponentTab("Stevenage", repositoryRoot: root)]
        t.model.readLoanBids()
        await t.model.fetchLoanSquad(club: 6)
        #expect(Set(t.model.loanCandidates.squads.keys) == [6])
        #expect(fmrte.opened == [6] && fmrte.closed == ["Stevenage"])
    }

    @Test func windowLostHalfway() async throws {
        let (t, fmrte) = try model(two)
        t.model.readLoanBids()
        fmrte.windowGoesAfterCopies = 1
        await t.model.fetchAllLoanSquads()
        #expect(Set(t.model.loanCandidates.squads.keys) == [5])
        #expect(t.model.lastRefresh?.notFetched.count == 1)
        #expect(t.reopened().loanCandidates == t.model.loanCandidates)
    }

    @Test func fetchChangesNoFixture() async throws {
        let (t, _) = try model(two)
        t.model.addFixture(date: TestModel.today.adding(days: 1), opponent: "Luton", importance: .medium)
        t.model.readLoanBids()
        let (fixtures, planned) = (t.model.fixtures, t.model.timesPlanned)
        await t.model.fetchAllLoanSquads()
        #expect(t.model.fixtures == fixtures)
        #expect(t.model.timesPlanned == planned)
    }

    @Test func twoClubsOfOneName() async throws {
        let (t, fmrte) = try model(bids([(1, 5), (1, 6), (1, 7)],
                                        [club(5, "Luton"), club(6, "Stevenage"), club(7, "Stevenage", nation: "Wales")]))
        t.model.readLoanBids()
        await t.model.fetchAllLoanSquads()
        #expect(Set(t.model.loanCandidates.squads.keys) == [5])
        #expect(fmrte.totalCopies == 1)
        #expect(t.model.lastRefresh?.notFetched == [AdvisorText.loanClubsOfOneName("Stevenage", nations: ["England", "Wales"])])
    }

    @Test func aRefreshOfTheSquadJudgesTheBidsAgain() throws {
        let (t, _) = try model(two)
        t.model.readLoanBids()
        #expect(t.model.loanCandidatesReport?.players.first?.player?.currentAbility != 1)
        SampleData.edit(t.model) { if $0.name == "Josh Ashby" { $0.currentAbility = 1 } }
        #expect(t.model.loanCandidatesReport?.players.first?.player?.currentAbility == 1)
    }
}
