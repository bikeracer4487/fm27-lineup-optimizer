import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Loan candidates tab as it is shown, on the sample's 153 bids.
@MainActor @Suite struct LoanCandidatesPresentationTests {
    private func sample(_ state: SampleData.LoanCandidatesSample = .bids) throws -> (model: AppModel, sheet: LoanCandidatesSheet) {
        let model = try SampleData.modelWithLoanCandidates(state, repositoryRoot: Captures.repositoryRoot)
        return (model, LoanCandidatesPresentation.sheet(model: model))
    }

    @Test func fetchAllSaysHowManyAndHowLong() {
        #expect(LoanCandidatesPresentation.fetchAllTitle(clubs: 64) == "Fetch all (64 clubs, about 10 minutes)")
        #expect(LoanCandidatesPresentation.fetchAllTitle(clubs: 3) == "Fetch all (3 clubs, about 1 minute)")
        #expect(LoanCandidatesPresentation.fetchAllTitle(clubs: 1) == "Fetch all (1 club, about 1 minute)")
        #expect(LoanCandidatesPresentation.fetchAllTitle(clubs: 0) == nil)
    }

    @Test func theSheetSaysWhatWasGathered() throws {
        let (model, sheet) = try sample()
        #expect(sheet.gathered == "Gathered 13 Nov 2026: 153 bids, 121 clubs")
        #expect(sheet.datedLine == nil && sheet.problem == nil && sheet.hint == nil)
        #expect(sheet.players.count == 20)
        #expect(sheet.players.reduce(0) { $0 + $1.rows.count + $1.unsuitable.count } == 153)
        #expect(sheet.fetchAllTitle == LoanCandidatesPresentation.fetchAllTitle(clubs: model.loanClubsLeftToFetch.count))
        #expect(!model.loanClubsLeftToFetch.isEmpty)
    }

    @Test func bestFirst() throws {
        let (model, sheet) = try sample()
        let first = sheet.players[0]
        let taken = first.rows.filter(\.isRecommended)
        #expect(!taken.isEmpty && Array(first.rows.prefix(taken.count)) == taken)
        let staying = try #require(model.loanCandidatesReport?.players[0].bids[0].staying?.ability)
        #expect(first.best.hasPrefix("Accept: \(taken[0].name) \(taken[0].growth)") && first.hasBest)
        #expect(first.best.hasSuffix(". Staying: \(AdvisorText.loanGrowthFigure(staying)).") && taken.allSatisfy { first.best.contains($0.name) })
        #expect(first.rows.map(\.club) == model.loanCandidatesReport?.players[0].bids.filter { $0.unsuitable == nil }.map(\.club.id))
        #expect(first.facts?.hasSuffix("CA \(model.loanCandidatesReport!.players[0].player!.currentAbility)") == true)
    }

    @Test func unsuitableAreFolded() throws {
        let first = try sample().sheet.players[0]
        #expect(first.unsuitableTitle == "Not suitable (\(first.unsuitable.count))")
        #expect(first.unsuitable.allSatisfy { $0.reason != nil })
        #expect(first.unsuitable.contains { $0.reason == AdvisorText.loanUnsuitable(.leagueNotRunning) && $0.games == "–" })
        #expect(first.rows.filter(\.isRecommended).allSatisfy { $0.reason == nil })
    }

    @Test func aClubTheGameGivesNoLeagueShowsWhatIsAssumed() throws {
        let sheet = try sample().sheet
        let row = try #require((sheet.players[0].rows + sheet.players[0].unsuitable).first { $0.club == 1120 })
        #expect(row.league == "Below Enterprise North/South" && row.games == "assumed" && row.starts != "–")
        #expect(row.detail.contains { $0.hasPrefix("The game gives no matches for its league. ") })
        let abroad = try #require(sheet.players[1].unsuitable.first { $0.club == 1101 })
        #expect(abroad.league == "–" && abroad.games == "–" && abroad.reason == AdvisorText.loanUnsuitable(.noRecordAbroad))
    }

