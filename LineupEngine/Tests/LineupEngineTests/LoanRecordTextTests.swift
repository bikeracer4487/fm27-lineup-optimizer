import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanRecordTextTests {
    let barnet = ClubSeason(club: "Barnet", season: Season(startYear: 2030))

    func report(imports: Int, first: Day?, last: Day?, loan: Int, home: Int) -> LoanRecordReport {
        LoanRecordReport(imports: imports, firstDay: first, lastDay: last, loanMonths: loan, homeMonths: home,
                         byLeague: [], byPlayingTime: [], clubSeasons: [], players: [])
    }

    func line(situation: LoanRecordSituation? = nil, league: String? = "Sky Bet League One", starts: Int? = 4,
              ability: Int = 1, attributes: Int = 3, potentialChanged: Bool = false, baseline: Double? = 0.5,
              reach: Double = 0.8) -> LoanRecordMonthLine {
        let month = LoanRecordMonth(
            player: PlayerID(key: "ade bola"), name: "Ade Bola", year: 2030, month: 9,
            situation: situation ?? .onLoan(barnet), age: 19, room: 30, abilityChange: ability,
            attributeChange: attributes, potentialChanged: potentialChanged, starts: starts, minutes: nil,
            reachPerMonth: reach)
        return LoanRecordMonthLine(month: month, league: league, abilityBaseline: baseline,
                                   attributeBaseline: baseline.map { $0 * 2 })
    }

    @Test func theHeadingSaysWhatWasCounted() {
        #expect(AdvisorText.loanRecordHeading(report(
            imports: 381, first: Day(year: 2030, month: 1, day: 26), last: Day(year: 2031, month: 7, day: 2),
            loan: 412, home: 1108))
            == "From 381 imports, 26 Jan 2030 to 2 Jul 2031. 412 loan months and 1,108 home months counted.")
        #expect(AdvisorText.loanRecordHeading(report(
            imports: 1, first: Day(year: 2030, month: 1, day: 26), last: Day(year: 2030, month: 1, day: 26),
            loan: 1, home: 0))
            == "From 1 import, on 26 Jan 2030. 1 loan month and 0 home months counted.")
        #expect(AdvisorText.loanRecordHeading(report(imports: 0, first: nil, last: nil, loan: 0, home: 0))
            == "No imports are kept yet: each import from now on is counted.")
        #expect(AdvisorText.loanRecordHeading(report(imports: 2, first: nil, last: nil, loan: 0, home: 0))
            == "From 2 imports, with no player of the club's own in them.")
    }

    @Test func eachRowIsNamed() {
        #expect(AdvisorText.loanRecordRowName(.league("Sky Bet League One")) == "Sky Bet League One")
        #expect(AdvisorText.loanRecordRowName(.leagueNotSet) == "League not set")
        #expect(AdvisorText.loanRecordRowName(.playingTime(.regular)) == "Regular (3 or more starts a month)")
        #expect(AdvisorText.loanRecordRowName(.playingTime(.some)) == "Some (1 to 2)")
        #expect(AdvisorText.loanRecordRowName(.playingTime(.none)) == "None")
        #expect(AdvisorText.loanRecordRowName(.startsNotKnown) == "Starts not known")
    }

    @Test func theBandsAreNamedFromTheirRules() {
        var rules = LoanOutRules.fm27.record.value
        rules.someStartsFrom = 2
        rules.regularStartsFrom = 4
        #expect(AdvisorText.loanRecordRowName(.playingTime(.regular), rules: rules) == "Regular (4 or more starts a month)")
        #expect(AdvisorText.loanRecordRowName(.playingTime(.some), rules: rules) == "Some (2 to 3)")
        #expect(AdvisorText.loanRecordRowName(.playingTime(.none), rules: rules) == "None")
        rules.regularStartsFrom = 3
        #expect(AdvisorText.loanRecordRowName(.playingTime(.some), rules: rules) == "Some (2)")
    }

    @Test func aFigureIsSignedToOneDecimal() {
        #expect(AdvisorText.loanRecordFigure(0.9) == "+0.9")
        #expect(AdvisorText.loanRecordFigure(-0.2) == "\u{2212}0.2")
        #expect(AdvisorText.loanRecordFigure(0) == "0.0")
        #expect(AdvisorText.loanRecordFigure(-0.04) == "0.0")
        #expect(AdvisorText.loanRecordFigure(0.05) == "+0.1")
        #expect(AdvisorText.loanRecordFigure(12) == "+12.0")
        #expect(AdvisorText.loanRecordFigure(-1.25) == "\u{2212}1.3")
    }

    @Test func theNotesAreSentences() {
        #expect(AdvisorText.loanRecordNoBaseline == "No home months of his age and room to compare with yet.")
        #expect(AdvisorText.loanRecordRowNoBaseline == "No home months of these players' age and room to compare with yet.")
        #expect(AdvisorText.loanRecordLeagueNotSet == "Set these clubs' leagues for their seasons below to count these months.")
        #expect(AdvisorText.loanRecordNotCounted == "(not counted)")
    }

    @Test func aLoanMonthIsOneLine() {
        #expect(AdvisorText.loanRecordMonthLine(line())
            == "Sep 2030 · Barnet (Sky Bet League One) · 4 starts · +1 ability · +3 attributes · at home +0.5 ability · "
            + "reach +0.8 ability")
        #expect(AdvisorText.loanRecordMonthLine(line(league: nil, starts: nil, ability: -2, attributes: 1,
                                                     potentialChanged: true, baseline: nil, reach: -0.04))
            == "Sep 2030 · Barnet (league not set) · starts not known · \u{2212}2 ability · +1 attribute · "
            + "at home ability not known · reach 0.0 ability · potential changed")
        #expect(AdvisorText.loanRecordMonthLine(line(starts: 1, ability: 0, attributes: 0, baseline: -0.25))
            == "Sep 2030 · Barnet (Sky Bet League One) · 1 start · 0 ability · 0 attributes · at home \u{2212}0.3 ability · "
            + "reach +0.8 ability")
    }

    @Test func aHomeMonthIsOneLine() {
        #expect(AdvisorText.loanRecordMonthLine(line(situation: .home(.u21), league: nil, starts: 2, baseline: nil))
            == "Sep 2030 · at home (U21s) · 2 starts · +1 ability · +3 attributes")
        #expect(AdvisorText.loanRecordMonthLine(line(situation: .home(.firstTeam), league: nil, starts: 0,
                                                     potentialChanged: true, baseline: nil))
            == "Sep 2030 · at home (First team) · 0 starts · +1 ability · +3 attributes · potential changed")
    }

    @Test func aReadSheetSaysHowManyLeagues() {
        #expect(AdvisorText.clubLeaguesRead(1) == "Read 1 club league from the sheet.")
        #expect(AdvisorText.clubLeaguesRead(42) == "Read 42 club leagues from the sheet.")
        #expect(AdvisorText.clubLeaguesRead(1_200) == "Read 1,200 club leagues from the sheet.")
    }
    @Test func theReadingIsCounted() {
        #expect(AdvisorText.loanRecordReading(imports: 381) == "Reading 381 imports\u{2026}")
        #expect(AdvisorText.loanRecordReading(imports: 1) == "Reading 1 import\u{2026}")
        #expect(AdvisorText.loanRecordReading(imports: 1_200) == "Reading 1,200 imports\u{2026}")
    }

    @Test func anUnknownClubAndUnreadableImportsAreSaid() {
        #expect(AdvisorText.loanRecordClubNotKnown
            == "Your club is not known yet: import a squad, or name the club in Settings, to tell a loan out from a loan in.")
        #expect(AdvisorText.loanRecordUnreadable(["2030-01-26-u21-1.json"])
            == "1 kept import could not be read and is left out of the Loan record: 2030-01-26-u21-1.json.")
        #expect(AdvisorText.loanRecordUnreadable(["2030-01-26-u21-1.json", "2030-01-27-firstTeam-2.json"])
            == "2 kept imports could not be read and are left out of the Loan record: 2030-01-26-u21-1.json, "
            + "2030-01-27-firstTeam-2.json.")
    }

    @Test func thePanelLineIsHisMeanDifferenceOnLoan() {
        let home = line(situation: .home(.u21), league: nil, ability: 5, baseline: nil)
        func player(_ months: [LoanRecordMonthLine]) -> LoanRecordPlayer {
            LoanRecordPlayer(player: PlayerID(key: "ade bola"), name: "Ade Bola", months: months)
        }
        // +1 against 0.5 and +2 against 1.0: +0.75 a month over the two compared; the home month and the loan month
        // with no baseline are left out of it.
        let months = [home, line(ability: 1, baseline: 0.5), line(ability: 2, baseline: 1.0), line(ability: 7, baseline: nil)]
        #expect(AdvisorText.loanRecordPanelLine(player(months))
            == "On loan: 3 months, +0.8 ability a month against home (2 compared).")
        #expect(AdvisorText.loanRecordPanelLine(player([line(ability: 0, baseline: 0.5)]))
            == "On loan: 1 month, \u{2212}0.5 ability a month against home (1 compared).")
        #expect(AdvisorText.loanRecordPanelLine(player([home, line(baseline: nil)]))
            == "On loan: 1 month. No home months of his age and room to compare with yet.")
        #expect(AdvisorText.loanRecordPanelLine(player([home])) == nil)
    }
    @Test func aPlayersOwnFigureCountsOnlyHisLoanMonths() {
        let home = line(situation: .home(.u21), league: nil, ability: 5, attributes: 9, baseline: nil)
        let player = LoanRecordPlayer(player: PlayerID(key: "ade bola"), name: "Ade Bola", months: [
            home, line(ability: 1, attributes: 2, baseline: 0.5), line(ability: 3, attributes: 4, baseline: nil)])
        #expect(player.figure(.ability) == LoanRecordFigure(months: 2, players: 1, change: 2, baseline: 0.5,
                                                            monthsWithBaseline: 1, difference: 0.5))
        // The attribute baseline is twice the ability one in `line`.
        #expect(player.figure(.attributes) == LoanRecordFigure(months: 2, players: 1, change: 3, baseline: 1,
                                                               monthsWithBaseline: 1, difference: 1))
        #expect(LoanRecordPlayer(player: PlayerID(key: "x"), name: "X", months: [home]).figure(.ability) == nil)
    }
}
