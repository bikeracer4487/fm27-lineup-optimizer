import Foundation

/// What the Loans tab would ask of him in the loan club's league, for the line beside the estimate.
public struct LoanAsked: Equatable, Sendable {
    /// Starts a month (`LoanOut.startsAsked`).
    public let needed: Double
    public let judgement: LoanJudgement

    public init(needed: Double, judgement: LoanJudgement) {
        self.needed = needed
        self.judgement = judgement
    }
}

/// Why a pasted loan club's squad, or the formation, cannot be read.
public enum LoanFitError: Error, Equatable, Sendable {
    /// The rows carry no club and the club field is blank.
    case noClubName
    /// More than half the rows are the owner's players, or the rows' club is his.
    case ownSquadPasted
    /// The club's players counted besides him: fewer than eleven.
    case tooFewPlayers(Int)
    /// The formation's positions, when not eleven.
    case notElevenPositions(Int)
    case noGoalkeeperFirst
}

/// His place at the loan club, at his best position of the formation.
public enum LoanFitPlace: Equatable, Sendable {
    /// In the club's eleven at this position; `margin` is his ability less that of the player who comes into the eleven
    /// when it is chosen without him, nil when nobody does.
    case first(Position, margin: Int?)
    /// The first player after the position's places; `behind` is the weakest holder's ability less his.
    case second(Position, behind: Int)
    /// Further down: `place` is his choice, 3 for the third (one more than the players ahead of him, less the
    /// position's places beyond the first); `behind` as for the second choice.
    case lower(Position, place: Int, behind: Int)
    /// No position of the formation is one he is comfortable at.
    case notComfortable
}

/// One player in a position's depth chart.
public struct LoanFitRow: Equatable, Sendable {
    public let name: String
    public let ability: Int
    public let isHim: Bool
    /// One of the owner's players pasted with the club: his loanee there.
    public let isYours: Bool
    /// He holds one of this position's places in the club's eleven.
    public let holdsAPlace: Bool
    /// Where he starts in the eleven, when that is another position; nil when he holds a place here or is not in it.
    public let startsAt: Position?

    public init(name: String, ability: Int, isHim: Bool, isYours: Bool, holdsAPlace: Bool, startsAt: Position?) {
        self.name = name
        self.ability = ability
        self.isHim = isHim
        self.isYours = isYours
        self.holdsAPlace = holdsAPlace
        self.startsAt = startsAt
    }
}

/// A position of the formation he is comfortable at: its places and every counted player comfortable there, by ability.
public struct LoanFitChart: Equatable, Sendable {
    public let position: Position
    public let places: Int
    public let rows: [LoanFitRow]

    public init(position: Position, places: Int, rows: [LoanFitRow]) {
        self.position = position
        self.places = places
        self.rows = rows
    }
}

/// One place of the club's eleven as the tool reads it.
public struct LoanFitSlot: Equatable, Sendable {
    public let position: Position
    /// Nil when no player is left to fill it.
    public let name: String?
    public let ability: Int?
    /// Nobody comfortable there was left, so the best player remaining takes it.
    public let outOfPosition: Bool

    public init(position: Position, name: String?, ability: Int?, outOfPosition: Bool) {
        self.position = position
        self.name = name
        self.ability = ability
        self.outOfPosition = outOfPosition
    }
}

/// Whether he would start for a pasted loan club, and how often.
public struct LoanFitReport: Equatable, Sendable {
    /// The club's name as used: from the rows, or as the owner typed it.
    public let club: String
    public let player: PlayerID
    public let place: LoanFitPlace
    /// The share of league games he would start; nil when he is not comfortable at any position of the formation.
    public let share: Double?
    /// `share` over the league's months; nil with no league or no share.
    public let startsAMonth: Double?
    public let league: LoanLeague?
    public let asked: LoanAsked?
    /// His positions of the formation, in the formation's order.
    public let charts: [LoanFitChart]
    /// The club's eleven with him in the squad, in the formation's order.
    public let eleven: [LoanFitSlot]
    /// The club's players counted, besides him.
    public let counted: Int
    /// Rows left out because they are away on loan from the club.
    public let awayOnLoan: Int

    public init(club: String, player: PlayerID, place: LoanFitPlace, share: Double?, startsAMonth: Double?,
                league: LoanLeague?, asked: LoanAsked?, charts: [LoanFitChart], eleven: [LoanFitSlot], counted: Int,
                awayOnLoan: Int) {
        self.club = club
        self.player = player
        self.place = place
        self.share = share
        self.startsAMonth = startsAMonth
        self.league = league
        self.asked = asked
        self.charts = charts
        self.eleven = eleven
        self.counted = counted
        self.awayOnLoan = awayOnLoan
    }
}

