import Foundation

public struct RatingConfiguration: Sendable, Equatable {
    public var appliesCurrentAbilityFactor: Bool
    public var roundsLikeThePythonReference: Bool
    /// FM26's role thresholds: no FM27 engine test supports them, so only the reference applies them.
    public var appliesRoleThresholds: Bool
    /// An outfield player's position ratings at a slot's two positions cost him the measured `familiarityCost`, one
    /// cost for the two phases and times the slot's size. Without it the carried-over `familiaritySteps` apply
    /// at every position, phase by phase, as the Python had them, and no size is paid.
    public var usesFamiliarityCost: Bool

    public init(appliesCurrentAbilityFactor: Bool, roundsLikeThePythonReference: Bool, appliesRoleThresholds: Bool,
                usesFamiliarityCost: Bool) {
        self.appliesCurrentAbilityFactor = appliesCurrentAbilityFactor
        self.roundsLikeThePythonReference = roundsLikeThePythonReference
        self.appliesRoleThresholds = appliesRoleThresholds
        self.usesFamiliarityCost = usesFamiliarityCost
    }

    public static let fm27 = RatingConfiguration(appliesCurrentAbilityFactor: false, roundsLikeThePythonReference: false,
                                                 appliesRoleThresholds: false, usesFamiliarityCost: true)
    /// Reproduces `rating_calculator.py` exactly, for the test that proves the port.
    public static let fm26Reference = RatingConfiguration(appliesCurrentAbilityFactor: true, roundsLikeThePythonReference: true,
                                                          appliesRoleThresholds: true, usesFamiliarityCost: false)
}

public struct PhaseRating: Equatable, Sendable {
    public let positionScore: Double
    public let roleScore: Double
    public let consensusBonus: Double
    /// 1.0 unless the configuration applies role thresholds.
    public let thresholdFactor: Double
    /// 0...100 before familiarity.
    public let base: Double
    /// His rating at this phase's position.
    public let familiarity: Int
    /// What the slot's familiarity cost leaves of `base`: under the measured cost, both phases of a slot pay the mean of
    /// the two positions' costs, so a phase he is natural in still loses when the other is low.
    public let familiarityFactor: Double
    public var value: Double { base * familiarityFactor }
}

public struct SlotRating: Equatable, Sendable {
    public let inPossession: PhaseRating
    public let outOfPossession: PhaseRating
    public let ipWeight: Double
    /// 0...200.
    public let value: Double
}

public enum RatingError: Error, Equatable {
    case missingAttribute(player: String, attribute: Attribute)
    case missingFamiliarity(player: String, position: Position)
}

public struct RatingEngine: Sendable {
    // The current-ability factor is an FM26 rule, not an FM27 one: it exists only so the
    // port can be compared with the Python, so these numbers stay out of `EngineParameters`.
    private static let referenceCurrentAbility = 100.0
    private static let currentAbilityStep = 0.005
    private static let currentAbilityFloor = 0.85
    private static let currentAbilityCeiling = 1.15

    private let profile: RatingProfile
    private let parameters: EngineParameters
    private let configuration: RatingConfiguration

    public init(profile: RatingProfile, parameters: EngineParameters, configuration: RatingConfiguration) {
        self.profile = profile
        self.parameters = parameters
        self.configuration = configuration
    }

    public func rating(for player: Player, in assignment: SlotAssignment) throws -> SlotRating {
        let shared = try sharedFamiliarityCost(of: player, in: assignment)
        let size = costSize(of: assignment)
        let ip = try phaseRating(player, position: assignment.ipPosition, role: assignment.ipRole, sharedCost: shared, size: size)
        let oop = try phaseRating(player, position: assignment.oopPosition, role: assignment.oopRole, sharedCost: shared,
                                  size: size)
        let w = Self.inPossessionWeight(for: assignment, parameters: parameters)
        let combined = 2 * (w * ip.value + (1 - w) * oop.value)
        return SlotRating(inPossession: ip, outOfPossession: oop, ipWeight: w,
                          value: configuration.roundsLikeThePythonReference ? roundedToOneDecimal(combined) : combined)
    }

