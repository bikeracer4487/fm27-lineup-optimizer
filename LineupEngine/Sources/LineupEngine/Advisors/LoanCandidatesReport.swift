import Foundation

/// One club's bid for one player, judged as far as what is known allows.
public struct LoanCandidate: Equatable, Sendable {
    public let bid: LoanBid
    public let club: LoanBidClub
    /// The loan tier of its league; nil when its reputation is not known.
    public let tier: Int?
    /// Nil when its league is not running, or it has none and its games cannot be assumed.
    public let games: LoanGames?
    /// Why it cannot suit him; nil when it may, or he is not held.
    public internal(set) var unsuitable: LoanUnsuitable?
    /// Nil until its squad is fetched, or when it cannot be read (`problem`).
    public let share: LoanShare?
    public let startsAMonth: Double?
    /// Nil without a figure for starts, or when his league's level is not known.
    public let growth: LoanGrowth?
    /// How much he would grow by staying instead; nil when he is not held.
    public let staying: LoanStaying?
    /// The Loans tab keeps him in England and its league is known to be elsewhere: said, never ruled out for it.
    public let isOutsideEngland: Bool
    /// Its main formation, when it has no place for him: said, never ruled out for it.
    public let noPlace: LoanNoPlace?
    /// Why the fetched squad gives no figure.
    public let problem: String?
    /// His to accept: his best club, or one he would grow about as much at.
    public internal(set) var isRecommended = false
    /// Who it is kept for instead, when it would be recommended but for them.
    public internal(set) var keptFor: [LoanShared] = []
    /// His likely growth there and staying's are within a point of each other (`LoanGrowthRules.levelWithin`): about
    /// level, and not ruled out. Nil when the club is ahead or behind by more, or ruled out for another reason.
    public internal(set) var level: LoanLevel?

    public init(bid: LoanBid, club: LoanBidClub, tier: Int?, games: LoanGames?, unsuitable: LoanUnsuitable?,
                share: LoanShare?, startsAMonth: Double?, growth: LoanGrowth?, staying: LoanStaying?,
                isOutsideEngland: Bool, noPlace: LoanNoPlace?, problem: String?, level: LoanLevel? = nil) {
        self.level = level
        self.bid = bid; self.club = club; self.tier = tier; self.games = games; self.unsuitable = unsuitable
        self.share = share; self.startsAMonth = startsAMonth; self.growth = growth; self.staying = staying
        self.isOutsideEngland = isOutsideEngland; self.noPlace = noPlace; self.problem = problem
    }
}

/// A loan and staying about level: his likely growth at the club, or a first choice's when its squad is not read,
/// against staying's.
public struct LoanLevel: Equatable, Sendable {
    public let likely: Double
    public let staying: Double
    public let asFirstChoice: Bool

    public init(likely: Double, staying: Double, asFirstChoice: Bool) {
        self.likely = likely; self.staying = staying; self.asFirstChoice = asFirstChoice
    }
}

/// What to do with a player's bids, each by its club's number, the best first.
public enum LoanBest: Equatable, Sendable {
    /// Every one to accept.
    case recommended([Int])
    /// Suitable squads are still to fetch.
    case bestSoFar([Int])
    case nothingFetched
    case noneSuitable
    /// Every club that suits him is kept for another of the owner's players.
    case noneLeft
    /// The app holds no such player.
    case notHeld

    /// The clubs recommended, for now or for good.
    public var clubs: [Int] {
        switch self {
        case .recommended(let clubs), .bestSoFar(let clubs): clubs
        case .nothingFetched, .noneSuitable, .noneLeft, .notHeld: []
        }
    }
}

public struct LoanCandidatePlayer: Equatable, Sendable {
    public let name: String
    /// The game's number for him.
    public let id: Int
    /// Nil when the app does not hold him.
    public let player: Player?
    /// Those recommended, best first; then the others read, those not fetched, and those ruled out.
    public let bids: [LoanCandidate]
    public let best: LoanBest

    public init(name: String, id: Int, player: Player?, bids: [LoanCandidate], best: LoanBest) {
        self.name = name; self.id = id; self.player = player; self.bids = bids; self.best = best
    }
}

/// A club left out of a player's recommendations for another of the owner's players.
public struct LoanLeftOut: Equatable, Sendable {
    public let club: Int
    public let player: String
    public let others: [LoanShared]
    /// They are on loan there now; otherwise the club is kept for them.
    public let alreadyThere: Bool

