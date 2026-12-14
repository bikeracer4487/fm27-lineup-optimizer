import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanRecallTests {
    let rules = LoanOutRules.fm27.recall.value
    func day(_ y: Int, _ m: Int, _ d: Int) -> Day { Day(year: y, month: m, day: d)! }

    @Test func theWinterWindowIsNamedBeforeItOpens() {
        #expect(LoanOut.recallTiming(on: day(2030, 10, 5), rules: rules) == .opensOn(day(2031, 1, 1)))
        #expect(LoanOut.recallTiming(on: day(2030, 9, 2), rules: rules) == .opensOn(day(2031, 1, 1)))
    }

    @Test func anOpenWindowIsOpenOnBothItsEndDays() {
        #expect(LoanOut.recallTiming(on: day(2031, 1, 1), rules: rules) == .openUntil(day(2031, 2, 1)))
        #expect(LoanOut.recallTiming(on: day(2031, 2, 1), rules: rules) == .openUntil(day(2031, 2, 1)))
        #expect(LoanOut.recallTiming(on: day(2030, 8, 20), rules: rules) == .openUntil(day(2030, 9, 1)))
        #expect(LoanOut.recallTiming(on: day(2030, 7, 10), rules: rules) == .openUntil(day(2030, 9, 1)))
    }

    @Test func noWindowAfterFebruaryHelpsALoanEndingInJune() {
        #expect(LoanOut.recallTiming(on: day(2031, 2, 2), rules: rules) == .noWindowBeforeLoanEnds)
        #expect(LoanOut.recallTiming(on: day(2031, 6, 20), rules: rules) == .noWindowBeforeLoanEnds)
    }

    @Test func theBoundaryDaysOfASeason() {
        #expect(LoanOut.recallTiming(on: day(2031, 6, 14), rules: rules) == .noWindowBeforeLoanEnds)
        #expect(LoanOut.recallTiming(on: day(2030, 9, 1), rules: rules) == .openUntil(day(2030, 9, 1)))
        #expect(LoanOut.recallTiming(on: day(2030, 9, 2), rules: rules) == .opensOn(day(2031, 1, 1)))
        #expect(LoanOut.recallTiming(on: day(2031, 7, 1), rules: rules) == .openUntil(day(2031, 9, 1)))
    }

    @Test func aWindowThatClosesInAnEarlierMonthClosesTheNextYear() {
        let wrapping = RecallRules(windows: [RecallWindow(opensMonth: 12, opensDay: 20, closesMonth: 1, closesDay: 10)],
                                   loanEndsMonth: 6, loanEndsDay: 30)
        #expect(LoanOut.recallTiming(on: day(2030, 12, 25), rules: wrapping) == .openUntil(day(2031, 1, 10)))
        #expect(LoanOut.recallTiming(on: day(2031, 1, 5), rules: wrapping) == .openUntil(day(2031, 1, 10)))
        #expect(LoanOut.recallTiming(on: day(2030, 10, 1), rules: wrapping) == .opensOn(day(2030, 12, 20)))
    }

    // MARK: On a check

    let support = LoanOutTests()

    /// Two starts by October, a month into his loan, are under the bar of three a month.
    func behindCheck(on asOf: Day, starts: String = "2") throws -> LoanCheck {
        let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet",
                                 loanSeen: day(2030, 9, 1), loanLeague: "Sky Bet League Two")
        let player = support.lad(loanedTo: "Barnet", starts: starts)
        return LoanOut.check(for: player, inputs: try support.inputs([player.id: entry]), asOf: asOf,
                             rules: LoanOutRules.fm27, nextSeasonGrowth: 2)
    }

    @Test func aBehindLoanNamesTheWindow() throws {
        let october = try behindCheck(on: day(2030, 10, 5))
        #expect(october.state == .behind)
        #expect(october.recall == .opensOn(day(2031, 1, 1)))
        #expect(AdvisorText.loanCheckLine(october).hasSuffix(
            "Raise his playing time with their manager, or recall him when the window opens on 1 Jan 2031, if the loan allows it."))
        let january = try behindCheck(on: day(2031, 1, 10))
        #expect(january.recall == .openUntil(day(2031, 2, 1)))
        #expect(AdvisorText.loanCheckLine(january).hasSuffix(
            "Raise his playing time with their manager, or recall him now, while the window is open until 1 Feb 2031, if the loan allows it."))
        let march = try behindCheck(on: day(2031, 3, 10))
        #expect(march.recall == .noWindowBeforeLoanEnds)
        #expect(AdvisorText.loanCheckLine(march).hasSuffix(
            "Raise his playing time with their manager. No window opens before his loan ends, so he can be recalled only at the end of the season."))
    }

    @Test func onlyABehindLoanCarriesARecall() throws {
        let onCourse = try behindCheck(on: day(2030, 10, 5), starts: "40")
        #expect(onCourse.state == .onCourse)
        #expect(onCourse.recall == nil)
    }

    @Test func theRecallRulesHaveAnEvidenceLabelAndSource() {
        let parameter = LoanOutRules.fm27.recall
        #expect(parameter.evidence == .derived)
        #expect(parameter.source.contains("9 December 2026"))
        #expect(LoanOutRules.fm27.all.contains { $0.name == "recall" })
    }
}
