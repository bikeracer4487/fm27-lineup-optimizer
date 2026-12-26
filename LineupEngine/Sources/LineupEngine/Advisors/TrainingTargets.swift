import Foundation

/// The numbers behind a young player's training target. See `EngineParameters.trainingTargetRules`.
public struct TrainingTargetRules: Equatable, Sendable {
    /// A kept target moves only to a place more than this many rating points better against the squad's average.
    public var margin: Double
    /// The familiarity at which a slot's In Possession position counts as learnt, so that its other half is trained.
    public var learnt: Int
    /// The familiarity the slot's Out of Possession position is trained to.
    public var otherHalf: Int
    /// The least familiarity at a position to ask a loan club to play him there.
    public var askFrom: Int

    public init(margin: Double, learnt: Int, otherHalf: Int, askFrom: Int) {
        self.margin = margin; self.learnt = learnt; self.otherHalf = otherHalf; self.askFrom = askFrom
    }
}

/// A target as it is saved between imports: its slot, and the slot's In Possession position for when the slot has gone.
public struct KeptTrainingTarget: Equatable, Codable, Sendable {
    public var slot: SlotID
    public var position: Position

    public init(slot: SlotID, position: Position) {
        self.slot = slot; self.position = position
    }
}

/// The place in the tactic a player has most potential in.
public struct TrainingTarget: Equatable, Sendable {
    public let slot: SlotID
    public let ipPosition: Position
    public let oopPosition: Position
    /// His rating there as a natural less the squad's average; under 0 when he is below it everywhere.
    public let aboveAverage: Double
    /// Whether another place is now better, by no more than the margin, and this one is held.
    public var isHeld = false

    public var kept: KeptTrainingTarget { KeptTrainingTarget(slot: slot, position: ipPosition) }
}

public struct TrainingTargetsReport: Equatable, Sendable {
    public let targets: [PlayerID: TrainingTarget]
    /// Each player's rating as a natural less the squad's average, at every slot he may train for.
    public let margins: [PlayerID: [SlotID: Double]]
}

/// Where each player has most potential: the slot of the tactic where his rating as a natural, on today's attributes, is
/// furthest above the average of the club's players as naturals there, or least below it (the owner's choice of 26
/// December 2026, docs/superpowers/specs/2026-12-26-fm27-training-by-potential-and-loan-position-design.md). The
/// forecast of growth scales all his ratings alike, so it would change nothing.
public enum TrainingTargets {
    typealias Place = (assignment: SlotAssignment, margin: Double)

    /// Ratings closer than this are the same: left and right are worked out apart.
    private static let same = 1e-9

    /// Every player's target and margins. The average is over the club's own players, out on loan and injured ones too,
    /// without those on loan here; goalkeepers are judged in goal only, against goalkeepers, and outfield players
    /// against each other. A group with none of the club's own has no targets. `kept` are the targets as last saved.
    /// Throws what `Tactic.assignments` throws, and `RatingError` for missing data.
    public static func report(tactic: Tactic, players: [Player], ownClub: String?, kept: [PlayerID: KeptTrainingTarget],
                              catalog: RoleCatalog, profile: RatingProfile,
                              parameters: EngineParameters) throws -> TrainingTargetsReport {
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let rules = parameters.trainingTargetRules.value
        // Sorting by key makes every sum independent of input order.
        let ordered = players.sorted { $0.id.key < $1.id.key }
        var targets: [PlayerID: TrainingTarget] = [:]
        var margins: [PlayerID: [SlotID: Double]] = [:]
        for inGoal in [true, false] {
            let slots = assignments.filter { ($0.ipPosition == .goalkeeper || $0.oopPosition == .goalkeeper) == inGoal }
            let group = ordered.filter { RatingEngine.isGoalkeeper($0, parameters: parameters) == inGoal }
            var ratings: [[Double]] = []
            for player in group {
                ratings.append(try slots.map { slot in
                    for position in [slot.ipPosition, slot.oopPosition] where player.familiarity[position] == nil {
                        throw RatingError.missingFamiliarity(player: player.name, position: position)
                    }
                    return try engine.ratingIfNatural(for: player, in: slot)
                })
            }
            let own = group.indices.filter {
                if case .loanedIn = LoanStatus.of(group[$0], ownClub: ownClub) { false } else { true }
            }
            guard !own.isEmpty else { continue }
            let averages = slots.indices.map { slot in own.reduce(0.0) { $0 + ratings[$1][slot] } / Double(own.count) }
            for (player, rated) in zip(group, ratings) {
                let places = slots.indices.map { Place(assignment: slots[$0], margin: rated[$0] - averages[$0]) }
                margins[player.id] = Dictionary(uniqueKeysWithValues: places.map { ($0.assignment.slot, $0.margin) })
                guard let place = choose(places, kept: kept[player.id], for: player, margin: rules.margin) else { continue }
                targets[player.id] = TrainingTarget(
                    slot: place.assignment.slot, ipPosition: place.assignment.ipPosition,
                    oopPosition: place.assignment.oopPosition, aboveAverage: place.margin,
                    isHeld: places.contains { $0.margin > place.margin + same })
            }
        }
        return TrainingTargetsReport(targets: targets, margins: margins)
    }

    /// The kept slot, or the best at the kept position when the slot has gone, unless another is more than `margin`
    /// better; with neither, the best.
    static func choose(_ places: [Place], kept: KeptTrainingTarget?, for player: Player, margin: Double) -> Place? {
        guard let best = best(places, for: player) else { return nil }
        guard let kept else { return best }
        let atPosition = places.filter { $0.assignment.ipPosition == kept.position }
        guard let held = atPosition.first(where: { $0.assignment.slot == kept.slot }) ?? self.best(atPosition, for: player) else {
            return best
        }
        return best.margin - held.margin > margin + same ? best : held
    }

    /// The largest margin; of equals, the one he knows better in possession, then out of it, then the tactic's earlier.
    static func best(_ places: [Place], for player: Player) -> Place? {
        func known(_ place: Place) -> (Int, Int) {
            (player.familiarity[place.assignment.ipPosition] ?? 0, player.familiarity[place.assignment.oopPosition] ?? 0)
        }
        var found: Place?
        for place in places {
            guard let held = found else { found = place; continue }
            if place.margin > held.margin + same || (place.margin > held.margin - same && known(place) > known(held)) { found = place }
        }
        return found
    }
}