    public init(club: Int, player: String, others: [LoanShared], alreadyThere: Bool) {
        self.club = club; self.player = player; self.others = others; self.alreadyThere = alreadyThere
    }
}

/// One of the owner's players whose bids are left out: he is away on loan already, and the game's Transfer Activity keeps
/// listing the offers made for him before he went.
public struct LoanAway: Equatable, Sendable {
    public let name: String
    /// Where he is on loan.
    public let club: String
    /// How many bids were left out with him.
    public let bids: Int

    public init(name: String, club: String, bids: Int) { self.name = name; self.club = club; self.bids = bids }
}

public struct LoanCandidatesReport: Equatable, Sendable {
    /// By name. Those away on loan already are not among them.
    public let players: [LoanCandidatePlayer]
    /// By the club's name, then the player's.
    public let leftOut: [LoanLeftOut]
    /// Each club with a bid that may suit, whether or not it is fetched, by name.
    public let clubsToFetch: [Int]
    /// The players away on loan already, whose bids are not judged, by name.
    public let away: [LoanAway]

    public init(players: [LoanCandidatePlayer], leftOut: [LoanLeftOut], clubsToFetch: [Int], away: [LoanAway] = []) {
        self.players = players; self.leftOut = leftOut; self.clubsToFetch = clubsToFetch; self.away = away
    }
}

