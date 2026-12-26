import Foundation

/// The position and role to agree with a club taking a player on loan: the game reads them when that club picks its side,
/// as one consideration among many (docs/Research/fm27-agreed-loan-position-and-role.md).
public struct LoanAsk: Equatable, Sendable {
    /// The place he is trained for and does not know well enough to be asked for there.
    public struct NotLearnt: Equatable, Sendable {
        public let position: Position
        public let familiarity: Int

        public init(position: Position, familiarity: Int) {
            self.position = position; self.familiarity = familiarity
        }
    }

    public let position: Position
    /// The In Possession role his individual training would be set to there; nil at a position the tactic does not use.
    public let role: String?
    public let notLearnt: NotLearnt?

    public init(position: Position, role: String?, notLearnt: NotLearnt?) {
        self.position = position; self.role = role; self.notLearnt = notLearnt
    }

    /// What to ask for each of the club's players, those on loan here left out: the place he is trained for, once he is
    /// `TrainingTargetRules.askFrom` at its In Possession position (at the position being learnt, for a retraining, which
    /// may be the slot's Out of Possession one); until then the best by the same measure of the
    /// positions he is that at, and what he has still to learn. The place he is trained for is a retraining's under way,
    /// else his target. A first-team player with no retraining is not trained by target, so nothing is said of learning
    /// one. Where he knows no position the tactic uses, the one he knows best, with no role.
    public static func asks(tactic: Tactic, players: [Player], ownClub: String?, targets: TrainingTargetsReport,
                            accepted: [Retraining], catalog: RoleCatalog, training: TrainingCatalog, profile: RatingProfile,
                            parameters: EngineParameters) throws -> [PlayerID: LoanAsk] {
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let from = parameters.trainingTargetRules.value.askFrom
        let learning = Dictionary(accepted.map { ($0.player, $0) }, uniquingKeysWith: { first, _ in first })
        var asks: [PlayerID: LoanAsk] = [:]
        for player in players {
            if case .loanedIn = LoanStatus.of(player, ownClub: ownClub) { continue }
            func familiarity(_ position: Position) throws -> Int {
                guard let value = player.familiarity[position] else {
                    throw RatingError.missingFamiliarity(player: player.name, position: position)
                }
                return value
            }
            let retraining = try IndividualTraining.retrainingSlot(for: player, learning[player.id], assignments: assignments,
                                                                   engine: engine)?.assignment
            let trainedFor = retraining ?? targets.targets[player.id].flatMap { target in
                assignments.first { $0.slot == target.slot }
            }
            var place: (assignment: SlotAssignment, position: Position)?
            var notLearnt: NotLearnt?
            if let trainedFor {
                let position = retraining == nil ? trainedFor.ipPosition : learning[player.id]?.position ?? trainedFor.ipPosition
                let known = try familiarity(position)
                if known >= from {
                    place = (trainedFor, position)
                } else if retraining != nil || player.squad != .firstTeam {
                    notLearnt = NotLearnt(position: position, familiarity: known)
                }
            }
            if place == nil {
                let margins = targets.margins[player.id] ?? [:]
                let known = try assignments.compactMap { slot -> TrainingTargets.Place? in
                    guard let margin = margins[slot.slot], try familiarity(slot.ipPosition) >= from else { return nil }
                    return (slot, margin)
                }
                place = TrainingTargets.best(known, for: player).map { ($0.assignment, $0.assignment.ipPosition) }
            }
            if let place {
                let advice = try IndividualTraining.advise(player, at: place.assignment, basis: .potential, ipRolePosition: place.position,
                                                           movedOnFrom: [], catalog: catalog, training: training, engine: engine)
                asks[player.id] = LoanAsk(position: place.position, role: advice.ipRole.name, notLearnt: notLearnt)
            } else {
                var best: (position: Position, familiarity: Int)?
                for position in Position.allCases {
                    let known = try familiarity(position)
                    if best.map({ known > $0.familiarity }) ?? true { best = (position, known) }
                }
                asks[player.id] = best.map { LoanAsk(position: $0.position, role: nil, notLearnt: notLearnt) }
            }
        }
        return asks
    }
}
