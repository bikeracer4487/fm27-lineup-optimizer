import Testing
@testable import LineupEngine

/// A loan with no rise in ability for 60 days of play is marked (P59, 1 January 2027; docs/Research/
/// fm27-growth-at-home-and-on-loan-in-the-save.md, section 8).
@Suite struct FlatSpellTests {
    let parameters = EngineParameters.fm27
    var rules: LoanOutRules { parameters.loanOutRules.value }
    var growth: GrowthRules { parameters.growthRules.value }

    func d(_ y: Int, _ m: Int, _ day: Int) -> Day { Day(year: y, month: m, day: day)! }

    func player(age: Int = 19, ability: Int = 122, potential: Int = 150, loanedTo: String? = "Barnet") -> Player {
        Player.fixture(name: "Lad", age: age, currentAbility: ability, potentialAbility: potential, loanedTo: loanedTo)
    }

    func reading(_ day: Day, _ ability: Int?, potential: Int = 150) -> FitnessReading {
        FitnessReading(day: day, jadedness: 0, condition: 1, sharpness: 1, isInjured: false, includes: [],
                       currentAbility: ability, potentialAbility: ability == nil ? nil : potential)
    }

    func spell(_ p: Player, _ readings: [FitnessReading], asOf: Day) -> FlatSpell? {
        Growth.flatSpell(of: p, readings: readings, asOf: asOf, parameters: parameters)
    }

    // MARK: The spell

    @Test func itRunsFromTheFirstReadingAtHisAbility() {
        let readings = [reading(d(2034, 9, 1), 120), reading(d(2034, 10, 12), 122), reading(d(2034, 12, 25), 122)]
        #expect(spell(player(), readings, asOf: d(2034, 12, 25)) == FlatSpell(since: d(2034, 10, 12), days: 74))
        // Never lower in his readings: from the first of them.
        let always = [reading(d(2034, 9, 1), 122), reading(d(2034, 12, 25), 122)]
        #expect(spell(player(), always, asOf: d(2034, 12, 25)) == FlatSpell(since: d(2034, 9, 1), days: 115))
        // Readings after `asOf`, and those with no ability, are not read.
        let later = readings + [reading(d(2035, 2, 1), 122), reading(d(2034, 11, 1), nil)]
        #expect(spell(player(), later, asOf: d(2034, 12, 25)) == FlatSpell(since: d(2034, 10, 12), days: 74))
    }

    @Test func theCloseSeasonsDaysAreNotCounted() {
        // 1 May to 20 August is 111 days, 61 of them June's and July's.
        let readings = [reading(d(2034, 5, 1), 122), reading(d(2034, 8, 20), 122)]
        #expect(spell(player(), readings, asOf: d(2034, 8, 20))?.days == 50)
    }

    @Test func oneReadingOrNoRoomOrARiseSinceIsNoSpell() {
        #expect(spell(player(), [reading(d(2034, 12, 25), 122)], asOf: d(2034, 12, 25)) == nil)
        #expect(spell(player(), [], asOf: d(2034, 12, 25)) == nil)
        let flat = [reading(d(2034, 9, 1), 122), reading(d(2034, 12, 25), 122)]
        #expect(spell(player(potential: 122), flat, asOf: d(2034, 12, 25)) == nil)
        #expect(spell(player(ability: 125, potential: 122), flat, asOf: d(2034, 12, 25)) == nil)
        // His ability today is above every reading: he has just risen.
        #expect(spell(player(ability: 123), flat, asOf: d(2034, 12, 25)) == nil)
    }

    @Test func theContextHoldsEveryPlayersSpell() {
        let lad = player()
        let readings = [reading(d(2034, 9, 1), 120), reading(d(2034, 10, 12), 122), reading(d(2034, 12, 25), 122)]
        let context = Growth.context(players: [lad], readings: [lad.id: readings], trainingFacilities: nil,
                                     asOf: d(2034, 12, 25), parameters: parameters)
        #expect(context.flat[lad.id] == FlatSpell(since: d(2034, 10, 12), days: 74))
        #expect(GrowthContext.unknown.flat.isEmpty)
    }

    // MARK: On a loan

    func marked(_ p: Player? = nil, days: Int = 74, asOf: Day? = nil, began: Day? = nil) -> LoanFlatSpell? {
        LoanOut.flatSpell(for: p ?? player(), spell: FlatSpell(since: d(2034, 10, 12), days: days), began: began ?? d(2034, 8, 1),
                          asOf: asOf ?? d(2034, 12, 25), rules: rules, growth: growth)
    }

