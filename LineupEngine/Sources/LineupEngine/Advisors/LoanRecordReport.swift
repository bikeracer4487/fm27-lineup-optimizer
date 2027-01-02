/// Which development a figure measures: the change in current ability, or in the sum of the 62 attributes.
public enum LoanRecordMeasure: Sendable { case ability, attributes }

/// One measure over a row's loan months: their count and players, the mean change a month, and against it the mean
/// baseline (home months of the same group) and the mean difference, both over the months whose group has a baseline.
public struct LoanRecordFigure: Equatable, Sendable {
    public let months: Int
    public let players: Int
    public let change: Double
    public let baseline: Double?
    public let monthsWithBaseline: Int
    public let difference: Double?

    public init(months: Int, players: Int, change: Double, baseline: Double?, monthsWithBaseline: Int,
                difference: Double?) {
        self.months = months; self.players = players; self.change = change; self.baseline = baseline
        self.monthsWithBaseline = monthsWithBaseline; self.difference = difference
    }
}

/// A playing-time band of a loan month's starts.
public enum LoanRecordBand: Sendable { case none, some, regular }

/// What a row of the record gathers: the loan months in one league, at a club whose league is not set for the season,
/// in one playing-time band, or whose starts are not known.
public enum LoanRecordRowKey: Hashable, Sendable {
    case league(String)
    case leagueNotSet
    case playingTime(LoanRecordBand)
    case startsNotKnown
}

public struct LoanRecordRow: Equatable, Sendable {
    public let key: LoanRecordRowKey
    public let ability: LoanRecordFigure
    public let attributes: LoanRecordFigure
    /// The same figures over the months that are not stalled (`LoanRecordMonth.isStalled`); nil when the row has no
    /// stalled month, or none but stalled months.
    public let abilityWithoutStalled: LoanRecordFigure?
    public let attributesWithoutStalled: LoanRecordFigure?
    /// How many of the row's months are stalled.
    public let stalledMonths: Int

    public init(key: LoanRecordRowKey, ability: LoanRecordFigure, attributes: LoanRecordFigure,
                abilityWithoutStalled: LoanRecordFigure? = nil, attributesWithoutStalled: LoanRecordFigure? = nil,
                stalledMonths: Int = 0) {
        self.key = key; self.ability = ability; self.attributes = attributes
        self.abilityWithoutStalled = abilityWithoutStalled; self.attributesWithoutStalled = attributesWithoutStalled
        self.stalledMonths = stalledMonths
    }

    /// The figure for one measure without the stalled months; nil as the two it chooses between.
    public func figureWithoutStalled(_ measure: LoanRecordMeasure) -> LoanRecordFigure? {
        switch measure {
        case .ability: abilityWithoutStalled
        case .attributes: attributesWithoutStalled
        }
    }

    public func figure(_ measure: LoanRecordMeasure) -> LoanRecordFigure {
        switch measure {
        case .ability: ability
        case .attributes: attributes
        }
    }
}

/// A club in a season that the readings show a player on loan at, with its league for the season when set, the first
/// and last days he was read there, and how many players were.
public struct ClubSeasonLine: Equatable, Sendable {
    public let clubSeason: ClubSeason
    public let league: String?
    public let firstDay: Day
    public let lastDay: Day
    public let players: Int

    public init(clubSeason: ClubSeason, league: String?, firstDay: Day, lastDay: Day, players: Int) {
        self.clubSeason = clubSeason; self.league = league; self.firstDay = firstDay; self.lastDay = lastDay
        self.players = players
    }
}

/// One of a player's months, with its loan club's league (nil at home or when not set) and, for a loan month whose
/// group has one, the home baselines it is measured against.
public struct LoanRecordMonthLine: Equatable, Sendable {
    public let month: LoanRecordMonth
    public let league: String?
    public let abilityBaseline: Double?
    public let attributeBaseline: Double?

    public init(month: LoanRecordMonth, league: String?, abilityBaseline: Double?, attributeBaseline: Double?) {
        self.month = month; self.league = league; self.abilityBaseline = abilityBaseline
        self.attributeBaseline = attributeBaseline
    }
}

/// A player with a loan month, and every month of his, in time order.
/// What Loan candidates expected of one of a player's loans, beside what he got: the rise in his ability from the
/// loan's start to his last reading at the club, and his starts for it a month.
public struct LoanExpectationLine: Equatable, Sendable {
    public let clubSeason: ClubSeason
    public let expected: LoanExpectation
    /// His starts for the club over the whole months from the later of his first reading there and 1 August to his
    /// last reading there, as the Loans tab counts a running loan's; nil when none are shown or no month has passed.
    public let startsAMonth: Double?
    /// His ability at his last reading there less his ability at the loan's start.
    public let growth: Int
    /// His last reading there is on the last day his own squad was read, and no later reading shows him elsewhere.
    public let isRunning: Bool

