import Foundation
import Testing
@testable import LineupEngine

/// The numbers behind staying set against a loan, and the checks that refuse bad ones (1 January 2027).
@Suite struct StayOrLoanRulesTests {
    func problems(_ change: (inout LoanGrowthRules) -> Void) -> [String] {
        var parameters = EngineParameters.fm27
        var rules = parameters.loanOutRules.value
        var growth = rules.growth.value
        change(&growth)
        rules.growth = Parameter(growth, .derived, source: "test")
        parameters.loanOutRules = Parameter(rules, .derived, source: "test")
        return FitnessModel.problems(in: parameters)
    }

    @Test func theBundledNumbersPass() {
        let r = LoanOutRules.fm27.growth.value
        #expect(r.levelWithin == 1 && r.birthdayGapDaysAtMost == 62 && r.seasonReadFromMatches == 6)
        #expect(r.measuredToMonth == 4 && r.measuredToDay == 30)
        #expect(problems { _ in } == [])
    }

    /// A month and day that make no date would compare nothing: refused, not defaulted.
    @Test func aMeasuredToDayThatIsNoDateIsRefused() {
        #expect(problems { $0.measuredToDay = 31 }
            == ["loanOutRules growth measuredToMonth and measuredToDay are 4 and 31, not a day of the year"])
        #expect(problems { $0.measuredToMonth = 13 }
            == ["loanOutRules growth measuredToMonth and measuredToDay are 13 and 30, not a day of the year"])
    }

    @Test func theOtherNumbersAreChecked() {
        #expect(problems { $0.levelWithin = -0.5 } == ["loanOutRules growth levelWithin is -0.5, not a finite number of 0 or more"])
        #expect(problems { $0.levelWithin = 0 } == [])
        #expect(problems { $0.birthdayGapDaysAtMost = 0 } == ["loanOutRules growth birthdayGapDaysAtMost is 0, not 1 or more"])
        #expect(problems { $0.seasonReadFromMatches = 0 } == ["loanOutRules growth seasonReadFromMatches is 0, not 1 or more"])
    }

    @Test func theCloseSeasonMonthsAreChecked() {
        func problems(_ months: [Int]) -> [String] {
            var parameters = EngineParameters.fm27
            var rules = parameters.growthRules.value
            rules.closeSeasonMonths = months
            parameters.growthRules = Parameter(rules, .derived, source: "test")
            return FitnessModel.problems(in: parameters)
        }
        #expect(EngineParameters.fm27.growthRules.value.closeSeasonMonths == [6, 7])
        #expect(problems([]) == [] && problems([6, 7]) == [])
        #expect(problems([6, 6]) == ["growthRules closeSeasonMonths is [6, 6], not different months from 1 to 12"])
        #expect(problems([0]) == ["growthRules closeSeasonMonths is [0], not different months from 1 to 12"])
    }
}

/// The matches test's close season is its own rule: the stall's months off no longer move it.
extension DevelopmentTests {
    func matches(_ player: Player, _ history: StartHistory, on day: Day, rules change: (inout GrowthRules) -> Void) throws -> MatchesHere {
        var changed = parameters
        var rules = changed.growthRules.value
        change(&rules)
        changed.growthRules = Parameter(rules, .derived, source: "test")
        return try Development.matchesHere(for: player, assignments: assignments, tiers: tiers(ratings: [(player, .D_L, 50)]),
                                           history: history, asOf: day, parameters: changed)
    }

    @Test func theCloseSeasonForMatchesIsItsOwnRule() throws {
        let p = player("Rotated", slots: [.D_L])
        // 10 June 2035: the last 60 days hold six matches or more, of which he started 1.
        let june = Day(year: 2035, month: 6, day: 10)!
        let whole = MatchesHere(starts: 35, matches: 67, basis: .startedEnough, since: Self.august)
        // The stall rule's months changed: the season is still counted.
        #expect(try matches(p, season(p, started: rotated), on: june) { $0.stallOffMonths = [] } == whole)
        // The matches test's own months changed: June is judged on its window like any other month.
        let found = try matches(p, season(p, started: rotated), on: june) { $0.closeSeasonMonths = [] }
        #expect(found.basis == .startedTooFew && found.since == nil)
    }
}
