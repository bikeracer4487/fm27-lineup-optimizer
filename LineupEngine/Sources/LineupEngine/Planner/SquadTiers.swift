import Foundation

/// Two or more players in the squad share one identity, so the engine cannot tell them apart.
/// `names` are the records' names, sorted; `id` is the lowest duplicated key.
public struct DuplicatePlayerError: Error, Equatable {
    public let id: PlayerID
    public let names: [String]

    /// Throws for the lowest key that more than one player has.
    static func check(_ players: [Player]) throws {
        var byID: [PlayerID: [String]] = [:]
        for player in players { byID[player.id, default: []].append(player.name) }
        if let duplicate = byID.filter({ $0.value.count > 1 }).min(by: { $0.key.key < $1.key.key }) {
            throw DuplicatePlayerError(id: duplicate.key, names: duplicate.value.sorted())
        }
    }
}

/// Where a rated player stands in the squad: first or second choice at a slot, or neither.
public enum SquadTier: Equatable, Sendable {
    case first(SlotID)
    case second(SlotID)
    case backup
}

/// The first and second elevens at full fitness: who the first-choice players are and who covers them.
public struct SquadTiers: Equatable, Sendable {
    public let first: [SlotID: PlayerID]
    public let second: [SlotID: PlayerID]
    /// Full-fitness slot rating of every rated player at every slot of the tactic.
    public let ratings: [PlayerID: [SlotID: Double]]

    /// His slot and tier (1 for the first eleven, 2 for the second), or nil when he is in neither.
    public func slot(of player: PlayerID) -> (slot: SlotID, tier: Int)? {
        for slot in SlotID.allCases {
            if first[slot] == player { return (slot, 1) }
            if second[slot] == player { return (slot, 2) }
        }
        return nil
    }

    /// His tier, or nil when the tiers did not rate him (out on loan, or injured and not kept in).
    public func tier(of player: PlayerID) -> SquadTier? {
        guard ratings[player] != nil else { return nil }
        guard let (slot, tier) = slot(of: player) else { return .backup }
        return tier == 1 ? .first(slot) : .second(slot)
    }

    /// For a first-eleven player: his rating in his slot minus the second eleven's player in that
    /// slot (minus nothing when the slot has no second player). nil for everyone else.
    public func advantage(of player: PlayerID) -> Double? {
        guard let (slot, tier) = slot(of: player), tier == 1, let own = ratings[player]?[slot] else { return nil }
        guard let cover = second[slot], let covering = ratings[cover]?[slot] else { return own }
        return own - covering
    }

    /// Players out on loan are left out, and so are injured players unless `ignoringInjuries` is true
    /// (the advisors ask who the best players are, the planner who can play); condition, sharpness, jadedness and bans
    /// are ignored. The second eleven is the best assignment from the players the first did not use.
    /// Throws `DuplicatePlayerError` when two players share an id (checked first), `TacticError` for an
    /// unusable tactic and `RatingError` for a player with missing data.
    public static func compute(tactic: Tactic, players: [Player], ownClub: String?, catalog: RoleCatalog,
                               profile: RatingProfile, parameters: EngineParameters,
                               ignoringInjuries: Bool = false) throws -> SquadTiers {
        try RatedSquad(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog, profile: profile,
                       parameters: parameters, ignoringInjuries: ignoringInjuries).tiers()
    }
}

/// The players the tiers are picked from, each rated once at every slot of the tactic, so the tiers can be solved
/// again with one more player without rating everyone again (19 December 2026: the loan recall rule puts each
/// loaned-out player back alone, and rating the squad once for each of 44 of them took most of a replan).
/// `tiers()` is what `SquadTiers.compute` returns for the same players.
struct RatedSquad {
    private let assignments: [SlotAssignment]
    private let engine: RatingEngine
    /// In key order, which makes the result independent of input order.
    private var players: [(id: PlayerID, name: String)]
    /// values[slot][player], slots in `SlotID` order (as `assignments` is), players as `players`.
    private var values: [[Double]]

    /// Rates the players `SquadTiers.compute` picks from: those out on loan are left out, and so are injured players
    /// unless `ignoringInjuries` is true. Throws `DuplicatePlayerError` when two players share an id (checked first),
    /// `TacticError` for an unusable tactic and `RatingError` for a player with missing data.
    init(tactic: Tactic, players: [Player], ownClub: String?, catalog: RoleCatalog, profile: RatingProfile,
         parameters: EngineParameters, ignoringInjuries: Bool = false) throws {
        try DuplicatePlayerError.check(players)
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        self.assignments = assignments
        self.engine = engine
        let eligible = players
            .sorted { $0.id.key < $1.id.key }
            .filter { player in
                if player.isInjured && !ignoringInjuries { return false }
                if case .loanedOut = LoanStatus.of(player, ownClub: ownClub) { return false }
                return true
            }
        self.players = eligible.map { ($0.id, $0.name) }
        var values: [[Double]] = []
        for assignment in assignments {
            values.append(try eligible.map { try engine.rating(for: $0, in: assignment).value })
        }
        self.values = values
    }

    /// The squad with `player` among those picked from, rated at every slot, whatever his loan or injury: the caller
    /// has decided he is to be picked from. Throws `DuplicatePlayerError` when he is already among them, and
    /// `RatingError` when his data is missing.
    func adding(_ player: Player) throws -> RatedSquad {
        if let same = players.first(where: { $0.id == player.id }) {
            throw DuplicatePlayerError(id: player.id, names: [same.name, player.name].sorted())
        }
        var added = self
        let place = players.firstIndex { $0.id.key > player.id.key } ?? players.count
        added.players.insert((player.id, player.name), at: place)
        for (index, assignment) in assignments.enumerated() {
            added.values[index].insert(try engine.rating(for: player, in: assignment).value, at: place)
        }
        return added
    }

    /// The first eleven is the best assignment of the players to the slots, and the second the best from the players
    /// the first did not use.
    func tiers() -> SquadTiers {
        var ratings: [PlayerID: [SlotID: Double]] = [:]
        for (s, assignment) in assignments.enumerated() {
            for (c, player) in players.enumerated() {
                ratings[player.id, default: [:]][assignment.slot] = values[s][c]
            }
        }

        let firstChoice = AssignmentSolver.maximise(values: values.map { $0.map { Optional($0) } })
        var usedIndices = Set<Int>()
        var first: [SlotID: PlayerID] = [:]
        for (s, choice) in firstChoice.enumerated() {
            guard let c = choice else { continue }
            first[assignments[s].slot] = players[c].id
            usedIndices.insert(c)
        }

        let remaining = players.indices.filter { !usedIndices.contains($0) }
        let secondChoice = AssignmentSolver.maximise(values: values.map { row in remaining.map { Optional(row[$0]) } })
        var second: [SlotID: PlayerID] = [:]
        for (s, choice) in secondChoice.enumerated() {
            guard let c = choice else { continue }
            second[assignments[s].slot] = players[remaining[c]].id
        }
        return SquadTiers(first: first, second: second, ratings: ratings)
    }
}
