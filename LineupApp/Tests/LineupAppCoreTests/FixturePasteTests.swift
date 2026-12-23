import Foundation
import LineupEngine
import Testing
@testable import LineupAppCore

/// Pasting a season's fixtures: today in the game is 13 November 2026, in the season 2026/27.
@MainActor @Suite struct FixturePasteTests {
    private let heading = "Date,Opposition,Venue,Competition\n"

    private func model(league: String? = "Premier League") throws -> TestModel {
        let t = try TestModel()
        var settings = t.model.settings
        settings.fmrteLeagueTab = league
        t.model.update(settings)
        return t
    }

    private func save(_ t: TestModel, _ iso: String, _ opponent: String, _ venue: Venue?, _ competition: Competition?) -> StoredFixture {
        let id = t.model.addFixture(date: Day(iso: iso)!, opponent: opponent, importance: .high)
        var fixture = t.model.fixtures.first { $0.id == id }!
        fixture.venue = venue
        fixture.competition = competition
        t.model.update(fixture)
        return fixture
    }

    private func paste(_ t: TestModel, _ rows: String) {
        t.input.clipboard = heading + rows
        t.model.pasteFixtures()
    }

    /// One added, one moved, one changed, one removed, beside one that stays.
    private func fourChanges(_ t: TestModel) -> (stays: StoredFixture, moves: StoredFixture, changes: StoredFixture) {
        let stays = save(t, "2026-11-14", "Opponent A", .home, .league)
        let moves = save(t, "2026-11-21", "Opponent B", .away, .league)
        let changes = save(t, "2026-11-28", "Opponent C", .home, .friendly)
        _ = save(t, "2026-12-05", "Opponent D", .home, .friendly)
        paste(t, """
        Sat 14 Nov 2026,Opponent A,Home,Premier League
        Sun 22 Nov 2026,Opponent B,Away,Premier League
        Sat 28 Nov 2026,Opponent C,Away,Friendly
        Tue 1 Dec 2026,Opponent E,Neutral,UEFA Champions League League Phase
        """)
        return (stays, moves, changes)
    }

