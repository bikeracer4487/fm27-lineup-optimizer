import Foundation
import LineupEngine

/// What the advisor screens can show: what is missing before the advisors can run, why they stopped, or their report.
public enum AdviceState: Equatable, Sendable {
    case needsSquad
    /// Empty when no tactic is saved; otherwise the sentences for why the primary tactic cannot be used.
    case needsTactic([String])
    /// The engine's sentences for why the advisors stopped, and the screen where it is put right.
    case failed([String], fix: Screen)
    case ready(AdvisorsReport)
}

/// The first and second elevens and the cover for one tactic.
public enum ElevensState: Equatable, Sendable {
    /// No squad, or no usable primary tactic, or the advice stopped: as the advice says.
    case notReady(AdviceState)
    /// The engine's sentences for why this tactic cannot be used.
    case failed([String])
    case ready(ElevensReport, DepthReport)
}

/// The Elevens screen's three views of one tactic. Depth is a tab of its own under the Squad area; the two elevens
/// share the Elevens tab, which switches between them.
public enum ElevensView: CaseIterable, Hashable, Sendable {
    case first, second, depth

    /// The choices of the Elevens tab's own switch.
    public static let elevens: [ElevensView] = [.first, .second]

    public var title: String {
        switch self {
        case .first: "First XI"
        case .second: "Second XI"
        case .depth: "Depth"
        }
    }
}

/// The Training screen's tabs.
public enum TrainingView: CaseIterable, Hashable, Sendable {
    case retraining, squadPlan, record, individual

    public var title: String {
        switch self {
        case .retraining: "Retraining"
        case .squadPlan: SquadPlanPresentation.title
        case .record: RetrainingRecordPresentation.title
        case .individual: "Individual"
        }
    }
}

/// What the Retraining tab can show of the retrainings open to the squad, for the primary tactic.
public enum RetrainingOptionsState: Equatable, Sendable {
    /// No squad, or no usable primary tactic, or the advice stopped: as the advice says.
    case notReady(AdviceState)
    /// The engine's sentences for why the squad's data cannot be used.
    case failed([String])
    case ready(RetrainingOptionsReport)
}

/// What the Squad plan tab can show of the elevens one or two seasons on, for the primary tactic.
public enum SquadPlanState: Equatable, Sendable {
    /// No squad, or no usable primary tactic, or the advice stopped: as the advice says.
    case notReady(AdviceState)
    /// The engine's sentences for why the squad's data cannot be used.
    case failed([String])
    case ready(SquadPlanReport)
}

/// What the Individual tab can show: which focus and roles to set for each player, for the primary tactic.
public enum IndividualTrainingState: Equatable, Sendable {
    /// No squad, or no usable primary tactic, or the advice stopped: as the advice says.
    case notReady(AdviceState)
    /// The engine's sentences for why the squad's data cannot be used.
    case failed([String])
    case ready(IndividualTrainingReport)
}

/// The Scouting screen's tabs: the needs, every pasted player in one list, then the four lists by what is shopped for.
public enum ScoutingView: CaseIterable, Hashable, Sendable {
    case needs, all, firstEleven, secondEleven, futureStarter, others

    /// The list the tab shows; nil for the needs and for the list of everyone.
    public var list: CandidateList? {
        switch self {
        case .needs, .all: nil
        case .firstEleven: .firstEleven
        case .secondEleven: .secondEleven
        case .futureStarter: .futureStarter
        case .others: .others
        }
    }

    /// The tab of `list`.
    public init(_ list: CandidateList) {
        switch list {
        case .firstEleven: self = .firstEleven
        case .secondEleven: self = .secondEleven
        case .futureStarter: self = .futureStarter
        case .others: self = .others
        }
    }

    /// "Needs", "All", or the engine's name of the list.
    public var title: String {
        switch self {
        case .needs: "Needs"
        case .all: "All"
        case .firstEleven, .secondEleven, .futureStarter, .others: list.map(AdvisorText.name) ?? ""
        }
    }
}

/// What the Needs tab can show for one tactic.
public enum ScoutingNeedsState: Equatable, Sendable {
    /// No squad, or no usable primary tactic, or the advice stopped: as the advice says.
    case notReady(AdviceState)
    /// The engine's sentences for why this tactic, or the squad's data, cannot be used.
    case failed([String])
    case ready(ScoutingNeeds)
}

/// What the Candidates tab can show for one tactic.
public enum CandidatesState: Equatable, Sendable {
    /// No players are held.
    case nothingPasted
    /// As the needs for the same tactic: the candidates are judged against them.
    case notReady(AdviceState)
    case failed([String])
    case ready(CandidatesReport)
}

/// The players of the last paste, held in memory only: never written through `Store`, and gone when the app quits.
public struct ScoutingPaste: Equatable, Sendable {
    public let players: [Player]
    /// How the paste wrote money: its currency, and the period FMRTE shows wages by.
    public let money: MoneyStyle
}

/// The part of the advice the plan works out to know whom Player Removal advises to leave, with everything it was
/// worked out for: the request, the squads' money style and the owner's condition floor, which the engine's
/// parameters are made from.
struct PlanRemoval {
    let request: AdvisorsRequest
    let money: MoneyStyle
    let conditionFloor: Double?
    let part: AdvisorsRemovalPart
}

/// The advice worked out since the last change, and what has been worked out from it so far. Each part is worked out
/// when first read.
struct AdviceCache {
    var state: AdviceState
    var suggestions: [FixtureID: ImportanceSuggestion]?
    /// By tactic id, for saved tactics other than the primary.
    var elevens: [UUID: ElevensState] = [:]
    /// The planner's tiers by tactic id; nil for a tactic the engine refused.
    var tiers: [UUID: SquadTiers?] = [:]
    /// Scouting's needs and the held candidates judged against them, by the id of the tactic shown. The candidates
    /// are emptied on their own by a new paste and by "Clear".
    var scoutingNeeds: [UUID: ScoutingNeedsState] = [:]
    var candidates: [UUID: CandidatesState] = [:]
    /// The individual training advice for the primary tactic.
    var individualTraining: IndividualTrainingState?
    /// What to ask a loan club for, by player, for the primary tactic.
    var loanAsks: [PlayerID: LoanAsk]?
    /// The retraining table and top list for the primary tactic.
    var retrainingOptions: RetrainingOptionsState?
    /// What each retraining under way is worth, for the primary tactic.
    var retrainingReview: [RetrainingUnderWay]?
    /// The squad plan for the primary tactic, by how many seasons ahead it looks.
    var squadPlan: [Int: SquadPlanState] = [:]
}
