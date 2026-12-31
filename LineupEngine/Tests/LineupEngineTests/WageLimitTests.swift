import Foundation
import Testing
@testable import LineupEngine

/// A player's wage limit by ability and age (docs/superpowers/specs/2026-12-30-fm27-wage-limit-design.md).
@Suite struct WageLimitTests {
    let parameters = EngineParameters.fm27
    let league = "Premier League"
    let money = MoneyStyle(symbol: "$", period: .yearly)
    var rules: WageLimitRules { parameters.wageLimitRules.value }

    func player(_ name: String = "Paid", age: Int = 28, ability: Int = 150, times: Double = 1,
                change: (inout Player) -> Void = { _ in }) throws -> Player {
        var p = Player.fixture(name: name, age: age, currentAbility: ability, potentialAbility: max(ability, 160))
        p.wagePerWeek = times * (WageLimit.perWeek(ability: Double(ability), age: age, rules: rules) ?? 0)
        change(&p)
        return p
    }

    func standing(_ p: Player) -> WageLimitStanding? {
        WageLimit.standing(of: p, league: league, money: money, parameters: parameters)
    }

    /// The research note's table, a month in thousands, within its rounding.
    @Test func theLimitIsTheResearchNotesTable() throws {
        let table: [(Int, [Double])] = [(110, [45, 64, 88, 100]), (130, [143, 205, 280, 320]), (150, [405, 583, 795, 908]),
                                        (160, [652, 938, 1280, 1462]), (180, [1546, 2224, 3033, 3466])]
        for (ability, row) in table {
            for (age, expected) in zip([19, 22, 25, 28], row) {
                let limit = try #require(WageLimit.perWeek(ability: Double(ability), age: age, rules: rules))
                #expect(abs(limit * 52 / 12 / 1000 - expected) < max(1, expected * 0.01), "\(ability) at \(age)")
            }
        }
    }

    @Test func theAgeStepsTurnAtTheirAgesAndNothingIsAddedFrom32() {
        func at(_ age: Int) -> Double { WageLimit.perWeek(ability: 150, age: age, rules: rules)! }
        #expect(at(17) == at(20) && at(20) < at(21) && at(21) == at(23) && at(23) < at(24) && at(24) == at(26))
        #expect(at(26) < at(27) && at(27) == at(31) && at(31) == at(32) && at(32) == at(36))
    }

    @Test func aLimitIsGivenOnlyWhereItWasMeasured() throws {
        let p = try player()
        #expect(standing(p) != nil)
        for other in [nil, "Sky Bet Championship"] as [String?] {
            #expect(WageLimit.standing(of: p, league: other, money: money, parameters: parameters) == nil)
        }
        #expect(WageLimit.standing(of: p, league: league, money: .weeklyPounds, parameters: parameters) == nil)
        #expect(standing(try player(ability: 100)) != nil)
        #expect(standing(try player(ability: 99)) == nil)
    }

    @Test func theVerdictTurnsAboveTheLimitAndAtTwiceIt() {
        func verdict(_ x: Double) -> WageLimitVerdict { WageLimit.verdict(perWeek: x, limitPerWeek: 100, parameters: parameters) }
        #expect(verdict(100) == .within)
        #expect(verdict(101) == .above(times: 1.01))
        #expect(verdict(199) == .above(times: 1.99))
        #expect(verdict(200) == .sell(times: 2))
    }

    @Test func from30ASecondLimitIsGivenAtTheAbilityExpected() throws {
        #expect(standing(try player(age: 29))?.later == nil)
        let later = try #require(standing(try player(age: 30, ability: 165))?.later)
        #expect(later.ability == 159 && later.seasons == 2)
        #expect(later.limitPerWeek == WageLimit.perWeek(ability: 159, age: 32, rules: rules))
        // Falling under the least ability: no second limit, and the line says so.
        let low = try #require(standing(try player(age: 33, ability: 102)))
        #expect(low.later != nil && low.later?.limitPerWeek == nil)
        #expect(AdvisorText.wageLimitLines(low, money: money)[1].hasSuffix("no limit is given for an ability that low."))
    }

