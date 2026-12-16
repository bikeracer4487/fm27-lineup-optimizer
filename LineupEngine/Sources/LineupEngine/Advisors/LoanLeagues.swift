import Foundation

/// One league a loanee can be sent to, as the Loans advice reads it: its competition reputation on the game's 0 to 200
/// scale (whose tenth, rounded down, is the level the FM24 match-points code reads), and its league games and months a
/// season (how many starts a regular starter there can get). A league outside England is one of ten reputation bands
/// (`ReputationBand`), which has no games or months of its own. Each carries the evidence and source of its reputation.
public struct LoanLeague: Equatable, Codable, Sendable {
    /// As FMRTE's league tab or the game names it.
    public let name: String
    public let nation: String
    public let reputation: Int
    /// Its league games and months a season; nil for a reputation band, whose leagues differ.
    public let gamesPerSeason: Int?
    public let monthsPerSeason: Int?
    public let evidence: Evidence
    public let source: String

    public init(name: String, nation: String, reputation: Int, gamesPerSeason: Int?, monthsPerSeason: Int?,
                evidence: Evidence, source: String) {
        self.name = name
        self.nation = nation
        self.reputation = reputation
        self.gamesPerSeason = gamesPerSeason
        self.monthsPerSeason = monthsPerSeason
        self.evidence = evidence
        self.source = source
    }

    /// The competition's level in the FM24 match-points code: reputation ÷ 10, rounded down, at least 1.
    public var level: Int { max(1, reputation / 10) }
}

/// Why the table of leagues cannot be read.
public enum LoanLeagueError: Error, Equatable, Sendable {
    case unreadable(String)
    case reputationOutOfRange(league: String, value: Int)
    /// Fewer than one league game a season, or months a season outside 1 to 12.
    case badFormat(league: String)
    case duplicateName(String)
    /// A reputation given for a name that is not one of the table's English leagues.
    case reputationNotSettable(league: String)
    /// A league the loan tiers name is not in the table (`LoanTierRules.tierLeagues`).
    case tierLeagueMissing(String)
    /// A tier's reputation (the mean of its leagues') is not above the next tier's, so the tiers' spans cannot be drawn.
    case reputationNotAbove(league: String, value: Double, next: String, nextValue: Double)
}

/// One of the game's ten words for a competition's reputation, each 20 points wide: how a league outside England is
/// chosen (the owner's reading of the game, 14 December 2026).
public enum ReputationBand: Int, CaseIterable, Sendable {
    case noRating = 1, poor, belowAverage, average, decent, fairlyGood, good, impressive, excellent, superb

    /// The nation every band is given: a band is any league that is not one of the table's English ones.
    public static let nation = "Abroad"
    /// The points a band is wide.
    public static let width = 20

    /// The game's word for it.
    public var word: String {
        switch self {
        case .noRating: "No Rating"
        case .poor: "Poor"
        case .belowAverage: "Below Average"
        case .average: "Average"
        case .decent: "Decent"
        case .fairlyGood: "Fairly Good"
        case .good: "Good"
        case .impressive: "Impressive"
        case .excellent: "Excellent"
        case .superb: "Superb"
        }
    }

    /// The reputations it holds: 20 points from its least, and the top band to the scale's end, 200.
    public var range: ClosedRange<Int> {
        let least = (rawValue - 1) * Self.width
        return least...(self == .superb ? 200 : least + Self.width - 1)
    }

    /// The reputation a band is placed at: ten points above its least (this design's call).
    public var middle: Int { range.lowerBound + Self.width / 2 }

    /// As the menus list it, and as a choice is saved: "Abroad: Good (120 to 139)".
    public var leagueName: String {
        self == .noRating ? "\(Self.nation): \(word) (under \(range.upperBound + 1))"
            : "\(Self.nation): \(word) (\(range.lowerBound) to \(range.upperBound))"
    }

    /// The band a reputation falls in; one outside the scale is taken at its nearer end.
    public static func containing(_ reputation: Int) -> ReputationBand {
        ReputationBand(rawValue: min(max(reputation, 0), 199) / width + 1)!
    }

