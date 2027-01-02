/// The days the imports showed a player at each age. FMRTE gives no date of birth, so his birthday is read from
/// these: it falls after the last day he was seen a year younger and on or before the first day he was seen at his
/// present age (the owner's choice of 1 January 2027, for staying set against a loan: a youth squad is worth more to
/// a player of 17, and only until he turns 18). A day seen is a fact of the game's calendar, so the order they are
/// recorded in does not matter, and one from a save since abandoned still holds.
public struct AgeSightings: Equatable, Codable, Sendable {
    public struct Span: Equatable, Codable, Sendable {
        public var first: Day
        public var last: Day

        public init(first: Day, last: Day) { self.first = first; self.last = last }
    }

    /// The first and last day he was seen at each age.
    public private(set) var seen: [Int: Span] = [:]

    public init() {}

    /// Records that an import dated `day` showed him at `age`. Returns whether anything changed.
    @discardableResult
    public mutating func see(age: Int, on day: Day) -> Bool {
        guard let held = seen[age] else {
            seen[age] = Span(first: day, last: day)
            return true
        }
        let wider = Span(first: min(held.first, day), last: max(held.last, day))
        seen[age] = wider
        return wider != held
    }

    /// The latest day he can turn a year older than `age`: a year on from the first day he was seen at it, since he had
    /// turned it by then. Nil when he was never seen at `age`.
    public func nextBirthdayAtTheLatest(at age: Int) -> Day? {
        seen[age]?.first.adding(months: 12)
    }

    /// Takes in another record of the same player. Returns whether anything changed.
    @discardableResult
    public mutating func merge(_ other: AgeSightings) -> Bool {
        var changed = false
        for (age, span) in other.seen {
            if see(age: age, on: span.first) { changed = true }
            if see(age: age, on: span.last) { changed = true }
        }
        return changed
    }

    /// Every player's sightings in the kept imports, in any order.
    public static func read(from snapshots: [SquadSnapshot]) -> [PlayerID: AgeSightings] {
        var found: [PlayerID: AgeSightings] = [:]
        for snapshot in snapshots {
            for player in snapshot.players { found[player.id, default: AgeSightings()].see(age: player.age, on: snapshot.day) }
        }
        return found
    }

    /// The day he turned `age`, as near as the imports say: the middle of the days from the one after he was last
    /// seen a year younger to the one he was first seen at `age`. Nil when he was never seen at either, when those
    /// two days are more than `gapDaysAtMost` apart, or when he was seen younger on or after the first day at `age`,
    /// which is not one player's record.
    public func lastBirthday(at age: Int, gapDaysAtMost: Int) -> Day? {
        guard let younger = seen[age - 1]?.last, let first = seen[age]?.first else { return nil }
        let gap = younger.days(to: first)
        guard gap >= 1, gap <= gapDaysAtMost else { return nil }
        return younger.adding(days: (gap + 1) / 2)
    }
}
