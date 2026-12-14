import Foundation

/// The tiers of league a loan is placed in, and what a regular starter plays there, for the Loans advice. The FM24
/// match-points arithmetic that stood here went on 14 December 2026: the owner's save showed growth following starts,
/// whatever a player's established level (docs/superpowers/specs/2026-12-14-fm27-loans-on-starts-design.md).
public enum LoanTiers {
    /// The tier a competition of `level` is in: the first whose least level it reaches.
    public static func tier(ofLevel level: Int, rules: LoanTierRules) -> Int {
        (rules.tierMinimumLevel.firstIndex { level >= $0 } ?? rules.tierMinimumLevel.count - 1) + 1
    }

    /// The strongest tier where a player of this current ability is likely a regular starter.
    public static func comfortableTier(ability: Int, rules: LoanTierRules) -> Int {
        rules.comfortableTierFromAbility.first { ability >= $0.minimumAbility }?.tier
            ?? rules.tierMinimumLevel.count
    }

    /// The starts a month a regular starter gets in `league`.
    public static func expectedStarts(league: LoanLeague, rules: LoanOutRules) -> Double {
        rules.regularStarterShare.value * Double(league.gamesPerSeason) / Double(league.monthsPerSeason)
    }
}
