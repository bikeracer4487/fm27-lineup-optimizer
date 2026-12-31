import Foundation

/// The two elevens' total ratings with chosen players taken as natural at a position: what the Retraining tab's
/// suggestions and its rows under way are both worked out from. The elevens are solved as `SquadTiers.compute` solves
/// them, from the ratings it already made; a player taken as natural changes only his own ratings at the slots that
/// use the position, so nothing else is rated again.
struct RetrainingWorth {
    /// The game's highest position rating: a natural.
    static let natural = 20
    /// A gain in rating points no larger than this is the noise of a sum.
    static let gainNoise = 1e-6

    let assignments: [SlotAssignment]
    /// The players the elevens rate, among those handed in, by key.
    let eligible: [Player]
    private let index: [PlayerID: Int]
    /// values[slot][candidate], slots in the tactic's order.
    let values: [[Double]]
    private let engine: RatingEngine
    private let parameters: EngineParameters

    /// `trainable` are the players the club can train (none out on loan); those `tiers` has no rating for are left out.
    init(assignments: [SlotAssignment], trainable: [Player], tiers: SquadTiers, engine: RatingEngine,
         parameters: EngineParameters) {
        self.assignments = assignments
        self.engine = engine
        self.parameters = parameters
        let eligible = trainable.sorted { $0.id.key < $1.id.key }.filter { tiers.ratings[$0.id] != nil }
        self.eligible = eligible
        index = Dictionary(eligible.enumerated().map { ($0.element.id, $0.offset) }, uniquingKeysWith: { first, _ in first })
        values = assignments.map { assignment in eligible.map { tiers.ratings[$0.id]?[assignment.slot] ?? 0 } }
    }

    func place(of player: PlayerID) -> Int? { index[player] }

    /// Whether the game lets him train at the slot: goal for goalkeepers only, and only goal for them.
    func mayTrain(_ player: Player, at assignment: SlotAssignment) -> Bool {
        let inGoal = assignment.ipPosition == .goalkeeper || assignment.oopPosition == .goalkeeper
        return inGoal == RatingEngine.isGoalkeeper(player, parameters: parameters)
    }

    static func asNatural(_ player: Player, at position: Position) -> Player {
        var copy = player
        copy.familiarity[position] = natural
        return copy
    }

    /// The slots that use `position` in either phase and that the game lets him train at, in the tactic's order.
    func slots(using position: Position, for player: Player) -> [(offset: Int, element: SlotAssignment)] {
        assignments.enumerated().filter {
            ($0.element.ipPosition == position || $0.element.oopPosition == position) && mayTrain(player, at: $0.element)
        }.map { (offset: $0.offset, element: $0.element) }
    }

    /// His rating at each slot that uses `position`, as a natural there.
    func ratingsAsNatural(_ player: Player, at position: Position) throws -> [(offset: Int, slot: SlotID, rating: Double)] {
        let learnt = Self.asNatural(player, at: position)
        return try slots(using: position, for: player).map {
            ($0.offset, $0.element.slot, try engine.rating(for: learnt, in: $0.element).value)
        }
    }

    /// The ratings with each of `learnt`'s players natural at its position. A choice of a player the elevens do not
    /// rate, or of a position the tactic does not use, changes nothing.
    func values(learnt: [RetrainingChoice]) throws -> [[Double]] {
        var changed = values
        for choice in learnt {
            guard let candidate = index[choice.player] else { continue }
            for (offset, _, rating) in try ratingsAsNatural(eligible[candidate], at: choice.position) {
                changed[offset][candidate] = rating
            }
        }
        return changed
    }

    /// `base` with this player natural at every one of `positions`, rated again at every slot: a position he learns can
    /// also lift him at a slot that uses only a related one.
    func values(_ base: [[Double]], candidate: Int, naturalAt positions: [Position]) throws -> [[Double]] {
        var learnt = eligible[candidate]
        for position in positions { learnt = Self.asNatural(learnt, at: position) }
        var changed = base
        for (slot, assignment) in assignments.enumerated() where mayTrain(learnt, at: assignment) {
            changed[slot][candidate] = try engine.rating(for: learnt, in: assignment).value
        }
        return changed
    }

    /// The first and the second eleven's total rating for these values.
    func totals(_ values: [[Double]]) -> (first: Double, second: Double) {
        let solved = solve(values)
        return (solved.first, solved.second)
    }

    /// The two elevens for these values: their total ratings, and the slot (its place in `assignments`) each candidate
    /// plays at in either.
    func solve(_ values: [[Double]]) -> (first: Double, second: Double, slotOf: [Int: Int]) {
        let firstChoice = AssignmentSolver.maximise(values: values.map { $0.map { Optional($0) } })
        var slotOf: [Int: Int] = [:]
        var first = 0.0
        for (slot, choice) in firstChoice.enumerated() {
            guard let choice else { continue }
            first += values[slot][choice]
            slotOf[choice] = slot
        }
        let used = Set(slotOf.keys)
        let remaining = eligible.indices.filter { !used.contains($0) }
        let secondChoice = AssignmentSolver.maximise(values: values.map { row in remaining.map { Optional(row[$0]) } })
        var second = 0.0
        for (slot, choice) in secondChoice.enumerated() {
            guard let choice else { continue }
            second += values[slot][remaining[choice]]
            slotOf[remaining[choice]] = slot
        }
        return (first, second, slotOf)
    }

    func totals(learnt: [RetrainingChoice]) throws -> (first: Double, second: Double) {
        totals(try values(learnt: learnt))
    }
}
