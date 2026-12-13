import Testing
@testable import LineupEngine

@Suite struct AdvisorTextWagesTests {
    let money = MoneyStyle(symbol: "$", period: .monthly)
    /// Wages are kept by the week; a month is 52/12 of them.
    func week(_ month: Double) -> Double { month * 12 / 52 }

    func guide(tier: WageTier = .secondEleven, leavesHimOut: Bool = false, paid: PaidRange? = nil,
               ceiling: Double? = nil, starter: Double? = nil, highest: Double? = nil, left: Double? = nil,
               countsBack: Bool = false, shown: WageShown) -> WageGuide {
        WageGuide(tier: tier, slot: nil, leavesHimOut: leavesHimOut, paid: paid, ceilingPerWeek: ceiling,
                  starterSharePerWeek: starter, highestWagePerWeek: highest, budgetLeftPerWeek: left,
                  countsHisWageBack: countsBack, shown: shown, basis: .derived)
    }

    var paid: PaidRange { PaidRange(lowerQuartile: week(2786), highest: week(3905), count: 6) }

    @Test func fixedLines() {
        #expect(AdvisorText.wageFiguresIntro == "Your club's wage figures, typed from FMRTE: they set the ceiling, the budget left and the most you can offer in each candidate's wage lines.")
        #expect(AdvisorText.candidateAskNotKnown == "What he would ask of you is not known; check the agent's figure before you bid.")
        #expect(AdvisorText.candidateWageOtherCurrency == "His wage is in another currency than your squads', so it cannot be compared with them.")
        #expect(AdvisorText.wageEvidenceSentence == "A wage range is what your own players are paid now, not what a player will ask: no test in any version says what a player asks (this tool's estimate).")
    }

