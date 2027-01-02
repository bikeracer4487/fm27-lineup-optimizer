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
    /// The starts are those of the season just ended: the new one has not begun, or has too few matches yet.
    public let startsFromLastSeason: Bool
    /// No lineup of the season just ended is confirmed, so his starts in it are not known and none are counted.
    public let startsNotOnRecord: Bool

    public init(ability: Double, startsAMonth: Double, months: Double, startsFromLastSeason: Bool = false,
                startsNotOnRecord: Bool = false) {
        self.ability = ability; self.startsAMonth = startsAMonth; self.months = months
        self.startsFromLastSeason = startsFromLastSeason; self.startsNotOnRecord = startsNotOnRecord
    }
}

/// A player's starts a month for the owner's club, and where they are read from (`LoanCandidates.homeStarts`).
public struct HomeStarts: Equatable, Sendable {
    public enum Basis: Equatable, Sendable {
        /// FMRTE's starts for the season under way.
        case thisSeason
        /// His share of the confirmed competitive matches of the season just ended.
        case lastSeason
        /// The season just ended is the one to read and none of its lineups is confirmed: not known, and none counted.
        case noRecord
    }

    public let aMonth: Double
    public let basis: Basis
    public var fromLastSeason: Bool { basis == .lastSeason }

    public init(aMonth: Double, basis: Basis) { self.aMonth = aMonth; self.basis = basis }
    public init(aMonth: Double, fromLastSeason: Bool) { self.init(aMonth: aMonth, basis: fromLastSeason ? .lastSeason : .thisSeason) }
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
    /// The day of the season loans are measured to: after it they gave few starts and little growth.
    public var measuredToMonth: Int
    public var measuredToDay: Int
    /// His starts this season are read once this many competitive matches of it are confirmed; until then last
    /// season's are (`LoanCandidates.homeStarts`).
    public var seasonReadFromMatches: Int
    /// Staying and a loan within this many points of each other are about level: neither is said to be better.
    public var levelWithin: Double
    /// A birthday is known from the imports when the last that showed him a year younger and the first at his
    /// present age are at most this many days apart (`AgeSightings.lastBirthday`).
    public var birthdayGapDaysAtMost: Int

