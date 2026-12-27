import Foundation

/// How who has been starting moved a share.
public enum LoanStep: Equatable, Sendable { case up, down, none }

/// The games a club began in one formation, of those it began in any.
public struct LoanStarted: Equatable, Sendable {
    public let games: Int
    public let of: Int

    public init(games: Int, of: Int) { self.games = games; self.of = of }
}

/// The formation in possession a club begins most games in, when he is comfortable nowhere in it.
public struct LoanNoPlace: Equatable, Sendable {
    public let formation: String
    /// As a reading's.
    public let weight: Double
    public let started: LoanStarted?

    public init(formation: String, weight: Double, started: LoanStarted?) {
        self.formation = formation; self.weight = weight; self.started = started
    }
}

/// One of the club's formations as it would treat him.
public struct LoanFormationReading: Equatable, Sendable {
    public let formation: String
    public let inPossession: Bool
    /// The percentage of its games the club began in it, or of its minutes in it when `started` is nil.
    public let weight: Double
    /// Nil when the games begun in each formation are not known, or none has been played.
    public let started: LoanStarted?
    /// Who the club would pick in it, by ability.
    public let report: LoanFitReport
    /// The share of games he would start in it, after `step`; nil when he is comfortable nowhere in it.
    public let share: Double?
    public let step: LoanStep
    /// The league starts of the man between him and the place (`LoanFitReport.rival`); nil when not known, or nobody is.
    public let rivalStarts: Int?
    public let rivalName: String?

    public init(formation: String, inPossession: Bool, weight: Double, started: LoanStarted?, report: LoanFitReport,
                share: Double?, step: LoanStep, rivalStarts: Int?, rivalName: String?) {
        self.formation = formation; self.inPossession = inPossession; self.weight = weight; self.started = started
        self.report = report
        self.share = share; self.step = step; self.rivalStarts = rivalStarts; self.rivalName = rivalName
    }
}

/// The share of a club's games he would start.
public struct LoanShare: Equatable, Sendable {
    public let share: Double
    /// In possession first, each in the club's order.
    public let readings: [LoanFormationReading]
    /// False when a rival's league starts could not be found, so ability alone was read there.
    public let rivalStartsKnown: Bool

    public init(share: Double, readings: [LoanFormationReading], rivalStartsKnown: Bool) {
        self.share = share; self.readings = readings; self.rivalStartsKnown = rivalStartsKnown
    }
}

extension LoanCandidates {
    /// Each formation of one phase with its weight: the percentage of games begun in it, since a change of shape during a
    /// match brings minutes and no starts. The percentage of minutes when any formation's games are not known, or none
    /// has been begun.
    private static func weighted(_ formations: [LoanBidFormation]) -> [(formation: LoanBidFormation, weight: Double, started: LoanStarted?)] {
        let games = formations.compactMap(\.started)
        let all = games.reduce(0, +)
        guard games.count == formations.count, all > 0 else { return formations.map { ($0, $0.share, nil) } }
        return zip(formations, games).map { ($0, 100 * Double($1) / Double(all), LoanStarted(games: $1, of: all)) }
    }

    /// The club's main formation in possession when it holds none of `positions`, those he is comfortable at. The first
    /// in the club's order among equals; nil when it has a place for him, or the club has used no formation.
    static func noPlace(in club: LoanBidClub, for positions: Set<Position>) -> LoanNoPlace? {
        let all = weighted(club.inPossession)
        guard let most = all.map(\.weight).max(), most > 0, let main = all.first(where: { $0.weight == most }),
              positions.isDisjoint(with: main.formation.positions) else { return nil }
        return LoanNoPlace(formation: main.formation.name, weight: main.weight, started: main.started)
    }

