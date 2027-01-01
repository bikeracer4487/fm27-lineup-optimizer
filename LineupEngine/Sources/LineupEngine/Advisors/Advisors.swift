import Foundation

/// Everything the advisors need, in one place. Two requests are equal when everything they hold is.
public struct AdvisorsRequest: Equatable, Sendable {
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
    /// The club's league by its tab in FMRTE, for the wage limits Player Removal reads; nil gives none.
    public var league: String?
    /// The places the owner has turned down on the Squad plan tab: the plan's first eleven one season on, which keeps
    /// a player at home, is solved without them, as the tab's plan is.
    public var planTurnedDown: Set<SquadPlanChoice> = []
    /// The players the owner is not renewing on Contracts ("Not renewing"): they are going, so not in that eleven.
    public var contractsDismissed: Set<PlayerID> = []
    /// The game's day, by which Contracts reads who is in his last year; nil reads `asOf`.
    public var today: Day?
    /// The fixtures that were friendlies: their confirmed lineups are left out of the matches a young player's starts
    /// are counted over, for Player Removal, the Loans advice and a recall (the owner's decision of 1 January 2027).
    public var friendlies: Set<FixtureID> = []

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

/// The part of the advice the planner needs before the rest is read: the primary tactic's elevens and depth, those with
/// the players marked to sell still in (nil when nobody is marked), and Player Removal's report, whose
/// `advisedToLeave` the planner gives no development favour.
public struct AdvisorsRemovalPart: Equatable, Sendable {
    public let primary: SquadView
    public let withSold: SquadView?
    public let removal: RemovalReport
}

public enum Advisors {
    /// Every advisor at once, each giving what it gives when called alone. The squad's elevens are solved once for the
    /// primary tactic and once for each other saved tactic, and shared. Player Removal runs before Training, and Training
    /// is handed `advisedToLeave`. Training's tactics are the primary first, then the saved tactics in the order given,
    /// each once. Player Removal writes money in `money`, the style of the squads the players came from, and is handed
    /// the history, the date and the accepted retrainings for the young players' outlooks and matches. Throws
    /// `PlanError.badParameters` when `FitnessModel.problems(in:)` finds problems, before anything else, and otherwise
    /// what the advisors throw.
    ///
    /// With `removalPart`, the elevens, the depth and Player Removal's report are taken from it and not worked out
    /// again (19 December 2026). It must be `removalPart(_:money:catalog:profile:parameters:)` of this request with
    /// the same money, catalogue, profile and parameters: the caller keeps the request beside the part and hands the
    /// part in only for an equal one.
    public static func report(_ request: AdvisorsRequest, removalPart: AdvisorsRemovalPart? = nil, money: MoneyStyle,
                              catalog: RoleCatalog, profile: RatingProfile,
                              parameters: EngineParameters) throws -> AdvisorsReport {
        let problems = FitnessModel.problems(in: parameters)
        guard problems.isEmpty else { throw PlanError.badParameters(problems) }
        let players = request.players
        let ownClub = request.ownClub

        // The squad the owner will have: without the players he has marked to sell.
        let sold = SaleMark.sold(request.marks, among: players, ownClub: ownClub)
        let staying = sold.isEmpty ? players : players.filter { !sold.contains($0.id) }

        try DuplicatePlayerError.check(players)
        let primary: SquadView, withSold: SquadView?
        if let removalPart {
            (primary, withSold) = (removalPart.primary, removalPart.withSold)
        } else {
            (primary, withSold) = try views(request, staying: staying, sold: sold, catalog: catalog, profile: profile,
                                            parameters: parameters)
        }
        let rest = try Rest.advice(players: players, ownClub: ownClub, history: request.history, asOf: request.asOf,
                                   training: request.training, trends: request.trends,
                                   justPlayed: request.justPlayed, parameters: parameters)
        let removal = try removalPart?.removal
            ?? self.removal(request, primary: primary, withSold: withSold, staying: staying, sold: sold, money: money,
                            catalog: catalog, profile: profile, parameters: parameters)

        var tactics = [request.primary]
        for tactic in request.tactics where !tactics.contains(tactic) { tactics.append(tactic) }
        let training = try Training.report(
            tactics: tactics, players: players, ownClub: ownClub, accepted: request.accepted, rejected: request.rejected,
            leaving: removal.advisedToLeave.union(sold), catalog: catalog, profile: profile, parameters: parameters
        ) { tactic in
            let view = tactic == request.primary ? primary : try SquadView.solve(
                tactic: tactic, players: staying, ownClub: ownClub, catalog: catalog, profile: profile,
                parameters: parameters)
            return (view.elevens, view.depth)
        }

        return AdvisorsReport(elevens: primary.elevens, depth: primary.depth, rest: rest, removal: removal,
                              training: training, trends: request.trends, sold: sold, withSold: withSold)
    }

