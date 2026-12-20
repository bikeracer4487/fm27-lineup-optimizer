import Foundation

/// The numbers behind the record of how long retraining has taken.
public struct RetrainingRecordRules: Sendable, Equatable {
    /// A spell of rises ends when this many days pass after a rise with no other.
    public var spellGapDays: Int
    /// A spell is listed from this many points gained, over at least `spellMinimumDays`.
    public var spellMinimumPoints: Int
    public var spellMinimumDays: Int
    /// One of the owner's retrainings counts for a pace once its readings span this many days.
    public var retrainingMinimumDays: Int
    /// An age band has a measured pace from this many retrainings.
    public var bandMinimum: Int
    /// The age each band but the last runs up to, rising; the last band is everyone older.
    public var bandUpToAges: [Int]

    public init(spellGapDays: Int, spellMinimumPoints: Int, spellMinimumDays: Int, retrainingMinimumDays: Int,
                bandMinimum: Int, bandUpToAges: [Int]) {
        self.spellGapDays = spellGapDays; self.spellMinimumPoints = spellMinimumPoints
        self.spellMinimumDays = spellMinimumDays; self.retrainingMinimumDays = retrainingMinimumDays
        self.bandMinimum = bandMinimum; self.bandUpToAges = bandUpToAges
    }
}

/// One player on one day, as the day's last import of him read it: what the retraining record measures.
public struct RetrainingReading: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let day: Day
    public let age: Int
    /// Nil when the import had none for him.
    public let versatility: Int?
    public let familiarity: [Position: Int]
}

/// A run of rises in one player's rating at one position, from the reading before the first rise to the last rise,
/// each rise within `spellGapDays` of the one before and between readings no further apart than that: mostly a
/// position learnt by playing it.
public struct RetrainingSpell: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let position: Position
    public let from, to: Int
    public let start, end: Day
    /// His age and Versatility when it began.
    public let age: Int
    public let versatility: Int?
    /// The confirmed line-ups after `start`, up to `end`, that started him at a slot whose in-possession position is it.
    public let starts: Int
    /// One of the owner's retrainings at the position overlaps it.
    public let wasRetraining: Bool
    public let pointsPerWeek: Double

    public init(player: PlayerID, name: String, position: Position, from: Int, to: Int, start: Day, end: Day, age: Int,
                versatility: Int?, starts: Int, wasRetraining: Bool, pointsPerWeek: Double) {
        self.player = player; self.name = name; self.position = position; self.from = from; self.to = to
        self.start = start; self.end = end; self.age = age; self.versatility = versatility; self.starts = starts
        self.wasRetraining = wasRetraining; self.pointsPerWeek = pointsPerWeek
    }
}

/// A retraining the owner accepted, with what was read of it: under way while `endedOn` is nil, else stopped or
/// replaced on that day. The app keeps these; the record reads them.
public struct PastRetraining: Equatable, Codable, Sendable {
    public var player: PlayerID
    public var position: Position
    public var acceptedOn: Day
    public var endedOn: Day?
    public var observations: [FamiliarityObservation]

    public init(player: PlayerID, position: Position, acceptedOn: Day, endedOn: Day?, observations: [FamiliarityObservation]) {
        self.player = player; self.position = position; self.acceptedOn = acceptedOn; self.endedOn = endedOn
        self.observations = observations
    }
}

/// One of the owner's retrainings as the record counts it: from its first reading to its last.
public struct RetrainingRun: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let position: Position
    public let from, to: Int
    public let start, end: Day
    /// His age and Versatility at the reading nearest its start; nil when no import read him.
    public let age: Int?
    public let versatility: Int?
    public let starts: Int
    public let isUnderWay: Bool
    /// The points gained over the weeks between its first and last reading; 0 when he did not move or fell back.
    public let pointsPerWeek: Double
    /// The pace the carried-over estimate gave it: the points from where he started to solid, over its weeks. Nil for
    /// a player no longer held, an inversion, or a start at solid or above.
    public let estimatedPointsPerWeek: Double?

    public init(player: PlayerID, name: String, position: Position, from: Int, to: Int, start: Day, end: Day, age: Int?,
                versatility: Int?, starts: Int, isUnderWay: Bool, pointsPerWeek: Double, estimatedPointsPerWeek: Double?) {
        self.player = player; self.name = name; self.position = position; self.from = from; self.to = to
        self.start = start; self.end = end; self.age = age; self.versatility = versatility; self.starts = starts
        self.isUnderWay = isUnderWay; self.pointsPerWeek = pointsPerWeek
        self.estimatedPointsPerWeek = estimatedPointsPerWeek
    }
}