/// Who a loan club would pick: its eleven with him in the squad, solved for the most current ability among players
/// comfortable at each position, and his place at the positions he is comfortable at
/// (docs/superpowers/specs/2026-12-09-fm27-loan-fit-and-recall-windows-design.md, Part 1).
public enum LoanFit {
    /// `theirs` is the pasted squad; `named` the club field, used when the rows carry no club; `own` every player the
    /// owner holds, `player` among them. Throws `LoanFitError` for a squad or formation it cannot read, and
    /// `RatingError.missingFamiliarity` for a counted player with no familiarity at a position of the formation.
    public static func read(_ player: Player, theirs: [Player], named: String, own: [Player], ownClub: String?,
                            positions: [Position], league: LoanLeague?, asked: LoanAsked?,
                            parameters: EngineParameters) throws -> LoanFitReport {
        guard positions.count == 11 else { throw LoanFitError.notElevenPositions(positions.count) }
        guard positions.first == .goalkeeper else { throw LoanFitError.noGoalkeeperFirst }

        let held = theirs.filter { Scouting.isHeld($0, among: own, ownClub: ownClub) }.count
        guard held * 2 <= theirs.count else { throw LoanFitError.ownSquadPasted }
        let common = SquadBook.commonClub(among: theirs)
        if let ownClub, let common, PlayerID.normalise(common) == PlayerID.normalise(ownClub) {
            throw LoanFitError.ownSquadPasted
        }
        let typed = named.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let club = common ?? (typed.isEmpty ? nil : typed) else { throw LoanFitError.noClubName }

        // The club's players: not away on loan, and not him (his figures are the owner's, never a pasted row's).
        var candidates: [Candidate] = []
        var awayOnLoan = 0
        var hisRow = theirs.count
        for (row, pasted) in theirs.enumerated() {
            if case .loanedOut = LoanStatus.of(pasted, ownClub: club) {
                awayOnLoan += 1
                continue
            }
            if Scouting.isHeld(pasted, among: [player], ownClub: nil) {
                hisRow = min(hisRow, row)
                continue
            }
            candidates.append(Candidate(player: pasted, row: row, isHim: false,
                                        isYours: Scouting.isHeld(pasted, among: own, ownClub: ownClub)))
        }
        let counted = candidates.count
        guard counted >= 11 else { throw LoanFitError.tooFewPlayers(counted) }
        candidates.append(Candidate(player: player, row: hisRow, isHim: true, isYours: false))
        candidates.sort(by: Candidate.precedes)

        // Comfortable at each distinct position of the formation, in the formation's order.
        let bar = parameters.outOfPositionBelow.value
        var distinct: [Position] = []
        for position in positions where !distinct.contains(position) { distinct.append(position) }
        var comfortable: [Position: [Bool]] = [:]
        for position in distinct {
            comfortable[position] = try candidates.map { candidate in
                guard let familiarity = candidate.player.familiarity[position] else {
                    throw RatingError.missingFamiliarity(player: candidate.player.name, position: position)
                }
                return familiarity >= bar
            }
        }

        let solved = solve(positions: positions, candidates: candidates, comfortable: comfortable, without: nil)
        // Slots nobody comfortable was left for take the best players remaining, out of position.
        var eleven = solved
        var used = Set(solved.compactMap { $0 })
        var next = 0
        for slot in positions.indices where eleven[slot] == nil {
            while next < candidates.count && used.contains(next) { next += 1 }
            guard next < candidates.count else { break }
            eleven[slot] = next
            used.insert(next)
        }
        var startsAt: [Int: Position] = [:]
        for (slot, chosen) in eleven.enumerated() { if let chosen { startsAt[chosen] = positions[slot] } }

        let me = candidates.firstIndex { $0.isHim }!
        let ability = player.currentAbility
        var charts: [LoanFitChart] = []
        var places: [(place: LoanFitPlace, rank: Int, choice: Int, behind: Int, order: Int)] = []
        var first: LoanFitPlace?
        if let slot = solved.firstIndex(of: me) {
            let without = solve(positions: positions, candidates: candidates, comfortable: comfortable, without: me)
            let before = Set(solved.compactMap { $0 })
            // Candidates are in precedence order, so the first to come in is the strongest.
            let comesIn = without.compactMap { $0 }.filter { !before.contains($0) }.min()
            first = .first(positions[slot], margin: comesIn.map { ability - candidates[$0].player.currentAbility })
        }
        for (order, position) in distinct.enumerated() where comfortable[position]![me] {
            let count = positions.filter { $0 == position }.count
            let holders = Set(solved.indices.filter { positions[$0] == position }.compactMap { solved[$0] })
            var rows: [LoanFitRow] = []
            var ahead = 0
            for (index, candidate) in candidates.enumerated() where comfortable[position]![index] {
                let holds = holders.contains(index)
                let elsewhere = holds ? nil : startsAt[index].flatMap { $0 == position ? nil : $0 }
                if index < me && (holds || elsewhere == nil) { ahead += 1 }
                if index > me && holds { ahead += 1 }
                rows.append(LoanFitRow(name: candidate.player.name, ability: candidate.player.currentAbility,
                                       isHim: candidate.isHim, isYours: candidate.isYours, holdsAPlace: holds,
                                       startsAt: elsewhere))
            }
            charts.append(LoanFitChart(position: position, places: count, rows: rows))
            guard first == nil, !holders.contains(me) else { continue }
            let weakest = holders.map { candidates[$0].player.currentAbility }.min() ?? ability
            let behind = weakest - ability
            let choice = ahead + 1 - (count - 1)
            let place: LoanFitPlace = choice <= 2 ? .second(position, behind: behind)
                : .lower(position, place: choice, behind: behind)
            places.append((place, choice <= 2 ? 0 : 1, choice, behind, order))
        }

        // Second before lower, a nearer choice before a further one, then the smaller gap, then the formation's order.
        let place: LoanFitPlace = first ?? places.min { a, b in
            (a.rank, a.choice, a.behind, a.order) < (b.rank, b.choice, b.behind, b.order)
        }?.place ?? .notComfortable
        let rules = parameters.loanOutRules.value.fit.value
        let share = Self.share(place, rules: rules)
        let startsAMonth: Double? = if let share, let league {
            share * Double(league.gamesPerSeason) / Double(league.monthsPerSeason)
        } else {
            nil
        }
        let slots = positions.indices.map { slot in
            let chosen = eleven[slot].map { candidates[$0].player }
            return LoanFitSlot(position: positions[slot], name: chosen?.name, ability: chosen?.currentAbility,
                               outOfPosition: solved[slot] == nil)
        }
        return LoanFitReport(club: club, player: player.id, place: place, share: share, startsAMonth: startsAMonth,
                             league: league, asked: asked, charts: charts, eleven: slots, counted: counted,
                             awayOnLoan: awayOnLoan)
    }