extension LoanCandidates {
    /// Every bid judged. `squads` are the clubs' squads fetched so far, by the club's number; `englandOnly` the players
    /// the Loans tab keeps in England, whose bids from abroad are flagged. The order of the inputs changes nothing.
    /// The bids for a player of the owner's who is away on loan already are left out and he is named in `away`: the
    /// game keeps listing his offers for a while after he has gone (the owner's report of 1 January 2027). Not in
    /// June, when his loan ends before one agreed then begins.
    /// A squad that cannot be read is that bid's `problem`. Throws what `LoanTiers.spans(in:rules:)` throws, and
    /// `RatingError.missingFamiliarity`.
    public static func report(bids: LoanBids, squads: [Int: [Player]], own: [Player], ownClub: String?,
                              englandOnly: Set<PlayerID>, leagues: LoanLeagueCatalog, asOf: Day,
                              parameters: EngineParameters, history: StartHistory = StartHistory([]),
                              friendlies: Set<FixtureID> = [], readings: [PlayerID: [FitnessReading]] = [:],
                              ages: [PlayerID: AgeSightings] = [:]) throws -> LoanCandidatesReport {
        let clubs = Dictionary(bids.clubs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let details = Dictionary(bids.players.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let own = own.sorted { $0.id.key < $1.id.key }

        let bar = parameters.outOfPositionBelow.value
        func positions(_ player: Player) throws -> Set<Position> {
            Set(try Position.allCases.filter { position in
                guard let familiarity = player.familiarity[position] else {
                    throw RatingError.missingFamiliarity(player: player.name, position: position)
                }
                return familiarity >= bar
            })
        }
        // A loan running in June ends before one agreed then begins.
        let loansRunOn = asOf.month != 6
        let out = loansRunOn ? Dictionary(grouping: own.filter { $0.loanedTo != nil }) { PlayerID.normalise($0.loanedTo!) } : [:]

        var players: [LoanCandidatePlayer] = []
        var away: [(id: Int, left: LoanAway)] = []
        var plays: [Int: Set<Position>] = [:]
        for (id, his) in Dictionary(grouping: bids.bids, by: \.player) {
            let name = his.map(\.playerName).min()!
            let player = held(id, name: name, among: own)
            if loansRunOn, let player, let club = player.loanedTo {
                away.append((id, LoanAway(name: player.name, club: club, bids: his.count)))
                continue
            }
            let hisPositions = try player.map(positions) ?? []
            plays[id] = hisPositions
            var candidates = try his.compactMap { bid in try clubs[bid.club].map { club in
                try judge(bid, by: club, player: player, plays: hisPositions, details: details[id], squad: squads[club.id], own: own, ownClub: ownClub,
                          englandOnly: player.map { englandOnly.contains($0.id) } ?? false, leagues: leagues, asOf: asOf,
                          parameters: parameters, history: history, friendlies: friendlies, readings: readings, ages: ages)
            } }
            guard let player else {
                players.append(LoanCandidatePlayer(name: name, id: id, player: nil,
                                                   bids: candidates.map(\.candidate).sorted { precedes($0.club, $1.club) }, best: .notHeld))
                continue
            }
            for index in candidates.indices where candidates[index].candidate.unsuitable == nil {
                let there = try (out[PlayerID.normalise(candidates[index].candidate.club.name)] ?? []).filter { $0.id != player.id }
                    .compactMap { try shared($0.name, hisPositions, positions($0)) }
                if !there.isEmpty {
                    candidates[index].candidate.unsuitable = .alreadyThere(there.sorted { $0.name < $1.name })
                    // Ruled out: not also a choice that is level with staying.
                    candidates[index].candidate.level = nil
                }
            }
            let sorted = candidates.map { ($0.candidate, rank($0.candidate, atMost: $0.atMost)) }.sorted { a, b in
                a.1 != b.1 ? a.1.lexicographicallyPrecedes(b.1) : precedes(a.0.club, b.0.club)
            }.map(\.0)
            players.append(LoanCandidatePlayer(name: player.name, id: id, player: player, bids: sorted, best: .nothingFetched))
        }
        players.sort { a, b in
            let an = PlayerID.normalise(a.name), bn = PlayerID.normalise(b.name)
            return an != bn ? an < bn : a.id < b.id
        }
        players = allocate(players, plays: plays, within: parameters.loanOutRules.value.candidates.value.acceptWithin)

        let suitable = Set(players.filter { $0.player != nil }.flatMap { $0.bids.filter { $0.unsuitable == nil }.map(\.club.id) })
        let toFetch = suitable.compactMap { clubs[$0] }.sorted(by: precedes)
        let leftOut = players.flatMap { one in
            one.bids.compactMap { bid -> (club: LoanBidClub, left: LoanLeftOut)? in
                if case .alreadyThere(let others)? = bid.unsuitable {
                    return (bid.club, LoanLeftOut(club: bid.club.id, player: one.name, others: others, alreadyThere: true))
                }
                return bid.keptFor.isEmpty ? nil
                    : (bid.club, LoanLeftOut(club: bid.club.id, player: one.name, others: bid.keptFor, alreadyThere: false))
            }
        }
        // The players are by name already, so their place settles two of one club.
        let ordered = leftOut.enumerated().sorted { a, b in
            a.element.club.id != b.element.club.id ? precedes(a.element.club, b.element.club) : a.offset < b.offset
        }.map(\.element.left)
        away.sort { a, b in
            let an = PlayerID.normalise(a.left.name), bn = PlayerID.normalise(b.left.name)
            return an != bn ? an < bn : a.id < b.id
        }
        return LoanCandidatesReport(players: players, leftOut: ordered, clubsToFetch: toFetch.map(\.id), away: away.map(\.left))
    }

    private static func shared(_ name: String, _ a: Set<Position>, _ b: Set<Position>) -> LoanShared? {
        let both = Position.allCases.filter { a.contains($0) && b.contains($0) }
        return both.isEmpty ? nil : LoanShared(name: name, positions: both)
    }

    /// The players with the clubs each should accept, those first; `plays` is each one's positions, by his number.
    private static func allocate(_ players: [LoanCandidatePlayer], plays: [Int: Set<Position>], within margin: Double) -> [LoanCandidatePlayer] {
        func offers(_ one: LoanCandidatePlayer) -> [LoanAllocation.Offer] {
            guard one.player != nil else { return [] }
            return one.bids.compactMap { bid in
                guard bid.unsuitable == nil, let growth = bid.growth?.ability else { return nil }
                return .init(club: bid.club.id, growth: growth, gain: max(growth - (bid.staying?.ability ?? 0), 0))
            }
        }
        let clubs = LoanAllocation.clubs(for: players.map { .init(positions: plays[$0.id] ?? [], offers: offers($0)) }, within: margin)
        return zip(players.indices, players).map { index, one in
            guard one.player != nil else { return one }
            let mine = clubs[index]
            let most = one.bids.filter { mine.contains($0.club.id) }.compactMap { $0.growth?.ability }.max()
            let bids = one.bids.map { bid in
                var bid = bid
                bid.isRecommended = mine.contains(bid.club.id)
                if !bid.isRecommended, bid.unsuitable == nil, let growth = bid.growth?.ability, most.map({ $0 - growth < margin }) ?? true {
                    bid.keptFor = players.indices.filter { $0 != index && clubs[$0].contains(bid.club.id) }
                        .compactMap { shared(players[$0].name, plays[one.id] ?? [], plays[players[$0].id] ?? []) }
                }
                return bid
            }
            let sorted = bids.filter(\.isRecommended) + bids.filter { !$0.isRecommended }
            return LoanCandidatePlayer(name: one.name, id: one.id, player: one.player, bids: sorted, best: best(of: sorted))
        }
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
    private static func judge(_ bid: LoanBid, by club: LoanBidClub, player: Player?, plays: Set<Position>, details: LoanBidPlayer?,
                              squad: [Player]?, own: [Player], ownClub: String?, englandOnly: Bool,
                              leagues: LoanLeagueCatalog, asOf: Day, parameters: EngineParameters,
                              history: StartHistory, friendlies: Set<FixtureID>, readings: [PlayerID: [FitnessReading]],
                              ages: [PlayerID: AgeSightings]) throws
        -> (candidate: LoanCandidate, atMost: Double?) {
        let rules = parameters.loanOutRules.value
        let games = LoanGames.read(bid: bid, player: details, club: club, asOf: asOf, rules: rules)
        let tier = try self.tier(of: club, leagues: leagues, rules: rules)
        var unsuitable: LoanUnsuitable?
        var level: LoanLevel?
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
            // One without Professionalism has no estimate, and the bid says why.
            var professionalism = 0
            var stays: LoanStaying?
            do {
                professionalism = try self.professionalism(of: player)
                stays = try self.staying(player, bid: bid, asOf: asOf, rules: rules, history: history, friendlies: friendlies,
                                         readings: readings[player.id] ?? [], ownClub: ownClub, ages: ages[player.id])
            } catch {
                problem = ErrorDescriptions.describe(error)
            }
            staying = stays
            if let games, let tier, let stays {
                // Last season's games may cover more months than are left of this one.
                let months = games.fromLastSeason ? min(games.months, stays.months) : games.months
                func grows(_ starts: Double) -> LoanGrowth {
                    self.growth(age: player.age, ability: player.currentAbility, potential: player.potentialAbility,
                                professionalism: professionalism, tier: tier, startsAMonth: starts, months: months,
                                rules: rules)
                }
                growth = starts.map(grows)
                atMost = grows(games.startsAMonth(share: rules.fit.value.shares.firstClear)).ability
            }
            if games == nil {
                unsuitable = club.league != nil || club.isBelowNorthAndSouth ? .leagueNotRunning
                    : club.nation == nil ? .nationNotKnown : .noRecordAbroad
            } else if let likely = growth?.ability ?? atMost, let staying {
                // Ruled out only when staying is ahead by more than a point; within a point either way the two are
                // about level and the choice is the owner's (his choice of 1 January 2027).
                let margin = rules.growth.value.levelWithin + LoanOut.growthNoise
                if staying.ability - likely > margin {
                    unsuitable = .growsLessThanStaying(likely: likely, staying: staying.ability, asFirstChoice: growth == nil)
                } else if likely - staying.ability <= margin {
                    level = LoanLevel(likely: likely, staying: staying.ability, asFirstChoice: growth == nil)
                }
            }
        }
        let isAbroad = englandOnly && (club.league?.nation ?? club.nation).map { $0 != "England" } ?? false
        return (LoanCandidate(bid: bid, club: club, tier: tier, games: games, unsuitable: unsuitable, share: share,
                              startsAMonth: starts, growth: growth, staying: staying, isOutsideEngland: isAbroad,
                              noPlace: player == nil ? nil : noPlace(in: club, for: plays), problem: problem, level: level),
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
        guard !suitable.isEmpty else { return .noneSuitable }
        let recommended = suitable.filter(\.isRecommended).map(\.club.id)
        let more = suitable.contains { $0.share == nil && $0.problem == nil }
        guard !recommended.isEmpty else { return more || !suitable.contains { !$0.keptFor.isEmpty } ? .nothingFetched : .noneLeft }
        return more ? .bestSoFar(recommended) : .recommended(recommended)
    }
}
