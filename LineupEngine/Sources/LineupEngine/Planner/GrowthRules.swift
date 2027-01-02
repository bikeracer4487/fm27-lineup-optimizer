/// What a player on a flat spell of `fromDays` days of play or more is likely to gain in a month.
public struct FlatSpellRate: Equatable, Sendable {
    public var fromDays: Int
    public var aMonth: Double

    public init(fromDays: Int, aMonth: Double) { self.fromDays = fromDays; self.aMonth = aMonth }
}

/// The numbers behind how far a young player is expected to grow and when his growth has stalled. See
/// `EngineParameters.growthRules`.
public struct GrowthRules: Equatable, Sendable {
    /// The share of the ceiling (166) a player stops at, by tier 1 to 5.
    public var caps: [Double]
    /// For each score 1 to 20 (row 0 is score 1), the percent chance of tiers 1 to 5.
    public var tierChances: [[Int]]
    /// The training facilities level that adds nothing to the score.
    public var neutralFacilities: Int
    /// Days between two readings that a stall is judged over, those of `stallOffMonths` not counted.
    public var stallDays: Int
    /// The calendar months (1 to 12) whose days are not counted towards `stallDays`: the close season, when hardly
    /// anybody plays or grows.
    public var stallOffMonths: [Int]
    /// A current ability that rose by no more than this many points over `stallDays` has stalled.
    public var stallWithinPoints: Int
    /// A stall is judged only up to this age.
    public var stallUpToAge: Int
    /// Readings that hold an ability are kept this many days, one a calendar month beyond the jadedness trend's window.
    public var abilityKeptDays: Int
    /// The days a player's shown growth is counted over (`Growth.shown`): a year.
    public var shownGrowthDays: Int
    /// A player with this Leadership or more can gain from being made captain or vice-captain before a new contract
    /// rolls his growth tier.
    public var captaincyLeadership: Int
    /// The most room below his potential a season's growth counts (`Reach.estimate`): more did not add to a season.
    public var roomCounted: Int
    /// A player who meets a stall's other conditions with more room than this below his potential has paused, not
    /// stalled (`GrowthTrend.paused`): most such players rose again.
    public var stallRoomAtMost: Int
    /// A loan is marked when its player has gone this many days of play without a rise (`LoanOut.flatSpell`), up to
    /// `flatSpellToAge`; `flatSpellRates`, lowest `fromDays` first, say what he is then likely to gain a month, up to
    /// the day of `flatSpellEndsMonth` and `flatSpellEndsDay` that ends the months loans are measured over.
    public var flatSpellDays: Int
    public var flatSpellToAge: Int
    public var flatSpellRates: [FlatSpellRate]
    public var flatSpellEndsMonth: Int
    public var flatSpellEndsDay: Int
    /// The months with no competitive matches, in which a young player short on his last matches is counted over the
    /// season just ended (`Development.matchesHere`). The same months as `stallOffMonths` today and kept apart from
    /// them, so changing the stall's does not move the matches test.
    public var closeSeasonMonths: [Int]

    public init(caps: [Double], tierChances: [[Int]], neutralFacilities: Int, stallDays: Int, stallOffMonths: [Int],
                stallWithinPoints: Int,
                stallUpToAge: Int, abilityKeptDays: Int, shownGrowthDays: Int, captaincyLeadership: Int,
                roomCounted: Int, stallRoomAtMost: Int, flatSpellDays: Int, flatSpellToAge: Int,
                flatSpellRates: [FlatSpellRate], flatSpellEndsMonth: Int, flatSpellEndsDay: Int,
                closeSeasonMonths: [Int]) {
        self.caps = caps; self.tierChances = tierChances; self.neutralFacilities = neutralFacilities
        self.stallDays = stallDays; self.stallOffMonths = stallOffMonths
        self.stallWithinPoints = stallWithinPoints; self.stallUpToAge = stallUpToAge
        self.abilityKeptDays = abilityKeptDays; self.shownGrowthDays = shownGrowthDays
        self.captaincyLeadership = captaincyLeadership
        self.roomCounted = roomCounted; self.stallRoomAtMost = stallRoomAtMost
        self.flatSpellDays = flatSpellDays; self.flatSpellToAge = flatSpellToAge; self.flatSpellRates = flatSpellRates
        self.flatSpellEndsMonth = flatSpellEndsMonth; self.flatSpellEndsDay = flatSpellEndsDay
        self.closeSeasonMonths = closeSeasonMonths
    }

    /// The days from `start` up to but not including `end` that count towards a stall: all but `stallOffMonths`'s.
    public func stallDaysCounted(from start: Day, to end: Day) -> Int {
        guard start < end else { return 0 }
        var off = 0
        for year in start.year...end.year {
            for month in stallOffMonths {
                let first = Day(year: year, month: month, day: 1)!
                let opens = max(first, start), closes = min(first.adding(months: 1), end)
                if opens < closes { off += opens.days(to: closes) }
            }
        }
        return start.days(to: end) - off
    }