    /// The share of league games for his place, by `LoanFitRules`; nil when he is not comfortable anywhere.
    public static func share(_ place: LoanFitPlace, rules: LoanFitRules) -> Double? {
        let shares = rules.shares
        return switch place {
        case .first(_, let margin): margin.map { $0 <= rules.closeMargin } == true ? shares.firstClose : shares.firstClear
        case .second(_, let behind): behind <= rules.closeMargin ? shares.secondClose : shares.secondBehind
        case .lower: shares.lower
        case .notComfortable: nil
        }
    }

    /// A counted player, with his row in the paste for the tie order.
    private struct Candidate {
        let player: Player
        let row: Int
        let isHim: Bool
        let isYours: Bool

        /// Current ability, highest first; then the normalised name; then the paste's row order.
        static func precedes(_ a: Candidate, _ b: Candidate) -> Bool {
            if a.player.currentAbility != b.player.currentAbility {
                return a.player.currentAbility > b.player.currentAbility
            }
            let an = PlayerID.normalise(a.player.name), bn = PlayerID.normalise(b.player.name)
            if an != bn { return an < bn }
            return a.row < b.row
        }
    }

    /// The eleven of the most current ability among players comfortable at each slot, as indices into `candidates`;
    /// nil where nobody comfortable is left. `without` leaves one candidate out.
    private static func solve(positions: [Position], candidates: [Candidate], comfortable: [Position: [Bool]],
                              without: Int?) -> [Int?] {
        let values: [[Double?]] = positions.map { position in
            candidates.indices.map { index in
                index != without && comfortable[position]![index]
                    ? Double(candidates[index].player.currentAbility) : nil
            }
        }
        return AssignmentSolver.maximise(values: values)
    }
}
