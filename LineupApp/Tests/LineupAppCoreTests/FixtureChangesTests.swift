import Foundation
import LineupEngine
import Testing
@testable import LineupAppCore

@Suite struct FixtureChangesTests {
    private let today = Day(iso: "2033-08-20")!

    private func row(_ iso: String, _ opponent: String, _ venue: Venue?, _ competition: String = "Premier League") -> FixtureSheet.Row {
        FixtureSheet.Row(date: Day(iso: iso)!, opponent: opponent, venue: venue, competitionName: competition)
    }

    private func saved(_ iso: String, _ opponent: String, _ venue: Venue?, _ competition: Competition? = .league,
                       id: String? = nil) -> StoredFixture {
        StoredFixture(id: FixtureID(id ?? "\(opponent) \(iso)"), date: Day(iso: iso)!, opponent: opponent, importance: .high,
                      competition: competition, venue: venue)
    }

    private func moved(_ fixture: StoredFixture, to iso: String) -> StoredFixture {
        var after = fixture
        after.date = Day(iso: iso)!
        return after
    }

    private func changes(_ rows: [FixtureSheet.Row], _ fixtures: [StoredFixture],
                         confirmed: [StoredFixture] = []) -> FixtureChanges {
        FixtureChanges.between(
            FixtureSheet(rows: rows, seasonStart: Day(iso: "2033-06-01")!, seasonEnd: Day(iso: "2034-06-01")!),
            and: fixtures, confirmed: Set(confirmed.map(\.id)), today: today, league: "Premier League")
    }

    private func expected(added: [FixtureChanges.Addition] = [], updated: [FixtureChanges.Update] = [],
                          removed: [StoredFixture] = [], confirmedDiffers: [StoredFixture] = [],
                          unknown: [String] = []) -> FixtureChanges {
        FixtureChanges(added: added, updated: updated, removed: removed, confirmedDiffers: confirmedDiffers,
                       unknownCompetitions: unknown)
    }

    @Test func aNewMatchIsAdded() {
        let benfica = row("2033-09-06", "Benfica", .away, "UEFA Champions League League Phase")
        #expect(changes([benfica], []) == expected(added: [.init(row: benfica, competition: .championsLeague)]))
    }

    @Test func aMatchTodayIsAdded() {
        let southampton = row("2033-08-20", "Southampton", .away)
        #expect(changes([southampton], []) == expected(added: [.init(row: southampton, competition: .league)]))
    }

    @Test func aMatchingListChangesNothing() {
        let found = changes([row("2033-08-20", "Southampton", .away), row("2033-08-27", "Newcastle", .home)],
                            [saved("2033-08-20", "Southampton", .away), saved("2033-08-27", "Newcastle", .home)])
        #expect(found == expected())
        #expect(found.isEmpty)
    }