    @Test func rangeLines() {
        let tierRange = guide(paid: paid, shown: .range(low: week(2786), high: week(3905), setBy: .tierHighest))
        #expect(AdvisorText.wageGuideLines(tierRange, money: money)
                == ["Most of your second eleven are paid $2,786 to $3,905 a month (this tool's estimate of a reasonable range)."])
        let all = guide(paid: PaidRange(lowerQuartile: week(3269), highest: week(3269), count: 3),
                        shown: .range(low: week(3269), high: week(3269), setBy: .tierHighest))
        #expect(AdvisorText.wageGuideLines(all, money: money)
                == ["Your second eleven are all paid $3,269 a month (this tool's estimate of a reasonable wage)."])
        let ceiling = guide(paid: paid, shown: .range(low: week(2786), high: week(3400), setBy: .ceiling))
        #expect(AdvisorText.wageGuideLines(ceiling, money: money).first
                == "A reasonable range is $2,786 to $3,400 a month: from what most of your second eleven are paid up to a backup's share of your wage budget (this tool's estimate).")
        let top = guide(paid: paid, shown: .range(low: week(2786), high: week(3400), setBy: .highestWage))
        #expect(AdvisorText.wageGuideLines(top, money: money).first
                == "A reasonable range is $2,786 to $3,400 a month: from what most of your second eleven are paid up to the most you can offer one player (this tool's estimate).")
        let upCeiling = guide(paid: paid, shown: .upTo(week(1870), setBy: .ceiling))
        #expect(AdvisorText.wageGuideLines(upCeiling, money: money).first
                == "Up to $1,870 a month: a backup's share of your wage budget is below what most of your second eleven are paid, $2,786 to $3,905 a month (this tool's estimate).")
        let upHighest = guide(paid: paid, shown: .upTo(week(1500), setBy: .highestWage))
        #expect(AdvisorText.wageGuideLines(upHighest, money: money).first
                == "Up to $1,500 a month: the most you can offer one player is below what most of your second eleven are paid, $2,786 to $3,905 a month.")
        let unpaid = guide(shown: .upTo(week(1870), setBy: .ceiling))
        #expect(AdvisorText.wageGuideLines(unpaid, money: money).first
                == "Up to $1,870 a month, a backup's share of your wage budget; too few of your second eleven are paid a wage to read a range from them (this tool's estimate).")
        #expect(AdvisorText.wageGuideLines(guide(shown: .none), money: money)
                == ["No range can be given: too few of your second eleven are paid a wage to read one from. Enter your wage budget for a ceiling."])
    }

    @Test func ceilingAndLimitLines() {
        let first = guide(tier: .firstEleven, paid: paid, ceiling: week(5200), starter: week(2980), shown: .none)
        #expect(AdvisorText.wageGuideLines(first, money: money)[1]
                == "By one rule of thumb a key player's share of your wage budget is $5,200 a month, kept for four players, and a starter's is $2,980 a month (this tool's estimate).")
        let backup = guide(ceiling: week(1870), shown: .none)
        #expect(AdvisorText.wageGuideLines(backup, money: money)[1]
                == "By one rule of thumb a backup's share of your wage budget is $1,870 a month (this tool's estimate).")
        let both = guide(highest: week(6500), left: week(2140), shown: .none)
        #expect(AdvisorText.wageGuideLines(both, money: money)[1]
                == "The most you can offer one player is $6,500 a month, and $2,140 a month of your wage budget is left.")
        #expect(AdvisorText.wageGuideLines(guide(highest: week(6500), shown: .none), money: money)[1]
                == "The most you can offer one player is $6,500 a month.")
        #expect(AdvisorText.wageGuideLines(guide(left: week(2140), shown: .none), money: money)[1]
                == "$2,140 a month of your wage budget is left.")
        #expect(AdvisorText.wageGuideLines(guide(left: week(2140), countsBack: true, shown: .none), money: money)[1]
                == "$2,140 a month of your wage budget is left, counting his present wage back.")
        #expect(AdvisorText.wageGuideLines(guide(highest: week(6500), left: week(2140), countsBack: true, shown: .none), money: money)[1]
                == "The most you can offer one player is $6,500 a month, and $2,140 a month of your wage budget is left, counting his present wage back.")
        #expect(AdvisorText.wageGuideLines(guide(shown: .none), money: money).count == 1)
    }

    @Test func theTiersAndThePlayerWhoIsLeftOut() {
        let rest = guide(tier: .firstEleven, leavesHimOut: true, paid: paid, shown: .range(low: week(2786), high: week(3905), setBy: .tierHighest))
        #expect(AdvisorText.wageGuideLines(rest, money: money)
                == ["Most of the rest of your first eleven are paid $2,786 to $3,905 a month (this tool's estimate of a reasonable range)."])
        #expect(AdvisorText.wageVerdictLine(.aboveTier(highest: week(3905)), figure: .agents, guide: rest, money: money)
                == "The agent's figure is above anything the rest of your first eleven are paid; the highest is $3,905 a month.")
        let restCeiling = guide(tier: .secondEleven, leavesHimOut: true, paid: paid,
                                shown: .range(low: week(2786), high: week(3400), setBy: .ceiling))
        #expect(AdvisorText.wageGuideLines(restCeiling, money: money).first
                == "A reasonable range is $2,786 to $3,400 a month: from what most of the rest of your second eleven are paid up to a backup's share of your wage budget (this tool's estimate).")
        let restUpTo = guide(tier: .secondEleven, leavesHimOut: true, paid: paid, shown: .upTo(week(1500), setBy: .highestWage))
        #expect(AdvisorText.wageGuideLines(restUpTo, money: money).first
                == "Up to $1,500 a month: the most you can offer one player is below what most of the rest of your second eleven are paid, $2,786 to $3,905 a month.")
        let neither = guide(tier: .neither, shown: .none)
        #expect(AdvisorText.wageGuideLines(neither, money: money)
                == ["No range can be given: too few of your players in neither eleven are paid a wage to read one from. Enter your wage budget for a ceiling."])
        #expect(AdvisorText.wageVerdictLine(.aboveTier(highest: week(3905)), figure: .agents, guide: neither, money: money)
                == "The agent's figure is above anything your players in neither eleven are paid; the highest is $3,905 a month.")
        let restNeither = guide(tier: .neither, leavesHimOut: true, shown: .none)
        #expect(AdvisorText.wageVerdictLine(.aboveTier(highest: week(3905)), figure: .agents, guide: restNeither, money: money)
                == "The agent's figure is above anything the rest of your players in neither eleven are paid; the highest is $3,905 a month.")
        #expect(AdvisorText.wageVerdictLine(.underTier, figure: .agents, guide: rest, money: money)
                == "The agent's figure is under what most of the rest of your first eleven are paid.")
        let firstGuide = guide(tier: .firstEleven, shown: .none)
        #expect(AdvisorText.wageGuideLines(guide(tier: .firstEleven, paid: paid, shown: .range(low: week(2786), high: week(3905), setBy: .tierHighest)), money: money).first?.hasPrefix("Most of your first eleven are paid") == true)
        #expect(AdvisorText.wageVerdictLine(.overCeiling(ceiling: week(5200)), figure: .agents, guide: firstGuide, money: money)
                == "The agent's figure is above a key player's share of your wage budget, $5,200 a month (this tool's estimate).")
    }

    @Test func verdicts() {
        let second = guide(shown: .none)
        func line(_ v: WageVerdict, _ f: WageFigure = .agents) -> String {
            AdvisorText.wageVerdictLine(v, figure: f, guide: second, money: money)
        }
        #expect(line(.overHighestWage(limit: week(6500))) == "The agent's figure is above the most you can offer one player, $6,500 a month.")
        #expect(line(.overCeiling(ceiling: week(1870))) == "The agent's figure is above a backup's share of your wage budget, $1,870 a month (this tool's estimate).")
        #expect(line(.aboveTier(highest: week(3905))) == "The agent's figure is above anything your second eleven are paid; the highest is $3,905 a month.")
        #expect(line(.withinTier, .presentWage) == "His wage now is within what your second eleven are paid.")
        #expect(line(.underTier, .presentWage) == "His wage now is under what most of your second eleven are paid.")
        #expect(line(.overBudgetLeft(by: week(860))) == "The agent's figure is $860 a month more than your wage budget has left; money or wages would have to move.")
        #expect(line(.timesPresentWage(2.44)) == "The agent's figure is 2.4 times his wage now.")
    }

    @Test func aPastedPlayer() {
        #expect(AdvisorText.candidateWageLead(level: .wouldStart, slot: .D_R) == "For wages he is set beside your first eleven: he would start at right back.")
        #expect(AdvisorText.candidateWageLead(level: .wouldMakeSecond, slot: .ST_C) == "For wages he is set beside your second eleven: he would make the second eleven at striker.")
        #expect(AdvisorText.candidateWageLead(level: .wouldCountAsCover, slot: .ST_C) == "For wages he is set beside your players in neither eleven: he would count as cover at striker.")
        #expect(AdvisorText.candidateWageLead(level: .belowCover, slot: .ST_C) == "For wages he is set beside your players in neither eleven: he would be below cover at striker.")
        #expect(AdvisorText.candidatePresentWage(perWeek: week(5536), money: money) == "He is paid $5,536 a month now.")
        #expect(AdvisorText.candidatePresentWage(perWeek: 0, money: money) == "He is paid no wage now.")
    }

    @Test func amountsWrittenAlikeAreWrittenOnce() {
        // Two weekly amounts that differ by pence but are both written $3,269 a month.
        let low = week(3269), high = week(3269) + 0.01
        #expect(low != high)
        let same = PaidRange(lowerQuartile: low, highest: high, count: 3)
        #expect(AdvisorText.wageGuideLines(guide(paid: same, shown: .range(low: low, high: high, setBy: .tierHighest)), money: money)
                == ["Your second eleven are all paid $3,269 a month (this tool's estimate of a reasonable wage)."])
        let ceiling = week(3400), low2 = week(3400) - 0.01
        #expect(AdvisorText.wageGuideLines(guide(paid: same, shown: .range(low: low2, high: ceiling, setBy: .ceiling)), money: money)
                == ["A reasonable wage is about $3,400 a month: what your second eleven are paid at the low end is also a backup's share of your wage budget (this tool's estimate)."])
        #expect(AdvisorText.wageGuideLines(guide(paid: same, shown: .range(low: low2, high: ceiling, setBy: .highestWage)), money: money)
                == ["A reasonable wage is about $3,400 a month: what your second eleven are paid at the low end is also the most you can offer one player (this tool's estimate)."])
        #expect(AdvisorText.wageGuideLines(guide(paid: same, shown: .upTo(week(1870), setBy: .ceiling)), money: money).first
                == "Up to $1,870 a month: a backup's share of your wage budget is below what your second eleven are all paid, $3,269 a month (this tool's estimate).")
        #expect(AdvisorText.wageGuideLines(guide(paid: same, shown: .upTo(week(1500), setBy: .highestWage)), money: money).first
                == "Up to $1,500 a month: the most you can offer one player is below what your second eleven are all paid, $3,269 a month.")
    }

    @Test func wordingsBeyondTheTable() {
        let first = guide(tier: .firstEleven, ceiling: week(5200), shown: .none)
        #expect(AdvisorText.wageGuideLines(first, money: money)[1]
                == "By one rule of thumb a key player's share of your wage budget is $5,200 a month, kept for four players (this tool's estimate).")
        #expect(AdvisorText.wageGuideLines(guide(shown: .upTo(week(1500), setBy: .highestWage)), money: money)
                == ["Up to $1,500 a month, the most you can offer one player; too few of your second eleven are paid a wage to read a range from them."])
    }
}