    /// The latest day from which `stallDays` count up to `day`.
    public func stallCutoff(before day: Day) -> Day {
        var cutoff = day.adding(days: -stallDays)
        while true {
            let short = stallDays - stallDaysCounted(from: cutoff, to: day)
            if short <= 0 { return cutoff }
            cutoff = cutoff.adding(days: -short)
        }
    }

    /// Sentences for rules that cannot be used: caps that do not rise to 1, a row that is not five numbers of 0 or more
    /// summing to 100, or a number of days or points that is not positive.
    public static func problems(in rules: GrowthRules) -> [String] {
        var found: [String] = []
        let caps = rules.caps
        if caps.count != 5 || !zip(caps, caps.dropFirst()).allSatisfy({ $0 < $1 }) || caps.last != 1
            || !(caps.first.map { $0 > 0 } ?? false) {
            found.append("growthRules caps are \(caps), not five numbers rising to 1")
        }
        if rules.tierChances.count != 20 {
            found.append("growthRules tierChances has \(rules.tierChances.count) rows, not 20")
        }
        for (index, row) in rules.tierChances.enumerated() where row.count != 5 || row.contains(where: { $0 < 0 })
            || row.reduce(0, +) != 100 {
            found.append("growthRules tierChances for score \(index + 1) is \(row), not five numbers of 0 or more adding to 100")
        }
        for (name, value) in [("neutralFacilities", rules.neutralFacilities), ("stallDays", rules.stallDays),
                              ("stallWithinPoints", rules.stallWithinPoints), ("stallUpToAge", rules.stallUpToAge),
                              ("abilityKeptDays", rules.abilityKeptDays),
                              ("shownGrowthDays", rules.shownGrowthDays), ("roomCounted", rules.roomCounted), ("stallRoomAtMost", rules.stallRoomAtMost), ("flatSpellDays", rules.flatSpellDays),
                              ("flatSpellToAge", rules.flatSpellToAge)] where value < 1 {
            found.append("growthRules \(name) is \(value), not 1 or more")
        }
        // With every month left out no day would count, and the cutoff would never be reached.
        if rules.stallOffMonths.contains(where: { !(1...12).contains($0) }) || Set(rules.stallOffMonths).count != rules.stallOffMonths.count
            || rules.stallOffMonths.count > 11 {
            found.append("growthRules stallOffMonths is \(rules.stallOffMonths), not different months from 1 to 12, at most 11")
        }
        let rates = rules.flatSpellRates
        if rates.isEmpty || rates[0].fromDays > rules.flatSpellDays || rates.contains(where: { $0.aMonth < 0 })
            || !zip(rates, rates.dropFirst()).allSatisfy({ $0.fromDays < $1.fromDays }) {
            found.append("growthRules flatSpellRates must start at or under flatSpellDays, rise in days and never be negative")
        }
        if Day(year: 2001, month: rules.flatSpellEndsMonth, day: rules.flatSpellEndsDay) == nil {
            found.append("growthRules flatSpellEndsMonth and flatSpellEndsDay are \(rules.flatSpellEndsMonth) and "
                         + "\(rules.flatSpellEndsDay), not a day of the year")
        }
        if rules.closeSeasonMonths.contains(where: { !(1...12).contains($0) })
            || Set(rules.closeSeasonMonths).count != rules.closeSeasonMonths.count {
            found.append("growthRules closeSeasonMonths is \(rules.closeSeasonMonths), not different months from 1 to 12")
        }
        if !(1...20).contains(rules.captaincyLeadership) {
            found.append("growthRules captaincyLeadership is \(rules.captaincyLeadership), not from 1 to 20")
        }
        return found
    }

    /// The table of the research document (`fm27-progression-tier-ca-cap.md`, section 2), one row a score.
    static let tierTable: [[Int]] = [
                    [30, 60, 5, 5, 0],
                    [25, 55, 15, 5, 0],
                    [20, 50, 25, 5, 0],
                    [15, 45, 35, 5, 0],
                    [10, 40, 45, 5, 0],
                    [9, 35, 50, 5, 1],
                    [8, 30, 55, 5, 2],
                    [7, 25, 60, 5, 3],
                    [6, 20, 65, 5, 4],
                    [5, 10, 70, 10, 5],
                    [4, 5, 65, 20, 6],
                    [3, 5, 60, 25, 7],
                    [2, 5, 55, 30, 8],
                    [1, 5, 50, 35, 9],
                    [0, 5, 45, 40, 10],
                    [0, 5, 35, 45, 15],
                    [0, 5, 25, 50, 20],
                    [0, 5, 15, 55, 25],
                    [0, 5, 5, 60, 30],
                    [0, 0, 5, 60, 35]
    ]
}
