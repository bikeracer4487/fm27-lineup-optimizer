import Foundation

/// The share of the wage at 27 and over that a player up to an age is paid for the same ability.
public struct WageLimitAgeShare: Equatable, Sendable {
    public var upToAge: Int
    public var share: Double

    public init(upToAge: Int, share: Double) { self.upToAge = upToAge; self.share = share }
}

/// The numbers behind a player's wage limit (`WageLimit`). See `EngineParameters.wageLimitRules`.
public struct WageLimitRules: Equatable, Sendable {
    /// The league the wages were measured in, by its tab in FMRTE, and the currency they are in: a limit is given only
    /// for a club in that league with its squads in that currency.
    public var league: String
    public var symbol: String
    /// The day in the game the wages were measured on.
    public var measuredOn: Day
    /// The wage for a year at `baseAbility` from the age after the last of `ageShares`.
    public var basePerYear: Double
    public var baseAbility: Double
    /// What ten points of ability multiply the wage by, and the bend: raised to the square of the tens from the base.
    public var perTen: Double
    public var bend: Double
    /// Youngest first.
    public var ageShares: [WageLimitAgeShare]
    /// The least ability a limit is given for: too few players under it were measured.
    public var fewestAbility: Int
    /// How many times his limit a wage is when he is to be sold rather than paid it.
    public var sellFrom: Double
    /// The age from which a second limit is given, at the ability expected of him later (`declineRules`).
    public var laterFromAge: Int

    public init(league: String, symbol: String, measuredOn: Day, basePerYear: Double, baseAbility: Double, perTen: Double,
                bend: Double, ageShares: [WageLimitAgeShare], fewestAbility: Int, sellFrom: Double, laterFromAge: Int) {
        self.league = league; self.symbol = symbol; self.measuredOn = measuredOn
        self.basePerYear = basePerYear; self.baseAbility = baseAbility; self.perTen = perTen; self.bend = bend
        self.ageShares = ageShares; self.fewestAbility = fewestAbility; self.sellFrom = sellFrom
        self.laterFromAge = laterFromAge
    }
}

/// What a wage, paid or asked, says against a player's limit.
public enum WageLimitVerdict: Equatable, Sendable {
    /// At the limit or under it.
    case within
    /// Above it, and under `sellFrom` times it: something to negotiate.
    case above(times: Double)
    /// `sellFrom` times it or more: sell him rather than pay it.
    case sell(times: Double)
}

/// A player's wage limit and what he is paid against it.
public struct WageLimitStanding: Equatable, Sendable {
    public let player: PlayerID
    public let age: Int
    public let ability: Int
    public let league: String
    public let limitPerWeek: Double
    /// From `laterFromAge`, when he is expected to lose ability: the ability expected and the limit at it. The limit is
    /// nil when that ability is under the least one a limit is given for.
    public let later: Later?
    public let paidPerWeek: Double
    /// `paidPerWeek` over the limit.
    public let times: Double
    public let verdict: WageLimitVerdict

    public struct Later: Equatable, Sendable {
        public let ability: Int
        public let seasons: Int
        public let limitPerWeek: Double?
    }
}

/// The most a player's ability and age are worth in wages, as a soft limit: what one in four Premier League players like
/// him, up to 31, is paid more than. Measured in the owner's save
/// (docs/Research/fm27-wages-by-ability-in-the-save.md). It is not what he will ask.
public enum WageLimit {
    private static let weeksPerYear = 52.0