    public init(clubSeason: ClubSeason, expected: LoanExpectation, startsAMonth: Double?, growth: Int, isRunning: Bool) {
        self.clubSeason = clubSeason; self.expected = expected; self.startsAMonth = startsAMonth
        self.growth = growth; self.isRunning = isRunning
    }
}

public struct LoanRecordPlayer: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let months: [LoanRecordMonthLine]
    /// What was expected of his loans that Loan candidates had rated, in club-season order.
    public let expectations: [LoanExpectationLine]

    public init(player: PlayerID, name: String, months: [LoanRecordMonthLine], expectations: [LoanExpectationLine] = []) {
        self.player = player; self.name = name; self.months = months; self.expectations = expectations
    }

    /// His own figure for one measure, over his loan months only, as a row's is over its months; nil with none.
    public func figure(_ measure: LoanRecordMeasure) -> LoanRecordFigure? {
        let onLoan = months.filter { if case .onLoan = $0.month.situation { true } else { false } }
        guard !onLoan.isEmpty else { return nil }
        switch measure {
        case .ability: return LoanRecord.figure(onLoan, \.month.abilityChange, \.abilityBaseline)
        case .attributes: return LoanRecord.figure(onLoan, \.month.attributeChange, \.attributeBaseline)
        }
    }
}

/// The Loan record: how players developed on loan, by league and by playing time, against home months of the same group.
public struct LoanRecordReport: Equatable, Sendable {
    public let imports: Int
    public let firstDay: Day?
    public let lastDay: Day?
    public let loanMonths: Int
    public let homeMonths: Int
    /// By the league's level, highest first, then name; "league not set" last. Only leagues with loan months.
    public let byLeague: [LoanRecordRow]
    /// Regular, some, none, then starts not known; only bands with loan months.
    public let byPlayingTime: [LoanRecordRow]
    /// Every club and season a player was read on loan at, by season, then club.
    public let clubSeasons: [ClubSeasonLine]
    /// Players with a loan month, by name.
    public let players: [LoanRecordPlayer]

    public init(imports: Int, firstDay: Day?, lastDay: Day?, loanMonths: Int, homeMonths: Int,
                byLeague: [LoanRecordRow], byPlayingTime: [LoanRecordRow], clubSeasons: [ClubSeasonLine],
                players: [LoanRecordPlayer]) {
        self.imports = imports; self.firstDay = firstDay; self.lastDay = lastDay; self.loanMonths = loanMonths
        self.homeMonths = homeMonths; self.byLeague = byLeague; self.byPlayingTime = byPlayingTime
        self.clubSeasons = clubSeasons; self.players = players
    }
}

extension LoanRecord {
    /// The group a month's home baseline comes from: its age band, room band and part of the season.
    struct Group: Hashable {
        let age: Int
        let room: Int
        let offSeason: Bool
    }

    /// Age at the start up to each of `ageBandsUpTo` in turn, then every age above the last; room at the start from the
    /// highest of `roomBandsFrom` it reaches, a room under the first (a player above his potential) in the first; off
    /// season when the month's own calendar month (its end) is one of `offSeasonMonths`.
    static func group(of month: LoanRecordMonth, rules: LoanRecordRules) -> Group {
        Group(age: rules.ageBandsUpTo.firstIndex { month.age <= $0 } ?? rules.ageBandsUpTo.count,
              room: rules.roomBandsFrom.lastIndex { month.room >= $0 } ?? 0,
              offSeason: rules.offSeasonMonths.contains(month.month))
    }

    /// The playing-time row of a loan month's starts.
    static func playingTime(of starts: Int?, rules: LoanRecordRules) -> LoanRecordRowKey {
        guard let starts else { return .startsNotKnown }
        if starts >= rules.regularStartsFrom { return .playingTime(.regular) }
        if starts >= rules.someStartsFrom { return .playingTime(.some) }
        return .playingTime(.none)
    }