/// An age band: everyone up to `upToAge` who is in no band before it, or everyone older for nil.
public struct AgeBand: Equatable, Codable, Sendable {
    public var upToAge: Int?

    public init(upToAge: Int?) { self.upToAge = upToAge }
}

/// What a band's retrainings or spells came to.
public struct BandPace: Equatable, Codable, Sendable {
    public var band: AgeBand
    public var count: Int
    /// The middle pace (the median) in points a week; 0 with none.
    public var pointsPerWeek: Double
    /// The middle of the carried-over estimate's paces for the same retrainings; nil with none.
    public var estimatedPointsPerWeek: Double?

    public init(band: AgeBand, count: Int, pointsPerWeek: Double, estimatedPointsPerWeek: Double?) {
        self.band = band; self.count = count; self.pointsPerWeek = pointsPerWeek
        self.estimatedPointsPerWeek = estimatedPointsPerWeek
    }
}

/// The paces of the owner's own retrainings by age band, as last worked out. The app keeps them, so the Retraining tab
/// needs no read of the kept imports.
public struct RetrainingPaces: Equatable, Codable, Sendable {
    public var bands: [BandPace]

    public init(bands: [BandPace]) { self.bands = bands }

    public static let none = RetrainingPaces(bands: [])

    /// The band a player of `age` is in, when it has enough retrainings to be a measured pace.
    public func measured(forAge age: Int, rules: RetrainingRecordRules) -> BandPace? {
        let band = bands.first { $0.band.upToAge.map { age <= $0 } ?? true }
        guard let band, band.count >= rules.bandMinimum else { return nil }
        return band
    }
}

public struct RetrainingRecordReport: Equatable, Sendable {
    /// The owner's retrainings that have run long enough, the newest first.
    public let runs: [RetrainingRun]
    public let runBands: [BandPace]
    /// The spells long enough to list, the newest first.
    public let spells: [RetrainingSpell]
    public let spellBands: [BandPace]
    /// `runBands`, as the estimates use them.
    public let paces: RetrainingPaces
    public let imports: Int

    public init(runs: [RetrainingRun], runBands: [BandPace], spells: [RetrainingSpell], spellBands: [BandPace],
                paces: RetrainingPaces, imports: Int) {
        self.runs = runs; self.runBands = runBands; self.spells = spells; self.spellBands = spellBands
        self.paces = paces; self.imports = imports
    }
}

/// How long learning a position has taken in the owner's save, from the kept imports
/// (`docs/superpowers/specs/2026-12-13-fm27-retraining-under-way-record-and-advice-design.md`). Two things are read
/// apart. Spells are every run of rises in any player's rating at any position: mostly positions learnt by playing
/// them, and only the runs that got somewhere, so they set no estimate. The owner's own retrainings, the slow and the
/// stalled among them, set the pace the estimates use, by age band.
public enum RetrainingRecord {
    /// One reading of each player on each day, from the day's last import of him (of several imports of one squad on a
    /// day the highest `order`, then the later `takenAt`; of two squads' imports, the later). A player on loan at the
    /// club, or out on loan, is left out: his rating is not the club's to train that day.
    public static func readings(from snapshots: [SquadSnapshot], ownClub: String) -> [RetrainingReading] {
        struct DaySquad: Hashable { let day: Day; let squad: Squad }
        var imports: [DaySquad: SquadSnapshot] = [:]
        for snapshot in snapshots {
            let key = DaySquad(day: snapshot.day, squad: snapshot.squad)
            if let held = imports[key], (held.order, held.takenAt) >= (snapshot.order, snapshot.takenAt) { continue }
            imports[key] = snapshot
        }
        struct PlayerDay: Hashable { let player: PlayerID; let day: Day }
        let squadRank = Dictionary(uniqueKeysWithValues: Squad.allCases.enumerated().map { ($1, $0) })
        var chosen: [PlayerDay: (player: Player, snapshot: SquadSnapshot)] = [:]
        for snapshot in imports.values {
            for player in snapshot.players {
                guard case .own = LoanStatus.of(player, ownClub: ownClub) else { continue }
                let key = PlayerDay(player: player.id, day: snapshot.day)
                if let held = chosen[key]?.snapshot,
                   (held.takenAt, squadRank[held.squad]!) >= (snapshot.takenAt, squadRank[snapshot.squad]!) { continue }
                chosen[key] = (player, snapshot)
            }
        }
        return chosen.values.sorted {
            $0.player.id.key != $1.player.id.key ? $0.player.id.key < $1.player.id.key : $0.snapshot.day < $1.snapshot.day
        }.map { player, snapshot in
            RetrainingReading(player: player.id, name: player.name, day: snapshot.day, age: player.age,
                              versatility: player.attributes[.versatility], familiarity: player.familiarity)
        }
    }

