/// One player on one day, as the day's last import of him read it: what the Loan record measures.
public struct LoanRecordReading: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let day: Day
    /// The squad of the import he was read from.
    public let squad: Squad
    /// The club he is on loan at; nil at home.
    public let loanedTo: String?
    public let age: Int
    public let ability: Int
    public let potential: Int
    /// The sum of his 62 attributes.
    public let attributeSum: Int
    /// His season's starts for his club (`StatsContainer.OverallClub.Starts`); nil when blank or not imported.
    public let starts: Int?
    /// His season's minutes for his club (`StatsContainer.OverallClub.Minutes`); nil when blank or not imported.
    public let minutes: Int?
    /// His reach estimate's growth for the season he is in (`ReachEstimate.seasonGrowth`).
    public let reachSeasonGrowth: Double

    public init(player: PlayerID, name: String, day: Day, squad: Squad, loanedTo: String?, age: Int, ability: Int,
                potential: Int, attributeSum: Int, starts: Int?, minutes: Int?, reachSeasonGrowth: Double) {
        self.player = player; self.name = name; self.day = day; self.squad = squad; self.loanedTo = loanedTo
        self.age = age; self.ability = ability; self.potential = potential; self.attributeSum = attributeSum
        self.starts = starts; self.minutes = minutes; self.reachSeasonGrowth = reachSeasonGrowth
    }
}

/// Where a player spent a month: on loan at a club in a season, or at home in one of the club's squads.
public enum LoanRecordSituation: Hashable, Sendable {
    case onLoan(ClubSeason)
    case home(Squad)
}

/// One player's month: from his last reading in one calendar month to his last reading in the next, in one situation
/// throughout. `year` and `month` are the later month's.
public struct LoanRecordMonth: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let year: Int
    public let month: Int
    public let situation: LoanRecordSituation
    /// His age at the month's start.
    public let age: Int
    /// Potential less ability at the month's start.
    public let room: Int
    public let abilityChange: Int
    public let attributeChange: Int
    /// His potential at the month's end is not what it was at its start.
    public let potentialChanged: Bool
    /// Starts in the month; nil when either end has none, the ends are in two seasons, or the season's total fell.
    public let starts: Int?
    /// Minutes in the month, as `starts`.
    public let minutes: Int?
    /// The reach estimate's growth for his season at the month's start, a twelfth of it.
    public let reachPerMonth: Double
    /// At the month's start he was below his potential and had not risen in ability for the stall's days or more, by
    /// his readings up to then: read as it was at the time, not with hindsight.
    public let isStalled: Bool

    public init(player: PlayerID, name: String, year: Int, month: Int, situation: LoanRecordSituation, age: Int,
                room: Int, abilityChange: Int, attributeChange: Int, potentialChanged: Bool, starts: Int?,
                minutes: Int?, reachPerMonth: Double, isStalled: Bool = false) {
        self.player = player; self.name = name; self.year = year; self.month = month; self.situation = situation
        self.age = age; self.room = room; self.abilityChange = abilityChange; self.attributeChange = attributeChange
        self.potentialChanged = potentialChanged; self.starts = starts; self.minutes = minutes
        self.reachPerMonth = reachPerMonth; self.isStalled = isStalled
    }
}

/// The record of how players developed on loan against how they developed at home, built from the kept imports.
public enum LoanRecord {
    /// One reading of each player on each day the snapshots hold him: of several imports of one squad on one day, the
    /// highest `order` is the day's import of that squad; a player in two squads' imports on one day is read from the
    /// later `takenAt`. A player `LoanStatus.of` reads as loaned in against `ownClub` is left out; one loaned out is on
    /// loan at his `loanedTo`, and one of the club's own is at home in his import's squad. Sorted by player key, then day.
    /// Throws `RatingError.missingAttribute` naming the player when he lacks any of the 62 attributes (Professionalism,
    /// Ambition and Determination first, as `Reach.estimate` reads them).
    public static func readings(from snapshots: [SquadSnapshot], ownClub: String,
                                parameters: EngineParameters) throws -> [LoanRecordReading] {
        struct DaySquad: Hashable { let day: Day; let squad: Squad }
        var imports: [DaySquad: SquadSnapshot] = [:]
        for snapshot in snapshots {
            let key = DaySquad(day: snapshot.day, squad: snapshot.squad)
            if let held = imports[key],
               (held.order, held.takenAt) >= (snapshot.order, snapshot.takenAt) { continue }
            imports[key] = snapshot
        }

        struct PlayerDay: Hashable { let player: PlayerID; let day: Day }
        let squadRank = Dictionary(uniqueKeysWithValues: Squad.allCases.enumerated().map { ($1, $0) })
        var chosen: [PlayerDay: (player: Player, snapshot: SquadSnapshot, loanedTo: String?)] = [:]
        for snapshot in imports.values {
            for player in snapshot.players {
                let loanedTo: String?
                switch LoanStatus.of(player, ownClub: ownClub) {
                case .loanedIn: continue
                case .loanedOut(let club): loanedTo = club
                case .own: loanedTo = nil
                }
                let key = PlayerDay(player: player.id, day: snapshot.day)
                if let held = chosen[key]?.snapshot,
                   (held.takenAt, squadRank[held.squad]!) >= (snapshot.takenAt, squadRank[snapshot.squad]!) { continue }
                chosen[key] = (player, snapshot, loanedTo)
            }
        }

        // In the order returned, so that of several players who cannot be read the same one is named every time.
        let ordered = chosen.values.sorted {
            $0.player.id.key != $1.player.id.key ? $0.player.id.key < $1.player.id.key : $0.snapshot.day < $1.snapshot.day
        }
        var readings: [LoanRecordReading] = []
        readings.reserveCapacity(ordered.count)
        for (player, snapshot, loanedTo) in ordered {
            let growth = try Reach.estimate(for: player, parameters: parameters).seasonGrowth
            var sum = 0
            for attribute in Attribute.allCases {
                guard let value = player.attributes[attribute] else {
                    throw RatingError.missingAttribute(player: player.name, attribute: attribute)
                }
                sum += value
            }
            readings.append(LoanRecordReading(
                player: player.id, name: player.name, day: snapshot.day, squad: snapshot.squad,
                loanedTo: loanedTo, age: player.age, ability: player.currentAbility,
                potential: player.potentialAbility, attributeSum: sum,
                starts: statistic(player.extras["StatsContainer.OverallClub.Starts"]),
                minutes: statistic(player.extras["StatsContainer.OverallClub.Minutes"]),
                reachSeasonGrowth: growth))
        }
        return readings
    }