    @Test func clubsOutsideEnglandAreFlaggedForThoseKeptThere() throws {
        let (model, sheet) = try sample()
        let first = sheet.players[0], bids = try #require(model.loanCandidatesReport?.players[0].bids)
        for row in first.rows + first.unsuitable {
            let club = bids.first { $0.club.id == row.club }?.club, nation = club?.league?.nation ?? club?.nation
            #expect(row.caution == (nation == "England" ? nil : AdvisorText.loanNotInEngland))
        }
        #expect(first.rows.contains { $0.caution != nil } && first.rows.contains { $0.caution == nil })
        #expect(sheet.players.dropFirst().flatMap { $0.rows + $0.unsuitable }.allSatisfy { $0.caution?.contains("England") != true })
    }

    @Test func aClubWithNoPlaceForHimInItsMainFormationIsFlagged() throws {
        let sheet = try sample().sheet, winger = sheet.players[2]
        let words = "No place for him in 4-4-2 Diamond Narrow, the formation it starts in most (16 of 16 games)."
        let flagged = (winger.rows + winger.unsuitable).filter { $0.caution != nil }
        #expect(Set(flagged.map(\.club)) == [1022, 1042] && flagged.allSatisfy { $0.caution == words })
        // Said before the squad is fetched, and once it is, he is given no starts.
        #expect(flagged.first { $0.club == 1042 }?.squad == "–")
        #expect(flagged.first { $0.club == 1022 }?.starts == "0.0")
    }

    @Test func notFetchedIsSaid() throws {
        let sheet = try sample().sheet
        let rows = sheet.players.flatMap(\.rows)
        let notFetched = rows.filter { $0.squad == "–" }
        #expect(!notFetched.isEmpty && notFetched.allSatisfy { $0.starts == "not fetched" && $0.growth == "–" })
        #expect(rows.filter { $0.squad == "13 Nov" }.allSatisfy { Double($0.starts) != nil && Double($0.growth) != nil })
        #expect(sheet.players.contains { $0.best == AdvisorText.loanBest(.nothingFetched, clubs: [], staying: nil) })
    }

    /// A club within a point of staying says so on its row, in the engine's words, and the player's line marks it
    /// (the owner's choice of 1 January 2027); a player of 17 in a youth squad has his birthday's line under staying.
    @Test func aClubAboutLevelWithStayingSaysSo() throws {
        let (model, sheet) = try sample()
        let report = try #require(model.loanCandidatesReport)
        var level = 0, young = 0, marked = 0
        for (player, section) in zip(report.players, sheet.players) {
            for bid in player.bids {
                let row = try #require((section.rows + section.unsuitable).first { $0.club == bid.club.id })
                if let found = bid.level {
                    level += 1
                    #expect(bid.unsuitable == nil)
                    if bid.keptFor.isEmpty, bid.problem == nil { #expect(row.reason == AdvisorText.loanLevel(found)) }
                    #expect(row.detail.contains(AdvisorText.loanLevel(found)))
                } else {
                    #expect(row.reason?.contains("level with staying") != true)
                }
                if let note = bid.staying?.young, let squad = player.player?.squad {
                    young += 1
                    let line = AdvisorText.loanYoungAtHome(note, squad: squad)
                    let staying = try #require(row.detail.firstIndex { $0.hasPrefix("Staying with you: ") })
                    #expect(row.detail[staying + 1] == line)
                }
            }
            let accepted = player.bids.filter { $0.unsuitable == nil && $0.isRecommended }
            if !accepted.isEmpty, accepted.allSatisfy({ $0.level != nil }) {
                marked += 1
                #expect(section.best.hasPrefix("About level with staying"))
            } else if accepted.contains(where: { $0.level != nil }) {
                marked += 1
                #expect(section.best.contains("(about level with staying)"))
            } else {
                #expect(!section.best.contains("level with staying"))
            }
        }
        #expect(level > 0, "the sample holds no club within a point of staying")
        #expect(young > 0, "the sample holds no player of 17 in a youth squad")
        #expect(marked > 0, "the sample holds no player with a level club among those to accept")
    }

    @Test func detailShowsFormationsRivalsAndGames() throws {
        let detail = try #require(sample().sheet.players[0].rows.first { $0.club == 1000 }).detail
        #expect(detail.contains { $0.hasPrefix("4-2-3-1 DM AM Wide, started in 12 of 16 games, in possession: ") })
        #expect(detail.contains { $0.hasPrefix("4-4-2, started in 16 of 16 games, out of possession: ") })
        #expect(detail.contains { $0.hasPrefix("Likely growth: about ") })
        #expect(detail.contains { $0.hasPrefix("Staying with you: about ") })
        #expect(detail.contains { $0.hasPrefix("At ") && $0.contains("starts)") })
        #expect(detail.contains { $0.hasPrefix("Games counted: ") })
        // He has played in the cup already.
        #expect(detail.contains(AdvisorText.loanCupNotCounted(.cupTied("FA Cup"))))
        #expect(detail.last == "End of season, to 30 Jun 2027. Playing time promised: Regular Starter. Fee: $4K p/m. Pays 100% of his wages.")
    }

    @Test func aClubKeptForAnotherIsSaidAtTheTopAndOnItsRow() throws {
        let (model, sheet) = try sample()
        let report = try #require(model.loanCandidatesReport)
        #expect(sheet.leftOut.count == report.leftOut.count && !sheet.leftOut.isEmpty)
        for one in report.leftOut {
            let section = try #require(sheet.players.first { $0.name == one.player })
            let row = try #require((section.rows + section.unsuitable).first { $0.club == one.club })
            #expect(!row.isRecommended && row.reason?.contains(one.others[0].name) == true)
        }
    }

    @Test func noClubIsNamedForTwoOfAPosition() throws {
        let model = try sample().model
        let report = try #require(model.loanCandidatesReport), bar = model.planParameters.outOfPositionBelow.value
        for one in report.players {
            for other in report.players where other.id != one.id && !Set(one.best.clubs).isDisjoint(with: other.best.clubs) {
                #expect(Position.allCases.allSatisfy { (one.player?.familiarity[$0] ?? 0) < bar || (other.player?.familiarity[$0] ?? 0) < bar })
            }
        }
    }

    @Test func theDatesAreComparedWhenTheyDiffer() throws {
        let model = try sample().model
        var settings = model.settings
        settings.currentDate = settings.currentDate.adding(days: 2)
        model.update(settings)
        #expect(LoanCandidatesPresentation.sheet(model: model).datedLine
            == AdvisorText.loanBidsDated(gathered: "13 Nov 2026", now: "15 Nov 2026"))
    }

