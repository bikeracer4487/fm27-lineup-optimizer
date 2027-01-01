import Foundation
import Testing
@testable import LineupEngine

/// The plan's first eleven worked out alone (`SquadPlan.firstEleven`), which the advice reads to keep a player at home
/// (`docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md`): the same solve as the report's.
extension SquadPlanTests {
    func firstEleven(_ players: [Player], seasons: Int, going: [Going] = [], accepted: [Retraining] = [],
                     turnedDown: Set<SquadPlanChoice> = []) throws -> [PlayerID: SlotID] {
        try SquadPlan.firstEleven(tactic: tactic, players: players, ownClub: club, seasons: seasons, going: going,
                                  accepted: accepted, turnedDown: turnedDown, growth: .unknown, catalog: catalog,
                                  profile: profile, parameters: parameters)
    }

    @Test func theFirstElevenAloneIsTheReports() throws {
        let (players, player) = try winger()
        let star = outsider("Star", all: 18, familiarity: [.defenderLeft: 20])
        let everyone = players + [star]
        let learning = Retraining(player: player.id, position: .attackingMidLeft, acceptedOn: day)
        let turnedDown: Set<SquadPlanChoice> = [SquadPlanChoice(player: star.id, slot: .D_L)]
        for seasons in SquadPlan.seasonsOffered {
            for (accepted, down) in [([], []), ([learning], []), ([learning], turnedDown)] as [([Retraining], Set<SquadPlanChoice>)] {
                let report = try plan(everyone, seasons: seasons, accepted: accepted, turnedDown: down)
                let alone = try firstEleven(everyone, seasons: seasons, accepted: accepted, turnedDown: down)
                let reported: [PlayerID: SlotID] = Dictionary(uniqueKeysWithValues: report.first.map { ($0.player, $0.slot) })
                #expect(alone == reported)
                #expect(alone.count == 11)
            }
        }
    }

    @Test func aPlayerGoingIsNotInTheFirstElevenAlone() throws {
        let star = outsider("Star", all: 18, familiarity: [.defenderLeft: 20])
        let players = try squad() + [star]
        #expect(try firstEleven(players, seasons: 1)[star.id] == .D_L)
        let going = [Going(player: star.id, name: "Star", reason: .markedToSell)]
        #expect(try firstEleven(players, seasons: 1, going: going)[star.id] == nil)
    }
}