    /// The band as a league of the table: placed at its middle, with no games or months.
    public var league: LoanLeague {
        LoanLeague(name: leagueName, nation: Self.nation, reputation: middle, gamesPerSeason: nil, monthsPerSeason: nil,
                   evidence: .fm27Observation,
                   source: "the game's ten words for a competition's reputation, each 20 points wide, as the owner read "
                       + "them in the game on 14 December 2026; placed at the band's middle, this design's call "
                       + "(docs/superpowers/specs/2026-12-14-fm27-reputation-bands-abroad-design.md)")
    }
}

extension LoanLeague {
    /// A reputation band, standing for every league outside England of that reputation.
    public var isBand: Bool { nation == ReputationBand.nation }

    /// The band this league is, when it is one.
    public var band: ReputationBand? {
        isBand ? ReputationBand.allCases.first { $0.leagueName == name } : nil
    }

    /// The league with a season of `games` over `months`: a band whose league's games the owner has given.
    public func playing(games: Int, months: Int) -> LoanLeague {
        LoanLeague(name: name, nation: nation, reputation: reputation, gamesPerSeason: games, monthsPerSeason: months,
                   evidence: evidence, source: source)
    }

    /// The league at another reputation.
    func with(reputation: Int) -> LoanLeague {
        LoanLeague(name: name, nation: nation, reputation: reputation, gamesPerSeason: gamesPerSeason,
                   monthsPerSeason: monthsPerSeason, evidence: evidence, source: source)
    }
}

extension LoanLeagueCatalog {
    /// The leagues named one by one, England's: every league that is not a band.
    public var english: [LoanLeague] { leagues.filter { !$0.isBand } }

    /// The table with each named English league at the reputation given (the owner brings them up to date each season,
    /// in Settings); the others, the bands and the order as they are. A name that is not one of the English leagues, a
    /// reputation off the scale, or figures the loan tiers cannot be drawn from (`LoanTiers.spans(in:rules:)`: each
    /// English league's above the next's) are refused.
    public func settingReputations(_ byName: [String: Int], tiers: LoanTierRules) throws -> LoanLeagueCatalog {
        for name in byName.keys.sorted() where !english.contains(where: { $0.name == name }) {
            throw LoanLeagueError.reputationNotSettable(league: name)
        }
        let set = try LoanLeagueCatalog(leagues: leagues.map { league in
            byName[league.name].map { league.with(reputation: $0) } ?? league
        })
        _ = try LoanTiers.spans(in: set, rules: tiers)
        return set
    }
}

/// The leagues a loan can be placed in: England's, named one by one in the file's order, then the ten reputation bands
/// that stand for every league elsewhere, highest first.
public struct LoanLeagueCatalog: Equatable, Sendable {
    public let leagues: [LoanLeague]

    private struct File: Decodable { let leagues: [LoanLeague] }

    public init(leagues: [LoanLeague]) throws {
        var seen: Set<String> = []
        for league in leagues {
            guard (0...200).contains(league.reputation) else {
                throw LoanLeagueError.reputationOutOfRange(league: league.name, value: league.reputation)
            }
            switch (league.gamesPerSeason, league.monthsPerSeason) {
            case (nil, nil): break
            case (let games?, let months?) where games >= 1 && (1...12).contains(months): break
            default: throw LoanLeagueError.badFormat(league: league.name)
            }
            guard seen.insert(league.name).inserted else { throw LoanLeagueError.duplicateName(league.name) }
        }
        self.leagues = leagues
    }

    public static func decode(_ data: Data) throws -> LoanLeagueCatalog {
        let file: File
        do {
            file = try JSONDecoder().decode(File.self, from: data)
        } catch {
            throw LoanLeagueError.unreadable(ErrorDescriptions.describe(error))
        }
        return try LoanLeagueCatalog(leagues: file.leagues)
    }

    /// The table bundled with the library: the file's English leagues, then the bands.
    public static func bundled() throws -> LoanLeagueCatalog {
        guard let url = Bundle.module.url(forResource: "loan_leagues", withExtension: "json") else {
            throw LoanLeagueError.unreadable("loan_leagues.json is missing from the bundle")
        }
        return try LoanLeagueCatalog(leagues: decode(Data(contentsOf: url)).leagues
            + ReputationBand.allCases.reversed().map(\.league))
    }

    /// The league of this name, compared after trimming spaces; nil when the table has none.
    public func league(named name: String) -> LoanLeague? {
        let wanted = name.trimmingCharacters(in: .whitespaces)
        return leagues.first { $0.name == wanted }
    }
}
