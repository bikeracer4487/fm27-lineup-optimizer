/// Where a banned player stands in one match, for the line about him on Match Selection.
public enum BanStanding: Equatable, CaseIterable, Sendable {
    /// Nobody has said where he is banned: he is left out of this match, or this is not the match he is left out of.
    case askingMissesThis, askingFree
    /// The owner has said where, and this match is or is not one he misses.
    case missesThis, free
    case friendly
    /// The match does not say which competition it is in, or only that it is a cup, so a placed ban cannot reach it.
    case competitionUnclear
    /// The match is in a named cup and his ban is in "Cup" or "Minor cup", which could be this one.
    case cupNotNamed
}

extension AdvisorText {
    public static func banStanding(_ standing: BanStanding) -> String {
        switch standing {
        case .askingMissesThis: "Left out of this match until you say where he is banned."
        case .askingFree: "Can play here. Say where he is banned."
        case .missesThis: "Banned from this match."
        case .free: "Can play in this match."
        case .friendly: "Can play: bans do not count in a friendly."
        case .competitionUnclear:
            "Can play as far as the app knows: this match does not say which competition it is in."
        case .cupNotNamed: "Can play as far as the app knows: his ban is in a cup that is not named. Say which."
        }
    }
}