    public init(perStart: Double, perStartALevel: Double, mostStarts: Double, youngToAge: Int, youngBase: Double,
                olderBase: Double, perRoom: Double, roomCounted: Double, perProfessionalism: Double,
                professionalismFrom: Int, atHomeFirstTeam: Double, atHomeU21: Double, atHomeU21Young: Double,
                atHomeU18: Double, measuredToMonth: Int, measuredToDay: Int, seasonReadFromMatches: Int,
                levelWithin: Double, birthdayGapDaysAtMost: Int) {
        self.perStart = perStart; self.perStartALevel = perStartALevel; self.mostStarts = mostStarts
        self.youngToAge = youngToAge; self.youngBase = youngBase; self.olderBase = olderBase; self.perRoom = perRoom
        self.roomCounted = roomCounted; self.perProfessionalism = perProfessionalism
        self.professionalismFrom = professionalismFrom
        self.atHomeFirstTeam = atHomeFirstTeam; self.atHomeU21 = atHomeU21; self.atHomeU21Young = atHomeU21Young
        self.atHomeU18 = atHomeU18
        self.measuredToMonth = measuredToMonth; self.measuredToDay = measuredToDay
        self.seasonReadFromMatches = seasonReadFromMatches
        self.levelWithin = levelWithin; self.birthdayGapDaysAtMost = birthdayGapDaysAtMost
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
    /// season. In June and July the season to come is read, at the starts he had here in the season just ended
    /// (`homeStarts`). Throws
    /// `RatingError.missingAttribute` for a player without Professionalism.
    public static func staying(_ player: Player, bid: LoanBid, asOf: Day, rules: LoanOutRules,
                               history: StartHistory = StartHistory([]), friendlies: Set<FixtureID> = [],
                               readings: [FitnessReading] = [], ownClub: String? = nil) throws -> LoanStaying {
        let numbers = rules.growth.value
        let professionalism = try Self.professionalism(of: player)
        let season = Season(containing: asOf)
        let coming = asOf.month == 6 ? season.startYear + 1 : season.startYear
        let from = max(asOf, Day(year: coming, month: 8, day: 1)!)
        let lastDay = Day(year: coming + 1, month: 5, day: 31)!
        let months = max(Double(from.days(to: min(bid.ends ?? lastDay, lastDay))) / LoanGames.daysAMonth, 0)

        let home = homeStarts(player, asOf: asOf, history: history, friendlies: friendlies, readings: readings,
                              ownClub: ownClub, rules: numbers)
        let starts = home.aMonth
        let added = addedAtHome(player, rules: rules)
        return LoanStaying(ability: grown(age: player.age, room: Double(player.potentialAbility - player.currentAbility),
                                          professionalism: professionalism, added: added, perStart: numbers.perStart,
                                          startsAMonth: starts, months: months, rules: numbers),
                           startsAMonth: starts, months: months, startsFromLastSeason: home.fromLastSeason,
                           startsNotOnRecord: home.basis == .noRecord)
    }

    /// What a month at home adds beyond a loan's with the same starts, by the squad he is in. The youth squads are
    /// worth more to a player of 17 or under: measured to 17, and only three of the U18s' months were an older player's.
    static func addedAtHome(_ player: Player, rules: LoanOutRules) -> Double {
        let numbers = rules.growth.value
        let young = player.age <= rules.save.value.stayInTheU18sToAge
        return switch player.squad {
        case .firstTeam: numbers.atHomeFirstTeam
        case .u21: young ? numbers.atHomeU21Young : numbers.atHomeU21
        case .u18: young ? numbers.atHomeU18 : numbers.atHomeU21
        }
    }

    /// His starts a month for the club. In a season under way (and in June, when FMRTE still holds the season's total)
    /// they are FMRTE's for this season, over the time since 1 August or since he joined, a month at the least, to 31
    /// May. Before 1 August of a season not yet begun FMRTE shows none, and until `seasonReadFromMatches` competitive
    /// matches of the new season are confirmed its starts say little, so until then they are read from the club's
    /// confirmed competitive lineups of the season just ended (`history`, the `friendlies` left out): his starts as a
    /// share of those he could have played in (`Development.couldPlay`: at the club, and by his `readings` neither
    /// injured nor out on loan), times the club's confirmed matches a month, which is those lineups over the calendar
    /// months that hold one (the owner's choice of 1 January 2027: until then his starts were divided by the calendar
    /// months from 1 August, so half a season away on loan halved his rate, and so did months with nothing
    /// confirmed). Fewer than `seasonReadFromMatches` he could play in count as that many. With no lineup of that
    /// season confirmed his starts are not known: none, `.noRecord`. None for a player out on loan.
    static func homeStarts(_ player: Player, asOf: Day, history: StartHistory, friendlies: Set<FixtureID>,
                           readings: [FitnessReading] = [], ownClub: String? = nil, rules: LoanGrowthRules) -> HomeStarts {
        let season = Season(containing: asOf)
        let began = Day(year: season.startYear, month: 8, day: 1)!
        let joined = Day(fmrteDate: player.extras["JoinedClubDate"])
        func aMonth(_ count: Int, from first: Day, to last: Day) -> Double {
            Double(count) / max(Double(first.days(to: last)) / LoanGames.daysAMonth, 1)
        }
        let first = Day(year: season.startYear - 1, month: 8, day: 1)!, last = Day(year: season.startYear, month: 5, day: 31)!
        let played = history.lineups(from: first, to: last, leavingOut: friendlies)
        // The new season has not begun, or has too few matches yet for his starts in it to say much (the matches test
        // reads last season until then too) and the club has lineups of last season to read.
        let tooEarly = asOf <= began
            || (history.count(from: began, to: asOf, leavingOut: friendlies) < rules.seasonReadFromMatches && !played.isEmpty)
        guard !tooEarly else {
            guard player.loanedTo == nil else { return HomeStarts(aMonth: 0, basis: .lastSeason) }
            guard !played.isEmpty else { return HomeStarts(aMonth: 0, basis: .noRecord) }
            let could = played.filter { Development.couldPlay(player.id, in: $0, joined: joined, readings: readings, ownClub: ownClub) }
            let starts = could.count { StartHistory.started(player.id, $0) }
            let months = Set(played.map { $0.date.year * 12 + $0.date.month }).count
            let share = Double(starts) / Double(max(could.count, rules.seasonReadFromMatches))
            return HomeStarts(aMonth: share * Double(played.count) / Double(months), basis: .lastSeason)
        }
        guard player.loanedTo == nil,
              let count = LoanRecord.statistic(player.extras["StatsContainer.OverallClub.Starts"]) else {
            return HomeStarts(aMonth: 0, fromLastSeason: false)
        }
        return HomeStarts(aMonth: aMonth(count, from: max(began, joined ?? began),
                                         to: min(asOf, Day(year: season.startYear + 1, month: 5, day: 31)!)),
                          fromLastSeason: false)
    }

    /// His Professionalism, which the estimate counts; one without it is an error naming him.
    static func professionalism(of player: Player) throws -> Int {
        guard let value = player.attributes[.professionalism] else {
            throw RatingError.missingAttribute(player: player.name, attribute: .professionalism)
        }
        return value
    }
}
