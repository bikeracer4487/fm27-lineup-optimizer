import Foundation
import Testing
@testable import LineupEngine

/// The two elevens solved with chosen players taken as natural at a position.
@Suite struct RetrainingWorthTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()

    private func worth(_ players: [Player]) throws -> (worth: RetrainingWorth, tiers: SquadTiers) {
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        return (RetrainingWorth(assignments: try tactic.assignments(catalog: catalog), trainable: players,
                                tiers: elevens.tiers, engine: engine, parameters: .fm27), elevens.tiers)
    }

    private func sum(_ places: [SlotID: PlayerID], _ tiers: SquadTiers) -> Double {
        places.sorted { $0.key.rawValue < $1.key.rawValue }.reduce(0) { $0 + (tiers.ratings[$1.value]?[$1.key] ?? 0) }
    }

    @Test func withNobodyLearntTheTotalsAreTheTwoElevensAsTheyStand() throws {
        let (worth, tiers) = try worth(try PlannerFixture.squad())
        let totals = try worth.totals(learnt: [])
        #expect(abs(totals.first - sum(tiers.first, tiers)) < 1e-9)
        #expect(abs(totals.second - sum(tiers.second, tiers)) < 1e-9)
    }

    @Test func aNaturalLearningHisOwnPositionChangesNothing() throws {
        let players = try PlannerFixture.squad()
        let (worth, _) = try worth(players)
        let back = try #require(players.first { $0.name == PlannerFixture.name(.D_L, "second") })
        let learnt = [RetrainingChoice(player: back.id, position: .defenderLeft)]
        let before = try worth.totals(learnt: []), after = try worth.totals(learnt: learnt)
        #expect(before.first == after.first && before.second == after.second)
    }

    @Test func anOutsiderTakenAsNaturalRaisesATotalAndTwoRaiseItFurtherOrAsFar() throws {
        let a = Player.fixture(name: "Outsider A", all: 17, familiarity: [.midfielderCentral: 20])
        let b = Player.fixture(name: "Outsider B", all: 16, familiarity: [.midfielderCentral: 20])
        let (worth, _) = try worth(try PlannerFixture.squad() + [a, b])
        let none = try worth.totals(learnt: [])
        let one = try worth.totals(learnt: [RetrainingChoice(player: a.id, position: .striker)])
        let two = try worth.totals(learnt: [RetrainingChoice(player: a.id, position: .striker),
                                           RetrainingChoice(player: b.id, position: .striker)])
        #expect(one.first + one.second > none.first + none.second)
        #expect(two.first + two.second >= one.first + one.second)
        // A player the elevens do not rate, or a position the tactic does not use, changes nothing and is no error.
        let stranger = RetrainingChoice(player: PlayerID(key: "nobody"), position: .striker)
        let unused = RetrainingChoice(player: a.id, position: .wingBackLeft)
        let same = try worth.totals(learnt: [stranger, unused])
        #expect(same.first == none.first && same.second == none.second)
    }
}
