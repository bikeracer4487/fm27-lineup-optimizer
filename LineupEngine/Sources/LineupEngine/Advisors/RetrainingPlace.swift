import Foundation

/// A slot of the tactic and how familiar a player is with each of its halves.
public struct PlaceFamiliarity: Equatable, Sendable {
    public let slot: SlotID
    public let ipPosition: Position
    public let ipFamiliarity: Int
    public let oopPosition: Position
    public let oopFamiliarity: Int

    public init(slot: SlotID, ipPosition: Position, ipFamiliarity: Int, oopPosition: Position, oopFamiliarity: Int) {
        self.slot = slot; self.ipPosition = ipPosition; self.ipFamiliarity = ipFamiliarity
        self.oopPosition = oopPosition; self.oopFamiliarity = oopFamiliarity
    }

    /// Throws `RatingError.missingFamiliarity`.
    init(_ player: Player, at assignment: SlotAssignment) throws {
        func familiarity(_ position: Position) throws -> Int {
            guard let value = player.familiarity[position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: position)
            }
            return value
        }
        self.init(slot: assignment.slot, ipPosition: assignment.ipPosition,
                  ipFamiliarity: try familiarity(assignment.ipPosition), oopPosition: assignment.oopPosition,
                  oopFamiliarity: try familiarity(assignment.oopPosition))
    }

    /// The halves he is not natural at, in the order he learns them: in possession first.
    var toLearn: [Position] {
        var positions: [Position] = []
        if ipFamiliarity < RetrainingWorth.natural { positions.append(ipPosition) }
        if oopFamiliarity < RetrainingWorth.natural, oopPosition != ipPosition { positions.append(oopPosition) }
        return positions
    }

    var isNatural: Bool { toLearn.isEmpty }

    func familiarity(at position: Position) -> Int { position == ipPosition ? ipFamiliarity : oopFamiliarity }
}

/// What a player does if he learns no other place: where he plays, what he trains, and what the elevens gain once he is
/// natural at both halves of the place he trains for.
public struct RetrainingStaying: Equatable, Sendable {
    /// His place in an eleven, and which; both nil in neither.
    public let playsAt: PlaceFamiliarity?
    public let eleven: TrainingSlotBasis?
    /// The Individual tab's advice for him; nil with none.
    public let training: IndividualTrainingAdvice?
    /// The place he is taken to finish: the one he is trained for, else his place in an eleven; nil with neither.
    public let finishes: PlaceFamiliarity?
    public let firstElevenGain: Double
    public let secondElevenGain: Double
    public var benefit: Double { firstElevenGain + secondElevenGain }

    public init(playsAt: PlaceFamiliarity? = nil, eleven: TrainingSlotBasis? = nil, training: IndividualTrainingAdvice? = nil,
                finishes: PlaceFamiliarity? = nil, firstElevenGain: Double = 0, secondElevenGain: Double = 0) {
        self.playsAt = playsAt; self.eleven = eleven; self.training = training; self.finishes = finishes
        self.firstElevenGain = firstElevenGain; self.secondElevenGain = secondElevenGain
    }
}