    @Test func aRefusalLeavesTheBidsShown() throws {
        let sheet = try sample(.refused).sheet
        #expect(sheet.problem == AdvisorText.loanBidsOtherClub("Banbury United", own: SampleData.clubName))
        #expect(sheet.players.count == 20)
    }

    @Test func emptyStates() throws {
        let empty = SampleData.emptyModel()
        empty.readLoanBids()
        let none = LoanCandidatesPresentation.sheet(model: empty)
        #expect(none.hint == AdvisorText.loanBidsNone && none.problem == nil && none.gathered == nil && none.fetchAllTitle == nil)
        let model = try sample().model
        model.loanCandidates = LoanCandidatesState(bids: LoanBids(gameDate: SampleData.date, ownClub: SampleData.clubName,
                                                                  bids: [], players: [], clubs: []))
        model.loanCandidatesCache = nil
        let noBids = LoanCandidatesPresentation.sheet(model: model)
        #expect(noBids.hint == AdvisorText.loanBidsEmpty && noBids.players.isEmpty && noBids.notes.isEmpty)
        #expect(noBids.gathered == "Gathered 13 Nov 2026: 0 bids, 0 clubs")
    }

    /// The owner's request of 1 January 2027: players away on loan already are left out with their bids, and named.
    @Test func thoseAwayOnLoanAreLeftOutAndNamed() throws {
        let (model, sheet) = try sample(.away)
        let report = try #require(model.loanCandidatesReport)
        #expect(report.away.count == 2 && report.players.count == 18 && sheet.players.count == 18)
        #expect(sheet.notes.first == AdvisorText.loanAway(report.away))
        // What was gathered is still what the file holds.
        #expect(sheet.gathered == "Gathered 13 Nov 2026: 153 bids, 121 clubs")
        // The clubs bidding for them alone are not fetched.
        let plain = try sample()
        #expect(!plain.sheet.notes.contains { $0.hasPrefix("Left out, already away on loan") })
        #expect(model.loanClubsLeftToFetch.count < plain.model.loanClubsLeftToFetch.count)
    }
}
