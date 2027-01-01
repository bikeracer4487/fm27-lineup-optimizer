/// A young player whose growth has stopped, as far as his kept readings show.
public struct GrowthStall: Equatable, Sendable {
    /// The highest of the caps below 1.00 he is within `stallWithinPoints` of, or above.
    public let capShare: Double
    /// Within `stallWithinPoints` of that cap; false when he sits above it, between two caps.
    public let isAtCap: Bool
    /// The reading he has not grown since.
    public let since: Day
}

/// Since when a player has not risen in ability, and the days of play since (`Growth.flatSpell`).
public struct FlatSpell: Equatable, Sendable {
    public let since: Day
    public let days: Int

    public init(since: Day, days: Int) { self.since = since; self.days = days }
}

public enum GrowthTrend: Equatable, Sendable {
    case stalled(GrowthStall)
    case growing(points: Int, since: Day)
    /// Every condition of a stall but one: he has more than `GrowthRules.stallRoomAtMost` points of room below his
    /// potential. He keeps his estimate (1 January 2027).
    case paused(since: Day)
    case unknown
}

/// What a player's kept readings show of his ability (`Growth.abilityRecord`), at any age.
public enum AbilityRecord: Equatable, Sendable {
    /// No reading holds his abilities.
    case unknown
    /// His ability is at or above his potential.
    case atPotential(ability: Int)
    /// Above the baseline's ability: the points, the baseline's day, and the last day it rose.
    case rising(points: Int, since: Day, lastRise: Day)
    /// Not rising, and the readings cover under `stallDays`: how many days they cover.
    case tooShort(days: Int)
    /// Not rising, and more than `stallWithinPoints` below his best since the baseline: that best, the first day he
    /// reached it, and how far below it he is.
    case falling(best: Int, bestDay: Day, below: Int)
    /// No rise over at least `stallDays`, within `stallWithinPoints` of his best: his ability, the baseline's, which
    /// may be a point or two higher, and the baseline's day.
    case flat(ability: Int, was: Int, since: Day)

    /// The figures are FMRTE's readings of the game; calling a record flat, falling or too short rests on this tool's
    /// six months and two points.
    public var basis: Evidence {
        switch self {
        case .unknown, .atPotential, .rising: .fm27Measured
        case .tooShort, .falling, .flat: .derived
        }
    }
}

/// What is known about growth beyond the paste. `.unknown` is the command line's and a pasted candidate's.
public struct GrowthContext: Equatable, Sendable {
    /// 1...20; nil until the owner types it.
    public let trainingFacilities: Int?
    public var trends: [PlayerID: GrowthTrend]
    /// The points each player has grown over the past year (`Growth.shown`); none for one it is not known for.
    public var shown: [PlayerID: Int]
    /// Since when each player has not risen (`Growth.flatSpell`); none for one with no spell to count.
    public var flat: [PlayerID: FlatSpell]
    public static let unknown = GrowthContext(trainingFacilities: nil, trends: [:])

    /// A level outside 1 to 20 is a mistake in the caller, as an out-of-range factor is in `Adjustment` (Settings
    /// refuses one before it gets here), so it stops the program rather than being read as something else.
    public init(trainingFacilities: Int?, trends: [PlayerID: GrowthTrend], shown: [PlayerID: Int] = [:],
                flat: [PlayerID: FlatSpell] = [:]) {
        precondition(trainingFacilities.map { (1...20).contains($0) } ?? true,
                     "Training facilities must be from 1 to 20, got \(trainingFacilities ?? 0)")
        self.trainingFacilities = trainingFacilities; self.trends = trends; self.shown = shown; self.flat = flat
    }
}

public enum Growth {
    /// Whether a player has stalled, is growing or cannot be told, from the readings that hold both abilities and are
    /// dated on or before `asOf`. The six months are counted back from the day of the latest of those readings (his own
    /// data's day, which is when his squad was last imported), not from `asOf`, so a squad imported earlier than another
    /// is not judged on less than six months, and June and July do not count towards them (`GrowthRules.stallOffMonths`).
    /// The baseline is the latest of them at or before that day's `stallCutoff`, else the earliest. Labelled FM27 read from save files for the caps, this tool's estimate for the
    /// six months.
    public static func trend(of player: Player, readings: [FitnessReading], asOf: Day,
                             parameters: EngineParameters) -> GrowthTrend {
        let rules = parameters.growthRules.value
        let potential = player.potentialAbility, ability = player.currentAbility
        guard potential > 0, let window = Window(readings, asOf: asOf, rules: rules) else { return .unknown }
        let known = window.known, baseline = window.baseline, cutoff = window.cutoff
        // `known` holds only readings with both abilities.
        let baselineAbility = baseline.currentAbility ?? 0
        if ability > baselineAbility {
            return .growing(points: ability - baselineAbility, since: baseline.day)
        }
        guard baseline.day <= cutoff, player.age <= rules.stallUpToAge, ability < potential,
              known.filter({ $0.day >= baseline.day }).allSatisfy({ $0.potentialAbility == potential })
        else { return .unknown }
        let slack = Double(rules.stallWithinPoints), now = Double(ability), top = Double(potential)
        // A cap's product with the potential can land a hair under a whole number.
        let epsilon = 1e-9
        guard let cap = rules.caps.filter({ $0 < 1 && now >= $0 * top - slack - epsilon }).max() else { return .unknown }
        if potential - ability > rules.stallRoomAtMost { return .paused(since: baseline.day) }
        return .stalled(GrowthStall(capShare: cap, isAtCap: abs(now - cap * top) <= slack + epsilon, since: baseline.day))
    }