    /// How often `player` would start for `club`, whose squad is `theirs`: Loan fit's reading of each formation it has
    /// used enough, moved one step by whether his rival there has been starting, averaged by the games begun in each
    /// (`weighted`) in possession and out of it, and then between the two. A formation in possession he does not fit counts as no starts; one out of
    /// possession is left out, and when he fits none of those his share in possession drops a step. Nil when the club
    /// has used no formation this season. Throws what `LoanFit.read` throws.
    public static func share(player: Player, theirs: [Player], club: LoanBidClub, own: [Player], ownClub: String?,
                             asOf: Day, parameters: EngineParameters) throws -> LoanShare? {
        let rules = parameters.loanOutRules.value
        func used(_ formations: [LoanBidFormation]) -> [(formation: LoanBidFormation, weight: Double, started: LoanStarted?)] {
            weighted(formations).filter { $0.weight >= rules.candidates.value.leastFormationShare }
        }
        guard !used(club.inPossession).isEmpty else { return nil }
        var known = true
        func read(_ one: (formation: LoanBidFormation, weight: Double, started: LoanStarted?),
                  inPossession: Bool) throws -> LoanFormationReading {
            let formation = one.formation
            let report = try LoanFit.read(player, theirs: theirs, named: club.name, own: own, ownClub: ownClub,
                                          positions: formation.positions, league: nil, asked: nil, parameters: parameters)
            let rival = report.rival.flatMap { id in theirs.first { $0.id == id } }
            let starts = rival.flatMap { Self.starts(of: $0, in: club) }
            if rival != nil && (starts == nil || club.leagueGamesPlayed == nil) { known = false }
            let step = step(report.place, rival: rival, starts: starts, games: club.leagueGamesPlayed, asOf: asOf,
                            rules: rules.candidates.value)
            return LoanFormationReading(formation: formation.name, inPossession: inPossession, weight: one.weight,
                                        started: one.started, report: report, share: report.share.map { moved($0, step, shares: rules.fit.value.shares) },
                                        step: step, rivalStarts: starts, rivalName: rival?.name)
        }
        let with = try used(club.inPossession).map { try read($0, inPossession: true) }
        let without = try used(club.outOfPossession).map { try read($0, inPossession: false) }

        func average(_ readings: [(share: Double, weight: Double)]) -> Double {
            readings.reduce(0) { $0 + $1.share * $1.weight } / readings.reduce(0) { $0 + $1.weight }
        }
        let fitting = without.compactMap { reading in reading.share.map { (share: $0, weight: reading.weight) } }
        let share: Double
        if without.isEmpty {
            share = average(with.map { ($0.share ?? 0, $0.weight) })
        } else if fitting.isEmpty {
            share = average(with.map { ($0.share.map { moved($0, .down, shares: rules.fit.value.shares) } ?? 0, $0.weight) })
        } else {
            share = (average(with.map { ($0.share ?? 0, $0.weight) }) + average(fitting)) / 2
        }
        return LoanShare(share: share, readings: with + without, rivalStartsKnown: known)
    }

    /// His rival's league starts, by the game's number, else by name when one man at the club has it.
    private static func starts(of rival: Player, in club: LoanBidClub) -> Int? {
        if let id = rival.id.fmrteID, let found = club.starts.first(where: { $0.id == id }) { return found.league }
        let name = PlayerID.normalise(rival.name)
        let named = club.starts.filter { PlayerID.normalise($0.name) == name }
        return named.count == 1 ? named[0].league : nil
    }

    /// Down for a first choice whose rival is a regular; up for a second choice whose rival starts irregularly, unless
    /// that rival is hurt, new, or of an unknown joining date.
    private static func step(_ place: LoanFitPlace, rival: Player?, starts: Int?, games: Int?, asOf: Day,
                             rules: LoanCandidateRules) -> LoanStep {
        guard let rival, let starts, let games, games >= rules.leastLeagueGames, games > 0 else { return .none }
        let share = Double(starts) / Double(games)
        switch place {
        case .first: return share >= rules.regularShare ? .down : .none
        case .second:
            guard share < rules.irregularShare, !rival.isInjured,
                  let joined = Day(fmrteDate: rival.extras["JoinedClubDate"]),
                  joined.days(to: asOf) > rules.newArrivalDays else { return .none }
            return .up
        case .lower, .notComfortable: return .none
        }
    }

    /// A share one step along the shares Loan fit gives, never past their ends.
    private static func moved(_ share: Double, _ step: LoanStep, shares: LoanFitShares) -> Double {
        let ladder = [shares.firstClear, shares.firstClose, shares.secondClose, shares.secondBehind, shares.lower]
        guard let at = ladder.firstIndex(of: share) else { return share }
        return switch step {
        case .none: share
        case .up: ladder[max(at - 1, 0)]
        case .down: ladder[min(at + 1, ladder.count - 1)]
        }
    }
}
