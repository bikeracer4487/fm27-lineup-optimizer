import Testing
@testable import LineupEngine

extension EngineParameters {
    /// The shipped parameters with no month left out of a stall's days.
    static var fm27CountingEveryMonth: EngineParameters {
        var p = EngineParameters.fm27
        var rules = p.growthRules.value
        rules.stallOffMonths = []
        p.growthRules = Parameter(rules, p.growthRules.evidence, source: p.growthRules.source)
        return p
    }
}

/// June and July do not count towards the six months of a stall (the owner, 20 December 2026): hardly anybody plays or
/// grows in them, so a player who grew to the end of one season was called stalled early in the next.
@Suite struct StallCloseSeasonTests {
    let parameters = EngineParameters.fm27
    var rules: GrowthRules { parameters.growthRules.value }

    func day(_ y: Int, _ m: Int, _ d: Int) -> Day { Day(year: y, month: m, day: d)! }

    func reading(_ day: Day, _ ability: Int) -> FitnessReading {
        FitnessReading(day: day, jadedness: 0, condition: 1, sharpness: 1, isInjured: false, includes: [],
                       currentAbility: ability, potentialAbility: 100)
    }

    func trend(flatFrom start: Day, to end: Day, parameters: EngineParameters? = nil) -> GrowthTrend {
        let p = Player.fixture(name: "Kid", age: 20, currentAbility: 85, potentialAbility: 100)
        return Growth.trend(of: p, readings: [reading(start, 85), reading(end, 85)], asOf: end,
                            parameters: parameters ?? self.parameters)
    }

    @Test func daysOfTheCloseSeasonAreNotCounted() {
        #expect(rules.stallOffMonths == [6, 7])
        #expect(rules.stallDaysCounted(from: day(2030, 5, 31), to: day(2030, 8, 1)) == 1)
        #expect(rules.stallDaysCounted(from: day(2030, 6, 10), to: day(2030, 7, 20)) == 0)
        #expect(rules.stallDaysCounted(from: day(2030, 7, 31), to: day(2030, 8, 2)) == 1)
        // Two close seasons, and none.
        #expect(rules.stallDaysCounted(from: day(2030, 1, 1), to: day(2032, 1, 1)) == 730 - 122)
        #expect(rules.stallDaysCounted(from: day(2030, 9, 1), to: day(2031, 3, 1)) == 181)
        #expect(rules.stallDaysCounted(from: day(2030, 9, 1), to: day(2030, 9, 1)) == 0)
    }

    /// The cutoff is the latest day that leaves 183 counted, from every day of a year.
    @Test func theCutoffLeavesSixCountedMonths() {
        for n in 0..<366 {
            let today = day(2031, 1, 1).adding(days: n)
            let cutoff = rules.stallCutoff(before: today)
            #expect(rules.stallDaysCounted(from: cutoff, to: today) == 183)
            #expect(rules.stallDaysCounted(from: cutoff.adding(days: 1), to: today) == 182)
        }
    }

    @Test func aSummerDoesNotMakeAStall() {
        // Flat from 20 February to 1 September: 193 days, 132 of them counted.
        #expect(trend(flatFrom: day(2031, 2, 20), to: day(2031, 9, 1)) == .unknown)
        #expect(trend(flatFrom: day(2031, 2, 20), to: day(2031, 9, 1), parameters: .fm27CountingEveryMonth) != .unknown)
        // 61 days sooner he has stalled, as of his true reading.
        let since = day(2030, 12, 31)
        #expect(trend(flatFrom: since, to: day(2031, 9, 1))
                == .stalled(GrowthStall(capShare: 0.85, isAtCap: true, since: since)))
    }

    @Test func aStallWithinASeasonIsCalledAsSoonAsBefore() {
        let start = day(2030, 9, 1), end = start.adding(days: 183)
        #expect(trend(flatFrom: start, to: end) == trend(flatFrom: start, to: end, parameters: .fm27CountingEveryMonth))
        #expect(trend(flatFrom: start, to: end) != .unknown)
        #expect(trend(flatFrom: start, to: end.adding(days: -1)) == .unknown)
    }

    @Test func theRecordSaysWhyAYearsHalfIsTooShort() {
        let p = Player.fixture(name: "Kid", age: 27, currentAbility: 85, potentialAbility: 100)
        let record = Growth.abilityRecord(of: p, readings: [reading(day(2031, 2, 20), 85), reading(day(2031, 9, 1), 85)],
                                          asOf: day(2031, 9, 1), parameters: parameters)
        #expect(record == .tooShort(days: 193))
        #expect(AdvisorText.abilityRecordLine(record) == "His readings cover only 6 months, too short once June and July are "
                + "left out to say whether he is still improving.")
        #expect(AdvisorText.abilityRecordLine(.tooShort(days: 90))
                == "His readings cover only 3 months, too short to say whether he is still improving.")
    }

    @Test func badMonthsAreRefused() {
        func problems(_ months: [Int]) -> [String] {
            var r = rules
            r.stallOffMonths = months
            return GrowthRules.problems(in: r)
        }
        #expect(problems([6, 7]).isEmpty && problems([]).isEmpty)
        for bad in [[0], [13], [6, 6], Array(1...12)] { #expect(problems(bad).count == 1, "\(bad)") }
    }
}
