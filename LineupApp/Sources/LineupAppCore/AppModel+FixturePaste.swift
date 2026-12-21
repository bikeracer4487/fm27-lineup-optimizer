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
            pastedFixtures = try FixtureSheet.read(text)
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
                          competition: $0.competition, venue: $0.row.venue)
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
        save(.fixtures)
        replan()
    }

    private func changes(for sheet: FixtureSheet) -> FixtureChanges {
        FixtureChanges.between(sheet, and: fixtures, confirmed: Set(history.map(\.lineup.fixture)),
                               today: settings.currentDate, league: settings.fmrteLeagueTab)
    }
}
