import Foundation

/// The squad plan: the first and second elevens of the squad one or two seasons on, and what each player in them
/// should start learning now (`docs/superpowers/specs/2026-12-20-fm27-squad-plan-design.md`). It is this tool's
/// forecast, not a fact.
public enum SquadPlan {
    /// The horizons the plan is worked out for, in seasons.
    public static let seasonsOffered = [1, 2]

    /// Who is left out of the future squad: a player on loan here, marked to sell, advised to leave by Player Removal,
    /// or in his last year and not being renewed, each once with the first of those reasons. A mark to loan out is no
    /// reason here, unlike in Scouting, since he will be back; `Scouting.going` gives a player one reason and puts a
    /// mark first, so it is handed only the marks to sell, and a player marked to loan out who is advised to leave or
    /// not being renewed is still going.
    public static func going(players: [Player], ownClub: String?, marks: [PlayerID: SaleMark],
                             advisedToLeave: Set<PlayerID>, notBeingRenewed: Set<PlayerID>) -> [Going] {
        let toSell = marks.filter { $0.value == .toSell }
        return Scouting.going(players: players, ownClub: ownClub, marks: toSell, advisedToLeave: advisedToLeave,
                              notBeingRenewed: notBeingRenewed)
    }

    /// His ability `seasons` seasons on. With a coming season in his reach estimate it is that season's ability, the
    /// last one when the estimate is shorter than the horizon. Otherwise it is his ability less the decline rule's fall
    /// for each of the seasons, begun at his age, his age plus one and so on, never below 0: the horizon counts the
    /// seasons, not `declineRules.seasons`. Throws what `Reach.estimate` throws.
    static func abilityThen(_ player: Player, seasons: Int, growth: GrowthContext,
                            parameters: EngineParameters) throws -> Double {
        let reach = try Reach.estimate(for: player, parameters: parameters, growth: growth)
        if reach.bySeason.count > 1 { return reach.bySeason[min(seasons, reach.bySeason.count - 1)] }
        let rules = parameters.declineRules.value
        var ability = Double(player.currentAbility)
        for season in 0..<seasons { ability -= Renewal.fall(at: player.age + season, rules: rules) }
        return max(ability, 0)
    }

    /// A rating of his today taken to his ability then, as a young player's reach rating is (`Development.scaled`).
    static func ratingThen(_ rating: Double, of player: Player, abilityThen: Double,
                           parameters: EngineParameters) -> Double {
        Development.scaled(rating, from: Double(player.currentAbility), to: abilityThen, parameters)
    }
}
