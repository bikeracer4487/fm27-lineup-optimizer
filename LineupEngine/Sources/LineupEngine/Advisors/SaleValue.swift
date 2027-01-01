import Foundation

/// The fit of a player's transfer value to the 102 the owner read off the game in mid-July 2035
/// (docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md, section 10), and where it may be used:
///
///     ln value = intercept + perAbility × ability + perPotential × potential
///                + perYear × (age − ageCentre) + perYearSquared × (age − ageCentre)²
///                + perLogReputation × ln(reputation ÷ reputationBase)
public struct SaleValueRules: Equatable, Sendable {
    public var intercept: Double
    public var perAbility: Double
    public var perPotential: Double
    public var perYear: Double
    public var perYearSquared: Double
    public var ageCentre: Int
    public var perLogReputation: Double
    public var reputationBase: Double
    /// What a point of ability gained adds to the logarithm of his world reputation, in the owner's own record.
    public var reputationPerPoint: Double
    /// Given only from this ability, up to `toAge`, up to `mostValue`, in `league` and with money in `symbol`: where
    /// the values were read.
    public var fewestAbility: Int
    public var toAge: Int
    /// The age from which a player in neither eleven is shown the sum without being grown for a sale.
    public var olderFromAge: Int
    public var mostValue: Double
    public var league: String
    public var symbol: String
    /// The players the fit rests on, for the sentence.
    public var players: Int

    public init(intercept: Double, perAbility: Double, perPotential: Double, perYear: Double, perYearSquared: Double,
                ageCentre: Int, perLogReputation: Double, reputationBase: Double, reputationPerPoint: Double,
                fewestAbility: Int, toAge: Int, olderFromAge: Int, mostValue: Double, league: String, symbol: String,
                players: Int) {
        self.intercept = intercept; self.perAbility = perAbility; self.perPotential = perPotential
        self.perYear = perYear; self.perYearSquared = perYearSquared; self.ageCentre = ageCentre
        self.perLogReputation = perLogReputation; self.reputationBase = reputationBase
        self.reputationPerPoint = reputationPerPoint; self.fewestAbility = fewestAbility; self.toAge = toAge
        self.olderFromAge = olderFromAge; self.mostValue = mostValue; self.league = league; self.symbol = symbol
        self.players = players
    }
}

/// Whether another season is likely to pay for a player who is not in the team: what he is expected to gain, what he
/// must gain for his value a year on, a year older, to cover a year of his wage, and what his value would do. This
/// tool's estimate. It is information: nothing reads it to decide anything (the owner's choice of 1 January 2027).
public struct SaleOutlook: Equatable, Sendable {
    /// His value today by the fit, in the squads' currency.
    public let value: Double
    public let expectedGrowth: Double
    /// The points he must gain for his value not to fall over the year.
    public let pointsToHoldValue: Double
    /// The points he must gain for it to rise by a year of his wage.
    public let pointsNeeded: Double
    public let wageAYear: Double
    /// The change in his value at the expected growth, a year older.
    public let valueChange: Double
    /// The currency the amounts are in, and the players the fit rests on, for the sentence.
    public let symbol: String
    public let players: Int

    public var net: Double { valueChange - wageAYear }
    public var pays: Bool { expectedGrowth >= pointsNeeded }

    public init(value: Double, expectedGrowth: Double, pointsToHoldValue: Double, pointsNeeded: Double, wageAYear: Double,
                valueChange: Double, symbol: String, players: Int) {
        self.value = value; self.expectedGrowth = expectedGrowth; self.pointsToHoldValue = pointsToHoldValue
        self.pointsNeeded = pointsNeeded; self.wageAYear = wageAYear; self.valueChange = valueChange
        self.symbol = symbol; self.players = players
    }
}

public enum SaleReading: Equatable, Sendable {
    case outlook(SaleOutlook)
    /// The import has no world reputation for him (FMRTE's `WorldReputation` column), so no value is worked out.
    case reputationMissing
}

public enum SaleValue {
    static let weeksAYear = 52.0

    /// His value by the fit.
    static func value(ability: Double, potential: Int, age: Int, reputation: Double, rules: SaleValueRules) -> Double {
        let years = Double(age - rules.ageCentre)
        return exp(rules.intercept + rules.perAbility * ability + rules.perPotential * Double(potential)
                   + rules.perYear * years + rules.perYearSquared * years * years
                   + rules.perLogReputation * log(reputation / rules.reputationBase))
    }

    /// The sum for the coming season at `expectedGrowth`. Nil where the values were not measured: another league or
    /// currency, an ability under `fewestAbility`, an age over `toAge`, or a value over `mostValue`. Where it was
    /// measured and he has no world reputation in the import, it says so.
    public static func reading(for player: Player, expectedGrowth: Double, league: String?, money: MoneyStyle,
                               parameters: EngineParameters) -> SaleReading? {
        let rules = parameters.loanOutRules.value.sale.value
        guard league == rules.league, money.symbol == rules.symbol, player.currentAbility >= rules.fewestAbility,
              player.age <= rules.toAge else { return nil }
        guard let reputation = LoanRecord.statistic(player.extras["WorldReputation"]), reputation > 0 else {
            return .reputationMissing
        }
        let value = value(ability: Double(player.currentAbility), potential: player.potentialAbility, age: player.age,
                          reputation: Double(reputation), rules: rules)
        guard value <= rules.mostValue else { return nil }
        // A point of ability raises his value by itself and through the reputation it brings.
        let perPoint = rules.perAbility + rules.perLogReputation * rules.reputationPerPoint
        let now = Double(player.age - rules.ageCentre), next = now + 1
        let ageStep = rules.perYear + rules.perYearSquared * (next * next - now * now)
        let wage = player.wagePerWeek * weeksAYear
        return .outlook(SaleOutlook(
            value: value, expectedGrowth: expectedGrowth, pointsToHoldValue: -ageStep / perPoint,
            pointsNeeded: (log(1 + wage / value) - ageStep) / perPoint, wageAYear: wage,
            valueChange: value * (exp(perPoint * expectedGrowth + ageStep) - 1), symbol: rules.symbol,
            players: rules.players))
    }
}