    @Test func theListIsTheClubsOwnTheFurthestAboveFirst() throws {
        let players = [try player("A", times: 1.2), try player("B", times: 0.9), try player("C", age: 21, times: 2.5),
                       try player("D", times: 1.5) { $0.loanedTo = "Wallingford" },
                       try player("E", times: 3) { $0.club = "Other FC"; $0.loanedTo = "Oxford City" }]
        func names(_ list: [Player], _ league: String?) -> [String] {
            WageLimit.above(players: list, ownClub: "Oxford City", league: league, money: money, parameters: parameters)
                .map { s in list.first { $0.id == s.player }!.name }
        }
        #expect(names(players, league) == ["C", "D", "A"])
        #expect(names(players.reversed(), league) == ["C", "D", "A"])
        #expect(names(players, nil).isEmpty)
    }

    @Test func theWords() throws {
        func lines(_ p: Player) throws -> [String] { AdvisorText.wageLimitLines(try #require(standing(p)), money: money) }
        let over = try lines(try player(times: 1.28))
        #expect(over == ["His wage limit is about $10,900,000 a year, for ability 150 at age 28 in the Premier League. "
                         + "He is paid $13,946,880 a year, 28% above it."])
        #expect(try lines(try player(times: 0.6))[0].hasSuffix("60% of it."))
        #expect(try lines(try player(times: 2.5))[0].hasSuffix("2.5 times it."))
        #expect(try lines(try player(times: 1.004))[0].hasSuffix("just above it."))
        #expect(try lines(try player { $0.wagePerWeek = 0 })[0].hasSuffix("He is paid no wage now."))
        #expect(try lines(try player(age: 30, ability: 165))[1].hasPrefix("In 2 seasons this tool expects his ability to be about 159"))
        #expect(AdvisorText.wageLimitVerdictLine(.within) == "The agent's figure is within his wage limit.")
        #expect(AdvisorText.wageLimitVerdictLine(.above(times: 1.45)) == "The agent's figure is 45% above his wage limit: negotiate.")
        #expect(AdvisorText.wageLimitVerdictLine(.sell(times: 2.5))
                == "The agent's figure is 2.5 times his wage limit: sell him rather than pay it.")
        #expect(AdvisorText.wageLimitEvidence(rules).contains("28 Apr 2035"))
    }

    @Test func rulesThatCannotBeUsedAreNamed() {
        #expect(WageLimit.problems(in: rules).isEmpty)
        var bad = rules
        bad.basePerYear = 0; bad.sellFrom = 1; bad.fewestAbility = 0
        bad.ageShares = [WageLimitAgeShare(upToAge: 23, share: 2), WageLimitAgeShare(upToAge: 20, share: 0.5)]
        #expect(WageLimit.problems(in: bad).count == 5)
        var p = parameters
        p.wageLimitRules = Parameter(bad, .derived, source: "test")
        #expect(FitnessModel.problems(in: p).count == 5)
    }
}

/// Player Removal sells a player paid twice his limit (the owner's request of 30 December 2026).
extension RemovalTests {
    private func limited(_ players: [Player], league: String? = "Premier League") throws -> RemovalReport {
        try Removal.report(tactic: tactic, players: players, ownClub: "Oxford City",
                           money: MoneyStyle(symbol: "$", period: .yearly), history: StartHistory([]), asOf: asOf,
                           retraining: [], catalog: catalog, profile: profile, parameters: parameters, league: league)
    }

