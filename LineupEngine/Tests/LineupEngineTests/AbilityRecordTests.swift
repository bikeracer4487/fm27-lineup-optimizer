import Testing
@testable import LineupEngine

/// What a player's kept readings show of his ability, at any age, on the same baseline as `Growth.trend`.
@Suite struct AbilityRecordTests {
    /// Every month counted, so the six months are the calendar's; `StallCloseSeasonTests` has the close season left out.
    let parameters = EngineParameters.fm27CountingEveryMonth
    let today = Day(year: 2026, month: 12, day: 1)!

    func day(_ y: Int, _ m: Int, _ d: Int) -> Day { Day(year: y, month: m, day: d)! }
    var may: Day { day(2026, 5, 1) }

    func player(age: Int = 30, current: Int, potential: Int = 140) -> Player {
        Player.fixture(name: "Vet", age: age, currentAbility: current, potentialAbility: potential)
    }

    func reading(_ day: Day, _ ability: Int?, potential: Int = 140) -> FitnessReading {
        FitnessReading(day: day, jadedness: 0, condition: 1, sharpness: 1, isInjured: false, includes: [],
                       currentAbility: ability, potentialAbility: ability == nil ? nil : potential)
    }

    func record(_ p: Player, _ readings: [FitnessReading]) -> AbilityRecord {
        Growth.abilityRecord(of: p, readings: readings, asOf: today, parameters: parameters)
    }

    @Test func risingByOne() {
        #expect(record(player(current: 121), [reading(may, 120), reading(today, 120)])
                == .rising(points: 1, since: may, lastRise: today))
    }

    @Test func levelWithTheBaselineIsNotRising() {
        #expect(record(player(current: 120), [reading(may, 120), reading(today, 120)]) == .flat(ability: 120, was: 120, since: may))
    }

    @Test func lastRiseIsTheLatestStepUp() {
        let history = [reading(may, 118), reading(day(2026, 8, 1), 121), reading(day(2026, 10, 1), 120)]
        #expect(record(player(current: 121), history + [reading(today, 121)])
                == .rising(points: 3, since: may, lastRise: today))
        #expect(record(player(current: 120), history + [reading(today, 120)])
                == .rising(points: 2, since: may, lastRise: day(2026, 8, 1)))
    }

    @Test func oneHundredEightyTwoDaysIsTooShort() {
        #expect(record(player(current: 120), [reading(today.adding(days: -182), 120), reading(today, 120)])
                == .tooShort(days: 182))
    }

    @Test func oneHundredEightyThreeIsJudged() {
        let start = today.adding(days: -183)
        #expect(record(player(current: 120), [reading(start, 120), reading(today, 120)])
                == .flat(ability: 120, was: 120, since: start))
    }

    @Test func twoBelowHisBestIsFlat() {
        let history = [reading(may, 125), reading(day(2026, 7, 1), 127)]
        #expect(record(player(current: 125), history + [reading(today, 125)]) == .flat(ability: 125, was: 125, since: may))
    }

    @Test func threeBelowIsFalling() {
        let history = [reading(may, 125), reading(day(2026, 7, 1), 127)]
        #expect(record(player(current: 124), history + [reading(today, 124)])
                == .falling(best: 127, bestDay: day(2026, 7, 1), below: 3))
    }

    @Test func theBestIsTheFirstDayItWasReached() {
        let history = [reading(may, 125), reading(day(2026, 7, 1), 128), reading(day(2026, 9, 1), 128)]
        #expect(record(player(current: 124), history + [reading(today, 124)])
                == .falling(best: 128, bestDay: day(2026, 7, 1), below: 4))
    }

    @Test func anAbilityThatNeverMovedIsNeverRising() {
        #expect(record(player(current: 120), [reading(today.adding(days: -90), 120), reading(today, 120)])
                == .tooShort(days: 90))
        #expect(record(player(current: 120), [reading(today.adding(days: -200), 120), reading(today, 120)])
                == .flat(ability: 120, was: 120, since: today.adding(days: -200)))
    }

    @Test func atHisPotential() {
        #expect(record(player(current: 140), [reading(may, 130), reading(today, 140)]) == .atPotential(ability: 140))
        #expect(record(player(current: 141), [reading(today, 141)]) == .atPotential(ability: 141))
    }

    @Test func noReadings() {
        #expect(record(player(current: 120), []) == .unknown)
        #expect(record(player(current: 120), [reading(may, nil), reading(today, nil)]) == .unknown)
    }

    @Test func readingsWithoutAbilitiesAreIgnored() {
        let plain = [reading(may, 120), reading(today, 120)]
        let gappy = [reading(day(2026, 3, 1), nil), reading(may, 120), reading(day(2026, 8, 1), nil), reading(today, 120)]
        #expect(record(player(current: 120), gappy) == record(player(current: 120), plain))
    }

    @Test func readingsAfterAsOfAreIgnored() {
        let later = reading(today.adding(days: 30), 110)
        #expect(record(player(current: 120), [reading(may, 120), reading(today, 120), later])
                == .flat(ability: 120, was: 120, since: may))
    }

    @Test func risingExactlyWhenTheTrendIsGrowing() {
        let histories: [(age: Int, current: Int, abilities: [(Int, Int)])] = [
            (19, 90, [(-200, 85), (0, 90)]),
            (19, 85, [(-200, 85), (0, 85)]),
            (22, 100, [(-60, 98), (0, 100)]),
            (24, 110, [(-300, 112), (-150, 108), (0, 110)]),
            (27, 118, [(-250, 120), (-100, 117), (0, 118)]),
            (29, 121, [(-190, 121), (0, 121)]),
            (30, 119, [(-380, 115), (-200, 121), (0, 119)]),
            (31, 116, [(-210, 122), (-30, 117), (0, 116)]),
            (33, 108, [(-120, 112), (0, 108)]),
            (33, 113, [(-400, 110), (-185, 112), (-10, 113)]),
        ]
        for history in histories {
            let p = player(age: history.age, current: history.current)
            let readings = history.abilities.map { reading(today.adding(days: $0.0), $0.1) }
            let trend = Growth.trend(of: p, readings: readings, asOf: today, parameters: parameters)
            let result = record(p, readings)
            switch (result, trend) {
            case let (.rising(points, since, _), .growing(trendPoints, trendSince)):
                #expect(points == trendPoints && since == trendSince)
            case (.rising, _), (_, .growing):
                Issue.record("record \(result) and trend \(trend) disagree for \(history)")
            default:
                break
            }
        }
    }

    @Test func aSmallDipFromTheBaselineIsFlatWithBothFigures() {
        #expect(record(player(current: 121), [reading(may, 123), reading(today, 121)])
                == .flat(ability: 121, was: 123, since: may))
    }
}
