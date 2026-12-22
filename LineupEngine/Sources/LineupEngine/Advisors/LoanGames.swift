import Foundation

/// Why a cup's matches are not counted.
public enum LoanCupNotCounted: Hashable, Sendable {
    /// He has already played in it this season. Worked out from his appearances, not the game's own ruling.
    case cupTied(String)
    /// The bid does not let him play in cups.
    case notAllowed(String)
    /// The bid does not say.
    case notKnown(String)
}

/// The matches a player could start for a club during a loan, and the months they fall in.
public struct LoanGames: Equatable, Sendable {
    public struct Competition: Equatable, Sendable {
        public let name: String
        public let count: Int

        public init(name: String, count: Int) { self.name = name; self.count = count }
    }

    /// Arranged matches; last season's when `fromLastSeason`.
    public let scheduled: Int
    /// League matches of a stage not drawn yet, as many as the club played in that stretch last season.
    public let likely: Int
    /// This season's are not arranged yet, so the figures are last season's.
    public let fromLastSeason: Bool
    public let months: Double
    /// The scheduled matches by competition, in name order.
    public let byCompetition: [Competition]
    /// In name order, each cup once.
    public let notCounted: [LoanCupNotCounted]

    public init(scheduled: Int, likely: Int, fromLastSeason: Bool, months: Double, byCompetition: [Competition],
                notCounted: [LoanCupNotCounted]) {
        self.scheduled = scheduled; self.likely = likely; self.fromLastSeason = fromLastSeason; self.months = months
        self.byCompetition = byCompetition; self.notCounted = notCounted
    }

    /// The starts a month of a player starting `share` of them.
    public func startsAMonth(share: Double) -> Double { share * Double(scheduled + likely) / months }

    static let daysAMonth = 30.4375

    /// Nil when the club's league is not running in the save.
    public static func read(bid: LoanBid, player: LoanBidPlayer?, club: LoanBidClub, asOf: Day,
                            rules: LoanCandidateRules) -> LoanGames? {
        guard let league = club.league else { return nil }
        // Fixtures may be drawn from June to August; a loan agreed in June is for the season to come.
        let summer = (6...8).contains(asOf.month)
        let seasonEnd = Day(year: Season(containing: asOf).startYear + (asOf.month == 6 ? 2 : 1), month: 6, day: 30)!
        let limit = min(bid.ends ?? seasonEnd, seasonEnd)
        let toCome = club.fixtures.filter { $0.date >= asOf && $0.date <= limit && $0.kind != .friendly }
        let lastLeagueMatch = club.fixtures.filter { $0.kind == .league && $0.date >= asOf }.map(\.date).max()

        // Last season's league games in the stretch between the last match arranged and the league's end.
        var likely = 0
        if let ends = league.ends {
            let from = lastLeagueMatch ?? asOf
            if from.days(to: ends) > rules.stageGapDays {
                likely = club.lastSeason.count { day in
                    let thisYear = day.adding(months: 12)
                    return thisYear > from && thisYear <= min(ends, limit)
                }
            }
        }

        if lastLeagueMatch == nil && (likely == 0 || summer) {
            // From September to May a league with nothing arranged is not running; in summer it may not have been drawn.
            guard let first = club.lastSeason.min(), let last = club.lastSeason.max(),
                  summer || league.scheduled != false else { return nil }
            let games = club.lastSeason.count
            return LoanGames(scheduled: games, likely: 0, fromLastSeason: true,
                             months: max(Double(first.days(to: last)) / daysAMonth, rules.leastMonths),
                             byCompetition: [Competition(name: league.name, count: games)], notCounted: [])
        }

        var counted: [LoanBidFixture] = []
        var notCounted: Set<LoanCupNotCounted> = []
        let playedIn = Set(player?.playedIn ?? [])
        for fixture in toCome {
            if fixture.kind == .cup {
                switch bid.canPlayInCups {
                case false?: notCounted.insert(.notAllowed(fixture.name)); continue
                case nil: notCounted.insert(.notKnown(fixture.name)); continue
                case true?: break
                }
                if playedIn.contains(fixture.competition) { notCounted.insert(.cupTied(fixture.name)); continue }
            }
            counted.append(fixture)
        }
        let end = min(limit, league.ends ?? counted.map(\.date).max() ?? limit)
        // In summer the weeks before the league's first match are no part of the season he would play.
        let firstLeagueMatch = toCome.filter { $0.kind == .league }.map(\.date).min()
        let start = summer ? max(asOf, firstLeagueMatch ?? asOf) : asOf
        let names = Dictionary(grouping: counted, by: \.name)
        return LoanGames(scheduled: counted.count, likely: likely, fromLastSeason: false,
                         months: max(Double(start.days(to: end)) / daysAMonth, rules.leastMonths),
                         byCompetition: names.map { Competition(name: $0.key, count: $0.value.count) }.sorted { $0.name < $1.name },
                         notCounted: notCounted.sorted { $0.cup < $1.cup })
    }
}

extension LoanCupNotCounted {
    public var cup: String {
        switch self {
        case .cupTied(let cup), .notAllowed(let cup), .notKnown(let cup): cup
        }
    }
}

/// Why a club cannot suit a player, known before its squad is fetched.
public enum LoanUnsuitable: Equatable, Sendable {
    case leagueNotRunning
    /// Even a first choice would start fewer than the bar: `most` a month.
    case tooFewGames(most: Double)
    case leagueTooWeak
    case englandOnly
}

/// The clubs bidding to loan the owner's players: which suit each, how often he would start there, and the best
/// (docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md, Part 3).
public enum LoanCandidates {
    /// The first reason that holds, in the order of `LoanUnsuitable`; nil when none does. `games` is
    /// `LoanGames.read`'s. Throws what `LoanTiers.spans(in:rules:)` throws.
    public static func unsuitable(club: LoanBidClub, games: LoanGames?, ability: Int, englandOnly: Bool,
                                  leagues: LoanLeagueCatalog, rules: LoanOutRules) throws -> LoanUnsuitable? {
        guard let games, let league = club.league else { return .leagueNotRunning }
        let most = games.startsAMonth(share: rules.fit.value.shares.firstClear)
        if most + LoanOut.startsNoise < LoanOut.startsAsked(rules: rules) { return .tooFewGames(most: most) }
        if let tier = try tier(of: league, leagues: leagues, rules: rules),
           tier > (try aimAndFallback(ability: ability, leagues: leagues, rules: rules)).fallback { return .leagueTooWeak }
        if englandOnly, let nation = league.nation, nation != "England" { return .englandOnly }
        return nil
    }

    /// The loan tier of a league: an English one by its name, any other by its reputation; nil with neither.
    public static func tier(of league: LoanBidLeague, leagues: LoanLeagueCatalog, rules: LoanOutRules) throws -> Int? {
        if league.nation == "England",
           let index = rules.tiers.value.tierLeagues.firstIndex(where: { $0.contains(league.name) }) { return index + 1 }
        guard let reputation = league.reputation else { return nil }
        return try LoanTiers.spans(in: leagues, rules: rules.tiers.value).firstIndex { $0.contains(reputation) }.map { $0 + 1 }
    }

    /// The tier his loan is aimed at and the one it falls back on, as the Loans tab places him.
    static func aimAndFallback(ability: Int, leagues: LoanLeagueCatalog, rules: LoanOutRules) throws
        -> (aim: Int, fallback: Int) {
        let lines = rules.gameLeagues.value
        return LoanTiers.aimAndFallback(ownTier: LoanTiers.ownTier(ability: ability, lines: lines), lines: lines,
                                        tierCount: rules.tiers.value.tierLeagues.count)
    }
}
