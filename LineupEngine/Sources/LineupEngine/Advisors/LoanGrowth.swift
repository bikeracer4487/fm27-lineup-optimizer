/// A loan's league against the game's own league for him.
public enum LoanLeagueLevel: Equatable, Sendable {
    case twoOrMoreAbove, oneAbove, own, oneBelow, twoOrMoreBelow
    /// For a player of the lowest league the game names, in whose loans the league made no clear difference.
    case notMeasured
}

/// How much ability a player is likely to gain on a loan: this tool's estimate, from the owner's own loans.
public struct LoanGrowth: Equatable, Sendable {
    /// Over the months of the loan's games, from nothing up to his potential.
    public let ability: Double
    /// The months it is over.
    public let months: Double
    /// What each start is worth in this league.
    public let perStart: Double
    public let level: LoanLeagueLevel

    public init(ability: Double, months: Double, perStart: Double, level: LoanLeagueLevel) {
        self.ability = ability; self.months = months; self.perStart = perStart; self.level = level
    }
}

/// How much ability he is likely to gain by staying with the owner's club instead: this tool's estimate, as `LoanGrowth`.
public struct LoanStaying: Equatable, Sendable {
    public let ability: Double
    /// His starts for the club this season, a month; none when he is on loan, or before 1 August.
    public let startsAMonth: Double
    /// To the end of May, when growth stops, or the end of the loan offered if that is sooner.
    public let months: Double

    public init(ability: Double, startsAMonth: Double, months: Double) {
        self.ability = ability; self.startsAMonth = startsAMonth; self.months = months
    }
}

/// The growth estimate's numbers: a month grows him a part of his own, by his age, his room (counted to `roomCounted`)
/// and his Professionalism, and `perStart` for each start. The season is worked a month at a time, each on the room left.
public struct LoanGrowthRules: Equatable, Codable, Sendable {
    /// Ability for each start in a month at the game's own league for him.
    public var perStart: Double
    /// Added to `perStart` a league above, and taken off for each league below, as far as two.
    public var perStartALevel: Double
    /// Starts in a month past this add nothing.
    public var mostStarts: Double
    /// The oldest age of the younger group.
    public var youngToAge: Int
    /// A month's ability with no start and no room, for each group.
    public var youngBase: Double
    public var olderBase: Double
    /// A month's ability for each point of room below his potential, up to `roomCounted` points.
    public var perRoom: Double
    /// The most room a month counts: more did not add to a month.
    public var roomCounted: Double
    /// A month's ability for each point of Professionalism above `professionalismFrom`, taken off below it.
    public var perProfessionalism: Double
    public var professionalismFrom: Int
    /// A month's ability at home beyond a loan's with the same starts, by the squad he is in.
    public var atHomeFirstTeam: Double
    public var atHomeU21: Double
    /// The same for a player of `LoanSaveRules.stayInTheU18sToAge` or under in the U21s.
    public var atHomeU21Young: Double
    public var atHomeU18: Double

    public init(perStart: Double, perStartALevel: Double, mostStarts: Double, youngToAge: Int, youngBase: Double,
                olderBase: Double, perRoom: Double, roomCounted: Double, perProfessionalism: Double,
                professionalismFrom: Int, atHomeFirstTeam: Double, atHomeU21: Double, atHomeU21Young: Double,
                atHomeU18: Double) {
        self.perStart = perStart; self.perStartALevel = perStartALevel; self.mostStarts = mostStarts
        self.youngToAge = youngToAge; self.youngBase = youngBase; self.olderBase = olderBase; self.perRoom = perRoom
        self.roomCounted = roomCounted; self.perProfessionalism = perProfessionalism
        self.professionalismFrom = professionalismFrom
        self.atHomeFirstTeam = atHomeFirstTeam; self.atHomeU21 = atHomeU21; self.atHomeU21Young = atHomeU21Young
        self.atHomeU18 = atHomeU18
    }
}

extension LoanCandidates {
    /// The league of `tier` against the game's own for a player of this ability.
    static func level(ability: Int, tier: Int, rules: LoanOutRules) -> LoanLeagueLevel {
        let lines = rules.gameLeagues.value
        let own = LoanTiers.ownTier(ability: ability, lines: lines)
        if own == lines[lines.count - 1].tier { return .notMeasured }
        return switch own - tier {
        case 2...: .twoOrMoreAbove
        case 1: .oneAbove
        case 0: .own
        case -1: .oneBelow
        default: .twoOrMoreBelow
        }
    }

