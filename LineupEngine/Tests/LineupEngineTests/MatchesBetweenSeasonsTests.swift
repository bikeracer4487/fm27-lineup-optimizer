import Foundation
import Testing
@testable import LineupEngine

/// Between seasons a young player's matches are counted over the whole of last season (1 January 2027; the owner's
/// Joe Tivey had started 35 of 67 and was called short of matches in July on 1 start of the last 6).
extension DevelopmentTests {
    static let august = Day(year: 2034, month: 8, day: 1)!

    /// 67 competitive lineups of 2034/35, one every four and a half days from 1 August to 25 May, `player` starting
    /// those whose number is in `started`.
    func season(_ player: Player, started: Set<Int>, extra: [ConfirmedLineup] = []) -> StartHistory {
        let other = PlayerID(key: "other")
        return StartHistory((0..<67).map { n in
            ConfirmedLineup(fixture: FixtureID("s\(n)"), date: Self.august.adding(days: Int(Double(n) * 4.5)),
                            starters: [.D_L: started.contains(n) ? player.id : other])
        } + extra)
    }

    func lineup(_ id: String, _ date: Day, starting player: Player?) -> ConfirmedLineup {
        ConfirmedLineup(fixture: FixtureID(id), date: date, starters: [.D_L: player?.id ?? PlayerID(key: "other")])
    }

    func matches(_ player: Player, _ history: StartHistory, on day: Day, friendlies: Set<FixtureID> = []) throws -> MatchesHere {
        try Development.matchesHere(for: player, assignments: assignments, tiers: tiers(ratings: [(player, .D_L, 50)]),
                                    history: history, asOf: day, parameters: parameters, friendlies: friendlies)
    }

    /// 35 of the 67, but 1 of the last 6.
    var rotated: Set<Int> { Set(0..<34).union([63]) }

    @Test func inJulyTheWholeOfLastSeasonIsCounted() throws {
        let p = player("Rotated", slots: [.D_L])
        let july = Day(year: 2035, month: 7, day: 18)!
        #expect(try matches(p, season(p, started: rotated), on: july)
            == MatchesHere(starts: 35, matches: 67, basis: .startedEnough, since: Self.august))
        // In June too, though the last 60 days hold six matches or more.
        #expect(try matches(p, season(p, started: rotated), on: Day(year: 2035, month: 6, day: 10)!)
            == MatchesHere(starts: 35, matches: 67, basis: .startedEnough, since: Self.august))
    }

    @Test func inTheSeasonTheLastSixtyDaysAreCountedAsBefore() throws {
        let p = player("Rotated", slots: [.D_L])
        // 12 November to 10 January: the 14 lineups numbered 23 to 36, of which he started the first 11.
        #expect(try matches(p, season(p, started: rotated), on: Day(year: 2035, month: 1, day: 10)!)
            == MatchesHere(starts: 11, matches: 14, basis: .startedEnough))
    }

    @Test func earlyInTheNewSeasonLastSeasonStillCounts() throws {
        let p = player("Rotated", slots: [.D_L])
        // Two matches of the new season, neither started: the last six hold 1 start, so the season is read.
        let new = [lineup("n1", Day(year: 2035, month: 8, day: 10)!, starting: nil),
                   lineup("n2", Day(year: 2035, month: 8, day: 17)!, starting: nil)]
        #expect(try matches(p, season(p, started: rotated, extra: new), on: Day(year: 2035, month: 8, day: 20)!)
            == MatchesHere(starts: 35, matches: 69, basis: .startedEnough, since: Self.august))
    }

    /// The owner's choice of 15 December 2026 stands beside the season's count: a player who ended the season in the
    /// team has enough on the last six, whatever the months before (a second choice who had started 4 of the last 5
    /// was offered a loan on 1 July 2032). Either count is enough; the last six are said first.
    @Test func aPlayerWhoEndedTheSeasonInTheTeamHasEnoughOnTheLastSix() throws {
        let p = player("Late", slots: [.D_L])
        // 6 starts of 67 over the season, all in its last six matches.
        let found = try matches(p, season(p, started: Set(61..<67)), on: Day(year: 2035, month: 7, day: 18)!)
        #expect(found == MatchesHere(starts: 6, matches: 6, basis: .startedEnough))
        #expect(found.isEnough && found.since == nil)
        // Two of the last six, a third, is enough too, though 2 of 67 would not be.
        #expect(try matches(p, season(p, started: [62, 65]), on: Day(year: 2035, month: 7, day: 18)!)
            == MatchesHere(starts: 2, matches: 6, basis: .startedEnough))
    }

    /// A player who truly did not play last season is still short of matches in July.
    @Test func aPlayerWhoDidNotPlayLastSeasonIsStillShort() throws {
        let p = player("Unused", slots: [.D_L])
        let found = try matches(p, season(p, started: Set(0..<5)), on: Day(year: 2035, month: 7, day: 18)!)
        #expect(found == MatchesHere(starts: 5, matches: 67, basis: .startedTooFew, since: Self.august))
        #expect(!found.isEnough)
    }

    /// One who joined on 5 January is judged on the matches from then.
    @Test func matchesBeforeHeJoinedAreLeftOutOfTheSeason() throws {
        var p = player("January", slots: [.D_L])
        p.extras["JoinedClubDate"] = "1/5/2035"
        // Lineups 35 to 66 are dated from 5 January; he started 8 of those 32.
        let found = try matches(p, season(p, started: Set(35..<43)), on: Day(year: 2035, month: 7, day: 18)!)
        #expect(found == MatchesHere(starts: 8, matches: 32, missed: 35, basis: .startedTooFew, since: Self.august))
        let more = try matches(p, season(p, started: Set(35..<47)), on: Day(year: 2035, month: 7, day: 18)!)
        #expect(more.basis == .startedEnough && more.matches == 32)
    }

    @Test func aFriendlyInJulyIsNotCounted() throws {
        let p = player("Rotated", slots: [.D_L])
        let friendly = lineup("friendly", Day(year: 2035, month: 7, day: 10)!, starting: p)
        #expect(try matches(p, season(p, started: rotated, extra: [friendly]), on: Day(year: 2035, month: 7, day: 18)!,
                            friendlies: [FixtureID("friendly")])
            == MatchesHere(starts: 35, matches: 67, basis: .startedEnough, since: Self.august))
    }

    @Test func withTooFewEvenSoHisPlaceInTheElevensDecides() throws {
        let p = player("New", slots: [.D_L])
        let three = StartHistory((0..<3).map { lineup("t\($0)", Day(year: 2035, month: 5, day: 1 + $0)!, starting: p) })
        #expect(try matches(p, three, on: Day(year: 2035, month: 7, day: 18)!)
            == MatchesHere(starts: 3, matches: 3, basis: .tooFewConfirmed))
    }

    @Test func theWordsSayWhatWasCounted() {
        #expect(AdvisorText.matchesHere(MatchesHere(starts: 35, matches: 67, basis: .startedEnough, since: Self.august))
            == "He has started 35 of your 67 matches since 1 Aug 2034, not counting friendlies.")
        #expect(AdvisorText.matchesHere(MatchesHere(starts: 8, matches: 32, missed: 35, basis: .startedTooFew, since: Self.august))
            == "He has started 8 of the 32 matches he could play in since 1 Aug 2034, not counting friendlies.")
        #expect(AdvisorText.matchesHere(MatchesHere(starts: 1, matches: 6, basis: .startedTooFew))
            == "He has started 1 of the last 6 matches here, not counting friendlies.")
    }
}
