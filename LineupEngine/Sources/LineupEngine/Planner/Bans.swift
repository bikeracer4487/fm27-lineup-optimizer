/// How many matches a player still misses in each competition, as the owner said. Empty: his ban is for none of the
/// club's competitions, as a young player's can be for the league of his own team.
public typealias BanCounts = [Competition: Int]

/// Which matches a banned player misses. FMRTE shows that a player is banned, not in which competition nor for how
/// long, and a player is suspended in each competition apart, so the owner says both (his request of 23 December 2026).
public enum Bans {
    /// Whether a ban nobody has placed can be for a match of this competition: any but a friendly, one not set among them.
    public static func takesBans(_ competition: Competition?) -> Bool {
        switch competition {
        case .friendly: false
        case .league, .championsLeague, .europaLeague, .conferenceLeague, .faCup, .carabaoCup, .cup, .minorCup, nil: true
        }
    }

    /// The players each fixture is missing through a ban; a fixture missing nobody has no entry. `fixtures` are in date
    /// order. A player FMRTE does not show banned misses nothing. One with no entry in `counts` misses the first fixture
    /// that takes bans; one with an entry, the first fixtures of each competition in it, as many as its count. A fixture
    /// the owner has chosen him for counts him as banned but does not use up his ban: he will have played.
    public static func missed(by players: [Player], counts: [PlayerID: BanCounts], in fixtures: [Fixture])
        -> [FixtureID: Set<PlayerID>] {
        var missed: [FixtureID: Set<PlayerID>] = [:]
        for player in players where player.isBanned {
            var left = counts[player.id]
            var isPlaced = left != nil
            for fixture in fixtures where takesBans(fixture.competition) {
                let isChosen = fixture.overrides.values.contains(player.id)
                if let counted = left {
                    guard let competition = fixture.competition, let matches = counted[competition], matches > 0 else { continue }
                    if !isChosen { left?[competition] = matches - 1 }
                } else {
                    guard !isPlaced else { break }
                    if !isChosen { isPlaced = true }
                }
                missed[fixture.id, default: []].insert(player.id)
            }
        }
        return missed
    }
}
