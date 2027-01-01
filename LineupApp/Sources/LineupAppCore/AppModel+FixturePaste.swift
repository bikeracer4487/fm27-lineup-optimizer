import Foundation
import LineupEngine

/// Pasting a season's fixtures from the game's Fixture Schedule (`docs/superpowers/specs/2026-12-20-fm27-paste-fixtures-design.md`).
/// The paste is held and shown as a review; nothing is changed until it is applied.
extension AppModel {
    /// Reads the season on the clipboard and holds it for review, in place of one already held. On a refusal nothing is
    /// held and `fixturePasteProblem` says why. Nothing happens while a refresh is going: it uses the clipboard.
    public func pasteFixtures() {
        guard !isRefreshing else { return }
        pastedFixtures = nil
        fixturePasteProblem = nil
        do {
            guard let text = environment.clipboard() else { throw FixtureSheetError.wrongHeading }
            let sheet = try FixtureSheet.read(text)
            pastedFixtures = sheet
            // The clubs' numbers are no change to review: they are kept at once for the fixtures the sheet already
            // agrees with, so a paste that changes nothing still brings them.
            keepClubNumbers(from: sheet)
        } catch {
            fixturePasteProblem = ErrorDescriptions.describe(error)
        }
    }

    /// Lets the held season go, and what the last paste was refused for.
    public func cancelPastedFixtures() {
        pastedFixtures = nil
        fixturePasteProblem = nil
    }

    /// What the held season would change, worked out from the fixtures as they are now; nil with none held.
    public var fixtureReview: FixtureReview? {
        guard let sheet = pastedFixtures else { return nil }
        return FixtureReview(changes(for: sheet), of: sheet, today: settings.currentDate)
    }

    /// Makes the changes the review shows, in one save and one replan, and lets the season go. A new match takes the
    /// importance the advice suggests for it among the fixtures as they then stand, or medium where it suggests none.
    public func applyPastedFixtures() {
        guard !isRefreshing, let sheet = pastedFixtures else { return }
        let changes = changes(for: sheet)
        cancelPastedFixtures()
        guard !changes.isEmpty else { return }
        let removed = Set(changes.removed.map(\.id))
        let updated = Dictionary(uniqueKeysWithValues: changes.updated.map { ($0.after.id, $0.after) })
        let added = changes.added.map {
            StoredFixture(id: FixtureID(UUID().uuidString), date: $0.row.date, opponent: $0.row.opponent, importance: .medium,
                          competition: $0.competition, venue: $0.row.venue, opponentID: $0.row.opponentID)
        }
        fixtures = (fixtures.filter { !removed.contains($0.id) }.map { updated[$0.id] ?? $0 } + added).sorted(by: Self.dateOrder)
        if !added.isEmpty {
            // The suggestions kept are for the fixtures as they were.
            adviceCache?.suggestions = nil
            let suggested = suggestions
            let new = Set(added.map(\.id))
            fixtures = fixtures.map { fixture in
                guard new.contains(fixture.id), let suggestion = suggested[fixture.id] else { return fixture }
                var fixture = fixture
                fixture.importance = suggestion.importance
                return fixture
            }
        }
        // A fixture the paste moved to another day takes its row's number now that it is on that day.
        keepClubNumbers(from: sheet, saving: false)
        save(.fixtures)
        replan()
    }

    /// Keeps the numbers a sheet from Fixture Copy 0.2.0 carries: the opponent's, on each saved fixture that is on a
    /// row's day against that row's opponent, and the owner's club's, in the settings. A row without a number changes
    /// nothing, so a number once known is not lost to a sheet copied without them. They are read by the fetches from
    /// FMRTE alone: nothing is planned again.
    private func keepClubNumbers(from sheet: FixtureSheet, saving: Bool = true) {
        var numbers: [Day: (opponent: String, id: Int)] = [:]
        for row in sheet.rows {
            if let id = row.opponentID { numbers[row.date] = (PlayerID.normalise(row.opponent), id) }
        }
        var changed = false
        for index in fixtures.indices {
            guard let found = numbers[fixtures[index].date], found.opponent == PlayerID.normalise(fixtures[index].opponent),
                  fixtures[index].opponentID != found.id else { continue }
            fixtures[index].opponentID = found.id
            changed = true
        }
        if changed, saving { save(.fixtures) }
        if let club = sheet.clubID, settings.clubID != club {
            settings.clubID = club
            save(.settings)
        }
    }

    private func changes(for sheet: FixtureSheet) -> FixtureChanges {
        FixtureChanges.between(sheet, and: fixtures, confirmed: Set(history.map(\.lineup.fixture)),
                               today: settings.currentDate, league: settings.fmrteLeagueTab)
    }
}
