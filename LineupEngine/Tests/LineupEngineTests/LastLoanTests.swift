import Foundation
import Testing
@testable import LineupEngine

/// A stalled player of 19 or under who would grow well again is loaned once more before he is sold (the owner, 20 December
/// 2026: "Loan once more, then sell if he hasn't grown by January").
extension LoanOutRemovalTests {
    static let july = Day(year: 2033, month: 7, day: 1)!

    func reading(_ day: Day, _ ability: Int, potential: Int = 124) -> FitnessReading {
        FitnessReading(day: day, jadedness: 0, condition: 1, sharpness: 1, isInjured: false, includes: [],
                       currentAbility: ability, potentialAbility: potential)
    }

    /// Cover at best here, at 106 of 124, with a contract to 30 June 2035. Since 1 January 2027 a stall asks 20 points
    /// of room or less (P60): with the 30 he had, at 106 of 136, his growth has only paused and he gets no last loan.
    func stalledLad(age: Int = 19, potential: Int = 124, loanedTo: String? = nil,
                    ends: Day? = Day(year: 2035, month: 6, day: 30)) -> Player {
        var lad = young("Lad", age: age, all: 10, professionalism: 15, ability: 106, potential: potential, loanedTo: loanedTo)
        lad.contractEnds = ends
        lad.monthsLeft = ends == nil ? nil : 23
        return lad
    }

    /// The report on `day`, with his ability as `readings` give it and the trend the engine reads from them.
    func lastLoanReport(_ lad: Player, on day: Day, readings: [FitnessReading],
                        entries: [PlayerID: LoanOutEntry] = [:]) throws -> RemovalReport {
        let players = try PlannerFixture.squad() + [lad]
        let growth = Growth.context(players: [lad], readings: [lad.id: readings], trainingFacilities: 20, asOf: day,
                                    parameters: parameters)
        return try Removal.report(tactic: tactic, players: players, ownClub: "Oxford City", money: .weeklyPounds,
                                  history: StartHistory([]), readings: [lad.id: readings], asOf: day, retraining: [],
                                  catalog: catalog, profile: profile, parameters: parameters,
                                  loans: LoanOutInputs(entries: entries, leagues: try LoanLeagueCatalog.bundled()),
                                  growth: growth)
    }

    /// Flat at 106 from a year before `day`.
    func flat(to day: Day) -> [FitnessReading] {
        [reading(day.adding(days: -365), 106), reading(day.adding(days: -190), 106), reading(day, 106)]
    }

    /// With more than 20 points of room his growth has paused, not stalled: he keeps his estimate and gets no last loan.
    @Test func aLadWhoseGrowthHasOnlyPausedGetsNoLastLoan() throws {
        let lad = stalledLad(potential: 136)
        let readings = flat(to: Self.july).map { self.reading($0.day, 106, potential: 136) }
        let a = try advice(lad.id, in: try lastLoanReport(lad, on: Self.july, readings: readings))
        #expect(a.lastLoan == nil)
        #expect(a.outlook?.estimate.stall == nil && a.outlook?.estimate.pausedSince != nil)
    }

    /// A loan with no rise for two months of play carries the mark (P59); his starts are judged as without it.
    @Test func aFlatLoanCarriesTheMarkAndItsCheckStandsAsItWas() throws {
        let day = Day(year: 2033, month: 12, day: 25)!
        let lad = stalledLad(loanedTo: "Barnet")
        let flat = try lastLoanReport(lad, on: day, readings: flat(to: day))
        let check = try #require(flat.loanOut.outOnLoan.first { $0.player == lad.id })
        let mark = try #require(check.flat)
        // Flat from a year before, but his loan is counted from the season's start, 1 August: the 146 days since.
        #expect(mark.days == 146 && mark.since == Day(year: 2033, month: 8, day: 1)!)
        #expect(mark.recall == LoanOut.recallTiming(on: day, rules: parameters.loanOutRules.value.recall.value))
        let bare = try lastLoanReport(lad, on: day, readings: [])
        let unmarked = try #require(bare.loanOut.outOnLoan.first { $0.player == lad.id })
        #expect(unmarked.flat == nil)
        #expect(unmarked.state == check.state && unmarked.starts == check.starts && unmarked.recall == check.recall)
        #expect(AdvisorText.loanCheckLines(check, rules: parameters.loanOutRules.value).contains { $0.hasPrefix("No rise in his ability for 146 days of play") })
        #expect(!AdvisorText.loanCheckLines(unmarked, rules: parameters.loanOutRules.value).contains { $0.hasPrefix("No rise") })
    }