    /// The record from the readings (`readings(from:ownClub:parameters:)`) of `imports` kept imports. Each group's
    /// baseline is the mean change of its home months, when it has `minimumHomeMonths` or more. A loan month counts
    /// in its club's league for the season (`clubLeagues`), or in "league not set" when it has none; and in its
    /// playing-time band. A row holding stalled months (`stallDays`, the app's measure of a stall) carries its figures
    /// without them too. Sums run by player key, then month.
    public static func report(readings: [LoanRecordReading], imports: Int, clubLeagues: [ClubSeason: String],
                              leagues: LoanLeagueCatalog, rules: LoanRecordRules, growth: GrowthRules,
                              expectations: [PlayerID: [ClubSeason: LoanExpectation]] = [:]) -> LoanRecordReport {
        let months = months(from: readings, growth: growth)

        var sums: [Group: (months: Int, ability: Int, attributes: Int)] = [:]
        for month in months {
            guard case .home = month.situation else { continue }
            let group = group(of: month, rules: rules)
            let held = sums[group] ?? (0, 0, 0)
            sums[group] = (held.months + 1, held.ability + month.abilityChange, held.attributes + month.attributeChange)
        }
        func baselines(_ month: LoanRecordMonth) -> (ability: Double, attributes: Double)? {
            guard let sum = sums[group(of: month, rules: rules)], sum.months >= rules.minimumHomeMonths else {
                return nil
            }
            return (Double(sum.ability) / Double(sum.months), Double(sum.attributes) / Double(sum.months))
        }

        var lines: [LoanRecordMonthLine] = []
        var rows: [LoanRecordRowKey: [LoanRecordMonthLine]] = [:]
        var loanMonths = 0
        for month in months {
            guard case .onLoan(let clubSeason) = month.situation else {
                lines.append(LoanRecordMonthLine(month: month, league: nil, abilityBaseline: nil,
                                                 attributeBaseline: nil))
                continue
            }
            loanMonths += 1
            let league = clubLeagues[clubSeason]
            let baseline = baselines(month)
            let line = LoanRecordMonthLine(month: month, league: league, abilityBaseline: baseline?.ability,
                                           attributeBaseline: baseline?.attributes)
            lines.append(line)
            rows[league.map { .league($0) } ?? .leagueNotSet, default: []].append(line)
            rows[playingTime(of: month.starts, rules: rules), default: []].append(line)
        }

        func row(_ key: LoanRecordRowKey) -> LoanRecordRow? {
            guard let gathered = rows[key] else { return nil }
            let moving = gathered.filter { !$0.month.isStalled }
            let stalled = gathered.count - moving.count
            // A second figure only where it differs and has months to stand on.
            let apart = stalled > 0 && !moving.isEmpty
            return LoanRecordRow(key: key,
                                 ability: figure(gathered, \.month.abilityChange, \.abilityBaseline),
                                 attributes: figure(gathered, \.month.attributeChange, \.attributeBaseline),
                                 abilityWithoutStalled: apart ? figure(moving, \.month.abilityChange, \.abilityBaseline) : nil,
                                 attributesWithoutStalled: apart
                                     ? figure(moving, \.month.attributeChange, \.attributeBaseline) : nil,
                                 stalledMonths: stalled)
        }
        let named = rows.keys.compactMap { key -> (name: String, level: Int)? in
            guard case .league(let name) = key else { return nil }
            // A name the table does not hold (it was renamed or removed) sorts below every league it holds.
            return (name, leagues.league(named: name)?.level ?? 0)
        }.sorted { $0.level != $1.level ? $0.level > $1.level : $0.name < $1.name }
        let byLeague = (named.map { LoanRecordRowKey.league($0.name) } + [.leagueNotSet]).compactMap(row)
        let byPlayingTime = ([.playingTime(.regular), .playingTime(.some), .playingTime(.none), .startsNotKnown]
                             as [LoanRecordRowKey]).compactMap(row)

        let expected = expectationLines(expectations, readings: readings)
        var listed: Set<PlayerID> = []
        var players: [LoanRecordPlayer] = []
        var start = lines.startIndex
        while start < lines.endIndex {
            let player = lines[start].month.player
            let end = lines[start...].firstIndex { $0.month.player != player } ?? lines.endIndex
            let own = Array(lines[start..<end])
            let expected = expected[player] ?? []
            if own.contains(where: { if case .onLoan = $0.month.situation { true } else { false } }) || !expected.isEmpty {
                players.append(LoanRecordPlayer(player: player, name: own.last!.month.name, months: own,
                                                expectations: expected))
            }
            listed.insert(player)
            start = end
        }
        // One with an expectation and no counted month yet (a loan in its first month, or with gaps) is listed for it.
        for player in expected.keys.sorted(by: { $0.key < $1.key }) where !listed.contains(player) {
            guard let name = readings.last(where: { $0.player == player })?.name else { continue }
            players.append(LoanRecordPlayer(player: player, name: name, months: [], expectations: expected[player]!))
        }
        players.sort { $0.name != $1.name ? $0.name < $1.name : $0.player.key < $1.player.key }

        return LoanRecordReport(
            imports: imports, firstDay: readings.map(\.day).min(), lastDay: readings.map(\.day).max(),
            loanMonths: loanMonths, homeMonths: months.count - loanMonths, byLeague: byLeague,
            byPlayingTime: byPlayingTime, clubSeasons: clubSeasonLines(readings, clubLeagues: clubLeagues),
            players: players)
    }

