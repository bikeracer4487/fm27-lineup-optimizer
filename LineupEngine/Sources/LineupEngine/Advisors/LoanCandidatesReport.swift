import Foundation

/// One club's bid for one player, judged as far as what is known allows.
public struct LoanCandidate: Equatable, Sendable {
    public let bid: LoanBid
    public let club: LoanBidClub
    /// The loan tier of its league; nil when its reputation is not known.
    public let tier: Int?
    /// Nil when its league is not running.
    public let games: LoanGames?
    /// Why it cannot suit him; nil when it may, or he is not held.
    public let unsuitable: LoanUnsuitable?
    /// Nil until its squad is fetched, or when it cannot be read (`problem`).
    public let share: LoanShare?
    public let startsAMonth: Double?
    /// Nil without a figure for starts, or when his league's level is not known.
    public let growth: LoanGrowth?
    /// How much he would grow by staying instead; nil when he is not held.
    public let staying: LoanStaying?
    /// The Loans tab keeps him in England and its league is known to be elsewhere: said, never ruled out for it.
    public let isOutsideEngland: Bool
    /// Why the fetched squad gives no figure.
    public let problem: String?

    public init(bid: LoanBid, club: LoanBidClub, tier: Int?, games: LoanGames?, unsuitable: LoanUnsuitable?,
                share: LoanShare?, startsAMonth: Double?, growth: LoanGrowth?, staying: LoanStaying?,
                isOutsideEngland: Bool, problem: String?) {
        self.bid = bid; self.club = club; self.tier = tier; self.games = games; self.unsuitable = unsuitable
        self.share = share; self.startsAMonth = startsAMonth; self.growth = growth; self.staying = staying
        self.isOutsideEngland = isOutsideEngland; self.problem = problem
    }
}

/// The best of a player's bids, each by its club's number.
public enum LoanBest: Equatable, Sendable {
    case recommended(Int)
    /// Suitable squads are still to fetch.
    case bestSoFar(Int)
    case nothingFetched
    case noneSuitable
    /// The app holds no such player.
    case notHeld

    /// The club recommended, for now or for good.
    public var club: Int? {
        switch self {
        case .recommended(let club), .bestSoFar(let club): club
        case .nothingFetched, .noneSuitable, .notHeld: nil
        }
    }
}

public struct LoanCandidatePlayer: Equatable, Sendable {
    public let name: String
    /// The game's number for him.
    public let id: Int
    /// Nil when the app does not hold him.
    public let player: Player?
    /// Best first; then those not fetched, the better league first; then those ruled out, by name.
    public let bids: [LoanCandidate]
    public let best: LoanBest

    public init(name: String, id: Int, player: Player?, bids: [LoanCandidate], best: LoanBest) {
        self.name = name; self.id = id; self.player = player; self.bids = bids; self.best = best
    }
}

/// One club that could take two or more of the owner's players of one position.
public struct LoanClash: Equatable, Sendable {
    public struct NextBest: Equatable, Sendable {
        public let player: String
        /// Nil when no other squad fetched would grow him more than staying.
        public let club: Int?

        public init(player: String, club: Int?) { self.player = player; self.club = club }
    }

    public let club: Int
    /// In `Position.allCases` order.
    public let positions: [Position]
    /// Those with a bid from it that may suit, by name.
    public let players: [String]
    /// The owner's players of the position on loan there now.
    public let alreadyThere: [String]
    /// The club is the best bid for two of them, or for one with another there already.
    public let recommended: Bool
    /// For each player it is the best bid for; empty unless `recommended`.
    public let nextBest: [NextBest]

    public init(club: Int, positions: [Position], players: [String], alreadyThere: [String], recommended: Bool,
                nextBest: [NextBest]) {
        self.club = club; self.positions = positions; self.players = players; self.alreadyThere = alreadyThere
        self.recommended = recommended; self.nextBest = nextBest
    }
}

public struct LoanCandidatesReport: Equatable, Sendable {
    /// By name.
    public let players: [LoanCandidatePlayer]
    /// Those between recommendations first, then by the club's name.
    public let clashes: [LoanClash]
    /// Each club with a bid that may suit, whether or not it is fetched, by name.
    public let clubsToFetch: [Int]

    public init(players: [LoanCandidatePlayer], clashes: [LoanClash], clubsToFetch: [Int]) {
        self.players = players; self.clashes = clashes; self.clubsToFetch = clubsToFetch
    }
}