    @Test func aStalledLadHereIsLoanedOnceMore() throws {
        let lad = stalledLad()
        let report = try lastLoanReport(lad, on: Self.july, readings: flat(to: Self.july))
        let a = try advice(lad.id, in: report)
        try #require(a.outlook?.estimate.stall != nil && a.outlook.map(Removal.isWorthDeveloping) == false)
        #expect(a.lastLoan == LastLoan(decideBy: Day(year: 2034, month: 1, day: 1)!, hasBegun: false))
        #expect(a.action == .loanForMatches && a.growingToSell == nil)
        #expect(!report.advisedToLeave.contains(lad.id))
        #expect(AdvisorText.name(for: a) == "Loan once more")
        #expect(AdvisorText.why(a.action, for: a) == "His growth has stalled, and another loan gives him a new chance to grow: "
                + "sell him if he has not grown by 1 Jan 2034. See Loans for where and on what terms.")
        // The Loans advice agrees, and says the same.
        let loan = try #require(report.loanOut.loanOut.first { $0.player == lad.id })
        #expect(loan.lastLoanBy == a.lastLoan?.decideBy)
        let lines = AdvisorText.loanLines(loan, rules: parameters.loanOutRules.value, monthsOrFewer: 12)
        #expect(lines.contains("This is his last loan: sell him if he has not grown by 1 Jan 2034."))
        #expect(lines.contains(AdvisorText.loanStalled))
    }

    /// On the last day of the old loan he is to be loaned again; once this season's has begun, he is on his last.
    @Test func aStalledLadOutOnLoanIsKeptUntilJanuary() throws {
        let lad = stalledLad(loanedTo: "Barnet")
        let old = [lad.id: LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2032, month: 7, day: 31)!)]
        let ending = try advice(lad.id, in: try lastLoanReport(lad, on: Self.july, readings: flat(to: Self.july), entries: old))
        #expect(ending.action == .develop && ending.keepReason == .onLoan && ending.lastLoan?.hasBegun == false)
        #expect(AdvisorText.name(for: ending) == "Loan once more")

        let october = Day(year: 2033, month: 10, day: 10)!
        let new = [lad.id: LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2033, month: 7, day: 20)!)]
        let running = try advice(lad.id, in: try lastLoanReport(lad, on: october, readings: flat(to: october), entries: new))
        #expect(running.action == .develop && running.lastLoan?.hasBegun == true)
        #expect(AdvisorText.name(for: running) == "On his last loan")
        #expect(AdvisorText.why(running.action, for: running)
                == "His growth has stalled and this is his last loan: sell him if he has not grown by 1 Jan 2034.")
    }

    /// The day before the deadline he is kept, on it he is sold.
    @Test func notGrownByJanuaryHeIsSold() throws {
        let lad = stalledLad(loanedTo: "Barnet")
        let eve = Day(year: 2033, month: 12, day: 31)!, january = Day(year: 2034, month: 1, day: 1)!
        #expect(try advice(lad.id, in: try lastLoanReport(lad, on: eve, readings: flat(to: eve))).action == .develop)
        let report = try lastLoanReport(lad, on: january, readings: flat(to: january))
        let a = try advice(lad.id, in: report)
        #expect(a.action == .sell && a.lastLoan == nil && report.advisedToLeave.contains(lad.id))
    }

    /// Stalled in spring after growing in the autumn, he has not had his chance: it is next season's.
    @Test func oneWhoGrewThisSeasonGetsNextSeasonsLoan() throws {
        let april = Day(year: 2034, month: 4, day: 20)!
        let lad = stalledLad(ends: Day(year: 2036, month: 6, day: 30)!)
        let readings = [reading(Self.july, 100), reading(Day(year: 2033, month: 10, day: 1)!, 106), reading(april, 106)]
        let a = try advice(lad.id, in: try lastLoanReport(lad, on: april, readings: readings))
        try #require(a.outlook?.estimate.stall != nil)
        #expect(a.lastLoan?.decideBy == Day(year: 2035, month: 1, day: 1)!)
        // His contract must then cover the season after: one to 2035 does not.
        let short = stalledLad(ends: Day(year: 2035, month: 6, day: 30)!)
        #expect(try advice(short.id, in: try lastLoanReport(short, on: april, readings: readings)).action == .sell)
    }

    /// Grown in May and flat since, he is first called stalled in the new year, June and July not counting: he has had no
    /// last loan, so it is next season's, where one flat from April is sold.
    @Test func oneFirstCalledStalledInTheNewYearStillGetsHisLoan() throws {
        let february = Day(year: 2034, month: 2, day: 1)!
        let lad = stalledLad(ends: Day(year: 2036, month: 6, day: 30)!)
        func result(grewBy day: Day) throws -> RemovalAdvice {
            let readings = [reading(Day(year: 2033, month: 3, day: 1)!, 100), reading(day, 106), reading(february, 106)]
            return try advice(lad.id, in: try lastLoanReport(lad, on: february, readings: readings))
        }
        let late = try result(grewBy: Day(year: 2033, month: 5, day: 20)!)
        try #require(late.outlook?.estimate.stall != nil)
        #expect(late.lastLoan?.decideBy == Day(year: 2035, month: 1, day: 1)!)
        #expect(try result(grewBy: Day(year: 2033, month: 4, day: 20)!).action == .sell)
    }

    @Test func onceHeGrowsHeIsGrowingToSell() throws {
        let october = Day(year: 2033, month: 10, day: 10)!
        let lad = stalledLad(loanedTo: "Barnet")
        let readings = [reading(october.adding(days: -300), 104), reading(october.adding(days: -190), 104), reading(october, 106)]
        let a = try advice(lad.id, in: try lastLoanReport(lad, on: october, readings: readings))
        #expect(a.outlook?.estimate.stall == nil && a.lastLoan == nil && a.growingToSell != nil && a.action == .develop)
    }

    /// Older, with little room, or with a contract that ends sooner, he is sold as before; with no end day, his months decide.
    @Test func whoGetsNoMoreLoans() throws {
        func result(_ lad: Player, potential: Int = 124) throws -> RemovalAdvice {
            let readings = flat(to: Self.july).map { self.reading($0.day, 106, potential: potential) }
            return try advice(lad.id, in: try lastLoanReport(lad, on: Self.july, readings: readings))
        }
        #expect(try result(stalledLad()).lastLoan != nil)
        for (what, a) in [("20", try result(stalledLad(age: 20))),
                          ("little room", try result(stalledLad(potential: 112), potential: 112)),
                          ("short contract", try result(stalledLad(ends: Day(year: 2034, month: 6, day: 30)!))),
                          ("contract unknown", try result(stalledLad(ends: nil)))] {
            try #require(a.outlook?.estimate.stall != nil, "\(what)")
            #expect(a.lastLoan == nil && a.action == .sell, "\(what)")
        }
        var months = stalledLad(ends: nil); months.monthsLeft = 23
        #expect(try result(months).lastLoan != nil)
        months.monthsLeft = 20
        #expect(try result(months).lastLoan == nil)
    }

    /// Too young in the U18s to gain from a loan, he is kept to the same day.
    @Test func oneBetterStayingIsKeptUntilJanuary() throws {
        var lad = stalledLad(age: 17)
        lad.squad = .u18
        let report = try lastLoanReport(lad, on: Self.july, readings: flat(to: Self.july))
        let a = try advice(lad.id, in: report)
        #expect(a.action == .develop && a.keepReason == .stayingBetter && a.lastLoan != nil)
        #expect(AdvisorText.name(for: a) == "Keep until January")
        #expect(AdvisorText.why(a.action, for: a) == "His growth has stalled, and a loan would not help him (see Loans): "
                + "sell him if he has not grown by 1 Jan 2034.")
    }

    /// This line takes the place of the points against his reach.
    @Test func hisReachIsNotCountedUntilTheDay() throws {
        let lad = stalledLad()
        let a = try advice(lad.id, in: try lastLoanReport(lad, on: Self.july, readings: flat(to: Self.july)))
        let line = try #require(a.reasons.first { $0.text.hasSuffix(": not counted against him until 1 Jan 2034, his last chance to grow") })
        #expect(line.points == 0)
    }
}
