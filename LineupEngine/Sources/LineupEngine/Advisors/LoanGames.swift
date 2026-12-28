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

    /// A club whose league the game does not give: no matches to count, so starts are assumed.
    public struct Assumed: Equatable, Sendable {
        /// What a clear first choice starts in a month, and the share of games he starts.
        public let starts: Double
        public let share: Double

        public init(starts: Double, share: Double) { self.starts = starts; self.share = share }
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
    /// Set when there are no matches to count, for an English club with no league.
    public let assumed: Assumed?

    public init(scheduled: Int, likely: Int, fromLastSeason: Bool, months: Double, byCompetition: [Competition],
                notCounted: [LoanCupNotCounted], assumed: Assumed? = nil) {
        self.scheduled = scheduled; self.likely = likely; self.fromLastSeason = fromLastSeason; self.months = months
        self.byCompetition = byCompetition; self.notCounted = notCounted; self.assumed = assumed
    }

    /// The starts a month of a player starting `share` of them.
    public func startsAMonth(share: Double) -> Double {
        if let assumed { return assumed.starts * share / assumed.share }
        return share * Double(scheduled + likely) / months
    }

    static let daysAMonth = 30.4375

    /// An English club with no league plays below Enterprise North and South, and its games are assumed. Otherwise nil when
    /// the club's league is not running in the save.
    public static func read(bid: LoanBid, player: LoanBidPlayer?, club: LoanBidClub, asOf: Day,
                            rules all: LoanOutRules) -> LoanGames? {
        guard let league = club.league else {
            return club.isBelowNorthAndSouth ? assumed(bid: bid, asOf: asOf, rules: all) : nil
        }
        let rules = all.candidates.value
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
        // Games counted after the league's end add their months, or they would be spread over too few.
        let end = min(limit, [league.ends, counted.map(\.date).max()].compactMap { $0 }.max() ?? limit)
        // In summer the weeks before the league's first match are no part of the season he would play.
        let firstLeagueMatch = toCome.filter { $0.kind == .league }.map(\.date).min()
        let start = summer ? max(asOf, firstLeagueMatch ?? asOf) : asOf
        let names = Dictionary(grouping: counted, by: \.name)
        return LoanGames(scheduled: counted.count, likely: likely, fromLastSeason: false,
                         months: max(Double(start.days(to: end)) / daysAMonth, rules.leastMonths),
                         byCompetition: names.map { Competition(name: $0.key, count: $0.value.count) }.sorted { $0.name < $1.name },
                         notCounted: notCounted.sorted { $0.cup < $1.cup })
    }

    /// The months such loans were measured over, of this season or, from June, the next. Nil when they are over.
    private static func assumed(bid: LoanBid, asOf: Day, rules: LoanOutRules) -> LoanGames? {
        let season = Season(containing: asOf).startYear + (asOf.month == 6 ? 1 : 0)
        let numbers = rules.candidates.value
        let first = Day(year: season, month: numbers.noLeagueFromMonth, day: 1)!
        let last = Day(year: season + 1, month: numbers.noLeagueToMonth + 1, day: 1)!.adding(days: -1)
        let start = max(asOf, first), end = min(bid.ends ?? last, last)
        guard start < end else { return nil }
        return LoanGames(scheduled: 0, likely: 0, fromLastSeason: false,
                         months: max(Double(start.days(to: end)) / daysAMonth, numbers.leastMonths), byCompetition: [], notCounted: [],
                         assumed: Assumed(starts: numbers.noLeagueStartsAMonth, share: rules.fit.value.shares.firstClear))
    }
}

extension LoanBidClub {
    /// The game gives an English club no league when it plays under Enterprise North and South.
    var isBelowNorthAndSouth: Bool { league == nil && nation == "England" }
}

extension LoanCupNotCounted {
    public var cup: String {
        switch self {
        case .cupTied(let cup), .notAllowed(let cup), .notKnown(let cup): cup
        }
    }
}

/// One of the owner's players in the way of another at a club, and the positions they share.
public struct LoanShared: Equatable, Sendable {
    public let name: String
    /// In `Position.allCases` order.
    public let positions: [Position]

    public init(name: String, positions: [Position]) { self.name = name; self.positions = positions }
}

/// Why a club cannot suit a player.
public enum LoanUnsuitable: Equatable, Sendable {
    case leagueNotRunning
    /// The game gives the club no league, and it is not English: no such loan has been measured.
    case noRecordAbroad
    /// The game gives the club no league, and the bids do not say its nation.
    case nationNotKnown
    /// He would likely grow less there than by staying; `asFirstChoice` when its squad is not read and even a first
    /// choice's starts would leave him short.
    case growsLessThanStaying(likely: Double, staying: Double, asFirstChoice: Bool)
    /// Players of the owner's who share a position with him are on loan there now.
    case alreadyThere([LoanShared])
}

/// The clubs bidding to loan the owner's players: which suit each, how often he would start there, and the best
/// (docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md, Part 3).
public enum LoanCandidates {
    /// The loan tier of a league: an English one by its name, any other by its reputation; nil with neither.
    public static func tier(of league: LoanBidLeague, leagues: LoanLeagueCatalog, rules: LoanOutRules) throws -> Int? {
        if league.nation == "England",
           let index = rules.tiers.value.tierLeagues.firstIndex(where: { $0.contains(league.name) }) { return index + 1 }
        guard let reputation = league.reputation else { return nil }
        return try LoanTiers.spans(in: leagues, rules: rules.tiers.value).firstIndex { $0.contains(reputation) }.map { $0 + 1 }
    }

    /// The loan tier of a club: its league's, or for an English club with none the one below Enterprise North and South.
    static func tier(of club: LoanBidClub, leagues: LoanLeagueCatalog, rules: LoanOutRules) throws -> Int? {
        if club.isBelowNorthAndSouth {
            return rules.tiers.value.tierLeagues.firstIndex { $0.contains(LeagueNames.belowNorthAndSouth) }.map { $0 + 1 }
        }
        return try club.league.flatMap { try tier(of: $0, leagues: leagues, rules: rules) }
    }
}