    /// The share of a slot's rating that is its in-possession half: the slot's out-of-possession position decides which
    /// weight applies. `ResultsWorth` blends by the same weight.
    static func inPossessionWeight(for assignment: SlotAssignment, parameters: EngineParameters) -> Double {
        assignment.oopPosition.isDefensive ? parameters.defensivePhaseWeightIP.value : parameters.otherPhaseWeightIP.value
    }

    private func phaseRating(_ player: Player, position: Position, role: Role, sharedCost: Double?,
                             size: Double) throws -> PhaseRating {
        let scores = try scores(player, position: position, role: role)
        let familiarity = try familiarity(of: player, at: position)
        return PhaseRating(positionScore: scores.position, roleScore: scores.role, consensusBonus: scores.consensus,
                           thresholdFactor: scores.threshold, base: scores.base, familiarity: familiarity,
                           familiarityFactor: try familiarityFactor(familiarity, of: player, position: position, role: role,
                                                                    base: scores.base, sharedCost: sharedCost, size: size))
    }

    private func familiarity(of player: Player, at position: Position) throws -> Int {
        guard let familiarity = player.familiarity[position] else {
            throw RatingError.missingFamiliarity(player: player.name, position: position)
        }
        return familiarity
    }

    /// The phase's scores and its rating before familiarity.
    private func scores(_ player: Player, position: Position, role: Role) throws
        -> (position: Double, role: Double, consensus: Double, threshold: Double, base: Double) {
        let positionScore = try positionScore(player, position)
        let roleScore = try roleScore(player, role, at: position)
        let consensus = try consensusBonus(player, position, role)
        let thresholdFactor = try thresholdFactor(player, role)
        let inGoal = position == .goalkeeper
        let positionShare = inGoal ? profile.goalkeeperPositionShare.value : profile.positionShare.value
        let roleShare = inGoal ? profile.goalkeeperRoleShare.value : profile.roleShare.value
        var base = (positionShare * positionScore + roleShare * roleScore
                    + profile.consensusShare.value * consensus) * thresholdFactor
        if configuration.appliesCurrentAbilityFactor { base *= currentAbilityFactor(player.currentAbility) }
        if configuration.roundsLikeThePythonReference { base = roundedToOneDecimal(base) }
        return (positionScore, roleScore, consensus, thresholdFactor, base)
    }

    /// A goalkeeper, for the familiarity rule and for who is an option at a slot: a player rated `outOfPositionBelow`
    /// or more in goal. A player with no rating in goal on his record is not one.
    static func isGoalkeeper(_ player: Player, parameters: EngineParameters) -> Bool {
        (player.familiarity[.goalkeeper] ?? 0) >= parameters.outOfPositionBelow.value
    }

    /// Floating-point sums depend on order and dictionary order changes between launches, so every
    /// accumulation over a table goes through this fixed order.
    private static func inFixedOrder<V>(_ table: [Attribute: V]) -> [(key: Attribute, value: V)] {
        table.sorted { $0.key.rawValue < $1.key.rawValue }
    }

    private func value(_ player: Player, _ attribute: Attribute) throws -> Int {
        guard let value = player.attributes[attribute] else {
            throw RatingError.missingAttribute(player: player.name, attribute: attribute)
        }
        return value
    }

    /// The attribute on the profile's 0...1 scale as rated at `position` (no curves in goal; see `RatingProfile`).
    private func scaled(_ player: Player, _ attribute: Attribute, at position: Position) throws -> Double {
        profile.scaled(try value(player, attribute), for: attribute, at: position)
    }

