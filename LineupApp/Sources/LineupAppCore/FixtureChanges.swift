import Foundation
import LineupEngine

/// What a pasted season would do to the saved fixtures, worked out and not done. Lists are in date order.
public struct FixtureChanges: Equatable, Sendable {
    /// A saved fixture the paste gives another date, venue or competition; everything else of it is kept.
    public struct Update: Equatable, Sendable {
        public let before: StoredFixture
        public let after: StoredFixture

        public init(before: StoredFixture, after: StoredFixture) {
            self.before = before; self.after = after
        }
    }

    /// A pasted match no saved fixture stands for; its competition is nil when the tool does not know the name.
    public struct Addition: Equatable, Sendable {
        public let row: FixtureSheet.Row
        public let competition: Competition?

        public init(row: FixtureSheet.Row, competition: Competition?) {
            self.row = row; self.competition = competition
        }
    }

    /// A pasted match that is neither added nor moved, because a fixture that stays has its day.
    public struct LeftOut: Equatable, Sendable {
        public let row: FixtureSheet.Row
        public let keptBy: StoredFixture

        public init(row: FixtureSheet.Row, keptBy: StoredFixture) {
            self.row = row; self.keptBy = keptBy
        }
    }

    public let added: [Addition]
    public let updated: [Update]
    public let removed: [StoredFixture]
    /// Fixtures from today on with a confirmed lineup, where the paste says something else. They are left as they are.
    public let confirmedDiffers: [StoredFixture]
    public let leftOut: [LeftOut]
    /// The competition names the tool does not know, each once, from the rows from today on.
    public let unknownCompetitions: [String]

    public init(added: [Addition], updated: [Update], removed: [StoredFixture], confirmedDiffers: [StoredFixture],
                leftOut: [LeftOut], unknownCompetitions: [String]) {
        self.added = added; self.updated = updated; self.removed = removed
        self.confirmedDiffers = confirmedDiffers; self.leftOut = leftOut; self.unknownCompetitions = unknownCompetitions
    }

    public var isEmpty: Bool { added.isEmpty && updated.isEmpty && removed.isEmpty }

    /// Compares the sheet with the fixtures of its season. Only fixtures with no confirmed lineup change, and nothing
    /// before `today` is added or removed. A saved fixture stands for the pasted match on its day that agrees with it;
    /// failing that, for one from today on with the same opponent, competition and venue, nearest dates first; failing
    /// that, for one on its day against the same opponent. No two matches end on one day: a fixture that stays (a confirmed
    /// one, or one that cannot move because its new day is taken) keeps its day from the rest. `league` is the club's league as the settings name it.
    public static func between(_ sheet: FixtureSheet, and fixtures: [StoredFixture], confirmed: Set<FixtureID>,
                               today: Day, league: String?) -> FixtureChanges {
        let rows = sheet.rows.map { Pasted(row: $0, competition: FixtureSheet.competition(named: $0.competitionName, league: league)) }
        let season = fixtures.filter { $0.date >= sheet.seasonStart && $0.date < sheet.seasonEnd }
        var rowOf: [FixtureID: Int] = [:]
        var paired = Set<Int>()
        func pair(_ fixture: StoredFixture, _ index: Int) {
            guard rowOf[fixture.id] == nil, paired.insert(index).inserted else { return }
            rowOf[fixture.id] = index
        }

        for (index, pasted) in rows.enumerated() {
            for fixture in season where fixture.date == pasted.row.date && pasted.agrees(with: fixture) { pair(fixture, index) }
        }
        for match in laterMatches(rows, season, confirmed: confirmed, today: today) { pair(match.fixture, match.index) }
        for (index, pasted) in rows.enumerated() {
            for fixture in season where fixture.date == pasted.row.date && pasted.isAgainst(fixture) { pair(fixture, index) }
        }

        // The days of the fixtures that stay, growing until no other move is stopped.
        var kept = Dictionary(season.filter { confirmed.contains($0.id) }.map { ($0.date, $0) }, uniquingKeysWith: { first, _ in first })
        var leftOut: [Int: LeftOut] = [:]
        var settled = false
        while !settled {
            settled = true
            for fixture in season where !confirmed.contains(fixture.id) {
                guard let index = rowOf[fixture.id], leftOut[index] == nil else { continue }
                let row = rows[index].row
                guard row.date >= today, row.date != fixture.date, let there = kept[row.date] else { continue }
                leftOut[index] = LeftOut(row: row, keptBy: there)
                if kept[fixture.date] == nil { kept[fixture.date] = fixture }
                settled = false
            }
        }

        var added: [Addition] = [], updated: [Update] = [], removed: [StoredFixture] = []
        var differs: [FixtureID: StoredFixture] = [:]
        for (index, pasted) in rows.enumerated() where pasted.row.date >= today && !paired.contains(index) {
            if let there = kept[pasted.row.date] {
                leftOut[index] = LeftOut(row: pasted.row, keptBy: there)
            } else {
                added.append(Addition(row: pasted.row, competition: pasted.competition))
            }
        }
        for fixture in season {
            guard let index = rowOf[fixture.id] else {
                guard fixture.date >= today else { continue }
                if confirmed.contains(fixture.id) { differs[fixture.id] = fixture } else { removed.append(fixture) }
                continue
            }
            let pasted = rows[index]
            guard pasted.row.date >= today else { continue }
            if confirmed.contains(fixture.id) {
                if fixture.date != pasted.row.date || !pasted.agrees(with: fixture) { differs[fixture.id] = fixture }
            } else if leftOut[index] == nil {
                var after = fixture
                after.date = pasted.row.date
                after.venue = pasted.row.venue
                after.competition = pasted.competition(replacing: fixture)
                if after != fixture { updated.append(Update(before: fixture, after: after)) }
            }
        }

        var unknown: [String] = []
        for pasted in rows where pasted.row.date >= today && pasted.competition == nil {
            if !unknown.contains(pasted.row.competitionName) { unknown.append(pasted.row.competitionName) }
        }
        return FixtureChanges(
            added: added, updated: updated.sorted { ($0.after.date, $0.after.id.raw) < ($1.after.date, $1.after.id.raw) },
            removed: removed.sorted(by: inOrder), confirmedDiffers: differs.values.sorted(by: inOrder),
            leftOut: leftOut.sorted { $0.key < $1.key }.map(\.value), unknownCompetitions: unknown)
    }