    /// FMRTE's text for a season total, "4,041" or " 12 "; nil when blank, missing or not a whole number.
    static func statistic(_ text: String?) -> Int? {
        guard let text else { return nil }
        return Int(text.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces))
    }

    /// Each player's months: a month runs from his last reading in one calendar month to his last reading in the next,
    /// counted only when both months have a reading and every reading from the start to the end is in one situation.
    /// Age and room are the start's; the changes are the end's less the start's. Starts and minutes are the end's less
    /// the start's when both are present, both ends are in one season and no reading between them is lower than the
    /// one before it; nil otherwise. A month is stalled when, at its start, he is below his potential and `GrowthRules.stallDays` or
    /// more, the close season's not counted, have passed since the first reading after the last that shows him at a lower ability (since his first
    /// reading, when none does). Sorted by player key, then year and month.
    public static func months(from readings: [LoanRecordReading], growth rules: GrowthRules) -> [LoanRecordMonth] {
        var byPlayer: [PlayerID: [LoanRecordReading]] = [:]
        for reading in readings { byPlayer[reading.player, default: []].append(reading) }

        var months: [LoanRecordMonth] = []
        for player in byPlayer.keys.sorted(by: { $0.key < $1.key }) {
            let own = byPlayer[player]!.sorted { $0.day < $1.day }
            // The index of his last reading in each calendar month, in time order.
            var lasts: [(year: Int, month: Int, index: Int)] = []
            for (index, reading) in own.enumerated() {
                if let last = lasts.last, last.year == reading.day.year, last.month == reading.day.month {
                    lasts[lasts.count - 1].index = index
                } else {
                    lasts.append((reading.day.year, reading.day.month, index))
                }
            }
            for (before, after) in zip(lasts, lasts.dropFirst()) {
                let follows = after.month == 1
                    ? after.year == before.year + 1 && before.month == 12
                    : after.year == before.year && after.month == before.month + 1
                guard follows else { continue }
                let span = own[before.index...after.index]
                let start = span.first!, end = span.last!
                let situation = Self.situation(of: start)
                guard span.allSatisfy({ Self.situation(of: $0) == situation }) else { continue }
                let oneSeason = Season(containing: start.day) == Season(containing: end.day)
                // The first reading that shows him at no less than the month's start with none lower after it, his first
                // reading when none was lower: he has not risen since. A rise is dated from the reading that shows it, so
                // with a gap between readings a stall is called late and never early.
                let lower = own[...before.index].lastIndex { $0.ability < start.ability }
                let since = own[lower.map { $0 + 1 } ?? 0].day
                let isStalled = start.potential > start.ability && rules.stallDaysCounted(from: since, to: start.day) >= rules.stallDays
                months.append(LoanRecordMonth(
                    player: player, name: end.name, year: after.year, month: after.month, situation: situation,
                    age: start.age, room: start.potential - start.ability,
                    abilityChange: end.ability - start.ability, attributeChange: end.attributeSum - start.attributeSum,
                    potentialChanged: end.potential != start.potential,
                    starts: oneSeason ? rise(span.map(\.starts)) : nil,
                    minutes: oneSeason ? rise(span.map(\.minutes)) : nil,
                    // The twelve calendar months of a year, not the club's season months (`seasonMonths`).
                    reachPerMonth: start.reachSeasonGrowth / 12, isStalled: isStalled))
            }
        }
        return months
    }

    static func situation(of reading: LoanRecordReading) -> LoanRecordSituation {
        guard let club = reading.loanedTo else { return .home(reading.squad) }
        return .onLoan(ClubSeason(club: club, season: Season(containing: reading.day)))
    }

    /// The last value less the first when both are present and none of those present falls; nil otherwise.
    private static func rise(_ values: [Int?]) -> Int? {
        guard let first = values.first ?? nil, let last = values.last ?? nil else { return nil }
        var previous = first
        for case let value? in values {
            if value < previous { return nil }
            previous = value
        }
        return last - first
    }
}
