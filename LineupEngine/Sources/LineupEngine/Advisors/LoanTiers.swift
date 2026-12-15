import Foundation

/// The tiers of league a loan is placed in, and what a regular starter plays there, for the Loans advice. The FM24
/// match-points arithmetic that stood here went on 14 December 2026: the owner's save showed growth following starts,
/// whatever a player's established level (docs/superpowers/specs/2026-12-14-fm27-loans-on-starts-design.md).
public enum LoanTiers {
    /// The tier a competition of `level` is in: the first whose least level it reaches.
    public static func tier(ofLevel level: Int, rules: LoanTierRules) -> Int {
        (rules.tierMinimumLevel.firstIndex { level >= $0 } ?? rules.tierMinimumLevel.count - 1) + 1
    }

    /// The reputations a tier holds: from ten times its least level to the point under the tier above, and Tier 1 to
    /// the scale's end.
    public static func reputations(ofTier tier: Int, rules: LoanTierRules) -> ClosedRange<Int> {
        let least = rules.tierMinimumLevel[tier - 1] * 10
        return least...(tier == 1 ? 200 : rules.tierMinimumLevel[tier - 2] * 10 - 1)
    }

    /// The tiers a suggestion names a league under, strongest first: the one of its own figure, and for a reputation
    /// band every tier its reputations reach into, since a league of the band could be in any of them (the owner's
    /// choice of 14 December 2026: placed by its middle alone, no band fell in Tier 4).
    public static func tiersOffered(_ league: LoanLeague, rules: LoanTierRules) -> [Int] {
        guard let band = league.band else { return [tier(ofLevel: league.level, rules: rules)] }
        return (1...rules.tierMinimumLevel.count).filter { reputations(ofTier: $0, rules: rules).overlaps(band.range) }
    }

    /// The strongest tier where a player of this current ability is likely a regular starter.
    public static func comfortableTier(ability: Int, rules: LoanTierRules) -> Int {
        rules.comfortableTierFromAbility.first { ability >= $0.minimumAbility }?.tier
            ?? rules.tierMinimumLevel.count
    }

    /// The starts a month a regular starter gets in `league`; nil for a band, whose games are not known.
    public static func expectedStarts(league: LoanLeague, rules: LoanOutRules) -> Double? {
        guard let games = league.gamesPerSeason, let months = league.monthsPerSeason else { return nil }
        return rules.regularStarterShare.value * Double(games) / Double(months)
    }

    /// The least league games over the season's months (`seasonMonths`) that give a regular starter the bar: what to
    /// look for in a league abroad, whose games the table does not hold.
    public static func gamesForTheBar(rules: LoanOutRules) -> Int {
        let games = rules.startsAMonth.value * Double(rules.seasonMonths.value) / rules.regularStarterShare.value
        return Int((games - LoanOut.startsNoise).rounded(.up))
    }
}