    /// What is wrong with the rules, in plain words; empty when they can be used.
    static func problems(in rules: WageLimitRules) -> [String] {
        var found: [String] = []
        for (name, value) in [("basePerYear", rules.basePerYear), ("baseAbility", rules.baseAbility),
                              ("bend", rules.bend)] where !(value.isFinite && value > 0) {
            found.append("wageLimitRules \(name) is \(value), not a number above 0")
        }
        for (name, value) in [("perTen", rules.perTen), ("sellFrom", rules.sellFrom)] where !(value.isFinite && value > 1) {
            found.append("wageLimitRules \(name) is \(value), not a number above 1")
        }
        for step in rules.ageShares where !(step.share.isFinite && step.share > 0 && step.share <= 1) {
            found.append("wageLimitRules share up to \(step.upToAge) is \(step.share), not a number above 0 and at most 1")
        }
        if zip(rules.ageShares, rules.ageShares.dropFirst()).contains(where: { $0.upToAge >= $1.upToAge }) {
            found.append("wageLimitRules ageShares are not in order of age")
        }
        if rules.fewestAbility < 1 { found.append("wageLimitRules fewestAbility is \(rules.fewestAbility), not 1 or more") }
        return found
    }

    /// Whether limits are given for a club in `league` with its squads' money in `money`: only where they were measured.
    public static func applies(league: String?, money: MoneyStyle, parameters: EngineParameters) -> Bool {
        let rules = parameters.wageLimitRules.value
        return league == rules.league && money.symbol == rules.symbol
    }

    /// The limit at `ability` and `age`, by the week; nil under `fewestAbility`.
    static func perWeek(ability: Double, age: Int, rules: WageLimitRules) -> Double? {
        guard ability >= Double(rules.fewestAbility) else { return nil }
        let tens = (ability - rules.baseAbility) / 10
        let share = rules.ageShares.first { age <= $0.upToAge }?.share ?? 1
        return rules.basePerYear * pow(rules.perTen, tens) * pow(rules.bend, tens * tens) * share / weeksPerYear
    }

    public static func verdict(perWeek: Double, limitPerWeek: Double, parameters: EngineParameters) -> WageLimitVerdict {
        let times = perWeek / limitPerWeek
        if times <= 1 { return .within }
        return times >= parameters.wageLimitRules.value.sellFrom ? .sell(times: times) : .above(times: times)
    }

    /// His limit and what he is paid against it; nil where no limit is given (`applies`, `perWeek`). Whose player he is,
    /// is the caller's to read.
    public static func standing(of player: Player, league: String?, money: MoneyStyle,
                                parameters: EngineParameters) -> WageLimitStanding? {
        let rules = parameters.wageLimitRules.value
        guard applies(league: league, money: money, parameters: parameters),
              let limit = perWeek(ability: Double(player.currentAbility), age: player.age, rules: rules) else { return nil }
        var later: WageLimitStanding.Later?
        if player.age >= rules.laterFromAge {
            let decline = parameters.declineRules.value
            let ability = Renewal.abilityAfterDecline(player.currentAbility, age: player.age, rules: decline)
            if ability < Double(player.currentAbility) {
                later = .init(ability: Int(ability.rounded()), seasons: decline.seasons,
                              limitPerWeek: perWeek(ability: ability, age: player.age + decline.seasons, rules: rules))
            }
        }
        return WageLimitStanding(
            player: player.id, age: player.age, ability: player.currentAbility, league: rules.league, limitPerWeek: limit,
            later: later, paidPerWeek: player.wagePerWeek, times: player.wagePerWeek / limit,
            verdict: verdict(perWeek: player.wagePerWeek, limitPerWeek: limit, parameters: parameters))
    }

    /// Every player of the club's own, here or out on loan, paid above his limit: the furthest above it first, then key.
    public static func above(players: [Player], ownClub: String?, league: String?, money: MoneyStyle,
                             parameters: EngineParameters) -> [WageLimitStanding] {
        players.compactMap { player -> WageLimitStanding? in
            if case .loanedIn = LoanStatus.of(player, ownClub: ownClub) { return nil }
            guard let found = standing(of: player, league: league, money: money, parameters: parameters),
                  found.verdict != .within else { return nil }
            return found
        }.sorted { ($1.times, $0.player.key) < ($0.times, $1.player.key) }
    }
}
