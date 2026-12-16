import Foundation

/// The tiers of league a loan is placed in, and what a regular starter plays there, for the Loans advice. The FM24
/// match-points arithmetic that stood here went on 14 December 2026: the owner's save showed growth following starts,
/// whatever a player's established level (docs/superpowers/specs/2026-12-14-fm27-loans-on-starts-design.md).
public enum LoanTiers {
    /// Each tier's span of reputation, Tier 1 first: a tier's reputation is the mean of its leagues', and the line
    /// between two tiers is halfway between theirs, rounded up, a half point going to the tier above. Tier 1 runs to 200
    /// and the last down to 0. Throws `LoanLeagueError.tierLeagueMissing` for a tier's league the table lacks, and
    /// `.reputationNotAbove` when a tier's reputation is not above the next tier's.
    public static func spans(in catalog: LoanLeagueCatalog, rules: LoanTierRules) throws -> [ClosedRange<Int>] {
        var reputations: [Double] = []
        for names in rules.tierLeagues {
            var sum = 0
            for name in names {
                guard let league = catalog.league(named: name) else { throw LoanLeagueError.tierLeagueMissing(name) }
                sum += league.reputation
            }
            reputations.append(Double(sum) / Double(names.count))
        }
        for k in reputations.indices.dropLast() where reputations[k] <= reputations[k + 1] {
            throw LoanLeagueError.reputationNotAbove(
                league: rules.tierLeagues[k].joined(separator: " and "), value: reputations[k],
                next: rules.tierLeagues[k + 1].joined(separator: " and "), nextValue: reputations[k + 1])
        }
        // The least reputation of each tier but the last.
        let lowest = reputations.indices.dropLast().map { Int(((reputations[$0] + reputations[$0 + 1]) / 2).rounded(.up)) }
        return reputations.indices.map { k in
            let low = k == reputations.count - 1 ? 0 : lowest[k]
            let high = k == 0 ? 200 : lowest[k - 1] - 1
            return low...high
        }
    }

    /// The tiers a suggestion names a league under, strongest first: every tier whose span its reputations reach into,
    /// the one of its own figure for a league, the band's range for a band.
    public static func tiersOffered(_ league: LoanLeague, spans: [ClosedRange<Int>]) -> [Int] {
        let range = league.band?.range ?? league.reputation...league.reputation
        return spans.indices.filter { spans[$0].overlaps(range) }.map { $0 + 1 }
    }

    /// The tier of the league the game names for a player of this current ability: the first line he reaches.
    public static func ownTier(ability: Int, lines: [GameLeagueLine]) -> Int {
        (lines.first { ability >= $0.minimumAbility } ?? lines[lines.count - 1]).tier
    }

    /// Where a loan is aimed, and the fallback, from the tier of his own league (the owner's choice of 15 December
    /// 2026): the league above his own and his own; at the top, his own and the one below; at the lowest league the
    /// game names, his own and the tier below it.
    public static func aimAndFallback(ownTier: Int, lines: [GameLeagueLine], tierCount: Int) -> (aim: Int, fallback: Int) {
        if ownTier == 1 { return (1, min(2, tierCount)) }
        if ownTier == lines[lines.count - 1].tier { return (ownTier, min(ownTier + 1, tierCount)) }
        return (ownTier - 1, ownTier)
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