    @Test func anOpponentIsTheSameWhateverItsAccentsAndCapitals() {
        #expect(changes([row("2033-09-24", "Club América", .home, "Friendly")],
                        [saved("2033-09-24", "club america", .home, .friendly)]) == expected())
    }

    @Test func aRescheduledMatchKeepsTheOwnersChoices() {
        var before = saved("2033-09-03", "Man Utd", .away)
        before.importance = .sharpness
        before.tacticID = UUID()
        before.opponentStrength = .stronger
        before.bansApply = false
        before.overrides = [.GK: PlayerID(key: "a")]
        before.rejected = [PlayerID(key: "b")]
        let found = changes([row("2033-09-04", "Man Utd", .away)], [before])
        #expect(found == expected(updated: [.init(before: before, after: moved(before, to: "2033-09-04"))]))
        #expect(!found.isEmpty)
    }

    @Test func aCancelledFriendlyIsRemoved() {
        let friendly = saved("2033-09-24", "Liverpool", .home, .friendly)
        #expect(changes([row("2033-08-27", "Newcastle", .home)], [saved("2033-08-27", "Newcastle", .home), friendly])
            == expected(removed: [friendly]))
    }

    @Test func aMissingLeagueMatchIsRemovedToo() {
        let league = saved("2033-08-27", "Newcastle", .home)
        #expect(changes([], [league]) == expected(removed: [league]))
    }

    @Test func aConfirmedMatchIsNeverChanged() {
        let match = saved("2033-08-21", "Man Utd", .away)
        #expect(changes([], [match], confirmed: [match]) == expected(confirmedDiffers: [match]))
        #expect(changes([row("2033-09-04", "Man Utd", .away)], [match], confirmed: [match]) == expected(confirmedDiffers: [match]))
        #expect(changes([row("2033-08-21", "Man Utd", .away)], [match], confirmed: [match]) == expected())
    }

    @Test func matchesBeforeTodayAreLeftAlone() {
        #expect(changes([row("2033-08-12", "Spurs", .home)], [saved("2033-08-06", "Lago", .home, .friendly)]) == expected())
    }

    @Test func aConfirmedMatchInThePastDoesNotStandForALaterOne() {
        let played = saved("2033-08-06", "Liverpool", .home, .friendly)
        let again = row("2033-09-24", "Liverpool", .home, "Friendly")
        #expect(changes([again], [played], confirmed: [played]) == expected(added: [.init(row: again, competition: .friendly)]))
    }

    @Test func aPostponedMatchMovesFromThePast() {
        let before = saved("2033-08-10", "Fulham", .home)
        #expect(changes([row("2033-10-01", "Fulham", .home)], [before])
            == expected(updated: [.init(before: before, after: moved(before, to: "2033-10-01"))]))
    }

    @Test func otherSeasonsAreNotTouched() {
        #expect(changes([], [saved("2033-05-31", "Hull", .home), saved("2034-06-01", "Hull", .home)]) == expected())
    }

    @Test func twoFriendliesWithOneSidePairByNearestDate() {
        let first = saved("2033-09-10", "Liverpool", .home, .friendly), second = saved("2033-11-10", "Liverpool", .home, .friendly)
        #expect(changes([row("2033-09-12", "Liverpool", .home, "Friendly"), row("2033-11-09", "Liverpool", .home, "Friendly")],
                        [first, second])
            == expected(updated: [.init(before: first, after: moved(first, to: "2033-09-12")),
                                  .init(before: second, after: moved(second, to: "2033-11-09"))]))
    }

    @Test func aFixtureWithNoVenueOrCompetitionIsFilledIn() {
        let before = saved("2033-08-27", "Newcastle", nil, nil)
        let after = saved("2033-08-27", "Newcastle", .home, .league)
        #expect(changes([row("2033-08-27", "Newcastle", .home)], [before])
            == expected(updated: [.init(before: before, after: after)]))
    }

    @Test func aMatchOnAConfirmedMatchsDayIsNotAdded() {
        let confirmed = saved("2033-08-20", "Southampton", .away)
        #expect(changes([row("2033-08-20", "Benfica", .home)], [confirmed], confirmed: [confirmed])
            == expected(confirmedDiffers: [confirmed]))
    }

    @Test func aMatchIsNotMovedOntoAConfirmedMatchsDay() {
        let confirmed = saved("2033-08-20", "Southampton", .away), other = saved("2033-08-27", "Newcastle", .home)
        #expect(changes([row("2033-08-20", "Newcastle", .home)], [confirmed, other], confirmed: [confirmed])
            == expected(confirmedDiffers: [confirmed]))
    }

    @Test func anUnknownCompetitionIsNamedAndTheSavedOneKept() {
        let before = saved("2033-08-27", "PSG", nil, .minorCup)
        let new = row("2033-09-06", "Flamengo", nil, "FIFA Something")
        #expect(changes([row("2033-08-27", "PSG", nil, "UEFA Super Cup"), new], [before])
            == expected(added: [.init(row: new, competition: nil)], unknown: ["UEFA Super Cup", "FIFA Something"]))
    }

    @Test func aCupTheOwnerCalledMinorStaysMinor() {
        let before = saved("2033-10-26", "Stockport", .away, .minorCup)
        #expect(changes([row("2033-10-26", "Stockport", .away, "Carabao Cup Fourth Round")], [before]) == expected())
        #expect(changes([row("2033-10-27", "Stockport", .away, "Carabao Cup Fourth Round")], [before])
            == expected(updated: [.init(before: before, after: moved(before, to: "2033-10-27"))]))
    }

    @Test func aNeutralMatchHasNoVenue() {
        let before = saved("2034-05-27", "Chelsea", .home, .cup)
        var after = before
        after.venue = nil
        #expect(changes([row("2034-05-27", "Chelsea", nil, "English FA Cup Final")], [before])
            == expected(updated: [.init(before: before, after: after)]))
    }

    @Test func homeAndAwayAgainstOneSideAreTwoMatches() {
        let home = saved("2033-10-22", "Man City", .home), away = saved("2034-01-28", "Man City", .away)
        #expect(changes([row("2033-10-22", "Man City", .away), row("2034-01-28", "Man City", .home)], [home, away])
            == expected(updated: [.init(before: away, after: moved(away, to: "2033-10-22")),
                                  .init(before: home, after: moved(home, to: "2034-01-28"))]))
    }

    @Test func aChangedVenueOnOneDayIsAChange() {
        let before = saved("2033-09-24", "Liverpool", .home, .friendly)
        var after = before
        after.venue = .away
        #expect(changes([row("2033-09-24", "Liverpool", .away, "Friendly")], [before])
            == expected(updated: [.init(before: before, after: after)]))
    }
}