extension LoanCandidates {
    /// Every bid judged. `squads` are the clubs' squads fetched so far, by the club's number; `englandOnly` the players
    /// the Loans tab keeps in England, whose bids from abroad are flagged. The order of the inputs changes nothing.
    /// A squad that cannot be read is that bid's `problem`. Throws what `LoanTiers.spans(in:rules:)` throws, and `RatingError.missingFamiliarity`.
    public static func report(bids: LoanBids, squads: [Int: [Player]], own: [Player], ownClub: String?,
                              englandOnly: Set<PlayerID>, leagues: LoanLeagueCatalog, asOf: Day,
                              parameters: EngineParameters) throws -> LoanCandidatesReport {
        let clubs = Dictionary(bids.clubs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let details = Dictionary(bids.players.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let own = own.sorted { $0.id.key < $1.id.key }

        var players: [LoanCandidatePlayer] = []
        for (id, his) in Dictionary(grouping: bids.bids, by: \.player) {
            let name = his.map(\.playerName).min()!
            let player = held(id, name: name, among: own)
            let candidates = try his.compactMap { bid in try clubs[bid.club].map { club in
                try judge(bid, by: club, player: player, details: details[id], squad: squads[club.id], own: own, ownClub: ownClub,
                          englandOnly: player.map { englandOnly.contains($0.id) } ?? false, leagues: leagues, asOf: asOf,
                          parameters: parameters)
            } }
            guard let player else {
                players.append(LoanCandidatePlayer(name: name, id: id, player: nil,
                                                   bids: candidates.map(\.candidate).sorted { precedes($0.club, $1.club) }, best: .notHeld))
                continue
            }
            let sorted = candidates.map { ($0.candidate, rank($0.candidate, atMost: $0.atMost)) }.sorted { a, b in
                a.1 != b.1 ? a.1.lexicographicallyPrecedes(b.1) : precedes(a.0.club, b.0.club)
            }.map(\.0)
            players.append(LoanCandidatePlayer(name: player.name, id: id, player: player, bids: sorted, best: best(of: sorted)))
        }
        players.sort { a, b in
            let an = PlayerID.normalise(a.name), bn = PlayerID.normalise(b.name)
            return an != bn ? an < bn : a.id < b.id
        }

        let suitable = Set(players.filter { $0.player != nil }.flatMap { $0.bids.filter { $0.unsuitable == nil }.map(\.club.id) })
        let toFetch = suitable.compactMap { clubs[$0] }.sorted(by: precedes)
        let clashes = try toFetch.flatMap { try self.clashes(at: $0, players: players, own: own, parameters: parameters) }
        return LoanCandidatesReport(players: players, clashes: clashes.filter(\.recommended) + clashes.filter { !$0.recommended },
                                    clubsToFetch: toFetch.map(\.id))
    }

    /// The owner's player of the game's number, else the only one of his name.
    private static func held(_ id: Int, name: String, among own: [Player]) -> Player? {
        if let found = own.first(where: { $0.id == .fmrte(id) }) { return found }
        let wanted = PlayerID.normalise(name)
        let named = own.filter { $0.id.fmrteID == nil && PlayerID.normalise($0.name) == wanted }
        return named.count == 1 ? named[0] : nil
    }

    private static func precedes(_ a: LoanBidClub, _ b: LoanBidClub) -> Bool {
        let an = PlayerID.normalise(a.name), bn = PlayerID.normalise(b.name)
        return an != bn ? an < bn : a.id < b.id
    }

    /// The bid judged, and the growth of a first choice there: nil when he is not held or the league's level is not known.
    private static func judge(_ bid: LoanBid, by club: LoanBidClub, player: Player?, details: LoanBidPlayer?,
                              squad: [Player]?, own: [Player], ownClub: String?, englandOnly: Bool,
                              leagues: LoanLeagueCatalog, asOf: Day, parameters: EngineParameters) throws
        -> (candidate: LoanCandidate, atMost: Double?) {
        let rules = parameters.loanOutRules.value
        let games = LoanGames.read(bid: bid, player: details, club: club, asOf: asOf, rules: rules.candidates.value)
        let tier = try club.league.flatMap { try self.tier(of: $0, leagues: leagues, rules: rules) }
        var unsuitable: LoanUnsuitable?
        var share: LoanShare?
        var problem: String?
        if let player {
            if let squad {
                do {
                    share = try self.share(player: player, theirs: squad, club: club, own: own, ownClub: ownClub, asOf: asOf,
                                           parameters: parameters)
                    if share == nil { problem = AdvisorText.loanNoFormation }
                } catch {
                    problem = ErrorDescriptions.describe(error)
                }
            }
        }
        let starts = share.flatMap { share in games.map { $0.startsAMonth(share: share.share) } }
        var growth: LoanGrowth?, staying: LoanStaying?, atMost: Double?
        if let player {
            let stays = self.staying(player, bid: bid, asOf: asOf, rules: rules)
            staying = stays
            if let games, let tier {
                // Last season's games may cover more months than are left of this one.
                let months = games.fromLastSeason ? min(games.months, stays.months) : games.months
                func grows(_ starts: Double) -> LoanGrowth {
                    self.growth(age: player.age, ability: player.currentAbility, potential: player.potentialAbility, tier: tier,
                                startsAMonth: starts, months: months, rules: rules)
                }
                growth = starts.map(grows)
                atMost = grows(games.startsAMonth(share: rules.fit.value.shares.firstClear)).ability
            }
            if games == nil {
                unsuitable = .leagueNotRunning
            } else if let likely = growth?.ability ?? atMost, let staying, likely + LoanOut.startsNoise < staying.ability {
                unsuitable = .growsLessThanStaying(likely: likely, staying: staying.ability, asFirstChoice: growth == nil)
            }
        }
        let isAbroad = englandOnly && club.league?.nation.map { $0 != "England" } ?? false
        return (LoanCandidate(bid: bid, club: club, tier: tier, games: games, unsuitable: unsuitable, share: share,
                              startsAMonth: starts, growth: growth, staying: staying, isOutsideEngland: isAbroad, problem: problem),
                atMost)
    }

    /// Lower is better, compared figure by figure: those with a figure for growth, then those whose squad is not read, by the
    /// growth of a first choice, then those read in a league whose level is not known, then ruled out. Among equals more
    /// starts, then the higher reputation. Growth and starts are compared to a millionth, so rounding never decides.
    private static func rank(_ candidate: LoanCandidate, atMost: Double?) -> [Double] {
        func down(_ value: Double) -> Double { -(value * 1e6).rounded() }
        guard candidate.unsuitable == nil else { return [3, 0, 0, 0] }
        let reputation = -Double(candidate.club.league?.reputation ?? -1)
        let starts = candidate.startsAMonth.map(down) ?? 0
        if let growth = candidate.growth { return [0, down(growth.ability), starts, reputation] }
        return [candidate.startsAMonth == nil ? 1 : 2, atMost.map(down) ?? 1, starts, reputation]
    }

    private static func best(of bids: [LoanCandidate]) -> LoanBest {
        let suitable = bids.filter { $0.unsuitable == nil }
        guard let first = suitable.first else { return .noneSuitable }
        guard first.growth != nil else { return .nothingFetched }
        return suitable.contains { $0.share == nil && $0.problem == nil } ? .bestSoFar(first.club.id) : .recommended(first.club.id)
    }

    /// The groups of the owner's players at `club` sharing a position, each group once with every position it shares; a
    /// group within a larger one is not said again.
    private static func clashes(at club: LoanBidClub, players: [LoanCandidatePlayer], own: [Player],
                                parameters: EngineParameters) throws -> [LoanClash] {
        let bidding = players.filter { one in one.player != nil && one.bids.contains { $0.club.id == club.id && $0.unsuitable == nil } }
        let name = PlayerID.normalise(club.name)
        let there = own.filter { player in
            player.loanedTo.map(PlayerID.normalise) == name && !bidding.contains { $0.player?.id == player.id }
        }
        guard !bidding.isEmpty, bidding.count + there.count >= 2 else { return [] }
        let bar = parameters.outOfPositionBelow.value
        func plays(_ player: Player, _ position: Position) throws -> Bool {
            guard let familiarity = player.familiarity[position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: position)
            }
            return familiarity >= bar
        }
        var groups: [(members: Set<PlayerID>, positions: [Position])] = []
        for position in Position.allCases {
            let members = Set(try (bidding.compactMap(\.player) + there).filter { try plays($0, position) }.map(\.id))
            guard members.count >= 2, bidding.contains(where: { members.contains($0.player!.id) }) else { continue }
            if let same = groups.firstIndex(where: { $0.members == members }) {
                groups[same].positions.append(position)
            } else {
                groups.append((members, [position]))
            }
        }
        return groups.filter { group in !groups.contains { $0.members.isStrictSuperset(of: group.members) } }.map { group in
            let those = bidding.filter { group.members.contains($0.player!.id) }
            let already = there.filter { group.members.contains($0.id) }.map(\.name).sorted()
            let chosen = those.filter { $0.best.club == club.id }
            let recommended = chosen.count >= 2 || (chosen.count == 1 && !already.isEmpty)
            let next = !recommended ? [] : chosen.map { one in
                LoanClash.NextBest(player: one.name, club: one.bids.first {
                    $0.club.id != club.id && $0.unsuitable == nil && $0.growth != nil
                }?.club.id)
            }
            return LoanClash(club: club.id, positions: group.positions, players: those.map(\.name), alreadyThere: already,
                             recommended: recommended, nextBest: next)
        }
    }
}
