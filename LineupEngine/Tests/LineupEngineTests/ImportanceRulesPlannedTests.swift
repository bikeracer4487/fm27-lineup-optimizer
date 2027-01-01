import Foundation
import Testing
@testable import LineupEngine

/// A player in the squad plan's first eleven one season on is favoured for starts: the floor as one worth developing,
/// and the successor's favour at his planned slot (docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md).
extension ImportanceRulesTests {
    func planned(_ found: [PlayerID: Outlook], _ player: Player, at slot: SlotID) -> [PlayerID: Outlook] {
        var found = found
        found[player.id]!.plannedFirstAt = slot
        return found
    }

    func plannedReason(_ factor: String) -> String {
        "In your first eleven a season on at left back (Squad plan): favoured for matches there (×\(factor))"
    }

    @Test func aPlannedPlayerOfCoverLevelIsFavouredForStarts() {
        // Cover at best and growing 30 a season: growing to sell, so favoured nowhere.
        let p = young(19)
        let plain = outlooks(p, .couldBeCover, slots: [at(.D_L, .possible)] + playable(.ST_C))
        for importance in [Importance.low, .sharpness, .medium, .high] {
            #expect(run(p, importance, outlooks: plain).bySlot.values.allSatisfy { $0.isEmpty }, "\(importance)")
        }
        #expect(ImportanceRules.successors(players: [p], context: context(.medium, outlooks: plain),
                                           parameters: parameters).isEmpty)

        // In the plan's first eleven at left back: the successor's favour there and the floor where else he can play.
        let found = planned(plain, p, at: .D_L)
        for importance in [Importance.low, .sharpness] {
            let r = run(p, importance, outlooks: found)
            #expect(r.bySlot[.D_L] == [successor(1.15, plannedReason("1.15"))], "\(importance)")
            #expect(r.bySlot[.ST_C] == [floor(1.07)], "\(importance)")
            #expect(r.bySlot[.GK] == [] && r.everySlot.isEmpty && neverBoth(r), "\(importance)")
        }
        let medium = run(p, .medium, outlooks: found)
        #expect(medium.bySlot[.D_L] == [successor(1.05, plannedReason("1.05"))])
        #expect(medium.bySlot[.ST_C] == [] && medium.everySlot.isEmpty)
        #expect(ImportanceRules.successors(players: [p], context: context(.medium, outlooks: found),
                                           parameters: parameters) == [p.id])
        #expect(run(p, .high, outlooks: found).bySlot.values.allSatisfy { $0.isEmpty })
    }

    @Test func aPlannedPlayerMarkedlyLowerIsFavouredToo() {
        let p = young(19)
        let found = planned(outlooks(p, .markedlyLower, slots: [at(.D_L, .notExpected)]), p, at: .D_L)
        #expect(run(p, .low, outlooks: found).bySlot[.D_L] == [successor(1.15, plannedReason("1.15"))])
        #expect(run(p, .medium, outlooks: found).bySlot[.D_L] == [successor(1.05, plannedReason("1.05"))])
    }

    @Test func thePlannedFavourStopsOnceHeHasHadHisMatches() {
        let p = young(19)
        let found = planned(outlooks(p, .couldBeCover, slots: [at(.D_L, .possible)]), p, at: .D_L)
        #expect(slot(run(p, .medium, history: starts(p, count: 3, spacing: 7), outlooks: found), .D_L, .successor) != nil)
        for importance in [Importance.low, .medium] {
            let r = run(p, importance, history: starts(p, count: 4, spacing: 7), outlooks: found)
            #expect(r.bySlot.values.allSatisfy { $0.isEmpty }, "\(importance)")
        }
        // Nor with the Development setting at 0.
        #expect(run(p, .medium, outlooks: found, development: 0).bySlot.values.allSatisfy { $0.isEmpty })
    }

    @Test func aPlannedSlotTheTacticLacksGivesTheFloorAlone() throws {
        // The fixture's tactic has no ST (L): he is favoured as one worth developing, and nowhere as a successor.
        try #require(!assignments.contains { $0.slot == .ST_L })
        let p = young(19)
        let found = planned(outlooks(p, .couldBeCover, slots: [at(.D_L, .possible)]), p, at: .ST_L)
        #expect(run(p, .low, outlooks: found).bySlot[.D_L] == [floor(1.07)])
        #expect(run(p, .medium, outlooks: found).bySlot.values.allSatisfy { $0.isEmpty })
        #expect(ImportanceRules.successors(players: [p], context: context(.medium, outlooks: found),
                                           parameters: parameters).isEmpty)
    }

    @Test func aPlannedSlotHeCannotPlayYetGivesTheFloorAlone() {
        // Planned at right back, which he cannot play today (no outlook there): the floor at left back, no more.
        let p = young(19)
        let found = planned(outlooks(p, .couldBeCover, slots: [at(.D_L, .possible)]), p, at: .D_R)
        let low = run(p, .low, outlooks: found)
        #expect(low.bySlot[.D_L] == [floor(1.07)] && low.bySlot[.D_R] == [])
        #expect(run(p, .medium, outlooks: found).bySlot.values.allSatisfy { $0.isEmpty })
    }

    @Test func aPlannedFirstChoiceIsNoSuccessor() {
        // First choice at his planned slot already: he has his matches, and only the floor at low.
        let p = young(19)
        let found = planned(outlooks(p, .couldBeCover, slots: [at(.D_L, nil, isFirstChoice: true)]), p, at: .D_L)
        #expect(run(p, .low, outlooks: found).bySlot[.D_L] == [floor(1.07)])
        #expect(run(p, .medium, outlooks: found).bySlot.values.allSatisfy { $0.isEmpty })
    }

    @Test func whereHeIsASuccessorByHisReachThatReasonStands() {
        let p = young(19)
        let found = planned(outlooks(p, .couldPassFirst, slots: [at(.D_L, .onCourse)]), p, at: .D_L)
        #expect(run(p, .low, outlooks: found).bySlot[.D_L]
                == [successor(1.15, "On course to pass Smith at left back: favoured for matches there (×1.15)")])
    }

    @Test func plannedPlayersComeFirstUnderTheCapAtMedium() {
        let a = Player.fixture(name: "Young A", age: 19, attributes: [.professionalism: 15], potentialAbility: 130)
        let b = Player.fixture(name: "Young B", age: 19, attributes: [.professionalism: 15], potentialAbility: 130)
        let c = Player.fixture(name: "Young C", age: 19, attributes: [.professionalism: 15], potentialAbility: 130)
        // A is closest and B next; C is furthest, and only possible at right back.
        var found: [PlayerID: Outlook] = [
            a.id: outlook(a, .couldPassFirst, slots: [at(.D_L, .close, rating: 100)]),
            b.id: outlook(b, .couldPassFirst, slots: [at(.ST_C, .onCourse, rating: 98)]),
            c.id: outlook(c, .couldPassFirst, slots: [at(.D_R, .possible, rating: 90)])]
        func favoured() -> Set<PlayerID> {
            ImportanceRules.successors(players: [c, b, a], context: context(.medium, outlooks: found), parameters: parameters)
        }
        #expect(favoured() == [a.id, b.id])
        // With C in the plan's first eleven at right back he takes the first of the two places, and the closest the other.
        found[c.id]!.plannedFirstAt = .D_R
        #expect(favoured() == [c.id, a.id])
    }

    /// The review's finding of 1 January 2027: a planned player whose band already makes him a successor at his
    /// planned slot was ranked as if unplanned, and lost his place under the cap to a closer player.
    @Test func aPlannedPlayerWhoIsCloseComesFirstUnderTheCapToo() {
        let a = Player.fixture(name: "Young A", age: 19, attributes: [.professionalism: 15], potentialAbility: 130)
        let b = Player.fixture(name: "Young B", age: 19, attributes: [.professionalism: 15], potentialAbility: 130)
        let c = Player.fixture(name: "Young C", age: 19, attributes: [.professionalism: 15], potentialAbility: 130)
        // All three are close; C is the furthest of them.
        var found: [PlayerID: Outlook] = [
            a.id: outlook(a, .couldPassFirst, slots: [at(.D_L, .close, rating: 103)]),
            b.id: outlook(b, .couldPassFirst, slots: [at(.ST_C, .close, rating: 102)]),
            c.id: outlook(c, .couldPassFirst, slots: [at(.D_R, .close, rating: 100)])]
        func favoured() -> Set<PlayerID> {
            ImportanceRules.successors(players: [c, b, a], context: context(.medium, outlooks: found), parameters: parameters)
        }
        #expect(favoured() == [a.id, b.id])
        found[c.id]!.plannedFirstAt = .D_R
        #expect(favoured() == [c.id, a.id])
        // His reason is still the one his band gives.
        #expect(run(c, .medium, outlooks: found, successorsFavoured: favoured()).bySlot[.D_R]
                == [successor(1.05, "Close to passing Smith at right back: favoured for matches there (×1.05)")])
        // Planned at a slot where he is no successor (he cannot play it), he is ranked as anyone is.
        found[c.id]!.plannedFirstAt = .ST_C
        #expect(favoured() == [a.id, b.id])
    }
}
