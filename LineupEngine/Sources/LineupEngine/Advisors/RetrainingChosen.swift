import Foundation

/// One slot of the tactic as the owner is shown it before he chooses a player for it himself (19 December 2026;
/// `docs/superpowers/specs/2026-12-19-fm27-retraining-chosen-by-the-owner-design.md`).
public struct ChosenSlotReading: Equatable, Sendable {
    public let slot: SlotID
    /// The position he would learn there: the In Possession one while he is under 20, then the Out of Possession one;
    /// the In Possession one when he is natural at both.
    public let position: Position
    /// His rating at `position` now.
    public let familiarity: Int
    /// His rating in the slot now, and with both its positions at 20, his attributes as they are.
    public let ratingNow: Double
    public let ratingIfNatural: Double
    public let isNatural: Bool

    public init(slot: SlotID, position: Position, familiarity: Int, ratingNow: Double, ratingIfNatural: Double,
                isNatural: Bool) {
        self.slot = slot; self.position = position; self.familiarity = familiarity; self.ratingNow = ratingNow
        self.ratingIfNatural = ratingIfNatural; self.isNatural = isNatural
    }
}

extension RetrainingOptionsReport {
    /// Every slot of the tactic the game lets him train for, those he is natural at among them, in the pitch's order
    /// (`SlotID.allCases`). Empty for a player not in the table.
    public func slots(for player: PlayerID) -> [ChosenSlotReading] {
        guard let row = rows.first(where: { $0.player == player }) else { return [] }
        let order = Dictionary(uniqueKeysWithValues: SlotID.allCases.enumerated().map { ($0.element, $0.offset) })
        return zip(columns, row.cells).flatMap { column, cell -> [ChosenSlotReading] in
            guard let cell else { return [] }
            return column.slots.map {
                ChosenSlotReading(slot: $0, position: cell.learns ?? column.ipPosition,
                                  familiarity: cell.learnsFamiliarity, ratingNow: cell.ratingNow,
                                  ratingIfNatural: cell.ratingIfNatural, isNatural: cell.learns == nil)
            }
        }.sorted { (order[$0.slot] ?? 0) < (order[$1.slot] ?? 0) }
    }
}