    /// What a start is worth at that level. Two levels up has too few loans behind it to be worth more than his own.
    static func perStart(_ level: LoanLeagueLevel, rules: LoanGrowthRules) -> Double {
        switch level {
        case .oneAbove: rules.perStart + rules.perStartALevel
        case .own, .twoOrMoreAbove, .notMeasured: rules.perStart
        case .oneBelow: rules.perStart - rules.perStartALevel
        case .twoOrMoreBelow: rules.perStart - 2 * rules.perStartALevel
        }
    }

    /// How much he is likely to grow in `months` at `startsAMonth` in a league of `tier`.
    public static func growth(age: Int, ability: Int, potential: Int, professionalism: Int, tier: Int,
                              startsAMonth: Double, months: Double, rules: LoanOutRules) -> LoanGrowth {
        let numbers = rules.growth.value
        let level = level(ability: ability, tier: tier, rules: rules)
        let perStart = perStart(level, rules: numbers)
        return LoanGrowth(ability: grown(age: age, room: Double(potential - ability), professionalism: professionalism,
                                         added: 0, perStart: perStart, startsAMonth: startsAMonth, months: months,
                                         rules: numbers),
                          months: months, perStart: perStart, level: level)
    }

    /// His own part of a month, `added`, and his starts, over `months`, worked a month at a time: each month counts
    /// the room left after those before it (to `roomCounted` points), is never below nothing or above that room, and
    /// a part month at the end counts in proportion. His age group is the one he is in now.
    static func grown(age: Int, room: Double, professionalism: Int, added: Double, perStart: Double, startsAMonth: Double,
                      months: Double, rules: LoanGrowthRules) -> Double {
        guard room > 0, months > 0 else { return 0 }
        let fixed = (age <= rules.youngToAge ? rules.youngBase : rules.olderBase)
            + rules.perProfessionalism * Double(professionalism - rules.professionalismFrom) + added
            + perStart * min(startsAMonth, rules.mostStarts)
        func month(left: Double) -> Double { min(max(fixed + rules.perRoom * min(left, rules.roomCounted), 0), left) }
        var total = 0.0
        let whole = Int(months.rounded(.down))
        for _ in 0..<whole { total += month(left: room - total) }
        let part = months - Double(whole)
        if part > 0 { total += min(part * month(left: room - total), room - total) }
        return total
    }

    /// How much he is likely to grow by staying for as long as the loan `bid` offers, at the starts he has had this
    /// season. In June and July the season to come is read, with no starts to go by from July. Throws
    /// `RatingError.missingAttribute` for a player without Professionalism.
    public static func staying(_ player: Player, bid: LoanBid, asOf: Day, rules: LoanOutRules) throws -> LoanStaying {
        let numbers = rules.growth.value
        let professionalism = try Self.professionalism(of: player)
        let season = Season(containing: asOf)
        let coming = asOf.month == 6 ? season.startYear + 1 : season.startYear
        let from = max(asOf, Day(year: coming, month: 8, day: 1)!)
        let lastDay = Day(year: coming + 1, month: 5, day: 31)!
        let months = max(Double(from.days(to: min(bid.ends ?? lastDay, lastDay))) / LoanGames.daysAMonth, 0)

        // His starts so far, over the time since 1 August or since he joined, a month at the least.
        var starts = 0.0
        let began = Day(year: season.startYear, month: 8, day: 1)!
        if player.loanedTo == nil, asOf > began,
           let count = LoanRecord.statistic(player.extras["StatsContainer.OverallClub.Starts"]) {
            let since = max(began, Day(fmrteDate: player.extras["JoinedClubDate"]) ?? began)
            let to = min(asOf, Day(year: season.startYear + 1, month: 5, day: 31)!)
            starts = Double(count) / max(Double(since.days(to: to)) / LoanGames.daysAMonth, 1)
        }
        // The youth squads are worth more to a player of 17 or under: measured to 17, and only three of the U18s'
        // months were an older player's.
        let young = player.age <= rules.save.value.stayInTheU18sToAge
        let added = switch player.squad {
        case .firstTeam: numbers.atHomeFirstTeam
        case .u21: young ? numbers.atHomeU21Young : numbers.atHomeU21
        case .u18: young ? numbers.atHomeU18 : numbers.atHomeU21
        }
        return LoanStaying(ability: grown(age: player.age, room: Double(player.potentialAbility - player.currentAbility),
                                          professionalism: professionalism, added: added, perStart: numbers.perStart,
                                          startsAMonth: starts, months: months, rules: numbers),
                           startsAMonth: starts, months: months)
    }

    /// His Professionalism, which the estimate counts; one without it is an error naming him.
    static func professionalism(of player: Player) throws -> Int {
        guard let value = player.attributes[.professionalism] else {
            throw RatingError.missingAttribute(player: player.name, attribute: .professionalism)
        }
        return value
    }
}