    /// The mark is the loan's: days without a rise before it began are not counted against it (the review's finding
    /// of 1 January 2027). Flat since 12 October, 120 days of play to 9 February.
    @Test func onlyTheDaysSinceTheLoanBeganAreCounted() throws {
        // Loaned on 2 January: 82 of the 120 days were at home, and 38 on loan is no mark yet.
        #expect(marked(days: 120, asOf: d(2035, 2, 9), began: d(2035, 1, 2)) == nil)
        // Loaned on 1 November: 20 days were at home, and the 100 since are the loan's.
        let flat = try #require(marked(days: 120, asOf: d(2035, 2, 9), began: d(2034, 11, 1)))
        #expect(flat.days == 100 && flat.since == d(2034, 11, 1))
        // Begun before the spell: all of it counts.
        #expect(marked(days: 120, asOf: d(2035, 2, 9), began: d(2034, 8, 1))?.days == 120)
        // Flat since April and loaned for the new season: nothing counts on 1 August.
        let summer = LoanOut.flatSpell(for: player(), spell: FlatSpell(since: d(2034, 4, 1), days: 61), began: d(2034, 8, 1),
                                       asOf: d(2034, 8, 1), rules: rules, growth: growth)
        #expect(summer == nil)
    }

    @Test func aLoanFlatForSixtyDaysIsMarked() throws {
        let flat = try #require(marked())
        #expect(flat.days == 74 && flat.since == d(2034, 10, 12))
        // 126 days to 30 April at 0.25 a month.
        #expect(abs(flat.likelyMore - 0.25 * 126 / 30.4375) < 1e-9)
        #expect(flat.recall == LoanOut.recallTiming(on: d(2034, 12, 25), rules: rules.recall.value))
        #expect(marked(days: 59) == nil)
        #expect(marked(days: 60) != nil)
        #expect(LoanOut.flatSpell(for: player(), spell: nil, began: d(2034, 8, 1), asOf: d(2034, 12, 25), rules: rules, growth: growth) == nil)
    }

    @Test func afterFiveMonthsTheRateIsLower() throws {
        #expect(abs(try #require(marked(days: 149)).likelyMore - 0.25 * 126 / 30.4375) < 1e-9)
        #expect(abs(try #require(marked(days: 150)).likelyMore - 0.15 * 126 / 30.4375) < 1e-9)
    }

    @Test func onlyToTwentyThreeAndNeverAboveHisRoomNorAfterApril() throws {
        #expect(marked(player(age: 23)) != nil)
        #expect(marked(player(age: 24)) == nil)
        #expect(try #require(marked(player(ability: 149))).likelyMore == 1)
        // After 30 April the months loans are measured over have ended: nothing more is forecast, and no day is named.
        let after = try #require(marked(asOf: d(2035, 5, 10)))
        #expect(after.likelyMore == 0 && after.likelyBy == nil)
        #expect(marked()?.likelyBy == d(2035, 4, 30) && marked(asOf: d(2035, 4, 30))?.likelyBy == d(2035, 4, 30))
        #expect(marked(player(potential: 122)) == nil)
    }

    // MARK: The words

    @Test func theWords() {
        func flat(_ recall: RecallTiming, more: Double = 1.03) -> LoanFlatSpell {
            LoanFlatSpell(since: d(2034, 10, 12), days: 74, likelyMore: more, recall: recall, likelyBy: d(2035, 4, 30))
        }
        let first = "No rise in his ability for 74 days of play, since 12 Oct 2034. In your save a player who had gone two "
            + "months without one rose in the following month one time in five."
        let last = "At that rate he is likely to gain about 1 more by 30 Apr 2035."
        #expect(AdvisorText.loanFlatLines(flat(.opensOn(d(2035, 1, 1))), behind: false)
            == [first, "He can be recalled when the window opens on 1 Jan 2035, if the loan allows it.", last])
        #expect(AdvisorText.loanFlatLines(flat(.openUntil(d(2035, 1, 31))), behind: false)[1]
            == "He can be recalled now, while the window is open until 31 Jan 2035, if the loan allows it.")
        #expect(AdvisorText.loanFlatLines(flat(.noWindowBeforeLoanEnds), behind: false)[1] == "No window opens before his loan ends.")
        // A loan behind its starts already says when he can be recalled.
        #expect(AdvisorText.loanFlatLines(flat(.opensOn(d(2035, 1, 1))), behind: true) == [first, last])
        #expect(AdvisorText.loanFlatLines(flat(.opensOn(d(2035, 1, 1)), more: 0.4), behind: true)[1]
            == "At that rate he is not likely to gain more by 30 Apr 2035.")
        #expect(AdvisorText.loanFlatLines(flat(.opensOn(d(2035, 1, 1)), more: 2.6), behind: true)[1]
            == "At that rate he is likely to gain about 3 more by 30 Apr 2035.")
        // Once that day has passed the line about it is left out (until 1 January 2027 it still said "by the end of April").
        let past = LoanFlatSpell(since: d(2034, 10, 12), days: 200, likelyMore: 0, recall: .opensOn(d(2035, 6, 1)), likelyBy: nil)
        #expect(AdvisorText.loanFlatLines(past, behind: true) == [first.replacingOccurrences(of: "74 days", with: "200 days")])
    }
}