    @Test func aPlayerPaidTwiceHisLimitIsSold() throws {
        // A first choice whom nothing else would move on.
        let id = PlannerFixture.id(.D_L, "first")
        func players(_ times: Double) throws -> [Player] {
            try settled().map { p in
                var p = p
                guard p.id == id else { return p }
                p.currentAbility = 150; p.potentialAbility = 150; p.age = 28
                p.wagePerWeek = times * WageLimit.perWeek(ability: 150, age: 28, rules: parameters.wageLimitRules.value)!
                return p
            }
        }
        func his(_ report: RemovalReport) throws -> RemovalAdvice { try #require(report.advice.first { $0.player == id }) }
        let under = try his(try limited(try players(1.9)))
        #expect(under.action != .sell && !under.reasons.contains { $0.text.contains("wage limit") })

        let report = try limited(try players(2.5))
        let over = try his(report)
        #expect(over.level == .high && over.action == .sell && report.advisedToLeave.contains(id))
        #expect(over.reasons.last?.text == "Paid $27,240,000 a year, 2.5 times his wage limit of about $10,900,000 a year")
        #expect(over.score == under.score)

        // Where no limit is given, nothing changes.
        #expect(try his(try limited(try players(2.5), league: nil)).action == under.action)
    }

    /// The owner, 30 December 2026, of a player of 17 with ability 100 and potential 167 paid 2.5 times his limit.
    @Test func oneStillDevelopingIsNotSoldForHisWage() throws {
        func young(potential: Int, times: Double = 2.5) -> Player {
            target("Prospect", age: 17, attributes: [.professionalism: 15], currentAbility: 100, potentialAbility: potential) { p in
                p.monthsLeft = 40
                p.wagePerWeek = times * WageLimit.perWeek(ability: 100, age: 17, rules: parameters.wageLimitRules.value)!
            }
        }
        func his(_ p: Player) throws -> (RemovalAdvice, RemovalReport) {
            let r = try limited(try settled([p]))
            return (try #require(r.advice.first { $0.player == p.id }), r)
        }
        let (kept, report) = try his(young(potential: 167))
        #expect(kept.isStillDeveloping && kept.action != .sell && !report.advisedToLeave.contains(kept.player))
        #expect(report.stillDeveloping.contains(kept.player))
        let line = try #require(kept.reasons.first { $0.text.contains("2.5 times his wage limit") })
        #expect(line.points == 0 && line.text.hasSuffix(": not counted against him while he is still developing"))

        // With no room left to grow he is worth no more than he is today, and is sold for it.
        let (sold, _) = try his(young(potential: 100))
        #expect(!sold.isStillDeveloping && sold.action == .sell)
        #expect(sold.reasons.contains { $0.text.contains("2.5 times his wage limit") && !$0.text.contains("not counted") })
    }

    @Test func theWordsForOneStillDeveloping() throws {
        let p = target("Prospect", age: 17, currentAbility: 100, potentialAbility: 167)
        func lines(_ times: Double) throws -> [String] {
            var p = p
            p.wagePerWeek = times * WageLimit.perWeek(ability: 100, age: 17, rules: parameters.wageLimitRules.value)!
            let money = MoneyStyle(symbol: "$", period: .yearly)
            let s = try #require(WageLimit.standing(of: p, league: "Premier League", money: money, parameters: parameters))
            return AdvisorText.wageLimitLines(s, stillDeveloping: true, money: money)
        }
        #expect(try lines(1.2).last == AdvisorText.stillDevelopingLine && lines(1.2).count == 2)
        #expect(try lines(0.8).count == 1)
        #expect(AdvisorText.wageLimitVerdictLine(.sell(times: 2.5), stillDeveloping: true)
                == "The agent's figure is 2.5 times his wage limit, which is for his ability today. He is still developing: negotiate.")
        #expect(AdvisorText.wageLimitVerdictLine(.above(times: 1.45), stillDeveloping: true)
                == AdvisorText.wageLimitVerdictLine(.above(times: 1.45)))
    }

    @Test func aPlayerOutOnLoanPaidTwiceHisLimitIsSoldToo() throws {
        let p = target("Away", age: 28, currentAbility: 150, potentialAbility: 150) { p in
            p.loanedTo = "Wallingford"; p.monthsLeft = 24
            p.wagePerWeek = 3 * WageLimit.perWeek(ability: 150, age: 28, rules: parameters.wageLimitRules.value)!
        }
        let advice = try #require(try limited(try settled([p])).advice.first { $0.player == p.id })
        #expect(advice.action == .sell && advice.reasons.contains { $0.text.contains("3.0 times his wage limit") })
    }
}
