import LineupEngine

/// What the Scouting screen keeps, in a file of its own: the pasted players the owner has hidden (for each, his name
/// as pasted and his potential ability, by which the engine knows him again in a later paste: the only thing about a
/// pasted player that is saved), and the club's three wage figures, which set the candidates' wage lines. Every wage
/// is by the week, whatever period it is typed and shown in.
public struct ScoutingState: Equatable, Codable, Sendable {
    /// In the order they were hidden.
    public var hidden: [HiddenCandidate] = []
    /// The club's wage budget, wages spent and highest wage, typed over the candidates since 13 December 2026 (on the
    /// Contracts screen before).
    public var limits: WageLimits = .none
    /// The day in the game a limit was last changed; nil with none entered.
    public var limitsEntered: Day?
    /// Whether the figures typed on the Contracts screen have been looked for in the file it kept (`AppModel
    /// .carryOverWageLimits`); false in a file from before that screen was removed.
    public var limitsCarriedOver = false

    public init() {}

    private enum CodingKeys: String, CodingKey { case hidden, limits, limitsEntered, limitsCarriedOver }

    /// A file with a key missing reads that key as its default.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        hidden = try values.decodeIfPresent([HiddenCandidate].self, forKey: .hidden) ?? []
        limits = try values.decodeIfPresent(WageLimits.self, forKey: .limits) ?? .none
        limitsEntered = try values.decodeIfPresent(Day.self, forKey: .limitsEntered)
        limitsCarriedOver = try values.decodeIfPresent(Bool.self, forKey: .limitsCarriedOver) ?? false
    }
}