    /// The readings `trend` and `abilityRecord` judge, and the baseline both count from: those holding both abilities,
    /// dated on or before `asOf`, in day order; the latest at or before the latest one's day's `stallCutoff`, else
    /// the earliest. Nil with no such reading.
    private struct Window {
        let known: [FitnessReading]
        let baseline: FitnessReading
        let cutoff: Day

        init?(_ readings: [FitnessReading], asOf: Day, rules: GrowthRules) {
            let known = readings
                .filter { $0.day <= asOf && $0.currentAbility != nil && $0.potentialAbility != nil }
                .sorted { $0.day < $1.day }
            guard let earliest = known.first, let latest = known.last else { return nil }
            let cutoff = rules.stallCutoff(before: latest.day)
            self.known = known; self.cutoff = cutoff
            baseline = known.last { $0.day <= cutoff } ?? earliest
        }
    }

    /// What his kept readings show of his ability, at any age, on `trend`'s baseline, so the two never disagree: he is
    /// rising exactly when `trend` says he is growing. Checked in order: no reading is `.unknown`; an ability at or
    /// above his potential is `.atPotential`; above the baseline's is `.rising`, with the last day it rose; a baseline
    /// under `stallDays` before his latest reading is `.tooShort`; more than `stallWithinPoints` below his best since
    /// the baseline is `.falling`; anything else `.flat`. His ability today is his own and stands at his latest
    /// reading's day. The readings are FMRTE's figures; the six months and two points are this tool's estimate, the
    /// stall's.
    public static func abilityRecord(of player: Player, readings: [FitnessReading], asOf: Day,
                                     parameters: EngineParameters) -> AbilityRecord {
        let rules = parameters.growthRules.value
        let ability = player.currentAbility
        guard let window = Window(readings, asOf: asOf, rules: rules),
              let latest = window.known.last else { return .unknown }
        if player.potentialAbility > 0, ability >= player.potentialAbility { return .atPotential(ability: ability) }
        // `known` holds only readings with both abilities; today's ability replaces the latest reading's.
        let sequence = window.known.dropLast().map { (day: $0.day, ability: $0.currentAbility ?? 0) }
            + [(day: latest.day, ability: ability)]
        let baseline = window.baseline, baselineAbility = baseline.currentAbility ?? 0
        if ability > baselineAbility {
            let lastRise = sequence.indices.dropFirst().last { sequence[$0].ability > sequence[$0 - 1].ability }
                .map { sequence[$0].day } ?? latest.day
            return .rising(points: ability - baselineAbility, since: baseline.day, lastRise: lastRise)
        }
        if baseline.day > window.cutoff {
            return .tooShort(days: window.known[0].day.days(to: latest.day))
        }
        let since = sequence.filter { $0.day >= baseline.day }
        let best = since.map(\.ability).max() ?? ability
        if best - ability > rules.stallWithinPoints, let first = since.first(where: { $0.ability == best }) {
            return .falling(best: best, bestDay: first.day, below: best - ability)
        }
        return .flat(ability: ability, was: baselineAbility, since: baseline.day)
    }

    /// The points he has grown over the past year: his ability today less that of his reading at or before
    /// `shownGrowthDays` before his latest, or of his earliest when they do not go back so far, so it is never more
    /// than a year's. Nil when his readings show no growth, one reading alone among them.
    static func shown(by player: Player, readings: [FitnessReading], asOf: Day, parameters: EngineParameters) -> Int? {
        let known = readings.filter { $0.day <= asOf && $0.currentAbility != nil }.sorted { $0.day < $1.day }
        guard let latest = known.last else { return nil }
        let opens = latest.day.adding(days: -parameters.growthRules.value.shownGrowthDays)
        guard let before = (known.last { $0.day <= opens } ?? known.first)?.currentAbility,
              player.currentAbility > before else { return nil }
        return player.currentAbility - before
    }

    /// Since when he has not risen, and the days of play since (June and July not counted, as for a stall): from the
    /// first of his readings at his ability today with none lower after it, his first reading when none is lower, to
    /// his latest. It is the Loan record's reckoning of a stalled month. Nil with fewer than two readings holding an
    /// ability on or before `asOf`, at or above his potential, or when he has risen since his latest reading.
    public static func flatSpell(of player: Player, readings: [FitnessReading], asOf: Day,
                                 parameters: EngineParameters) -> FlatSpell? {
        let known = readings.filter { $0.day <= asOf && $0.currentAbility != nil }.sorted { $0.day < $1.day }
        guard known.count >= 2, player.currentAbility < player.potentialAbility else { return nil }
        let first = (known.lastIndex { $0.currentAbility! < player.currentAbility }).map { $0 + 1 } ?? 0
        guard first < known.count else { return nil }
        let since = known[first].day
        return FlatSpell(since: since, days: parameters.growthRules.value.stallDaysCounted(from: since, to: known[known.count - 1].day))
    }

    /// The shown growth of every player it is known for, and a trend for every player handed in, a player with no readings getting `.unknown`.
    public static func context(players: [Player], readings: [PlayerID: [FitnessReading]], trainingFacilities: Int?,
                               asOf: Day, parameters: EngineParameters) -> GrowthContext {
        var trends: [PlayerID: GrowthTrend] = [:], shown: [PlayerID: Int] = [:], flat: [PlayerID: FlatSpell] = [:]
        for player in players.sorted(by: { $0.id.key < $1.id.key }) {
            let his = readings[player.id] ?? []
            trends[player.id] = trend(of: player, readings: his, asOf: asOf, parameters: parameters)
            shown[player.id] = Self.shown(by: player, readings: his, asOf: asOf, parameters: parameters)
            flat[player.id] = flatSpell(of: player, readings: his, asOf: asOf, parameters: parameters)
        }
        return GrowthContext(trainingFacilities: trainingFacilities, trends: trends, shown: shown, flat: flat)
    }
}
