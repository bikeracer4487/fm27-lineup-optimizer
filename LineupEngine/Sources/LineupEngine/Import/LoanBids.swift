import Foundation

/// The loan bids on the owner's players and the clubs making them, as the Loan Scout plugin gathers them from the game
/// (docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md, Part 1). A value the game did not give is nil,
/// never 0. Players and clubs are named by the game's own numbers, which are FMRTE's.
public struct LoanBids: Equatable, Codable, Sendable {
    /// The game's day when they were gathered.
    public var gameDate: Day
    public var ownClub: String
    public var bids: [LoanBid]
    public var players: [LoanBidPlayer]
    public var clubs: [LoanBidClub]

    public init(gameDate: Day, ownClub: String, bids: [LoanBid], players: [LoanBidPlayer], clubs: [LoanBidClub]) {
        self.gameDate = gameDate; self.ownClub = ownClub; self.bids = bids; self.players = players; self.clubs = clubs
    }

    public func club(_ id: Int) -> LoanBidClub? { clubs.first { $0.id == id } }
}

/// One club's bid to loan one player.
public struct LoanBid: Equatable, Codable, Sendable {
    public var player: Int
    public var playerName: String
    public var club: Int
    /// As the game words it: "End of season".
    public var length: String
    /// The day the loan would end, when the game gives one.
    public var ends: Day?
    /// The playing time promised: "Star Player".
    public var status: String?
    public var canPlayInCups: Bool?
    /// As the game shows it.
    public var fee: String?
    /// The percentage of his wages the club would pay.
    public var wageShare: Int?

    public init(player: Int, playerName: String, club: Int, length: String, ends: Day? = nil, status: String? = nil,
                canPlayInCups: Bool? = nil, fee: String? = nil, wageShare: Int? = nil) {
        self.player = player; self.playerName = playerName; self.club = club; self.length = length; self.ends = ends
        self.status = status; self.canPlayInCups = canPlayInCups; self.fee = fee; self.wageShare = wageShare
    }
}

public struct LoanBidPlayer: Equatable, Codable, Sendable {
    public var id: Int
    /// The competitions he has appeared in this season; nil when the game did not say.
    public var playedIn: [Int]?

    public init(id: Int, playedIn: [Int]? = nil) { self.id = id; self.playedIn = playedIn }
}

public struct LoanBidClub: Equatable, Codable, Sendable {
    public var id: Int
    public var name: String
    /// Nil when the game did not say, as in files older than Loan Scout 0.1.3.
    public var nation: String?
    /// Nil when the game has no league for the club.
    public var league: LoanBidLeague?
    public var leagueGamesPlayed: Int?
    public var inPossession: [LoanBidFormation]
    public var outOfPossession: [LoanBidFormation]
    /// The matches to come.
    public var fixtures: [LoanBidFixture]
    /// The days of last season's league games.
    public var lastSeason: [Day]
    /// The club's players and their league starts this season.
    public var starts: [LoanBidStarter]

    public init(id: Int, name: String, nation: String? = nil, league: LoanBidLeague? = nil, leagueGamesPlayed: Int? = nil,
                inPossession: [LoanBidFormation] = [], outOfPossession: [LoanBidFormation] = [],
                fixtures: [LoanBidFixture] = [], lastSeason: [Day] = [], starts: [LoanBidStarter] = []) {
        self.id = id; self.name = name; self.nation = nation; self.league = league; self.leagueGamesPlayed = leagueGamesPlayed
        self.inPossession = inPossession; self.outOfPossession = outOfPossession; self.fixtures = fixtures
        self.lastSeason = lastSeason; self.starts = starts
    }
}

public struct LoanBidLeague: Equatable, Codable, Sendable {
    public var id: Int
    public var name: String
    public var nation: String?
    /// 0 to 200.
    public var reputation: Int?
    /// Whether the game has this season's matches arranged.
    public var scheduled: Bool?
    public var ends: Day?

    public init(id: Int, name: String, nation: String? = nil, reputation: Int? = nil, scheduled: Bool? = nil,
                ends: Day? = nil) {
        self.id = id; self.name = name; self.nation = nation; self.reputation = reputation
        self.scheduled = scheduled; self.ends = ends
    }
}