    /// The bands the rules give, the youngest first, the last for everyone older.
    public static func bands(_ rules: RetrainingRecordRules) -> [AgeBand] {
        rules.bandUpToAges.map { AgeBand(upToAge: $0) } + [AgeBand(upToAge: nil)]
    }

    public static func band(ofAge age: Int, rules: RetrainingRecordRules) -> AgeBand {
        AgeBand(upToAge: rules.bandUpToAges.first { age <= $0 })
    }

    /// What is wrong with the rules, in plain words; empty when they can be used.
    static func problems(in rules: RetrainingRecordRules) -> [String] {
        var found: [String] = []
        for (name, value) in [("spellGapDays", rules.spellGapDays), ("spellMinimumPoints", rules.spellMinimumPoints),
                              ("spellMinimumDays", rules.spellMinimumDays),
                              ("retrainingMinimumDays", rules.retrainingMinimumDays),
                              ("bandMinimum", rules.bandMinimum)] where value < 1 {
            found.append("retrainingRecordRules \(name) is \(value), not 1 or more")
        }
        if zip(rules.bandUpToAges, rules.bandUpToAges.dropFirst()).contains(where: { $0 >= $1 }) {
            found.append("retrainingRecordRules bandUpToAges are \(rules.bandUpToAges), not rising")
        }
        return found
    }