    private func positionScore(_ player: Player, _ position: Position) throws -> Double {
        // Both profiles have a non-empty, positive-sum table for every position.
        let weights = profile.tables.positionWeights[position] ?? [:]
        let total = Self.inFixedOrder(weights).reduce(0) { $0 + $1.value }
        var sum = 0.0
        for (attribute, weight) in Self.inFixedOrder(weights) { sum += try scaled(player, attribute, at: position) * weight }
        var weightTotal = total
        if let footWeight = profile.weakerFootWeights[position], footWeight > 0 {
            let weaker = min(try value(player, .leftFoot), try value(player, .rightFoot))
            sum += footWeight * FitnessModel.evaluate(profile.weakerFootCurve, at: Double(weaker))
            weightTotal += footWeight
        }
        return 100 * sum / weightTotal
    }

    /// Sums run in the role's own attribute order, which is fixed by the catalogue.
    private func roleScore(_ player: Player, _ role: Role, at position: Position) throws -> Double {
        let preferable = role.preferable.filter { !role.key.contains($0) }
        switch profile.roleScoreRule.value {
        case .weightedUnion(let keyWeight, let preferableWeight):
            let weighted = role.key.map { ($0, keyWeight) } + preferable.map { ($0, preferableWeight) }
            guard !weighted.isEmpty else { return parameters.emptyRoleScore.value }
            var sum = 0.0
            for (attribute, weight) in weighted { sum += try scaled(player, attribute, at: position) * weight }
            return 100 * sum / weighted.reduce(0) { $0 + $1.1 }
        case .keyWithPreferableTieBreak(let preferableShare):
            func mean(_ attributes: [Attribute]) throws -> Double {
                var sum = 0.0
                for attribute in attributes { sum += try scaled(player, attribute, at: position) }
                return sum / Double(attributes.count)
            }
            switch (role.key.isEmpty, preferable.isEmpty) {
            case (true, true): return parameters.emptyRoleScore.value
            case (false, true): return 100 * (try mean(role.key))
            case (true, false): return 100 * (try mean(preferable))
            case (false, false): return 100 * ((1 - preferableShare) * (try mean(role.key)) + preferableShare * (try mean(preferable)))
            }
        }
    }

    private func consensusBonus(_ player: Player, _ position: Position, _ role: Role) throws -> Double {
        let flagged = Set(role.key).union(role.preferable)
        var bonus = 0.0
        for (attribute, weight) in Self.inFixedOrder(profile.tables.consensusBonuses["\(position.tableKey)|\(role.name)"] ?? [:])
        where !flagged.contains(attribute) {
            bonus += try scaled(player, attribute, at: position) * weight
        }
        if !flagged.contains(.balance), position != .goalkeeper {
            bonus += try scaled(player, .balance, at: position) * parameters.balanceBonus.value
        }
        return min(bonus * 100, parameters.consensusCap.value)
    }

    private func thresholdFactor(_ player: Player, _ role: Role) throws -> Double {
        guard configuration.appliesRoleThresholds else { return 1.0 }
        var factor = 1.0
        for (attribute, minimum) in Self.inFixedOrder(profile.tables.thresholds[role.name] ?? [:]) {
            let have = try value(player, attribute)
            if have < minimum { factor *= 1 - parameters.thresholdPenaltyPerPoint.value * Double(minimum - have) }
        }
        return max(factor, parameters.thresholdPenaltyFloor.value)
    }

    /// Whether the measured cost, and not the carried-over steps, applies to `player` at `position`: an outfield player
    /// at an outfield position, under a configuration that uses the cost.
    private func costApplies(to player: Player, at position: Position) -> Bool {
        configuration.usesFamiliarityCost && position != .goalkeeper && !Self.isGoalkeeper(player, parameters: parameters)
    }

    /// The cost of a position rating, in attribute points, before the slot's size; a rule
    /// `FitnessModel.problems(in:)` reports costs nothing.
    private func cost(at familiarity: Int) -> Double {
        let rule = parameters.familiarityCost.value
        return rule.isUsable ? rule.points(at: familiarity) : 0
    }

