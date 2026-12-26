import Foundation
import Testing
@testable import LineupEngine

/// Where each player has most potential: his rating as a natural against the club's average there.
@Suite struct TrainingTargetsTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    static let rules = EngineParameters.fm27.trainingTargetRules.value

    func report(_ players: [Player], tactic: Tactic? = nil, kept: [PlayerID: KeptTrainingTarget] = [:]) throws -> TrainingTargetsReport {
        try TrainingTargets.report(tactic: tactic ?? self.tactic, players: players, ownClub: "Oxford City", kept: kept,
                                   catalog: catalog, profile: profile, parameters: .fm27)
    }

    func assignments() throws -> [SlotAssignment] { try tactic.assignments(catalog: catalog) }

    func natural(_ player: Player, _ slot: SlotID) throws -> Double {
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        return try engine.ratingIfNatural(for: player, in: try #require(try assignments().first { $0.slot == slot }))
    }

    /// A striker by his attributes, and nobody's idea of a centre-back.
    func forward(_ name: String = "Forward", all: Int = 8, squad: Squad = .u21, familiarity: [Position: Int] = [.defenderCentral: 20]) -> Player {
        .fixture(name: name, squad: squad, age: 17, all: all,
                 attributes: [.finishing: all + 7, .offTheBall: all + 7, .marking: 1, .tackling: 1, .positioning: 1], familiarity: familiarity)
    }

    @Test func theNumbersAreTheDesigns() {
        #expect(Self.rules == TrainingTargetRules(margin: 1, learnt: 16, otherHalf: 10, askFrom: 10))
    }

    /// Every margin is his rating as a natural less the mean of the outfield players', and the target is the largest.
    @Test func theTargetIsWhereHeIsFurthestAboveTheAverage() throws {
        let players = try PlannerFixture.squad() + [forward()]
        let r = try report(players)
        let id = forward().id
        let field = players.filter { $0.familiarity[.goalkeeper] != 20 }
        let margins = try #require(r.margins[id])
        #expect(margins.count == 10 && margins[.GK] == nil)
        for (slot, margin) in margins {
            let mean = try field.map { try natural($0, slot) }.reduce(0, +) / Double(field.count)
            #expect(abs(margin - (try natural(forward(), slot) - mean)) < 1e-6)
        }
        let target = try #require(r.targets[id])
        #expect(target.slot == .ST_C && target.ipPosition == .striker)
        #expect(target.aboveAverage == margins.values.max())
    }

    /// The highest rating and the largest excess over the average are not the same place for everyone.
    @Test func aHigherRatingElsewhereDoesNotWin() throws {
        // A squad of forwards raises the average up front: he rates highest there still, and stands out elsewhere.
        let forwards = (0..<12).map { forward("Forward \($0)", all: 12) }
        var him = forward("Him", all: 12)
        him.attributes.merge([.marking: 12, .tackling: 12, .positioning: 12]) { _, new in new }
        let r = try report(forwards + [.fixture(name: "Plain", all: 11), him])
        let highest = try #require(r.margins[him.id]).keys.sorted { $0.rawValue < $1.rawValue }.max { try natural(him, $0) < natural(him, $1) }
        let target = try #require(r.targets[him.id])
        #expect(target.slot != highest && [.defenderCentral, .defenderLeft, .defenderRight, .defensiveMidfielder].contains(target.ipPosition))
    }

    @Test func belowTheAverageEverywhereIsJudgedWhereHeIsLeastBelow() throws {
        let him = forward(all: 4)
        let r = try report(try PlannerFixture.squad() + [him])
        let margins = try #require(r.margins[him.id])
        #expect(margins.values.allSatisfy { $0 < 0 })
        #expect(r.targets[him.id]?.aboveAverage == margins.values.max())
    }

    @Test func familiarityOnlySettlesATie() throws {
        let squad = try PlannerFixture.squad()
        #expect(try report(squad + [forward(familiarity: [.defenderCentral: 20])]).targets[forward().id]?.slot == .ST_C)
        #expect(try report(squad + [forward(familiarity: [.striker: 20])]).targets[forward().id]?.slot == .ST_C)
        // Left and right are the same to play: the side he knows, then the tactic's order.
        let level = try report(squad + [forward()])
        let margins = try #require(level.margins[forward().id])
        #expect(abs(margins[.D_CL]! - margins[.D_CR]!) < 1e-9)
        let slots = try assignments()
        let left = try #require(slots.first { $0.slot == .AM_L }), right = try #require(slots.first { $0.slot == .AM_R })
        let same = [(left, 3.0), (right, 3.0)]
        func best(_ familiarity: [Position: Int]) -> SlotID? {
            TrainingTargets.best(same.map { (assignment: $0.0, margin: $0.1) }, for: .fixture(familiarity: familiarity))?.assignment.slot
        }
        #expect(best([:]) == .AM_L)
        #expect(best([.attackingMidRight: 5]) == .AM_R)
        #expect(best([.midfielderRight: 5]) == .AM_R)
        #expect(best([.attackingMidLeft: 5, .attackingMidRight: 5]) == .AM_L)
    }

    /// A kept target holds until another place is more than the margin better.
    @Test func aKeptTargetHoldsWithinTheMargin() throws {
        let slots = try assignments()
        let striker = try #require(slots.first { $0.slot == .ST_C }), wide = try #require(slots.first { $0.slot == .AM_L })
        let kept = KeptTrainingTarget(slot: .AM_L, position: .attackingMidLeft)
        func chosen(_ ahead: Double, kept: KeptTrainingTarget?) -> SlotID? {
            TrainingTargets.choose([(assignment: wide, margin: 2), (assignment: striker, margin: 2 + ahead)], kept: kept,
                                   for: .fixture(), margin: 1)?.assignment.slot
        }
        #expect(chosen(0.5, kept: nil) == .ST_C)
        #expect(chosen(0.5, kept: kept) == .AM_L)
        #expect(chosen(1, kept: kept) == .AM_L)
        #expect(chosen(1.01, kept: kept) == .ST_C)
        // The slot has gone, the position has not; then both have.
        #expect(chosen(0.5, kept: KeptTrainingTarget(slot: .AM_CL, position: .attackingMidLeft)) == .AM_L)
        #expect(chosen(0.5, kept: KeptTrainingTarget(slot: .WB_L, position: .wingBackLeft)) == .ST_C)
        // And through the report, with what it gives back to keep.
        let squad = try PlannerFixture.squad() + [forward()]
        let target = try #require(try report(squad).targets[forward().id])
        #expect(target.kept == KeptTrainingTarget(slot: .ST_C, position: .striker))
        #expect(try report(squad, kept: [forward().id: target.kept]).targets[forward().id] == target && !target.isHeld)
        // Held a little behind another place, it says so.
        let slotsBehind = try report(squad).margins.sorted { $0.key.key < $1.key.key }.lazy.compactMap { id, margins in
            margins.sorted { $0.key.rawValue < $1.key.rawValue }.first {
                let behind = margins.values.max()! - $0.value
                return behind > 0.01 && behind < 1
            }.map { (id, $0.key) }
        }
        let (id, slot) = try #require(slotsBehind.first)
        let position = try #require(slots.first { $0.slot == slot }).ipPosition
        let held = try #require(try report(squad, kept: [id: KeptTrainingTarget(slot: slot, position: position)]).targets[id])
        #expect(held.slot == slot && held.isHeld)
    }

    @Test func goalkeepersAreJudgedInGoalAgainstGoalkeepers() throws {
        let players = try PlannerFixture.squad()
        let r = try report(players)
        let first = PlannerFixture.id(.GK, "first"), second = PlannerFixture.id(.GK, "second")
        #expect(r.targets[first]?.slot == .GK && r.margins[first]?.count == 1)
        #expect(abs(try #require(r.targets[first]?.aboveAverage) + (try #require(r.targets[second]?.aboveAverage))) < 1e-9)
        #expect(r.targets.filter { $0.value.slot == .GK }.count == 2)
    }

    @Test func theAverageIsOfTheClubsOwnPlayers() throws {
        let squad = try PlannerFixture.squad() + [forward()]
        let id = forward().id
        let before = try #require(try report(squad).margins[id]?[.ST_C])
        let star = { (club: String, loanedTo: String?, injured: Bool) in
            Player.fixture(name: "Star", all: 20, isInjured: injured, club: club, loanedTo: loanedTo)
        }
        // On loan here: he does not count, though he has a target of his own.
        let borrowed = try report(squad + [star("Other", "Oxford City", false)])
        #expect(borrowed.margins[id]?[.ST_C] == before && borrowed.targets.count == squad.count + 1)
        // Out on loan, or injured: he counts.
        #expect(try #require(try report(squad + [star("Oxford City", "Other", false)]).margins[id]?[.ST_C]) < before)
        #expect(try #require(try report(squad + [star("Oxford City", nil, true)]).margins[id]?[.ST_C]) < before)
    }

    @Test func theOrderOfThePlayersChangesNothing() throws {
        let players = try PlannerFixture.squad() + [forward()]
        #expect(try report(players) == report(players.reversed()))
    }

    @Test func aMissingFamiliarityIsAnError() throws {
        var him = forward()
        him.familiarity[.striker] = nil
        #expect(throws: RatingError.missingFamiliarity(player: him.name, position: .striker)) {
            try report(try PlannerFixture.squad() + [him])
        }
    }
}