    /// Every pairing of a row with a fixture of another day that agrees with it, the surest first: the fewest things not
    /// said, then the fewest days apart. A confirmed match before today is played, so it stands for no later one; a row
    /// before today takes only a fixture from before today, which keeps it from being taken for the return match. A
    /// competition the tool does not know is no ground for taking a fixture whose competition is said.
    private static func laterMatches(_ rows: [Pasted], _ season: [StoredFixture], confirmed: Set<FixtureID>,
                                     today: Day) -> [(fixture: StoredFixture, index: Int)] {
        var found: [(fixture: StoredFixture, index: Int, unsaid: Int, apart: Int)] = []
        for (index, pasted) in rows.enumerated() {
            for fixture in season where pasted.agrees(with: fixture) && (pasted.competition != nil || fixture.competition == nil)
                && (fixture.date >= today ? pasted.row.date >= today : !confirmed.contains(fixture.id)) {
                found.append((fixture, index, pasted.unsaid(with: fixture), abs(fixture.date.days(to: pasted.row.date))))
            }
        }
        return found.sorted {
            ($0.unsaid, $0.apart, $0.index, $0.fixture.id.raw) < ($1.unsaid, $1.apart, $1.index, $1.fixture.id.raw)
        }.map { ($0.fixture, $0.index) }
    }

    private static func inOrder(_ a: StoredFixture, _ b: StoredFixture) -> Bool { (a.date, a.id.raw) < (b.date, b.id.raw) }

    private struct Pasted {
        let row: FixtureSheet.Row
        let competition: Competition?
        let name: String

        init(row: FixtureSheet.Row, competition: Competition?) {
            self.row = row; self.competition = competition; name = PlayerID.normalise(row.opponent)
        }

        func isAgainst(_ fixture: StoredFixture) -> Bool { PlayerID.normalise(fixture.opponent) == name }

        /// Whether the competitions can be one: the same, one of them not said, a cup the owner has called minor, which
        /// the game's name cannot tell, or a match saved as "Cup" before the FA Cup and the Carabao Cup were apart.
        func sameCompetition(as fixture: StoredFixture) -> Bool {
            competition == nil || fixture.competition == nil || competition == fixture.competition
                || (isACup && (fixture.competition == .minorCup || fixture.competition == .cup))
        }

        /// The competition the fixture has after the paste: its own where the two can be one, except that a match saved
        /// as "Cup" takes the cup the paste names.
        func competition(replacing fixture: StoredFixture) -> Competition? {
            guard sameCompetition(as: fixture), let saved = fixture.competition else { return competition }
            return saved == .cup ? competition ?? saved : saved
        }

        private var isACup: Bool { competition == .faCup || competition == .carabaoCup || competition == .cup }

        /// The same opponent, and nothing said on both sides that differs.
        func agrees(with fixture: StoredFixture) -> Bool {
            (row.venue == nil || fixture.venue == nil || row.venue == fixture.venue) && sameCompetition(as: fixture)
                && isAgainst(fixture)
        }

        /// How many of the venue and the competition one side says and the other does not.
        func unsaid(with fixture: StoredFixture) -> Int {
            (competition == fixture.competition ? 0 : 1) + (row.venue == fixture.venue ? 0 : 1)
        }
    }
}
