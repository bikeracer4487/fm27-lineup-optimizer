import Foundation
import Testing
@testable import LineupEngine

/// Whether another season pays for a player who is not in the team (P61, 1 January 2027): his value by the fit to the
/// 102 transfer values the owner read off the game (docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md,
/// section 10), a year on at the growth expected, against a year of his wage. The figures were worked out apart from
/// the engine.
@Suite struct SaleValueTests {
    let parameters = EngineParameters.fm27
    var rules: SaleValueRules { parameters.loanOutRules.value.sale.value }
    let dollars = MoneyStyle(symbol: "$", period: .monthly)

    func player(age: Int = 24, ability: Int = 126, potential: Int = 142, reputation: String? = "2,999",
                wage: Double = 32_620) -> Player {
        var player = Player.fixture(name: "Ellis", age: age, currentAbility: ability, potentialAbility: potential)
        player.extras["WorldReputation"] = reputation
        player.wagePerWeek = wage
        return player
    }

    func reading(_ player: Player, expected: Double = 2.3, league: String? = "Premier League",
                 money: MoneyStyle? = nil) -> SaleReading? {
        SaleValue.reading(for: player, expectedGrowth: expected, league: league, money: money ?? dollars, parameters: parameters)
    }

    func outlook(_ player: Player, expected: Double) throws -> SaleOutlook {
        guard case .outlook(let found)? = reading(player, expected: expected) else {
            Issue.record("expected an outlook")
            throw CancellationError()
        }
        return found
    }

    @Test func theNumbersAreTheFits() {
        #expect(rules == SaleValueRules(intercept: 9.1812, perAbility: 0.0326, perPotential: 0.0203, perYear: -0.1029,
                                        perYearSquared: 0.0103, ageCentre: 23, perLogReputation: 0.8582, reputationBase: 3000,
                                        reputationPerPoint: 0.0103, fewestAbility: 100, toAge: 27, olderFromAge: 24,
                                        mostValue: 160_000_000, league: "Premier League", symbol: "$", players: 102))
        #expect(parameters.loanOutRules.value.sale.evidence == .fm27Observation)
        #expect(parameters.loanOutRules.value.all.contains { $0.name == "sale" })
    }

    @Test func valueByTheFit() {
        // 24, ability 126 of 142, reputation 2,999.
        #expect(abs(SaleValue.value(ability: 126, potential: 142, age: 24, reputation: 2999, rules: rules) - 9_611_914) < 10_000)
        // A point of ability adds about 3.3%, a point of potential about 2.1%, and a year at 24 takes about 7%.
        func value(_ ability: Double = 126, _ potential: Int = 142, _ age: Int = 24) -> Double {
            SaleValue.value(ability: ability, potential: potential, age: age, reputation: 2999, rules: rules)
        }
        #expect(abs(value(127) / value() - 1.0331) < 0.0005)
        #expect(abs(value(126, 143) / value() - 1.0205) < 0.0005)
        #expect(abs(value(126, 142, 25) / value() - 0.931) < 0.001)
    }

    @Test func aSeasonThatDoesNotPay() throws {
        // 2.3 points expected; $32,620 a week is $1,696,240 a year.
        let found = try outlook(player(), expected: 2.3)
        #expect(abs(found.value - 9_611_914) < 10_000)
        #expect(abs(found.pointsToHoldValue - 1.74) < 0.01)
        #expect(abs(found.pointsNeeded - 5.66) < 0.01)
        #expect(abs(found.valueChange - 226_693) < 3_000)
        #expect(found.wageAYear == 32_620 * 52)
        #expect(abs(found.net - (-1_469_547)) < 5_000)
        #expect(!found.pays && found.expectedGrowth == 2.3)
        // It carries what its sentence needs: the currency it is in and the players the fit rests on.
        #expect(found.symbol == "$" && found.players == 102)
    }

    @Test func aSeasonThatPays() throws {
        // 23, ability 126 of 154, reputation 2,783, $17,942 a week, 9.8 expected.
        let found = try outlook(player(age: 23, potential: 154, reputation: "2783", wage: 17_942), expected: 9.8)
        #expect(abs(found.pointsNeeded - 3.96) < 0.01)
        #expect(abs(found.net - 3_712_819) < 40_000)
        #expect(found.pays)
        // At exactly the points needed it pays, and just under it does not.
        let edge = try outlook(player(), expected: 5.66)
        #expect(abs(edge.net) < 20_000)
        #expect(try outlook(player(), expected: edge.pointsNeeded).pays)
        #expect(try !outlook(player(), expected: edge.pointsNeeded - 0.01).pays)
    }

    @Test func noGrowthStillCostsAYearOfAgeAndHisWage() throws {
        let found = try outlook(player(age: 27, ability: 131, potential: 131, reputation: "3386", wage: 58_186), expected: 0)
        #expect(found.valueChange < 0 && abs(found.valueChange - (-87_353)) < 2_000)
        #expect(abs(found.pointsNeeded - 7.52) < 0.02 && !found.pays)
        #expect(found.net.isFinite)
    }

    @Test func givenOnlyWhereItWasMeasured() {
        #expect(reading(player()) != nil)
        #expect(reading(player(), league: "Sky Bet Championship") == nil)
        #expect(reading(player(), league: nil) == nil)
        #expect(reading(player(), money: MoneyStyle(symbol: "£", period: .weekly)) == nil)
        #expect(reading(player(ability: 99)) == nil)
        #expect(reading(player(ability: 100)) != nil)
        #expect(reading(player(age: 28)) == nil)
        #expect(reading(player(age: 27)) != nil)
        // A value beyond any of the 102: 20, ability 177 of 198, reputation 7,370.
        #expect(reading(player(age: 20, ability: 177, potential: 198, reputation: "7370")) == nil)
    }

    @Test func aMissingReputationIsSaidNotAssumed() {
        for reputation in [nil, "", " ", "0", "n/a"] as [String?] {
            #expect(reading(player(reputation: reputation)) == .reputationMissing, "reputation \(reputation ?? "none")")
        }
        // Where it is not measured nothing is said, reputation or not.
        #expect(reading(player(reputation: nil), league: nil) == nil)
    }

    // MARK: The words

    @Test func theWords() throws {
        let estimate = "(this tool's estimate, from 102 players' values in your save)."
        let pays = try outlook(player(age: 23, potential: 154, reputation: "2783", wage: 17_942), expected: 9.8)
        #expect(AdvisorText.saleLines(.outlook(pays))
            == ["Keeping him another season should pay: about 9.8 points expected, 4.0 needed. His value would rise by about "
                + "$4,650,000, $3,710,000 after his wage \(estimate)"])
        let not = try outlook(player(), expected: 2.3)
        #expect(AdvisorText.saleLines(.outlook(not))
            == ["Another season is not likely to pay: about 2.3 points expected, 5.7 needed for a year of age and $1,700,000 "
                + "in wages. His value would fall by about $1,470,000 after his wage \(estimate)"])
        let flat = try outlook(player(age: 27, ability: 131, potential: 131, reputation: "3386", wage: 58_186), expected: 0)
        #expect(AdvisorText.saleLines(.outlook(flat))
            == ["Another season is not likely to pay: no growth expected, 7.5 needed for a year of age and $3,030,000 in "
                + "wages. His value would fall by about $87,400, $3,110,000 after his wage \(estimate)"])
        #expect(AdvisorText.saleLines(.reputationMissing)
            == ["His world reputation is not in the import, so what another season is worth is not worked out."])
    }
}