    @Test func aPasteChangesNothingUntilApplied() throws {
        let t = try model()
        _ = fourChanges(t)
        let before = t.model.fixtures
        let planned = t.model.timesPlanned
        t.model.pasteFixtures()
        #expect(t.model.fixtures == before && t.reopened().fixtures == before && t.model.timesPlanned == planned)
        let review = try #require(t.model.fixtureReview)
        #expect(review.heading == "Season 2026/27, from the game")
        #expect(review.groups.map(\.title) == ["1 added", "1 moved", "1 changed", "1 removed"])
        #expect(review.summary == "1 added, 1 moved, 1 changed, 1 removed. Nothing is changed until you press Apply.")
        #expect(review.groups.map(\.lines) == [
            ["Tue 1 Dec: Opponent E (neutral), Champions League"],
            ["Opponent B (away), League: Sat 21 Nov to Sun 22 Nov"],
            ["Sat 28 Nov: Opponent C (home), Friendly, becomes Opponent C (away), Friendly"],
            ["Sat 5 Dec: Opponent D (home), Friendly"],
        ])
        #expect(review.notes.isEmpty && review.canApply)
        #expect(t.model.fixturePasteProblem == nil)
    }

    @Test func applyMakesEveryChangeInOneReplan() throws {
        let t = try model()
        let (stays, moves, changes) = fourChanges(t)
        let planned = t.model.timesPlanned
        t.model.applyPastedFixtures()
        var moved = moves, changed = changes
        moved.date = Day(iso: "2026-11-22")!
        changed.venue = .away
        let fixtures = t.model.fixtures
        #expect(fixtures.count == 4)
        #expect(Array(fixtures.prefix(3)) == [stays, moved, changed])
        #expect(fixtures[3].opponent == "Opponent E" && fixtures[3].date == Day(iso: "2026-12-01")!)
        #expect(fixtures[3].competition == .championsLeague && fixtures[3].venue == nil && fixtures[3].opponentStrength == nil)
        #expect(t.model.timesPlanned == planned + 1)
        #expect(t.model.fixtureReview == nil && t.model.pastedFixtures == nil)
        #expect(t.reopened().fixtures == fixtures)
    }

    @Test func aNewMatchIsMediumWithNoSquad() throws {
        let t = try model()
        paste(t, "Sat 14 Nov 2026,Opponent A,Home,Friendly")
        t.model.applyPastedFixtures()
        #expect(t.model.fixtures.map(\.importance) == [.medium])
    }

    @Test func aNewMatchTakesTheSuggestedImportance() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let last = try #require(model.fixtures.last?.date)
        let day = last.adding(days: 3)
        model.pastedFixtures = FixtureSheet(
            rows: [.init(date: day, opponent: "Opponent Z", venue: .home, competitionName: "Friendly")],
            seasonStart: day, seasonEnd: day.adding(days: 1))
        model.applyPastedFixtures()
        let new = try #require(model.fixtures.last)
        #expect(new.opponent == "Opponent Z")
        #expect(new.importance == model.suggestions[new.id]?.importance)
        #expect(new.importance != .medium)
    }

    @Test func cancelLeavesEverything() throws {
        let t = try model()
        _ = fourChanges(t)
        let before = t.model.fixtures
        t.model.cancelPastedFixtures()
        #expect(t.model.fixtureReview == nil && t.model.fixtures == before)
        t.model.applyPastedFixtures()
        #expect(t.model.fixtures == before)
    }

    @Test func refusalsSayWhyAndClearAnEarlierReview() throws {
        let t = try model()
        for text in [nil, " \n", "Name\tClub\nOne\tTwo"] {
            paste(t, "Sat 14 Nov 2026,Opponent A,Home,Friendly")
            #expect(t.model.fixtureReview != nil && t.model.fixturePasteProblem == nil)
            t.input.clipboard = text
            t.model.pasteFixtures()
            #expect(t.model.fixtureReview == nil)
            #expect(t.model.fixturePasteProblem == "The clipboard does not hold a fixture list from the game: "
                + "press Copy as CSV on FM's Fixture Schedule first. Nothing was changed.")
        }
        paste(t, "Sat 14 Nov 2026,,Home,Friendly")
        #expect(t.model.fixturePasteProblem == "Row 2 of the fixture list has nothing under Opposition. Nothing was changed.")
        t.model.cancelPastedFixtures()
        #expect(t.model.fixturePasteProblem == nil)
    }

    @Test func theReviewFollowsTheFixtures() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let first = try #require(model.fixtures.first), last = try #require(model.fixtures.last)
        model.pastedFixtures = FixtureSheet(rows: [], seasonStart: first.date, seasonEnd: last.date.adding(days: 1))
        #expect(model.fixtureReview?.groups.first?.title == "\(model.fixtures.count) removed")
        #expect(model.fixtureReview?.notes == [])
        model.confirm(first.id)
        #expect(model.fixtureReview?.groups.first?.title == "\(model.fixtures.count - 1) removed")
        #expect(model.fixtureReview?.notes.count == 1)
        model.applyPastedFixtures()
        #expect(model.fixtures.map(\.id) == [first.id] && model.history.contains { $0.lineup.fixture == first.id })
    }

    @Test func aListThatChangesNothingCannotBeApplied() throws {
        let t = try model()
        _ = save(t, "2026-11-14", "Opponent A", .home, .friendly)
        paste(t, "Sat 14 Nov 2026,Opponent A,Home,Friendly")
        #expect(t.model.fixtureReview?.canApply == false)
        #expect(t.model.fixtureReview?.groups.isEmpty == true)
        #expect(t.model.fixtureReview?.summary == nil)
        #expect(t.model.fixtureReview?.notes == ["The app's fixtures already match the game's."])
    }

    @Test func aSeasonAllBeforeTodaySaysSo() throws {
        let t = try model()
        paste(t, "Sat 14 Feb 2026,Opponent A,Home,Friendly")
        #expect(t.model.fixtureReview?.canApply == false)
        #expect(t.model.fixtureReview?.notes == [FixturePasteText.allBefore(today: TestModel.today)])
    }

    @Test func aMoveSaysWhatElseChanges() throws {
        let t = try model()
        _ = save(t, "2027-05-15", "Opponent A", .home, .cup)
        paste(t, "Sat 22 May 2027,Opponent A,Neutral,English FA Cup Final")
        #expect(t.model.fixtureReview?.groups.map(\.lines)
            == [["Opponent A (home), Cup: Sat 15 May to Sat 22 May, becomes Opponent A (neutral), FA Cup"]])
    }

    @Test func aMatchLeftOutIsNamed() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let first = try #require(model.fixtures.first)
        model.confirm(first.id)
        let row = FixtureSheet.Row(date: first.date, opponent: "Opponent Z", venue: .home, competitionName: "Friendly")
        model.pastedFixtures = FixtureSheet(rows: [row], seasonStart: first.date, seasonEnd: first.date.adding(days: 1))
        #expect(model.fixtureReview?.notes.last == FixturePasteText.leftOut("Opponent Z", on: first.date, keptBy: first.opponent))
        #expect(model.fixtureReview?.canApply == false)
    }

    @Test func anUnknownCompetitionIsNoted() throws {
        let t = try model(league: nil)
        paste(t, "Sat 14 Nov 2026,Opponent A,Home,Premier League")
        #expect(t.model.fixtureReview?.groups.first?.lines == ["Sat 14 Nov: Opponent A (home), Premier League"])
        #expect(t.model.fixtureReview?.notes == [FixturePasteText.unknownCompetition("Premier League")])
        t.model.applyPastedFixtures()
        #expect(t.model.fixtures.first?.competition == nil)
    }

    @Test func nothingHappensDuringARefresh() throws {
        let t = try model()
        paste(t, "Sat 14 Nov 2026,Opponent A,Home,Friendly")
        let sheet = t.model.pastedFixtures
        t.model.opponentsProgress = RefreshProgress(part: .opponent, index: 1, count: 3, opponent: "Opponent A")
        t.model.applyPastedFixtures()
        #expect(t.model.fixtures.isEmpty && t.model.pastedFixtures == sheet)
        t.input.clipboard = nil
        t.model.pasteFixtures()
        #expect(t.model.pastedFixtures == sheet && t.model.fixturePasteProblem == nil)
    }
}
