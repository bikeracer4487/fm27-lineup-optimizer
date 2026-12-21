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

    public let added: [Addition]
    public let updated: [Update]
    public let removed: [StoredFixture]
    /// Fixtures from today on with a confirmed lineup, where the paste says something else. They are left as they are.
    public let confirmedDiffers: [StoredFixture]
    /// The competition names the tool does not know, each once, from the rows from today on.
    public let unknownCompetitions: [String]

    public init(added: [Addition], updated: [Update], removed: [StoredFixture], confirmedDiffers: [StoredFixture],
                unknownCompetitions: [String]) {
        self.added = added; self.updated = updated; self.removed = removed
        self.confirmedDiffers = confirmedDiffers; self.unknownCompetitions = unknownCompetitions
    }

    public var isEmpty: Bool { added.isEmpty && updated.isEmpty && removed.isEmpty }

    /// Compares the sheet with the fixtures of its season. Only fixtures with no confirmed lineup change, and nothing
    /// before `today` is added or removed. A saved fixture stands for the pasted match on its day that agrees with it;
    /// failing that, for one from today on with the same opponent, competition and venue, nearest dates first; failing
    /// that, for one on its day against the same opponent. `league` is the club's league as the settings name it.
    public static func between(_ sheet: FixtureSheet, and fixtures: [StoredFixture], confirmed: Set<FixtureID>,
                               today: Day, league: String?) -> FixtureChanges {
        let rows = sheet.rows.map { Pasted(row: $0, competition: FixtureSheet.competition(named: $0.competitionName, league: league)) }
        let season = fixtures.filter { $0.date >= sheet.seasonStart && $0.date < sheet.seasonEnd }
        let confirmedDays = Dictionary(season.filter { confirmed.contains($0.id) }.map { ($0.date, $0) },
                                       uniquingKeysWith: { first, _ in first })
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

        var added: [Addition] = [], updated: [Update] = [], removed: [StoredFixture] = []
        var differs: [FixtureID: StoredFixture] = [:]
        for (index, pasted) in rows.enumerated() where pasted.row.date >= today && !paired.contains(index) {
            if let there = confirmedDays[pasted.row.date] {
                differs[there.id] = there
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
            } else if let there = confirmedDays[pasted.row.date] {
                // A club plays one match a day, and the confirmed one stays.
                differs[there.id] = there
            } else {
                var after = fixture
                after.date = pasted.row.date
                after.venue = pasted.row.venue
                after.competition = pasted.sameCompetition(as: fixture) ? fixture.competition ?? pasted.competition
                    : pasted.competition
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
            unknownCompetitions: unknown)
    }

    /// Every pairing of a row from today on with a fixture that agrees with it, the surest first: the fewest things not
    /// said, then the fewest days apart. A confirmed match before today is played, so it stands for no later one.
    private static func laterMatches(_ rows: [Pasted], _ season: [StoredFixture], confirmed: Set<FixtureID>,
                                     today: Day) -> [(fixture: StoredFixture, index: Int)] {
        var found: [(fixture: StoredFixture, index: Int, unsaid: Int, apart: Int)] = []
        for (index, pasted) in rows.enumerated() where pasted.row.date >= today {
            for fixture in season where pasted.agrees(with: fixture) && (fixture.date >= today || !confirmed.contains(fixture.id)) {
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

        /// Whether the competitions can be one: the same, one of them not said, or a cup the owner has called minor,
        /// which the game's name cannot tell.
        func sameCompetition(as fixture: StoredFixture) -> Bool {
            competition == nil || fixture.competition == nil || competition == fixture.competition
                || (competition == .cup && fixture.competition == .minorCup)
        }

        /// The same opponent, and nothing said on both sides that differs.
        func agrees(with fixture: StoredFixture) -> Bool {
            isAgainst(fixture) && sameCompetition(as: fixture)
                && (row.venue == nil || fixture.venue == nil || row.venue == fixture.venue)
        }

        /// How many of the venue and the competition one side says and the other does not.
        func unsaid(with fixture: StoredFixture) -> Int {
            (competition == fixture.competition ? 0 : 1) + (row.venue == fixture.venue ? 0 : 1)
        }
    }
}
