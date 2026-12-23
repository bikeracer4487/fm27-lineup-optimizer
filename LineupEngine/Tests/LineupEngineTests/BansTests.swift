import Testing
@testable import LineupEngine

/// Who misses which match: FMRTE's mark says that a player is banned, the owner in which competitions and for how many
/// matches (23 December 2026).
@Suite struct BansTests {
    private let day0 = Day(year: 2026, month: 11, day: 14)!
    private let tactic: Tactic
    private let banned: Player
    private var id: PlayerID { banned.id }

    init() throws {
        tactic = try PlannerFixture.tactic()
        var player = Player.fixture(name: "Banned Man", familiarity: [.striker: 20])
        player.isBanned = true
        banned = player
    }

    /// Fixtures "0", "1" and on, in the competitions given, in date order.
    private func fixtures(_ competitions: [Competition?]) -> [Fixture] {
        competitions.enumerated().map { index, competition in
            Fixture(id: FixtureID("\(index)"), date: day0.adding(days: index * 4), opponent: "Opponent \(index)",
                    importance: .medium, tactic: tactic, competition: competition)
        }
    }

    /// The places of the fixtures he misses.
    private func missed(_ counts: BanCounts?, _ fixtures: [Fixture], player: Player? = nil) -> [Int] {
        let player = player ?? banned
        let missed = Bans.missed(by: [player], counts: counts.map { [player.id: $0] } ?? [:], in: fixtures)
        return fixtures.indices.filter { missed[fixtures[$0].id]?.contains(player.id) == true }
    }

    @Test func aBanIsServedInItsOwnCompetitionOnly() {
        let matches = fixtures([.league, .faCup, .league, .league])
        #expect(missed([.league: 2], matches) == [0, 2])
        #expect(missed([.league: 1], matches) == [0])
        #expect(missed([.faCup: 1], matches) == [1])
        #expect(missed([.carabaoCup: 3], matches) == [])
    }

    @Test func bansInTwoCompetitionsAreServedApart() {
        #expect(missed([.league: 1, .faCup: 1], fixtures([.league, .league, .faCup, .faCup])) == [0, 2])
    }

    @Test func aBanInNoneOfTheClubsCompetitionsMissesNothing() {
        #expect(missed([:], fixtures([.league, .faCup, nil])) == [])
        #expect(missed([.league: 0], fixtures([.league])) == [])
    }

    @Test func aBanNobodyHasPlacedMissesTheNextMatchThatIsNotAFriendly() {
        #expect(missed(nil, fixtures([.friendly, .league, .league])) == [1])
        #expect(missed(nil, fixtures([nil, .league])) == [0])
        #expect(missed(nil, fixtures([.friendly])) == [])
    }

    @Test func aPlayerNotShownBannedMissesNothingWhateverWasSaid() {
        var free = banned
        free.isBanned = false
        #expect(missed([.league: 2], fixtures([.league, .league]), player: free) == [])
        #expect(missed(nil, fixtures([.league]), player: free) == [])
    }

    @Test func aMatchWithNoCompetitionSetIsNotReachedByAPlacedBan() {
        #expect(missed([.league: 1], fixtures([nil, .league])) == [1])
    }

    @Test func aFriendlyIsNeverMissed() {
        #expect(missed([.friendly: 1], fixtures([.friendly])) == [])
        #expect(!Bans.takesBans(.friendly))
        #expect(Bans.takesBans(nil) && Bans.takesBans(.faCup))
    }

    @Test func aMatchHeIsChosenForDoesNotUseUpHisBan() {
        var matches = fixtures([.league, .league, .league])
        matches[0].overrides = [.ST_C: id]
        // The first still counts him as banned, so his pick is marked as going against the rule.
        #expect(missed([.league: 1], matches) == [0, 1])
        #expect(missed(nil, matches) == [0, 1])
    }
}
