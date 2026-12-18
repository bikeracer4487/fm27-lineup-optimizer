import Foundation

/// Everything the advisors need, in one place.
public struct AdvisorsRequest: Sendable {
    /// Elevens, Depth and Player Removal judge against it.
    public var primary: Tactic
    /// Every saved tactic, for Training's needs. The primary is considered whether or not it is listed.
    public var tactics: [Tactic]
    public var players: [Player]
    public var ownClub: String?
    public var history: StartHistory
    public var asOf: Day
    /// What each condition band trains at.
    public var training: TrainingTable
    public var accepted: [Retraining]
    public var rejected: Set<RetrainingChoice>
    /// What the readings kept at each import show, for Rest; `.none` when nothing is measured.
    public var trends: FitnessTrends
    /// Starters of a match played on `asOf` whose import holds it: Rest starts them as having just played.
    public var justPlayed: Set<PlayerID>
    /// What is known about young players' growth beyond the paste, for Player Removal's outlooks; `.unknown` when
    /// nothing is.
    public var growth: GrowthContext
    /// The owner's loan entries, the leagues and the club's league, for the Loans advice in Player Removal.
    public var loans: LoanOutInputs
    /// The readings kept at each import, by player, for whether he was fit for each confirmed match; empty when none
    /// are kept.
    public var readings: [PlayerID: [FitnessReading]]
    /// The players the owner keeps with "Renew anyway" on Contracts: Player Removal does not sell them before their
    /// contracts run out (16 December 2026).
    public var renewing: Set<PlayerID>
    /// The owner's marks. Those marked to sell (`SaleMark.sold`) are left out of the elevens and the depth, and so of
    /// everything read from them; a mark to loan out changes nothing here.
    public var marks: [PlayerID: SaleMark] = [:]

    public init(primary: Tactic, tactics: [Tactic], players: [Player], ownClub: String?, history: StartHistory,
                asOf: Day, training: TrainingTable, accepted: [Retraining], rejected: Set<RetrainingChoice>,
                trends: FitnessTrends = .none, justPlayed: Set<PlayerID> = [], growth: GrowthContext = .unknown,
                loans: LoanOutInputs = .none, readings: [PlayerID: [FitnessReading]] = [:],
                renewing: Set<PlayerID> = []) {
        self.renewing = renewing
        self.primary = primary
        self.tactics = tactics
        self.players = players
        self.ownClub = ownClub
        self.history = history
        self.asOf = asOf
        self.training = training
        self.accepted = accepted
        self.rejected = rejected
        self.trends = trends
        self.justPlayed = justPlayed
        self.growth = growth
        self.loans = loans
        self.readings = readings
    }
}

/// Every advisor's report for one squad.
public struct AdvisorsReport: Equatable, Sendable {
    public let elevens: ElevensReport
    public let depth: DepthReport
    public let rest: [RestAdvice]
    public let removal: RemovalReport
    /// Never recommends a player in `leaving`.
    public let training: TrainingReport
    /// The trends the request was handed, for the Rest screen's squad lines.
    public let trends: FitnessTrends
    /// The players marked to sell, whom `elevens`, `depth` and `training` leave out.
    public var sold: Set<PlayerID> = []
    /// The elevens and depth with them still in, by which each of them alone is judged on Player Removal and Contracts;
    /// nil when nobody is marked to sell.
    public var withSold: SquadView?
    /// Whom Training does not consider: advised to leave by Player Removal, or marked to sell.
    public var leaving: Set<PlayerID> { removal.advisedToLeave.union(sold) }
}

public enum Advisors {
    /// Every advisor at once, each giving what it gives when called alone. The squad's elevens are solved once for the
    /// primary tactic and once for each other saved tactic, and shared. Player Removal runs before Training, and Training
    /// is handed `advisedToLeave`. Training's tactics are the primary first, then the saved tactics in the order given,
    /// each once. Player Removal writes money in `money`, the style of the squads the players came from, and is handed
    /// the history, the date and the accepted retrainings for the young players' outlooks and matches. Throws
    /// `PlanError.badParameters` when `FitnessModel.problems(in:)` finds problems, before anything else, and otherwise
    /// what the advisors throw.
    public static func report(_ request: AdvisorsRequest, money: MoneyStyle, catalog: RoleCatalog, profile: RatingProfile,
                              parameters: EngineParameters) throws -> AdvisorsReport {
        let problems = FitnessModel.problems(in: parameters)
        guard problems.isEmpty else { throw PlanError.badParameters(problems) }
        let players = request.players
        let ownClub = request.ownClub

        // The squad the owner will have: without the players he has marked to sell.
        let sold = SaleMark.sold(request.marks, among: players, ownClub: ownClub)
        let staying = sold.isEmpty ? players : players.filter { !sold.contains($0.id) }

        func solve(_ tactic: Tactic, _ players: [Player]) throws -> SquadView {
            try SquadView.solve(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog, profile: profile,
                                parameters: parameters)
        }

        try DuplicatePlayerError.check(players)
        let primary = try solve(request.primary, staying)
        let withSold = sold.isEmpty ? nil : try solve(request.primary, players)
        let rest = try Rest.advice(players: players, ownClub: ownClub, history: request.history, asOf: request.asOf,
                                   training: request.training, trends: request.trends,
                                   justPlayed: request.justPlayed, parameters: parameters)
        let removal = try Removal.report(players: players, ownClub: ownClub, money: money, history: request.history,
                                         readings: request.readings, asOf: request.asOf, retraining: request.accepted,
                                         assignments: try request.primary.assignments(catalog: catalog),
                                         elevens: primary.elevens, depth: primary.depth, parameters: parameters,
                                         loans: request.loans, growth: request.growth, renewing: request.renewing,
                                         sold: sold, withSold: withSold,
                                         recalls: try LoanOut.recalls(tactic: request.primary, players: staying,
                                                                      ownClub: ownClub, history: request.history,
                                                                      readings: request.readings, asOf: request.asOf,
                                                                      catalog: catalog, profile: profile,
                                                                      parameters: parameters))

        var tactics = [request.primary]
        for tactic in request.tactics where !tactics.contains(tactic) { tactics.append(tactic) }
        let training = try Training.report(
            tactics: tactics, players: players, ownClub: ownClub, accepted: request.accepted, rejected: request.rejected,
            leaving: removal.advisedToLeave.union(sold), catalog: catalog, profile: profile, parameters: parameters
        ) { tactic in
            let view = tactic == request.primary ? primary : try solve(tactic, staying)
            return (view.elevens, view.depth)
        }

        return AdvisorsReport(elevens: primary.elevens, depth: primary.depth, rest: rest, removal: removal,
                              training: training, trends: request.trends, sold: sold, withSold: withSold)
    }
}
