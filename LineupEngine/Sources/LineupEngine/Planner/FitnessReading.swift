/// One player on one import day, kept so that his jadedness trend can be measured (`FitnessTrend.rates`).
public struct FitnessReading: Equatable, Codable, Sendable {
    public var day: Day
    public var jadedness: Int
    public var condition: Double
    public var sharpness: Double
    public var isInjured: Bool
    /// The fixtures of the confirmed lineups that awaited his squad's import when this was taken: by raw id, each once.
    public private(set) var includes: [FixtureID]
    /// His current and potential ability on that day; nil in a reading taken before they were kept (not known).
    public var currentAbility: Int?
    public var potentialAbility: Int?
    /// The club he was on loan to that day, as FMRTE showed it (his own club for a player on loan here); nil when he was
    /// on loan nowhere, or when `loanKnown` is false (16 December 2026).
    public var loanedTo: String?
    /// The reading records his loan: false in a reading saved before loans were recorded, which says nothing of one.
    public var loanKnown: Bool

    public init(day: Day, jadedness: Int, condition: Double, sharpness: Double, isInjured: Bool, includes: [FixtureID],
                currentAbility: Int? = nil, potentialAbility: Int? = nil, loanedTo: String? = nil, loanKnown: Bool = false) {
        self.day = day; self.jadedness = jadedness; self.condition = condition; self.sharpness = sharpness
        self.isInjured = isInjured
        self.includes = Self.normalised(includes)
        self.currentAbility = currentAbility; self.potentialAbility = potentialAbility
        self.loanedTo = loanedTo; self.loanKnown = loanKnown
    }

    public init(day: Day, player: Player, includes: [FixtureID]) {
        self.init(day: day, jadedness: player.jadedness, condition: player.condition, sharpness: player.sharpness,
                  isInjured: player.isInjured, includes: includes,
                  currentAbility: player.currentAbility, potentialAbility: player.potentialAbility,
                  loanedTo: player.loanedTo, loanKnown: true)
    }

    /// This reading in place of `earlier` of the same day: its own figures, and both sets of fixtures.
    public func replacing(_ earlier: FitnessReading) -> FitnessReading {
        FitnessReading(day: day, jadedness: jadedness, condition: condition, sharpness: sharpness,
                       isInjured: isInjured, includes: includes + earlier.includes,
                       currentAbility: currentAbility, potentialAbility: potentialAbility,
                       loanedTo: loanKnown ? loanedTo : earlier.loanedTo, loanKnown: loanKnown || earlier.loanKnown)
    }

    private enum CodingKeys: String, CodingKey {
        case day, jadedness, condition, sharpness, isInjured, includes, currentAbility, potentialAbility, loanedTo, loanKnown
    }

    /// Every key is required, so a reading with no `includes` is an error, not an empty set, except the two abilities
    /// and the loan: a file saved before they were kept has readings without them, and they read as not known.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(day: try container.decode(Day.self, forKey: .day),
                  jadedness: try container.decode(Int.self, forKey: .jadedness),
                  condition: try container.decode(Double.self, forKey: .condition),
                  sharpness: try container.decode(Double.self, forKey: .sharpness),
                  isInjured: try container.decode(Bool.self, forKey: .isInjured),
                  includes: try container.decode([FixtureID].self, forKey: .includes),
                  currentAbility: try container.decodeIfPresent(Int.self, forKey: .currentAbility),
                  potentialAbility: try container.decodeIfPresent(Int.self, forKey: .potentialAbility),
                  loanedTo: try container.decodeIfPresent(String.self, forKey: .loanedTo),
                  loanKnown: try container.decodeIfPresent(Bool.self, forKey: .loanKnown) ?? false)
    }

    /// `includes` is written as an array of raw ids, sorted; an ability only when known.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(day, forKey: .day)
        try container.encode(jadedness, forKey: .jadedness)
        try container.encode(condition, forKey: .condition)
        try container.encode(sharpness, forKey: .sharpness)
        try container.encode(isInjured, forKey: .isInjured)
        try container.encode(includes, forKey: .includes)
        try container.encodeIfPresent(currentAbility, forKey: .currentAbility)
        try container.encodeIfPresent(potentialAbility, forKey: .potentialAbility)
        // The loan only when recorded, so a reading saved before reads as before.
        if loanKnown {
            try container.encode(true, forKey: .loanKnown)
            try container.encodeIfPresent(loanedTo, forKey: .loanedTo)
        }
    }

    private static func normalised(_ fixtures: [FixtureID]) -> [FixtureID] {
        Set(fixtures.map(\.raw)).sorted().map(FixtureID.init)
    }
}