    /// The record. `retrainings` are the owner's, under way and past; `confirmed` the line-ups he confirmed; `players`
    /// those held now, for the carried-over estimate of a retraining; `names` what to call a player no import read.
    public static func report(readings: [RetrainingReading], imports: Int, retrainings: [PastRetraining],
                              confirmed: [ConfirmedLineup], players: [Player], names: [PlayerID: String] = [:],
                              parameters: EngineParameters) throws -> RetrainingRecordReport {
        let problems = FitnessModel.problems(in: parameters)
        guard problems.isEmpty else { throw PlanError.badParameters(problems) }
        let rules = parameters.retrainingRecordRules.value
        let byPlayer = Dictionary(grouping: readings, by: \.player).mapValues { $0.sorted { $0.day < $1.day } }
        let held = Dictionary(players.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        /// The confirmed line-ups after `start`, up to `end`, that started him at a slot of the position.
        func starts(_ player: PlayerID, at position: Position, after start: Day, upTo end: Day) -> Int {
            confirmed.filter { lineup in
                lineup.date > start && lineup.date <= end
                    && lineup.starters.contains { $0.key.position == position && $0.value == player }
            }.count
        }

        // Spells: for each player, by key, and each position in its order.
        var spells: [RetrainingSpell] = []
        for player in byPlayer.keys.sorted(by: { $0.key < $1.key }) {
            let series = byPlayer[player] ?? []
            for position in Position.allCases {
                var open: (start: RetrainingReading, from: Int, end: RetrainingReading, to: Int)?
                func close() {
                    guard let spell = open else { return }
                    open = nil
                    let days = spell.start.day.days(to: spell.end.day)
                    guard spell.to - spell.from >= rules.spellMinimumPoints, days >= rules.spellMinimumDays else { return }
                    let overlaps = retrainings.contains { retraining in
                        retraining.player == player && retraining.position == position
                            && retraining.acceptedOn <= spell.end.day
                            && (retraining.endedOn.map { $0 >= spell.start.day } ?? true)
                    }
                    spells.append(RetrainingSpell(
                        player: player, name: spell.end.name, position: position, from: spell.from, to: spell.to,
                        start: spell.start.day, end: spell.end.day, age: spell.start.age,
                        versatility: spell.start.versatility,
                        starts: starts(player, at: position, after: spell.start.day, upTo: spell.end.day),
                        wasRetraining: overlaps, pointsPerWeek: Double(spell.to - spell.from) / (Double(days) / 7)))
                }
                for (before, after) in zip(series, series.dropFirst()) {
                    guard let was = before.familiarity[position], let now = after.familiarity[position] else { continue }
                    if now > was {
                        // Between readings further apart than the gap (a player back from a loan), when he gained is
                        // not known: the rise is in no spell, and ends the one before it.
                        if before.day.days(to: after.day) > rules.spellGapDays {
                            close()
                            continue
                        }
                        // A rise that comes later than the gap after the last one starts a new spell.
                        if let spell = open, spell.end.day.days(to: after.day) > rules.spellGapDays { close() }
                        if open == nil { open = (before, was, after, now) } else { open?.end = after; open?.to = now }
                    } else if let spell = open, spell.end.day.days(to: after.day) > rules.spellGapDays {
                        close()
                    }
                }
                close()
            }
        }

        // The owner's retrainings, from the first reading to the last.
        let solid = parameters.depthSolidFamiliarity.value
        var runs: [RetrainingRun] = []
        // What each run adds to its age band: its pace as far as solid, since the bands' paces give the weeks to solid.
        // A run that started there adds nothing.
        var toSolid: [(age: Int, pace: Double, estimated: Double?)] = []
        for retraining in retrainings {
            var byDay: [Day: Int] = [:]
            for seen in retraining.observations where seen.day >= retraining.acceptedOn { byDay[seen.day] = seen.familiarity }
            // To the first reading as a natural: a slot the owner chose is kept after that, and nothing is left to learn.
            let allDays = byDay.keys.sorted()
            let reached = allDays.firstIndex { byDay[$0] == RetrainingWorth.natural }
            let days = reached.map { Array(allDays[...$0]) } ?? allDays
            guard let first = days.first, let last = days.last, let from = byDay[first], let to = byDay[last],
                  first.days(to: last) >= rules.retrainingMinimumDays else { continue }
            let weeks = Double(first.days(to: last)) / 7
            let series = byPlayer[retraining.player] ?? []
            let read = series.last { $0.day <= first } ?? series.first
            var estimated: Double?
            if let player = held[retraining.player], from < solid,
               let whole = try? Training.estimatedWeeks(for: player, learning: retraining.position, from: from,
                                                        parameters: parameters), whole > 0 {
                estimated = Double(solid - from) / Double(whole)
            }
            if from < solid, let age = read?.age ?? held[retraining.player]?.age {
                let end = days.first { (byDay[$0] ?? 0) >= solid } ?? last
                let gained = Double((byDay[end] ?? to) - from)
                toSolid.append((age, max(0, gained) / (Double(first.days(to: end)) / 7), estimated))
            }
            runs.append(RetrainingRun(
                player: retraining.player,
                name: names[retraining.player] ?? series.last?.name ?? held[retraining.player]?.name ?? retraining.player.key,
                position: retraining.position, from: from, to: to, start: first, end: last,
                age: read?.age ?? held[retraining.player]?.age,
                versatility: read?.versatility ?? held[retraining.player]?.attributes[.versatility],
                starts: starts(retraining.player, at: retraining.position, after: first, upTo: last),
                isUnderWay: retraining.endedOn == nil, pointsPerWeek: max(0, Double(to - from)) / weeks,
                estimatedPointsPerWeek: estimated))
        }

        let positionOrder = Dictionary(uniqueKeysWithValues: Position.allCases.enumerated().map { ($1, $0) })
        /// The newest first, then by name, then in the positions' order.
        func before(_ a: (end: Day, name: String, position: Position), _ b: (end: Day, name: String, position: Position)) -> Bool {
            if a.end != b.end { return a.end > b.end }
            if a.name != b.name { return a.name < b.name }
            return (positionOrder[a.position] ?? 0) < (positionOrder[b.position] ?? 0)
        }
        runs.sort { before(($0.end, $0.name, $0.position), ($1.end, $1.name, $1.position)) }
        spells.sort { before(($0.end, $0.name, $0.position), ($1.end, $1.name, $1.position)) }

        let bands = Self.bands(rules)
        func paced(_ entries: [(age: Int, pace: Double, estimated: Double?)]) -> [BandPace] {
            bands.map { band in
                let own = entries.filter { Self.band(ofAge: $0.age, rules: rules) == band }
                return BandPace(band: band, count: own.count, pointsPerWeek: median(own.map(\.pace)) ?? 0,
                                estimatedPointsPerWeek: median(own.compactMap(\.estimated)))
            }
        }
        let runBands = paced(toSolid)
        let spellBands = paced(spells.map { ($0.age, $0.pointsPerWeek, nil) })
        return RetrainingRecordReport(runs: runs, runBands: runBands, spells: spells, spellBands: spellBands,
                                      paces: RetrainingPaces(bands: runBands), imports: imports)
    }

    /// The middle value, the mean of the middle two for an even count; nil for none.
    static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2
    }
}
