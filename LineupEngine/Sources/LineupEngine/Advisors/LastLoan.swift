/// The rules for a stalled young player's one more loan (`LastLoan`).
public struct LastLoanRules: Equatable, Codable, Sendable {
    /// The oldest age it is given at.
    public var upToAge: Int
    /// The month on whose first day he must have grown.
    public var decideMonth: Int

    public init(upToAge: Int, decideMonth: Int) {
        self.upToAge = upToAge; self.decideMonth = decideMonth
    }
}

/// A stalled young player's one more loan before he is sold (the owner, 20 December 2026). A loan rolls his hidden growth
/// cap again (docs/Research/fm27-progression-tier-ca-cap.md, section 2), so his stall may lift; one that has not by
/// `decideBy` is sold.
public struct LastLoan: Equatable, Sendable {
    /// The day by which he must have grown: 1 January of the season of the loan.
    public let decideBy: Day
    /// He is out on that loan already.
    public let hasBegun: Bool

    public init(decideBy: Day, hasBegun: Bool) {
        self.decideBy = decideBy; self.hasBegun = hasBegun
    }

    /// Nil unless he is `upToAge` or under, his growth has stalled, he is not worth developing here as he stands, he would
    /// be growing to sell were the stall lifted (`Removal.isGrowingToSell`'s line, so his potential leaves him room),
    /// and his contract covers the season of the loan and the one after, so that he can still be sold when it fails.
    ///
    /// The loan is this season's until 1 January. From then only a player who had not been called stalled before that day,
    /// by his `readings`, has one left: next season's. The season turns on 1 July, when the game's loans end. The readings go
    /// back little over a year, so a loan of an earlier season is not known: one still young enough the next July is
    /// given another.
    static func of(_ player: Player, outlook: Outlook?, readings: [FitnessReading], entry: LoanOutEntry?, asOf: Day,
                   growth: GrowthContext, parameters: EngineParameters) throws -> LastLoan? {
        let loanRules = parameters.loanOutRules.value, rules = loanRules.lastLoan.value
        guard let outlook, outlook.estimate.stall != nil, player.age <= rules.upToAge,
              !Removal.isWorthDeveloping(outlook) else { return nil }
        let lifted = try Reach.estimate(for: player, parameters: parameters,
                                        growth: GrowthContext(trainingFacilities: growth.trainingFacilities, trends: [:]))
        guard Removal.isGrowingToSell(worthDeveloping: false, growth: lifted.nextSeasonGrowth, rules: loanRules) else { return nil }

        var year = Season(containing: asOf).startYear
        let opened = Day(year: year, month: 7, day: 1)!
        func deadline(_ startYear: Int) -> Day { Day(year: startYear + 1, month: rules.decideMonth, day: 1)! }
        if asOf >= deadline(year) {
            let called = parameters.growthRules.value.stallCutoff(before: deadline(year))
            let known = readings.filter { $0.day <= asOf && $0.currentAbility != nil }.sorted { $0.day < $1.day }
            let start = known.last { $0.day <= called } ?? known.first
            guard let ability = start?.currentAbility, player.currentAbility > ability else { return nil }
            year += 1
        }
        // FMRTE's months are whole ones, rounded down, so a contract to the last day of June reads a month short.
        let covered = Day(year: year + 2, month: 6, day: 30)!
        guard let ends = player.contractEnds ?? player.monthsLeft.map({ asOf.adding(months: $0 + 1) }), ends >= covered else {
            return nil
        }
        let club = player.loanedTo
        // This season's loan: first seen since 1 July.
        let hasBegun = club != nil && entry?.loanClub == club && year == opened.year
            && (entry?.loanSeen.map { $0 >= opened } ?? false)
        return LastLoan(decideBy: deadline(year), hasBegun: hasBegun)
    }
}