/// A formation the club has used this season, in or out of possession.
public struct LoanBidFormation: Equatable, Codable, Sendable {
    public var name: String
    /// The percentage of its minutes, 0 to 100.
    public var share: Double
    /// Eleven, the goalkeeper first.
    public var positions: [Position]
    /// The games it began in this formation; nil when the game did not say, as in files older than Loan Scout 0.1.4.
    public var started: Int?

    public init(name: String, share: Double, positions: [Position], started: Int? = nil) {
        self.name = name; self.share = share; self.positions = positions; self.started = started
    }
}

public struct LoanBidFixture: Equatable, Codable, Sendable {
    public enum Kind: String, Codable, Sendable { case league, cup, friendly }

    public var date: Day
    public var competition: Int
    public var name: String
    public var kind: Kind

    public init(date: Day, competition: Int, name: String, kind: Kind) {
        self.date = date; self.competition = competition; self.name = name; self.kind = kind
    }
}

public struct LoanBidStarter: Equatable, Codable, Sendable {
    public var id: Int
    public var name: String
    public var league: Int

    public init(id: Int, name: String, league: Int) { self.id = id; self.name = name; self.league = league }
}

/// Why the bids file cannot be used.
public enum LoanBidsError: Error, Equatable, Sendable {
    case unreadable(String)
    case newerVersion(Int)
    /// A value out of its range, or a formation not of eleven positions this tool knows, the goalkeeper first.
    case badValue(club: String, field: String)
    /// A bid from a club the file does not describe.
    case clubMissing(Int)
    case duplicateClub(Int)
}

extension LoanBids {
    /// The version of the file this tool reads.
    static let version = 1

    private struct Header: Decodable { let version: Int }

    /// The formations' positions as text, so an unknown one can be named with its club.
    private struct Names: Decodable {
        struct Club: Decodable {
            let name: String
            let inPossession: [Formation]
            let outOfPossession: [Formation]
        }
        struct Formation: Decodable { let positions: [String] }
        let clubs: [Club]
    }

    /// Reads the plugin's file. Throws `LoanBidsError`.
    public static func decode(_ data: Data) throws -> LoanBids {
        let decoder = JSONDecoder()
        let bids: LoanBids
        do {
            let version = try decoder.decode(Header.self, from: data).version
            guard version <= Self.version else { throw LoanBidsError.newerVersion(version) }
            for club in try decoder.decode(Names.self, from: data).clubs {
                for formation in club.inPossession + club.outOfPossession {
                    guard formation.positions.count == 11, formation.positions[0] == Position.goalkeeper.rawValue,
                          formation.positions.allSatisfy({ Position(rawValue: $0) != nil })
                    else { throw LoanBidsError.badValue(club: club.name, field: "positions") }
                }
            }
            bids = try decoder.decode(LoanBids.self, from: data)
        } catch let error as LoanBidsError {
            throw error
        } catch {
            throw LoanBidsError.unreadable(ErrorDescriptions.describe(error))
        }
        try bids.check()
        return bids
    }

    private func check() throws {
        var seen: Set<Int> = []
        for club in clubs {
            guard seen.insert(club.id).inserted else { throw LoanBidsError.duplicateClub(club.id) }
            func require(_ holds: Bool, _ field: String) throws {
                guard holds else { throw LoanBidsError.badValue(club: club.name, field: field) }
            }
            try require(club.league?.reputation.map { (0...200).contains($0) } ?? true, "reputation")
            try require(club.leagueGamesPlayed ?? 0 >= 0, "leagueGamesPlayed")
            try require((club.inPossession + club.outOfPossession).allSatisfy { (0...100).contains($0.share) }, "share")
            try require((club.inPossession + club.outOfPossession).allSatisfy { $0.started ?? 0 >= 0 }, "started")
            try require(club.starts.allSatisfy { $0.league >= 0 }, "starts")
        }
        for bid in bids where !seen.contains(bid.club) { throw LoanBidsError.clubMissing(bid.club) }
    }
}
