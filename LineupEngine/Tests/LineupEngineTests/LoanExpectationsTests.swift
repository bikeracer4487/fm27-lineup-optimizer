import Testing
@testable import LineupEngine

/// What Loan candidates expected of a loan, kept to be set against what the player got (P62, 1 January 2027).
@Suite struct LoanExpectationsTests {
    let f = LoanCandidatesReportTests()
    let rules = LoanOutRules.fm27.candidates.value
    let smith = PlayerID.fmrte(1)

    func d(_ y: Int, _ m: Int, _ day: Int) -> Day { Day(year: y, month: m, day: day)! }

    func expectation(_ club: String, growth: Double = 9, day: Day? = nil) -> LoanExpectation {
        LoanExpectation(club: club, startsAMonth: 3.4, growth: growth, staying: 4, months: 9, day: day ?? d(2035, 7, 1),
                        abilityAtStart: nil)
    }

    func onLoan(at club: String, ability: Int = 112) -> Player {
        var player = f.own(1, "A. Smith", loanedTo: club)
        player.currentAbility = ability
        return player
    }

    @Test func aBidWhoseSquadWasReadIsRated() throws {
        // Club 5's squad is fetched; club 6's is not, so it has no figure of its own to keep.
        let report = try f.report([f.bid(1, 5), f.bid(1, 6)], [f.club(5), f.club(6)], squads: [5: f.squad(5)])
        let rated = LoanExpectations.rated(report, on: f.january)
        let bid = try #require(report.players[0].bids.first { $0.club.id == 5 })
        #expect(rated == [smith: [LoanExpectation(club: "Club 5", startsAMonth: bid.startsAMonth, growth: bid.growth!.ability,
                                                   staying: bid.staying!.ability, months: bid.growth!.months,
                                                   day: f.january, abilityAtStart: nil)]])
        // A player the club does not hold has no estimate, so nothing is kept for him.
        let stranger = try f.report([f.bid(9, 5, name: "Nobody")], [f.club(5)], squads: [5: f.squad(5)])
        #expect(LoanExpectations.rated(stranger, on: f.january).isEmpty)
    }

    @Test func aNewRatingReplacesTheSameClubsAndKeepsTheRest() {
        let waiting = [smith: [expectation("barnet ", growth: 5), expectation("Crewe")]]
        let merged = LoanExpectations.merged(waiting, with: [smith: [expectation("Barnet", growth: 9)]])
        #expect(merged == [smith: [expectation("Barnet", growth: 9), expectation("Crewe")]])
        // A player with nothing new keeps what he had; one new to it gains his.
        let other = PlayerID.fmrte(2)
        #expect(LoanExpectations.merged(waiting, with: [other: [expectation("Luton")]])
            == [smith: waiting[smith]!, other: [expectation("Luton")]])
        #expect(LoanExpectations.merged(waiting, with: [:]) == waiting)
    }

    @Test func aLoanFirstSeenTakesItsClubsExpectation() {
        let waiting = [smith: [expectation("Barnet"), expectation("Crewe")]]
        let today = d(2035, 7, 15)
        let settled = LoanExpectations.settled(waiting: waiting, kept: [:], began: [onLoan(at: "barnet")], today: today,
                                               rules: rules)
        var kept = expectation("Barnet")
        kept.abilityAtStart = 112
        #expect(settled.kept == [smith: [ClubSeason(club: "barnet", season: Season(startYear: 2035)): kept]])
        #expect(settled.waiting.isEmpty)
    }

    /// The summer window opens in June, and a loan first seen then is for the season to come, as the estimate of
    /// staying reads June: its readings from July on are that season's (the review's finding of 1 January 2027).
    @Test func aLoanFirstSeenInJuneIsTheComingSeasons() {
        let waiting = [smith: [expectation("Barnet")]]
        func season(on today: Day) -> Season? {
            LoanExpectations.settled(waiting: waiting, kept: [:], began: [onLoan(at: "Barnet")], today: today, rules: rules)
                .kept[smith]?.keys.first?.season
        }
        #expect(season(on: d(2035, 6, 20)) == Season(startYear: 2035))
        #expect(season(on: d(2035, 7, 1)) == Season(startYear: 2035))
        #expect(season(on: d(2035, 5, 31)) == Season(startYear: 2034))
        #expect(season(on: d(2036, 1, 10)) == Season(startYear: 2035))
    }

    @Test func aLoanNobodyRatedKeepsNothingAndClearsHisWaiting() {
        let waiting = [smith: [expectation("Barnet")]]
        let settled = LoanExpectations.settled(waiting: waiting, kept: [:], began: [onLoan(at: "Luton")], today: d(2035, 7, 15),
                                               rules: rules)
        #expect(settled.kept.isEmpty && settled.waiting.isEmpty)
        // Nobody began a loan: all as it was.
        let idle = LoanExpectations.settled(waiting: waiting, kept: [:], began: [], today: d(2035, 7, 15), rules: rules)
        #expect(idle.waiting == waiting && idle.kept.isEmpty)
    }

    @Test func aWaitingExpectationLapsesAfterAHundredAndTwentyDays() {
        #expect(rules.expectationKeptDays == 120)
        let today = d(2035, 11, 1)
        let waiting = [smith: [expectation("Barnet", day: today.adding(days: -121)), expectation("Crewe", day: today.adding(days: -120))]]
        let settled = LoanExpectations.settled(waiting: waiting, kept: [:], began: [], today: today, rules: rules)
        #expect(settled.waiting == [smith: [expectation("Crewe", day: today.adding(days: -120))]])
        // One kept for a loan never lapses.
        let old = [smith: [ClubSeason(club: "Barnet", season: Season(startYear: 2030)): expectation("Barnet", day: d(2030, 7, 1))]]
        #expect(LoanExpectations.settled(waiting: [:], kept: old, began: [], today: today, rules: rules).kept == old)
    }
}
