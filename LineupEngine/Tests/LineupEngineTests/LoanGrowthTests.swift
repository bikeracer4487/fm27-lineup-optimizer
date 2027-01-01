import Testing
@testable import LineupEngine

/// The loan and staying estimate since 1 January 2027 (P57; docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md,
/// section 6). The figures here were worked out apart from the engine, with the design's numbers.
@Suite struct LoanGrowthTests {
    let rules = EngineParameters.fm27.loanOutRules.value
    var r: LoanGrowthRules { rules.growth.value }

    func near(_ got: Double, _ want: Double) -> Bool { abs(got - want) <= 0.02 }

    func grown(age: Int = 18, room: Double = 45, professionalism: Int = 13, added: Double = 0, perStart: Double = 0.19,
               starts: Double = 3.2, months: Double = 9) -> Double {
        LoanCandidates.grown(age: age, room: room, professionalism: professionalism, added: added, perStart: perStart,
                             startsAMonth: starts, months: months, rules: r)
    }

    @Test func theNumbersAreTheDesigns() {
        #expect(r == LoanGrowthRules(perStart: 0.19, perStartALevel: 0.067, mostStarts: 4, youngToAge: 18,
                                     youngBase: -0.39, olderBase: -0.64, perRoom: 0.036, roomCounted: 40,
                                     perProfessionalism: 0.056, professionalismFrom: 13,
                                     atHomeFirstTeam: 0.18, atHomeU21: 0.02, atHomeU21Young: 0.63, atHomeU18: 1.01))
        #expect(rules.growth.evidence == .fm27Measured)
    }

    @Test func onLoanByTheLeague() {
        // 18, room 45, Professionalism 13, nine months.
        #expect(near(grown(), 14.07))
        #expect(near(grown(perStart: 0.257, starts: 3.1), 15.56))   // a league above
        #expect(near(grown(perStart: 0.056, starts: 4.4), 11.01))   // two below, its starts stopped at 4
    }

    @Test func professionalismMovesIt() {
        #expect(near(grown(professionalism: 9), 12.29))
        #expect(near(grown(professionalism: 17), 15.84))
        #expect(grown(professionalism: 13) > grown(professionalism: 12))
    }

    @Test func roomPastFortyAddsNothing() {
        #expect(grown(room: 80) == grown(room: 100))
        #expect(near(grown(room: 80), 14.92))
        // Under 40 every point counts.
        #expect(grown(room: 30) < grown(room: 35))
    }

    @Test func theSeasonIsWorkedAMonthAtATime() {
        // 21, room 5, four starts: 0.30 in the first month and less in each after, as his room shrinks. Nine flat
        // months would give 2.70.
        #expect(near(grown(age: 21, room: 5, starts: 4), 2.34))
        // A part month counts in proportion.
        #expect(near(grown(months: 4.5), 7.43))
        #expect(grown(months: 0) == 0)
    }

    @Test func neverBelowNothingNorAboveHisRoom() {
        #expect(grown(age: 22, room: 2, starts: 0) == 0)
        #expect(grown(room: -3, starts: 4) == 0)
        #expect(grown(room: 0, starts: 4) == 0)
        #expect(grown(age: 17, room: 1, starts: 4, months: 10) == 1)
        #expect(grown(room: 45, starts: 4, months: 0.5).isFinite)
    }

    @Test func atHomeBySquadAndAge() {
        #expect(near(grown(added: r.atHomeU21, starts: 0), 9.36))
        #expect(near(grown(age: 17, room: 50, added: r.atHomeU21Young, starts: 0), 14.93))
        #expect(near(grown(age: 17, room: 50, added: r.atHomeU18, starts: 0), 18.07))
        #expect(near(grown(age: 19, room: 35, added: r.atHomeFirstTeam, starts: 2), 9.21))
    }

    @Test func growthReadsTheLeagueAndProfessionalism() {
        func growth(_ ability: Int, tier: Int, professionalism: Int = 13) -> LoanGrowth {
            LoanCandidates.growth(age: 18, ability: ability, potential: ability + 45, professionalism: professionalism,
                                  tier: tier, startsAMonth: 3.2, months: 9, rules: rules)
        }
        // 115 is League One's, tier 3.
        #expect(near(growth(115, tier: 3).ability, 14.07) && growth(115, tier: 3).perStart == 0.19)
        #expect(abs(growth(115, tier: 2).perStart - 0.257) < 1e-9)
        #expect(abs(growth(115, tier: 4).perStart - 0.123) < 1e-9)
        #expect(abs(growth(115, tier: 5).perStart - 0.056) < 1e-9)
        #expect(near(growth(115, tier: 3, professionalism: 17).ability, 15.84))
        // Under 84 the league makes no difference.
        #expect(growth(70, tier: 7).perStart == 0.19 && growth(70, tier: 5).perStart == 0.19)
    }
}