    /// Each kept expectation beside what the player's readings at that club in that season show: none for a loan he
    /// has no reading of. By player, in club-season order.
    static func expectationLines(_ expectations: [PlayerID: [ClubSeason: LoanExpectation]],
                                 readings: [LoanRecordReading]) -> [PlayerID: [LoanExpectationLine]] {
        guard !expectations.isEmpty else { return [:] }
        // The last day each squad was read: a loan is running while his last reading there is his squad's last, so
        // another squad imported alone on a later day does not end it, unless that import shows him, back and moved.
        var lastDay: [Squad: Day] = [:]
        for reading in readings { lastDay[reading.squad] = max(lastDay[reading.squad] ?? reading.day, reading.day) }
        var found: [PlayerID: [LoanExpectationLine]] = [:]
        for (player, loans) in expectations {
            let his = readings.filter { $0.player == player }
            var lines: [LoanExpectationLine] = []
            for (clubSeason, expectation) in loans.sorted(by: { $0.key < $1.key }) {
                let there = his.filter { $0.loanedTo == clubSeason.club && Season(containing: $0.day) == clubSeason.season }
                    .sorted { $0.day < $1.day }
                guard let first = there.first, let last = there.last else { continue }
                // Whole months, as `LoanOut.check` counts a running loan's.
                let began = max(first.day, clubSeason.season.start)
                var months = 0
                while began.adding(months: months + 1) <= last.day { months += 1 }
                let starts = months >= 1 ? last.starts.map { Double($0) / Double(months) } : nil
                lines.append(LoanExpectationLine(clubSeason: clubSeason, expected: expectation, startsAMonth: starts,
                                                 growth: last.ability - (expectation.abilityAtStart ?? first.ability),
                                                 isRunning: last.day == lastDay[last.squad] && !his.contains { $0.day > last.day }))
            }
            if !lines.isEmpty { found[player] = lines }
        }
        return found
    }

    /// A row's figure for one measure, summed in the lines' order. `lines` is not empty.
    static func figure(_ lines: [LoanRecordMonthLine], _ change: KeyPath<LoanRecordMonthLine, Int>,
                               _ baseline: KeyPath<LoanRecordMonthLine, Double?>) -> LoanRecordFigure {
        var total = 0, compared = 0
        var baselines = 0.0, differences = 0.0
        var players: Set<PlayerID> = []
        for line in lines {
            total += line[keyPath: change]
            players.insert(line.month.player)
            if let base = line[keyPath: baseline] {
                compared += 1
                baselines += base
                differences += Double(line[keyPath: change]) - base
            }
        }
        return LoanRecordFigure(
            months: lines.count, players: players.count, change: Double(total) / Double(lines.count),
            baseline: compared == 0 ? nil : baselines / Double(compared), monthsWithBaseline: compared,
            difference: compared == 0 ? nil : differences / Double(compared))
    }

    /// Every club and season a reading shows a player on loan at, by season, then club.
    private static func clubSeasonLines(_ readings: [LoanRecordReading],
                                        clubLeagues: [ClubSeason: String]) -> [ClubSeasonLine] {
        var seen: [ClubSeason: (first: Day, last: Day, players: Set<PlayerID>)] = [:]
        for reading in readings {
            guard case .onLoan(let clubSeason) = situation(of: reading) else { continue }
            if var held = seen[clubSeason] {
                held.first = min(held.first, reading.day)
                held.last = max(held.last, reading.day)
                held.players.insert(reading.player)
                seen[clubSeason] = held
            } else {
                seen[clubSeason] = (reading.day, reading.day, [reading.player])
            }
        }
        return seen.keys.sorted().map { clubSeason in
            let held = seen[clubSeason]!
            return ClubSeasonLine(clubSeason: clubSeason, league: clubLeagues[clubSeason], firstDay: held.first,
                                  lastDay: held.last, players: held.players.count)
        }
    }
}