    /// What multiplies the cost at this slot: its in-possession position decides, for both phases, as the lab grouped
    /// the slots when it found a stranger at striker, and at attacking midfield centre, costs about twice the rest
    /// (FM27 Match Lab, Studies 47 and 48; `familiarityCost`).
    private func costSize(of assignment: SlotAssignment) -> Double {
        parameters.familiarityCost.value.size(at: assignment.ipPosition)
    }

    /// The one cost both phases of the slot pay, in attribute points, before the slot's size: the rule's share of the
    /// cost of his rating at each of the slot's two positions, a low rating read as no lower than the rule's floor
    /// when he is natural at the slot's other position or at a position related to that rating's own
    /// (`FamiliarityCost.shared`; FM27 Match Lab, Studies 47 and 48). Nil where the cost does not
    /// apply at both positions; each phase then keeps its own rule. A rule `FitnessModel.problems(in:)` reports costs
    /// nothing.
    private func sharedFamiliarityCost(of player: Player, in assignment: SlotAssignment) throws -> Double? {
        guard costApplies(to: player, at: assignment.ipPosition), costApplies(to: player, at: assignment.oopPosition) else {
            return nil
        }
        let rule = parameters.familiarityCost.value
        let ip = try familiarity(of: player, at: assignment.ipPosition)
        let oop = try familiarity(of: player, at: assignment.oopPosition)
        guard rule.isUsable else { return 0 }
        let related = (rule.isRelatedNatural(at: assignment.ipPosition, ratings: player.familiarity),
                       rule.isRelatedNatural(at: assignment.oopPosition, ratings: player.familiarity))
        return rule.shared(inPossession: ip, outOfPossession: oop, relatedNatural: related)
    }

    /// What his position ratings leave of the phase's rating. An outfield player at an outfield slot loses the slot's
    /// shared cost (`sharedFamiliarityCost`, in attribute points) times the slot's `size`, read on his own rating in
    /// this phase: the share he would lose with every attribute one point lower, times the cost. A rating of nothing loses nothing, and the
    /// factor is never below 0. At the goalkeeper's position, for a goalkeeper at an outfield position, and where the
    /// configuration does not use the cost, the carried-over steps apply to this phase's own rating; a phase the cost
    /// applies to beside one it does not pays the cost of its own rating.
    private func familiarityFactor(_ familiarity: Int, of player: Player, position: Position, role: Role,
                                   base: Double, sharedCost: Double?, size: Double) throws -> Double {
        guard costApplies(to: player, at: position) else {
            let steps = parameters.familiaritySteps.value
            return (steps.first { familiarity >= $0.minimum } ?? steps[steps.count - 1]).factor
        }
        let cost = (sharedCost ?? cost(at: familiarity)) * size
        guard cost > 0, base > 0 else { return 1 }
        let lowered = try scores(player.withEveryAttributeLowered(by: 1), position: position, role: role).base
        return max(0, 1 - cost * (1 - lowered / base))
    }

    private func currentAbilityFactor(_ currentAbility: Int) -> Double {
        let adjustment = 1 + (Double(currentAbility) - Self.referenceCurrentAbility) * Self.currentAbilityStep
        return max(Self.currentAbilityFloor, min(Self.currentAbilityCeiling, adjustment))
    }

    /// Python's `round(x, 1)`: ties to even.
    private func roundedToOneDecimal(_ x: Double) -> Double { (x * 10).rounded(.toNearestOrEven) / 10 }
}

extension Player {
    /// The same player with every attribute `points` lower, held at 1, the two feet left alone: how the point scale and
    /// the familiarity cost read "so many points lower on every attribute".
    func withEveryAttributeLowered(by points: Int) -> Player {
        var player = self
        for (attribute, value) in attributes where attribute != .leftFoot && attribute != .rightFoot {
            player.attributes[attribute] = max(1, value - points)
        }
        return player
    }
}