    /// The elevens, the depth and Player Removal's report that `report` gives for `request`, without the rest of the
    /// advice: what the planner needs to know whom Player Removal advises to leave. Throws
    /// `PlanError.badParameters` when `FitnessModel.problems(in:)` finds problems, before anything else, and otherwise
    /// what the elevens, the depth and Player Removal throw.
    public static func removalPart(_ request: AdvisorsRequest, money: MoneyStyle, catalog: RoleCatalog,
                                   profile: RatingProfile, parameters: EngineParameters) throws -> AdvisorsRemovalPart {
        let problems = FitnessModel.problems(in: parameters)
        guard problems.isEmpty else { throw PlanError.badParameters(problems) }
        let sold = SaleMark.sold(request.marks, among: request.players, ownClub: request.ownClub)
        let staying = sold.isEmpty ? request.players : request.players.filter { !sold.contains($0.id) }
        try DuplicatePlayerError.check(request.players)
        let (primary, withSold) = try views(request, staying: staying, sold: sold, catalog: catalog, profile: profile,
                                            parameters: parameters)
        return AdvisorsRemovalPart(primary: primary, withSold: withSold, removal: try removal(
            request, primary: primary, withSold: withSold, staying: staying, sold: sold, money: money, catalog: catalog,
            profile: profile, parameters: parameters))
    }

    /// The primary tactic's elevens and depth for the players staying, and for everyone when some are marked to sell.
    private static func views(_ request: AdvisorsRequest, staying: [Player], sold: Set<PlayerID>, catalog: RoleCatalog,
                              profile: RatingProfile,
                              parameters: EngineParameters) throws -> (primary: SquadView, withSold: SquadView?) {
        func solve(_ players: [Player]) throws -> SquadView {
            try SquadView.solve(tactic: request.primary, players: players, ownClub: request.ownClub, catalog: catalog,
                                profile: profile, parameters: parameters)
        }
        let primary = try solve(staying)
        return (primary, sold.isEmpty ? nil : try solve(request.players))
    }

    /// Player Removal's report from the elevens and depth already solved, in two passes
    /// (docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md). The first is made without the squad plan.
    /// From it come who is going (`SquadPlan.going`: marked to sell, advised to leave, or not being renewed by
    /// `Contracts.report`) and so the plan's first eleven one season on (`SquadPlan.firstEleven`); the second is made
    /// with that eleven, whose players are kept at home and developed for the team. The second cannot change who is
    /// going: a player going in the first is not in the plan, and a place in the plan only takes reasons to leave away.
    /// With nobody in the eleven the first pass is the report. When Contracts or the plan cannot be worked out, the
    /// advice is the first pass, as it was before the plan was read: whatever stopped them is said where they are shown.
    private static func removal(_ request: AdvisorsRequest, primary: SquadView, withSold: SquadView?, staying: [Player],
                                sold: Set<PlayerID>, money: MoneyStyle, catalog: RoleCatalog, profile: RatingProfile,
                                parameters: EngineParameters) throws -> RemovalReport {
        let assignments = try request.primary.assignments(catalog: catalog)
        let recalls = try LoanOut.recalls(tactic: request.primary, players: staying, ownClub: request.ownClub,
                                          history: request.history, readings: request.readings, asOf: request.asOf,
                                          catalog: catalog, profile: profile, parameters: parameters,
                                          friendlies: request.friendlies)
        func pass(_ planned: [PlayerID: SlotID]) throws -> RemovalReport {
            try Removal.report(players: request.players, ownClub: request.ownClub, money: money, history: request.history,
                               readings: request.readings, asOf: request.asOf, retraining: request.accepted,
                               assignments: assignments, elevens: primary.elevens, depth: primary.depth,
                               parameters: parameters, loans: request.loans, growth: request.growth,
                               renewing: request.renewing, sold: sold, withSold: withSold, league: request.league,
                               recalls: recalls, plannedNextSeason: planned, friendlies: request.friendlies)
        }
        let first = try pass([:])
        let planned: [PlayerID: SlotID]
        do {
            let contracts = try Contracts.report(
                players: request.players, ownClub: request.ownClub, marks: request.marks, removal: first,
                elevens: primary.elevens, depth: primary.depth, tactic: request.primary,
                dismissed: request.contractsDismissed, wanted: request.renewing, today: request.today ?? request.asOf,
                catalog: catalog, profile: profile, parameters: parameters, growth: request.growth, withSold: withSold)
            let going = SquadPlan.going(players: request.players, ownClub: request.ownClub, marks: request.marks,
                                        advisedToLeave: first.advisedToLeave, notBeingRenewed: contracts.notBeingRenewed)
            planned = try SquadPlan.firstEleven(
                tactic: request.primary, players: request.players, ownClub: request.ownClub,
                seasons: SquadPlan.seasonsOffered.first!, going: going, accepted: request.accepted,
                turnedDown: request.planTurnedDown, growth: request.growth, catalog: catalog, profile: profile,
                parameters: parameters)
        } catch {
            return first
        }
        return planned.isEmpty ? first : try pass(planned)
    }
}
