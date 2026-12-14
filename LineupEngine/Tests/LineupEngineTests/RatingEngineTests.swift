import Foundation
import Testing
@testable import LineupEngine

@Suite struct RatingEngineTests {
    static let carried = try! RatingProfile.carriedOver()
    static let fm27 = try! RatingProfile.engineTests()
    let engine = RatingEngine(profile: Self.carried, parameters: .fm27, configuration: .fm27)
    let reference = RatingEngine(profile: Self.carried, parameters: .fm27, configuration: .fm26Reference)
    let thresholdsOn = RatingEngine(profile: Self.carried, parameters: .fm27, configuration: .thresholdsOn)
    let fm27Engine = RatingEngine(profile: Self.fm27, parameters: .fm27, configuration: .fm27)
    let dc = Position.defenderCentral, aml = Position.attackingMidLeft, ml = Position.midfielderLeft

    func slot(_ id: SlotID) throws -> SlotAssignment {
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let found = try tactic.assignments(catalog: RoleCatalog.fm27()).first { $0.slot == id }
        return try #require(found)
    }

    // MARK: - The weaker foot

    var footEngine: RatingEngine {
        RatingEngine(profile: Self.carried.with(weakerFootWeight: 0.25, at: [dc]), parameters: .fm27, configuration: .fm27)
    }

    func positionScore(_ engine: RatingEngine, feet left: Int, _ right: Int) throws -> Double {
        let player = Player.fixture(attributes: [.leftFoot: left, .rightFoot: right], familiarity: [dc: 20])
        return try engine.rating(for: player, in: try slot(.D_CL)).inPossession.positionScore
    }

    @Test func weakerFootRaisesThePositionScoreByItsShare() throws {
        let total = Self.carried.tables.positionWeights[dc]!.sorted { $0.key.rawValue < $1.key.rawValue }.reduce(0) { $0 + $1.value }
        let strong = try positionScore(footEngine, feet: 20, 20), weak = try positionScore(footEngine, feet: 20, 1)
        #expect(abs((strong - weak) - 100 * 0.25 / (total + 0.25)) < 1e-9)
    }

    @Test func strongerFootChangesNothing() throws {
        #expect(try positionScore(footEngine, feet: 20, 8) == positionScore(footEngine, feet: 12, 8))
    }

    @Test func footWeightAtAnotherPositionChangesNothingHere() throws {
        let elsewhere = RatingEngine(profile: Self.carried.with(weakerFootWeight: 0.25, at: [aml]), parameters: .fm27,
                                     configuration: .fm27)
        #expect(try positionScore(elsewhere, feet: 20, 20) == positionScore(elsewhere, feet: 1, 1))
    }

    @Test func profileWithoutAFootWeightIgnoresBothFeet() throws {
        #expect(try positionScore(engine, feet: 20, 20) == positionScore(engine, feet: 1, 1))
    }

    @Test func missingFootIsAnErrorNamingThePlayerAndTheColumn() throws {
        var player = Player.fixture(name: "Footless", familiarity: [dc: 20])
        player.attributes[.leftFoot] = nil
        #expect(throws: RatingError.missingAttribute(player: "Footless", attribute: .leftFoot)) {
            try footEngine.rating(for: player, in: try slot(.D_CL))
        }
        #expect(throws: Never.self) { try engine.rating(for: player, in: try slot(.D_CL)) }
    }

    @Test func allTensGivesAPositionScoreOfFortySevenPointFour() throws {
        // every attribute 10 gives n = 9/19; a natural centre-back in the sample tactic's D_CL slot
        let cb = Player.fixture(all: 10, familiarity: [dc: 20])
        let r = (try engine.rating(for: cb, in: try slot(.D_CL)))
        #expect(abs(r.inPossession.positionScore - 47.368) < 0.01)
        #expect(r.inPossession.familiarityFactor == 1.0 && r.ipWeight == 0.5)
    }

    @Test func higherKeyAttributeRaisesTheRating() throws {
        let base = Player.fixture(familiarity: [dc: 20])
        let passer = Player.fixture(attributes: [.passing: 15], familiarity: [dc: 20])
        let finisher = Player.fixture(attributes: [.finishing: 15], familiarity: [dc: 20])
        let s = try slot(.D_CL)
        let before = (try engine.rating(for: base, in: s))
        #expect((try engine.rating(for: passer, in: s)).value > before.value)
        #expect((try engine.rating(for: finisher, in: s)).value == before.value)
    }

    // MARK: - Familiarity

    /// The same player with every attribute one lower, the feet left alone.
    func oneLower(_ player: Player) -> Player {
        var lower = player
        for (attribute, value) in player.attributes where attribute != .leftFoot && attribute != .rightFoot {
            lower.attributes[attribute] = max(1, value - 1)
        }
        return lower
    }

    /// The curve times 0.85, the size of a slot that is not a striker's.
    @Test(arguments: [(18, 0.0884), (15, 0.221), (12, 0.3893), (10, 0.5015), (5, 0.646), (1, 0.765)])
    func outOfPositionCostsThatManyPointsOfHisOwnRating(_ familiarity: Int, _ cost: Double) throws {
        let s = try slot(.D_CL)
        let natural = Player.fixture(all: 12, familiarity: [dc: 20])
        let base = try engine.rating(for: natural, in: s).inPossession.base
        let lowered = try engine.rating(for: oneLower(natural), in: s).inPossession.base
        let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [dc: familiarity]), in: s).inPossession
        #expect(r.familiarity == familiarity && r.base == base)
        #expect(lowered < base)
        #expect(abs(r.value - (base - cost * (base - lowered))) < 1e-9)
    }

    @Test func aNaturalKeepsHisWholeRating() throws {
        let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [dc: 20]), in: try slot(.D_CL)).inPossession
        #expect(r.familiarityFactor == 1.0 && r.value == r.base)
    }

    @Test func bothPhasesPayOneCostAndTheOutOfPossessionRatingCarriesMoreOfIt() throws {
        // AM_L slot: in possession AM (L), out of possession M (L)
        let s = try slot(.AM_L)
        let ipLow = try engine.rating(for: Player.fixture(familiarity: [aml: 1, ml: 20]), in: s)
        let oopLow = try engine.rating(for: Player.fixture(familiarity: [aml: 20, ml: 1]), in: s)
        let both = try engine.rating(for: Player.fixture(familiarity: [aml: 20, ml: 20]), in: s)
        #expect(ipLow.inPossession.familiarityFactor < 1 && ipLow.outOfPossession.familiarityFactor < 1)
        // A low out-of-possession rating costs more than a low in-possession one (Study 48: 0.6 against 0.4).
        #expect(oopLow.value < ipLow.value && ipLow.value < both.value)
        #expect(ipLow.inPossession.familiarity == 1 && ipLow.outOfPossession.familiarity == 20)
        #expect(both.ipWeight == 0.7)
    }

    /// The attribute points a slot's two phases each lost, for a player with these two ratings at the AM_L slot.
    func lostAtLeftAttackingMidfield(ip: Int, oop: Int) throws -> (ip: Double, oop: Double) {
        let s = try slot(.AM_L)
        let lower = try engine.rating(for: oneLower(Player.fixture(all: 12, familiarity: [aml: 20, ml: 20])), in: s)
        let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [aml: ip, ml: oop]), in: s)
        return (pointsLost(r.inPossession, oneLower: lower.inPossession), pointsLost(r.outOfPossession, oneLower: lower.outOfPossession))
    }

    /// One rating low beside a natural one: its share of the curve's cost at 10, whatever it is under 10, times the
    /// slot's 0.85. In possession 0.4 x 0.59 x 0.85, out of possession 0.6 x 0.59 x 0.85.
    @Test(arguments: [10, 7, 5, 1])
    func oneLowRatingBesideANaturalOneIsReadAsTen(_ low: Int) throws {
        let ipLow = try lostAtLeftAttackingMidfield(ip: low, oop: 20)
        #expect(abs(ipLow.ip - 0.2006) < 1e-9 && abs(ipLow.oop - 0.2006) < 1e-9, "\(ipLow)")
        let oopLow = try lostAtLeftAttackingMidfield(ip: 20, oop: low)
        #expect(abs(oopLow.ip - 0.3009) < 1e-9 && abs(oopLow.oop - 0.3009) < 1e-9, "\(oopLow)")
    }

    @Test func aRatingOverTenBesideANaturalOneCostsItsOwnShare() throws {
        // 12 is over the floor: 0.4 x 0.458 x 0.85 in possession, 0.6 x 0.458 x 0.85 out.
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 12, oop: 20).ip - 0.15572) < 1e-9)
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 20, oop: 12).ip - 0.23358) < 1e-9)
    }

    @Test func theFloorNeedsTheOtherRatingAtFifteen() throws {
        // The other rating at 15: the low one is read as 10. (0.4 x 0.26 + 0.6 x 0.59) x 0.85.
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 15, oop: 1).ip - 0.3893) < 1e-9)
        // At 14 it is not: (0.4 x 0.326 + 0.6 x 0.90) x 0.85.
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 14, oop: 1).ip - 0.56984) < 1e-9)
        // The same the other way round: (0.4 x 0.59 + 0.6 x 0.26) x 0.85 and (0.4 x 0.90 + 0.6 x 0.326) x 0.85.
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 1, oop: 15).ip - 0.3332) < 1e-9)
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 1, oop: 14).ip - 0.47226) < 1e-9)
    }

    @Test func bothRatingsLowPayTheWholeCurveWithNoFloor() throws {
        // 0.90 x 0.85 at 1 and 0.59 x 0.85 at 10: the shares add up to the whole.
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 1, oop: 1).ip - 0.765) < 1e-9)
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 10, oop: 10).oop - 0.5015) < 1e-9)
        // Two natural ratings lose nothing.
        #expect(try lostAtLeftAttackingMidfield(ip: 20, oop: 20).ip == 0)
    }

    /// The attribute points the in-possession phase lost at the left back's slot, which is left back in both phases.
    func lostAtLeftBack(_ familiarity: [Position: Int]) throws -> Double {
        let s = try slot(.D_L), dl = Position.defenderLeft
        #expect(s.ipPosition == dl && s.oopPosition == dl)
        let lower = try engine.rating(for: oneLower(Player.fixture(all: 12, familiarity: [dl: 20])), in: s)
        let r = try engine.rating(for: Player.fixture(all: 12, familiarity: familiarity), in: s)
        return pointsLost(r.inPossession, oneLower: lower.inPossession)
    }

    /// A centre back at left back, a related position (Study 48): a rating under 10 there counts as 10, 0.59 x 0.85.
    @Test(arguments: [1, 5, 9, 10])
    func aNaturalInARelatedPositionIsChargedAsIfRatedTen(_ rating: Int) throws {
        #expect(abs(try lostAtLeftBack([.defenderLeft: rating, dc: 20]) - 0.5015) < 1e-9)
        #expect(abs(try lostAtLeftBack([.defenderLeft: rating, dc: 15]) - 0.5015) < 1e-9)
    }

    @Test func aRelatedPositionChangesNothingFromTenUp() throws {
        // 12: 0.458 x 0.85 with a related natural position and without.
        #expect(abs(try lostAtLeftBack([.defenderLeft: 12, dc: 20]) - 0.3893) < 1e-9)
        #expect(abs(try lostAtLeftBack([.defenderLeft: 12, .striker: 20]) - 0.3893) < 1e-9)
    }

    @Test func anUnrelatedOrNearlyNaturalPositionLeavesTheWholeCost() throws {
        // A striker at left back, and a centre back rated 14 there, pay the curve at 1: 0.90 x 0.85.
        #expect(abs(try lostAtLeftBack([.defenderLeft: 1, .striker: 20]) - 0.765) < 1e-9)
        #expect(abs(try lostAtLeftBack([.defenderLeft: 1, dc: 14]) - 0.765) < 1e-9)
        // The other full back is not a related position.
        #expect(abs(try lostAtLeftBack([.defenderLeft: 1, .defenderRight: 20]) - 0.765) < 1e-9)
    }

    @Test func aRelatedPositionCountsForTheRatingItIsRelatedTo() throws {
        // AM_L slot (AM L in possession, M L out): a central attacking midfielder is related to AM L and not to M L.
        // (0.4 x 0.59 + 0.6 x 0.90) x 0.85.
        let s = try slot(.AM_L)
        let lower = try engine.rating(for: oneLower(Player.fixture(all: 12, familiarity: [aml: 20, ml: 20])), in: s)
        let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [aml: 1, ml: 1, .attackingMidCentral: 20]), in: s)
        #expect(abs(pointsLost(r.inPossession, oneLower: lower.inPossession) - 0.6596) < 1e-9)
        // A central midfielder is related to M L and not to AM L: (0.4 x 0.90 + 0.6 x 0.59) x 0.85.
        let m = try engine.rating(for: Player.fixture(all: 12, familiarity: [aml: 1, ml: 1, .midfielderCentral: 20]), in: s)
        #expect(abs(pointsLost(m.inPossession, oneLower: lower.inPossession) - 0.6069) < 1e-9)
    }

    @Test func aRuleWithHalfSharesAndNoFloorChargesTheMean() throws {
        // The rule until Study 48's second run: half the curve at 1, 0.45, with sizes of one.
        var parameters = EngineParameters.fm27
        let shipped = parameters.familiarityCost.value
        parameters.familiarityCost = Parameter(FamiliarityCost(points: shipped.points, atStriker: 1, elsewhere: 1), .derived, source: "test")
        let mean = RatingEngine(profile: Self.carried, parameters: parameters, configuration: .fm27)
        let s = try slot(.AM_L)
        let lower = try mean.rating(for: oneLower(Player.fixture(all: 12, familiarity: [aml: 20, ml: 20])), in: s)
        for familiarity in [[aml: 1, ml: 20], [aml: 20, ml: 1]] {
            let r = try mean.rating(for: Player.fixture(all: 12, familiarity: familiarity), in: s)
            #expect(abs(pointsLost(r.inPossession, oneLower: lower.inPossession) - 0.45) < 1e-9)
        }
    }

    @Test func aSlotOfOnePositionLosesTheCurvesCostInBothPhases() throws {
        let s = try slot(.D_CL), natural = Player.fixture(familiarity: [dc: 20])
        let base = try engine.rating(for: natural, in: s).value, lowered = try engine.rating(for: oneLower(natural), in: s).value
        let out = try engine.rating(for: Player.fixture(familiarity: [dc: 10]), in: s)
        #expect(abs(out.value - (base - 0.5015 * (base - lowered))) < 1e-9)
        #expect(out.inPossession.familiarityFactor < 1 && out.outOfPossession.familiarityFactor < 1)
    }

    /// The attribute points a phase lost to his position ratings: what it lost, over what one point on every
    /// attribute is worth to it.
    func pointsLost(_ phase: PhaseRating, oneLower: PhaseRating) -> Double {
        (phase.base - phase.value) / (phase.base - oneLower.base)
    }

    @Test(arguments: [(15, 0.416), (10, 0.944), (1, 1.44)])
    func aStrikersSlotCostsOnePointSixTimesTheCurve(_ familiarity: Int, _ cost: Double) throws {
        let s = try slot(.ST_C), st = Position.striker
        #expect(s.ipPosition == st && s.oopPosition == st)
        let lower = try engine.rating(for: oneLower(Player.fixture(all: 12, familiarity: [st: 20])), in: s)
        let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [st: familiarity]), in: s)
        #expect(abs(pointsLost(r.inPossession, oneLower: lower.inPossession) - cost) < 1e-9)
        #expect(abs(pointsLost(r.outOfPossession, oneLower: lower.outOfPossession) - cost) < 1e-9)
    }

    @Test func aNaturalAtAStrikersSlotKeepsHisWholeRating() throws {
        let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [.striker: 20]), in: try slot(.ST_C))
        #expect(r.inPossession.familiarityFactor == 1.0 && r.outOfPossession.familiarityFactor == 1.0)
        #expect(r.inPossession.value == r.inPossession.base)
    }

    @Test func theInPossessionPositionDecidesTheSize() throws {
        // A slot that is striker with the ball and centre-back without it, and the reverse. His ratings are 10 at
        // both, so the shared cost is the curve's 0.59 either way.
        let st = try slot(.ST_C), back = try slot(.D_CL), striker = Position.striker, am = Position.defenderCentral
        let forward = SlotAssignment(slot: .ST_C, ipPosition: st.ipPosition, ipRole: st.ipRole,
                                     oopSlot: .D_CL, oopPosition: back.oopPosition, oopRole: back.oopRole)
        let dropping = SlotAssignment(slot: .D_CL, ipPosition: back.ipPosition, ipRole: back.ipRole,
                                      oopSlot: .ST_C, oopPosition: st.oopPosition, oopRole: st.oopRole)
        let natural = Player.fixture(all: 12, familiarity: [striker: 20, am: 20])
        let out = Player.fixture(all: 12, familiarity: [striker: 10, am: 10])
        for (assignment, size) in [(forward, 1.6), (dropping, 0.85)] {
            let lower = try engine.rating(for: oneLower(natural), in: assignment)
            let r = try engine.rating(for: out, in: assignment)
            #expect(abs(pointsLost(r.inPossession, oneLower: lower.inPossession) - size * 0.59) < 1e-9)
            #expect(abs(pointsLost(r.outOfPossession, oneLower: lower.outOfPossession) - size * 0.59) < 1e-9)
        }
    }

    /// An attacking midfielder centre in possession pays the striker's size (Study 48's last run): 1.6 times the curve.
    @Test(arguments: [(15, 0.416), (10, 0.944), (1, 1.44)])
    func anAttackingMidfielderCentresSlotCostsOnePointSixTimesTheCurve(_ familiarity: Int, _ cost: Double) throws {
        let s = try slot(.AM_C), am = Position.attackingMidCentral
        #expect(s.ipPosition == am && s.oopPosition == am)
        let lower = try engine.rating(for: oneLower(Player.fixture(all: 12, familiarity: [am: 20])), in: s)
        let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [am: familiarity]), in: s)
        #expect(abs(pointsLost(r.inPossession, oneLower: lower.inPossession) - cost) < 1e-9)
        #expect(abs(pointsLost(r.outOfPossession, oneLower: lower.outOfPossession) - cost) < 1e-9)
    }

    @Test func theSlotsBesideHimPayTheOrdinarySize() throws {
        // AM_L (AM L in possession, M L out) at ratings of 10: 0.59 x 0.85, not the striker's size.
        #expect(abs(try lostAtLeftAttackingMidfield(ip: 10, oop: 10).ip - 0.5015) < 1e-9)
    }

    @Test func sizesOfOneLeaveTheCurveAsItIs() throws {
        var parameters = EngineParameters.fm27
        let shipped = parameters.familiarityCost.value
        parameters.familiarityCost = Parameter(FamiliarityCost(points: shipped.points, atStriker: 1, elsewhere: 1), .derived, source: "test")
        let plain = RatingEngine(profile: Self.carried, parameters: parameters, configuration: .fm27)
        let s = try slot(.ST_C), st = Position.striker
        let lower = try plain.rating(for: oneLower(Player.fixture(all: 12, familiarity: [st: 20])), in: s)
        let r = try plain.rating(for: Player.fixture(all: 12, familiarity: [st: 10]), in: s)
        #expect(abs(pointsLost(r.inPossession, oneLower: lower.inPossession) - 0.59) < 1e-9)
    }

    @Test func aPhaseRatedNothingLosesNothingAndTheOtherStillPays() throws {
        // AM_L slot. Every attribute 1 rates nothing; one attribute that counts in possession only is raised.
        let s = try slot(.AM_L)
        let found = try Attribute.allCases.lazy.map { Player.fixture(all: 1, attributes: [$0: 15], familiarity: [aml: 1, ml: 1]) }
            .first { p in
                let r = try engine.rating(for: p, in: s)
                return r.inPossession.base > 0 && r.outOfPossession.base == 0
            }
        let r = try engine.rating(for: try #require(found), in: s)
        #expect(r.outOfPossession.familiarityFactor == 1.0 && r.outOfPossession.value == 0)
        #expect(r.inPossession.familiarityFactor < 1 && r.inPossession.value > 0)
    }

    @Test func theFeetAreLeftAloneWhenTheCostIsRead() throws {
        let s = try slot(.D_CL)
        let natural = Player.fixture(attributes: [.leftFoot: 6, .rightFoot: 20], familiarity: [dc: 20])
        let base = try footEngine.rating(for: natural, in: s).inPossession.base
        let lowered = try footEngine.rating(for: oneLower(natural), in: s).inPossession.base
        let out = Player.fixture(attributes: [.leftFoot: 6, .rightFoot: 20], familiarity: [dc: 10])
        #expect(abs(try footEngine.rating(for: out, in: s).inPossession.value - (base - 0.5015 * (base - lowered))) < 1e-9)
    }

    @Test func aRatingOfNothingLosesNothing() throws {
        let r = try engine.rating(for: Player.fixture(all: 1, familiarity: [dc: 1]), in: try slot(.D_CL)).inPossession
        #expect(r.base == 0 && r.familiarityFactor == 1.0 && r.value == 0)
    }

    @Test(arguments: [(20, 1.0), (12, 0.80), (9, 0.60), (1, 0.10)])
    func theGoalkeepersPositionKeepsTheSteps(_ familiarity: Int, _ factor: Double) throws {
        let p = Player.fixture(familiarity: [.goalkeeper: familiarity])
        #expect(try engine.rating(for: p, in: try slot(.GK)).inPossession.familiarityFactor == factor)
    }

    @Test func aGoalkeeperOutfieldKeepsTheStepsAndTheLineIsTen() throws {
        let s = try slot(.D_CL)
        let keeper = Player.fixture(familiarity: [.goalkeeper: 10, dc: 1]), almost = Player.fixture(familiarity: [.goalkeeper: 9, dc: 1])
        var unrated = Player.fixture(familiarity: [dc: 1])
        unrated.familiarity[.goalkeeper] = nil
        #expect(try engine.rating(for: keeper, in: s).inPossession.familiarityFactor == 0.10)
        #expect(try engine.rating(for: almost, in: s).inPossession.familiarityFactor > 0.5)
        #expect(try engine.rating(for: unrated, in: s).inPossession.familiarityFactor
                == engine.rating(for: almost, in: s).inPossession.familiarityFactor)
    }

    @Test(arguments: [FamiliarityCost(perPoint: -1, heldAt: 5), FamiliarityCost(points: [], atStriker: 1, elsewhere: 1),
                      FamiliarityCost(points: [CostPoint(x: 10, points: 1), CostPoint(x: 10, points: 2)], atStriker: 1, elsewhere: 1),
                      FamiliarityCost(points: [CostPoint(x: 20, points: 0), CostPoint(x: 1, points: -1)], atStriker: 1, elsewhere: 1),
                      FamiliarityCost(points: [CostPoint(x: 20, points: 0), CostPoint(x: 1, points: .nan)], atStriker: 1, elsewhere: 1),
                      FamiliarityCost(points: [CostPoint(x: 21, points: 0), CostPoint(x: 1, points: 1)], atStriker: 1, elsewhere: 1),
                      FamiliarityCost(points: [CostPoint(x: 20, points: 0), CostPoint(x: 1, points: 1)], atStriker: 1, elsewhere: 0),
                      FamiliarityCost(points: [CostPoint(x: 20, points: 0), CostPoint(x: 1, points: 1)], atStriker: -2, elsewhere: 1)])
    func aRuleTheCheckRejectsCostsNothing(_ rule: FamiliarityCost) throws {
        var parameters = EngineParameters.fm27
        parameters.familiarityCost = Parameter(rule, .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters).contains { $0.contains("familiarityCost") })
        #expect(!FitnessModel.problems(in: .fm27).contains { $0.contains("familiarityCost") })
        let broken = RatingEngine(profile: Self.carried, parameters: parameters, configuration: .fm27)
        #expect(try broken.rating(for: Player.fixture(familiarity: [dc: 1]), in: try slot(.D_CL)).inPossession.familiarityFactor == 1.0)
    }

    @Test func theReferenceKeepsTheStepsInEachPhase() throws {
        // AM_L slot: in possession AM (L), out of possession M (L)
        let both = Player.fixture(familiarity: [aml: 20, ml: 20])
        let ipOnly = Player.fixture(familiarity: [aml: 20, ml: 9])
        let a = (try reference.rating(for: both, in: try slot(.AM_L))), b = (try reference.rating(for: ipOnly, in: try slot(.AM_L)))
        #expect(b.inPossession.value == a.inPossession.value)
        #expect(b.outOfPossession.familiarityFactor == 0.60)
        #expect(b.value < a.value)
        #expect(a.ipWeight == 0.7)
    }

    @Test(arguments: [(20, 1.0), (18, 1.0), (17, 0.95), (15, 0.95), (14, 0.90), (13, 0.90), (12, 0.80), (10, 0.80),
                      (9, 0.60), (8, 0.60), (7, 0.35), (5, 0.35), (4, 0.10), (1, 0.10)])
    func theReferenceKeepsEachStep(_ familiarity: Int, _ factor: Double) throws {
        let p = Player.fixture(familiarity: [dc: familiarity])
        let r = (try reference.rating(for: p, in: try slot(.D_CL)))
        #expect(r.inPossession.familiarity == familiarity)
        #expect(r.inPossession.familiarityFactor == factor)
        #expect(abs(r.inPossession.value - r.inPossession.base * factor) < 1e-9)
    }

    @Test func thresholdShortfallCostsTwoPercentPerPointDownToEightyPercent() throws {
        // Channel Forward thresholds: Acceleration 14, Pace 14, Off The Ball 13
        let st = Position.striker
        let s = try slot(.ST_C)
        let met = Player.fixture(attributes: [.acceleration: 14, .pace: 14, .offTheBall: 13], familiarity: [st: 20])
        let short = Player.fixture(attributes: [.acceleration: 12, .pace: 14, .offTheBall: 13], familiarity: [st: 20])
        let broken = Player.fixture(attributes: [.acceleration: 1, .pace: 1, .offTheBall: 1], familiarity: [st: 20])
        #expect((try thresholdsOn.rating(for: met, in: s)).inPossession.thresholdFactor == 1.0)
        #expect(abs((try thresholdsOn.rating(for: short, in: s)).inPossession.thresholdFactor - 0.96) < 1e-9)
        #expect(abs((try thresholdsOn.rating(for: broken, in: s)).inPossession.thresholdFactor - 0.80) < 1e-9)
    }

    @Test func thresholdsDoNotApplyInTheFM27Configuration() throws {
        // Channel Forward, Acceleration 12 against a threshold of 14.
        let short = Player.fixture(attributes: [.acceleration: 12, .pace: 14, .offTheBall: 13], familiarity: [.striker: 20])
        let s = try slot(.ST_C)
        #expect(RatingConfiguration.fm27.appliesRoleThresholds == false)
        #expect(RatingConfiguration.fm26Reference.appliesRoleThresholds == true)
        let off = try engine.rating(for: short, in: s), on = try thresholdsOn.rating(for: short, in: s)
        #expect(off.inPossession.thresholdFactor == 1.0)
        #expect(abs(on.inPossession.thresholdFactor - 0.96) < 1e-9)
        #expect(abs(on.inPossession.base - off.inPossession.base * 0.96) < 1e-9)
        // The FM27 profile has no thresholds to apply even when they are switched on.
        let fm27On = RatingEngine(profile: Self.fm27, parameters: .fm27, configuration: .thresholdsOn)
        #expect(try fm27On.rating(for: short, in: s).inPossession.thresholdFactor == 1.0)
    }

    @Test func aPlayerBelowAThresholdNoLongerLosesHisPlaceBecauseOfIt() throws {
        // ST_C: Channel Forward (Acceleration 14, Pace 14, Off The Ball 13) in possession,
        // Centre Forward (Finishing 14, Off The Ball 13) out of it.
        let s = try slot(.ST_C)
        let meets = Player.fixture(name: "Meets", all: 10, attributes: [.acceleration: 14, .pace: 14, .offTheBall: 13, .finishing: 14],
                                   familiarity: [.striker: 20])
        let below = Player.fixture(name: "Below", all: 12, attributes: [.acceleration: 12, .pace: 12, .offTheBall: 12, .finishing: 12],
                                   familiarity: [.striker: 20])
        #expect(try engine.rating(for: below, in: s).inPossession.positionScore > engine.rating(for: meets, in: s).inPossession.positionScore)
        #expect(try engine.rating(for: below, in: s).inPossession.roleScore > engine.rating(for: meets, in: s).inPossession.roleScore)
        #expect(try engine.rating(for: below, in: s).value > engine.rating(for: meets, in: s).value)
        #expect(try thresholdsOn.rating(for: below, in: s).value < thresholdsOn.rating(for: meets, in: s).value)
    }

    @Test func keyOnlyRoleScoreIgnoresPreferableExceptAsATieBreak() throws {
        let catalog = try RoleCatalog.fm27()
        let dlp = try catalog.role(named: "Deep-Lying Playmaker", phase: .inPossession, at: .defensiveMidfielder)
        let s = SlotAssignment(slot: .DM_L, ipPosition: .defensiveMidfielder, ipRole: dlp, oopSlot: .DM_L,
                               oopPosition: .defensiveMidfielder,
                               oopRole: try catalog.role(named: "Defensive Midfielder", phase: .outOfPossession, at: .defensiveMidfielder))
        func roleScore(_ attributes: [Attribute: Int]) throws -> Double {
            try fm27Engine.rating(for: Player.fixture(attributes: attributes, familiarity: [.defensiveMidfielder: 20]), in: s)
                .inPossession.roleScore
        }
        let base = try roleScore([:])
        let preferableUp = try roleScore(Dictionary(uniqueKeysWithValues: dlp.preferable.map { ($0, 20) }))
        let keyUp = try roleScore(Dictionary(uniqueKeysWithValues: dlp.key.map { ($0, 20) }))
        #expect(preferableUp > base)
        #expect(preferableUp - base <= 5)
        #expect(keyUp - base > 5)
        // Equal on key attributes: the preferable attributes decide.
        let better = try roleScore(Dictionary(uniqueKeysWithValues: dlp.preferable.map { ($0, 14) }))
        let worse = try roleScore(Dictionary(uniqueKeysWithValues: dlp.preferable.map { ($0, 11) }))
        #expect(better > worse)
        // The carried-over rule gives preferable attributes far more than a tie-break.
        let carriedBase = try engine.rating(for: Player.fixture(familiarity: [.defensiveMidfielder: 20]), in: s).inPossession.roleScore
        let carriedUp = try engine.rating(for: Player.fixture(attributes: Dictionary(uniqueKeysWithValues: dlp.preferable.map { ($0, 20) }),
                                                              familiarity: [.defensiveMidfielder: 20]), in: s).inPossession.roleScore
        #expect(carriedUp - carriedBase > 5)
    }

    @Test func theTieBreakRuleFallsBackWhenAListIsEmpty() throws {
        let p = Player.fixture(attributes: [.passing: 20, .vision: 1], familiarity: [.attackingMidLeft: 20])
        func score(key: [Attribute], preferable: [Attribute]) throws -> Double {
            try fm27Engine.rating(for: p, in: probe(.attackingMidLeft, key: key, preferable: preferable)).inPossession.roleScore
        }
        #expect(try score(key: [.passing], preferable: []) == 100)          // key mean alone
        #expect(try score(key: [], preferable: [.passing]) == 100)          // preferable mean alone
        #expect(try score(key: [], preferable: []) == 50)                   // the empty-role score
        #expect(abs(try score(key: [.passing], preferable: [.vision]) - 95) < 1e-9)   // 0.95 × 100 + 0.05 × 0
        // A preferable attribute that is also key counts once, as key.
        #expect(try score(key: [.passing], preferable: [.passing]) == 100)
    }

    @Test func theTwoProfilesRateAFastWeakPasserDifferently() throws {
        let catalog = try RoleCatalog.fm27()
        let s = SlotAssignment(
            slot: .DM_L, ipPosition: .defensiveMidfielder,
            ipRole: try catalog.role(named: "Deep-Lying Playmaker", phase: .inPossession, at: .defensiveMidfielder),
            oopSlot: .DM_L, oopPosition: .defensiveMidfielder,
            oopRole: try catalog.role(named: "Defensive Midfielder", phase: .outOfPossession, at: .defensiveMidfielder))
        let fast = Player.fixture(name: "Fast", attributes: [.pace: 18, .acceleration: 18, .passing: 5, .technique: 5],
                                  familiarity: [.defensiveMidfielder: 20])
        let passer = Player.fixture(name: "Passer", attributes: [.pace: 5, .acceleration: 5, .passing: 18, .technique: 18],
                                    familiarity: [.defensiveMidfielder: 20])
        let fm27Gap = try fm27Engine.rating(for: fast, in: s).value - fm27Engine.rating(for: passer, in: s).value
        let carriedGap = try engine.rating(for: fast, in: s).value - engine.rating(for: passer, in: s).value
        #expect(fm27Gap > 0)
        #expect(carriedGap < fm27Gap)
    }

    @Test func positionalEmphasisChangesWhoRatesHigherAtAPosition() throws {
        // Identical but for Jumping Reach and Pace, compared on the position score alone (the roles read both). The
        // standard's emphasis (Purity's measurement at D (C), where Jumping Reach counts for about 1.8 times its base weight
        // and Pace for about 0.8) favours the header at D (C); at AM (L), where FM26 weighs Jumping Reach nowhere, the
        // sprinter leads. With no emphasis at all, Pace's much larger base weight puts the sprinter ahead at both.
        let header = Player.fixture(name: "Header", attributes: [.jumpingReach: 18, .pace: 1], familiarity: [dc: 20, aml: 20])
        let sprinter = Player.fixture(name: "Sprinter", attributes: [.jumpingReach: 1, .pace: 18], familiarity: [dc: 20, aml: 20])
        var object = try RatingProfile.fourTacticResourceObject()
        var measured = try #require(object["measuredEmphasis"] as? [String: Any])
        measured["share"] = 0.0
        object["measuredEmphasis"] = measured
        var fm26 = try #require(object["fm26Emphasis"] as? [String: Any])
        fm26["share"] = 0.0
        object["fm26Emphasis"] = fm26
        let standard = RatingEngine(profile: try RatingProfile.standard(), parameters: .fm27, configuration: .fm27)
        let flat = RatingEngine(profile: try RatingProfile.fourTactics(from: object), parameters: .fm27, configuration: .fm27)
        func gap(_ engine: RatingEngine, at slotID: SlotID) throws -> Double {
            let s = try slot(slotID)
            return try engine.rating(for: header, in: s).inPossession.positionScore
                - engine.rating(for: sprinter, in: s).inPossession.positionScore
        }
        #expect(try gap(standard, at: .D_CL) > 0)
        #expect(try gap(standard, at: .AM_L) < 0)
        #expect(try gap(flat, at: .D_CL) < 0)
        #expect(try gap(flat, at: .AM_L) < 0)
    }

    @Test func curvesScaleThePositionScore() throws {
        // Pace 9 sits higher on the FM27 Pace curve than on the straight line; with the curve removed the score falls.
        let p = Player.fixture(attributes: [.pace: 9], familiarity: [dc: 20])
        let s = try slot(.D_CL)
        let curved = try fm27Engine.rating(for: p, in: s).inPossession.positionScore
        var curves = Self.fm27.curves
        curves[.pace] = nil
        let straight = try RatingEngine(profile: Self.fm27.with(curves: curves), parameters: .fm27, configuration: .fm27)
            .rating(for: p, in: s).inPossession.positionScore
        #expect(Self.fm27.scaled(9, for: .pace) != 8.0 / 19)
        #expect(curved != straight)
        // An attribute the position does not weigh changes nothing, curve or not.
        let q = Player.fixture(attributes: [.passing: 18], familiarity: [dc: 20])
        #expect(try fm27Engine.rating(for: q, in: s).inPossession.positionScore
            == fm27Engine.rating(for: Player.fixture(familiarity: [dc: 20]), in: s).inPossession.positionScore)
    }

    @Test func aGoalkeeperIsRatedWithoutCurves() throws {
        // Agility is a key attribute of the Goalkeeper and Sweeper Keeper roles in GK, and has an outfield curve.
        let s = try slot(.GK)
        try #require(s.ipRole.key.contains(.agility) && s.oopRole.key.contains(.agility))
        let p12 = Player.fixture(attributes: [.agility: 12], familiarity: [.goalkeeper: 20])
        let p18 = Player.fixture(attributes: [.agility: 18], familiarity: [.goalkeeper: 20])
        let a = try fm27Engine.rating(for: p12, in: s).inPossession, b = try fm27Engine.rating(for: p18, in: s).inPossession
        let weight = try #require(Self.fm27.tables.positionWeights[.goalkeeper]?[.agility])
        #expect(abs((b.positionScore - a.positionScore) - weight * 6 / 19 * 100) < 1e-9)
        // Role score: key mean over the role's key attributes, linear in goal.
        let keys = Double(s.ipRole.key.count)
        #expect(abs((b.roleScore - a.roleScore) - 0.95 * 100 * (6.0 / 19) / keys) < 1e-9)
        // The curve would have given a different step.
        #expect(abs((Self.fm27.scaled(18, for: .agility) - Self.fm27.scaled(12, for: .agility)) - 6.0 / 19) > 0.01)
    }

    @Test func anFM27GoalkeeperIsRatedOnThePositionScoreAlone() throws {
        // Communication is a key attribute of both of the slot's goalkeeper roles and has no FM27 goalkeeper weight.
        let s = try slot(.GK)
        try #require(s.ipRole.key.contains(.communication) && s.oopRole.key.contains(.communication))
        try #require(Self.fm27.tables.positionWeights[.goalkeeper]?[.communication] == nil)
        let quiet = Player.fixture(attributes: [.communication: 1], familiarity: [.goalkeeper: 20])
        let loud = Player.fixture(attributes: [.communication: 20], familiarity: [.goalkeeper: 20])
        let a = try fm27Engine.rating(for: quiet, in: s), b = try fm27Engine.rating(for: loud, in: s)
        #expect(a.value == b.value)
        // The role score is still worked out and shown; it has no share of the rating.
        #expect(b.inPossession.roleScore > a.inPossession.roleScore)
        #expect(abs(b.value - (b.inPossession.positionScore + b.outOfPossession.positionScore)) < 1e-9)
        // The carried-over profile still gives a goalkeeper its role share.
        #expect(try engine.rating(for: loud, in: s).value > engine.rating(for: quiet, in: s).value)
    }

    @Test func anFM27OutfielderKeepsTheRoleShare() throws {
        let s = try slot(.D_CL)
        let weights = try #require(Self.fm27.tables.positionWeights[dc])
        let key = try #require(s.ipRole.key.first { weights[$0] == nil })
        let low = Player.fixture(attributes: [key: 1], familiarity: [dc: 20])
        let high = Player.fixture(attributes: [key: 20], familiarity: [dc: 20])
        #expect(try fm27Engine.rating(for: high, in: s).value > fm27Engine.rating(for: low, in: s).value)
    }

    @Test func aGoalkeepersAccelerationCountsUnderFM27() throws {
        let s = try slot(.GK)
        let slow = Player.fixture(attributes: [.acceleration: 1], familiarity: [.goalkeeper: 20])
        let fast = Player.fixture(attributes: [.acceleration: 20], familiarity: [.goalkeeper: 20])
        let gain = try fm27Engine.rating(for: fast, in: s).value - fm27Engine.rating(for: slow, in: s).value
        // 0.07 of the 1.54 points a season, over the whole 1 to 20 range, on the 0 to 200 scale.
        #expect(abs(gain - 200 * 0.07 / 1.54) < 1e-9)
        // One on Ones, the carried-over table's fourth weight, moves nothing.
        let poor = Player.fixture(attributes: [.oneOnOnes: 1], familiarity: [.goalkeeper: 20])
        let good = Player.fixture(attributes: [.oneOnOnes: 20], familiarity: [.goalkeeper: 20])
        #expect(try fm27Engine.rating(for: good, in: s).value == fm27Engine.rating(for: poor, in: s).value)
    }

    @Test func anOutfielderStillFollowsTheCurves() throws {
        let s = try slot(.D_CL)
        let p12 = Player.fixture(attributes: [.agility: 12], familiarity: [dc: 20])
        let p18 = Player.fixture(attributes: [.agility: 18], familiarity: [dc: 20])
        let a = try fm27Engine.rating(for: p12, in: s).inPossession, b = try fm27Engine.rating(for: p18, in: s).inPossession
        let weight = try #require(Self.fm27.tables.positionWeights[dc]?[.agility])
        let curved = weight * (Self.fm27.scaled(18, for: .agility) - Self.fm27.scaled(12, for: .agility)) * 100
        #expect(abs((b.positionScore - a.positionScore) - curved) < 1e-9)
        #expect(abs((b.positionScore - a.positionScore) - weight * 6 / 19 * 100) > 1e-3)
    }

    @Test func curvesScaleTheRoleScore() throws {
        // Channel Forward in possession: Work Rate is a key attribute with a curve (flat above 12).
        let s = try slot(.ST_C)
        try #require(s.ipRole.key.contains(.workRate))
        let p = Player.fixture(attributes: [.workRate: 6], familiarity: [.striker: 20])
        let curved = try fm27Engine.rating(for: p, in: s).inPossession.roleScore
        var curves = Self.fm27.curves
        curves[.workRate] = nil
        let straight = try RatingEngine(profile: Self.fm27.with(curves: curves), parameters: .fm27, configuration: .fm27)
            .rating(for: p, in: s).inPossession.roleScore
        // Only Work Rate's scale moved: (curve - line) at 6, over the key count, at the key share.
        let expected = 0.95 * 100 * (Self.fm27.scaled(6, for: .workRate) - 5.0 / 19) / Double(s.ipRole.key.count)
        #expect(abs((curved - straight) - expected) < 1e-9)
        #expect(curved > straight)
        // Where the curve meets the line (at 20) removing it changes nothing.
        let top = Player.fixture(attributes: [.workRate: 20], familiarity: [.striker: 20])
        #expect(try fm27Engine.rating(for: top, in: s).inPossession.roleScore
            == RatingEngine(profile: Self.fm27.with(curves: curves), parameters: .fm27, configuration: .fm27)
                .rating(for: top, in: s).inPossession.roleScore)
    }

    @Test func curvesScaleTheConsensusBonus() throws {
        // Neither shipped profile reaches this (FM27 has no bonuses, carried-over no curves), so a constructed one.
        let tables = RatingTables(positionWeights: [.attackingMidCentral: [.passing: 1]],
                                  consensusBonuses: ["AM(C)|Probe": [.pace: 0.1]], thresholds: [:])
        let engine = RatingEngine(profile: Self.fm27.with(tables: tables), parameters: .fm27, configuration: .fm27)
        let p = Player.fixture(attributes: [.pace: 9, .balance: 1], familiarity: [.attackingMidCentral: 20])
        let bonus = try engine.rating(for: p, in: probe(.attackingMidCentral)).inPossession.consensusBonus
        #expect(abs(bonus - 100 * 0.1 * Self.fm27.scaled(9, for: .pace)) < 1e-9)
        #expect(abs(bonus - 100 * 0.1 * 8 / 19) > 1e-3)
    }

    @Test func theProfileSharesBlendTheScores() throws {
        let p = Player.fixture(attributes: [.pace: 15, .passing: 6], familiarity: [dc: 20])
        let s = try slot(.D_CL)
        let r = try fm27Engine.rating(for: p, in: s).inPossession
        #expect(abs(r.base - (0.70 * r.positionScore + 0.30 * r.roleScore)) < 1e-9)
        let c = try engine.rating(for: p, in: s).inPossession
        #expect(abs(c.base - (0.60 * c.positionScore + 0.35 * c.roleScore + 0.05 * c.consensusBonus)) < 1e-9)
    }

    @Test func currentAbilityDoesNotChangeAnFM27Rating() throws {
        // same attributes, CA 60 vs CA 140
        let weak = Player.fixture(familiarity: [dc: 20], currentAbility: 60)
        let strong = Player.fixture(familiarity: [dc: 20], currentAbility: 140)
        let s = try slot(.D_CL)
        #expect((try engine.rating(for: weak, in: s)).value == (try engine.rating(for: strong, in: s)).value)
        #expect((try reference.rating(for: weak, in: s)).value < (try reference.rating(for: strong, in: s)).value)
    }

    @Test func aMissingAttributeThePositionReadsThrowsNamingPlayerAndAttribute() throws {
        var p = Player.fixture(name: "Gap Man", familiarity: [dc: 20])
        p.attributes[.tackling] = nil
        #expect(throws: RatingError.missingAttribute(player: "Gap Man", attribute: .tackling)) {
            try engine.rating(for: p, in: try slot(.D_CL))
        }
    }

    @Test func aPlayerWithoutPressureIsAnErrorNamingHimAndTheColumn() throws {
        var p = Player.fixture(name: "Calm Man", familiarity: [dc: 20])
        p.attributes[.pressure] = nil
        let four = RatingEngine(profile: try RatingProfile.fm27FourTacticTests(), parameters: .fm27, configuration: .fm27)
        #expect(throws: RatingError.missingAttribute(player: "Calm Man", attribute: .pressure)) {
            try four.rating(for: p, in: try slot(.D_CL))
        }
        // The engine-tests profile gives Pressure no weight, so the same player rates.
        #expect(throws: Never.self) { try fm27Engine.rating(for: p, in: try slot(.D_CL)) }
    }

    @Test func aMissingFamiliarityThrowsNamingPlayerAndPosition() throws {
        var p = Player.fixture(name: "Gap Man", familiarity: [dc: 20])
        p.familiarity[dc] = nil
        #expect(throws: RatingError.missingFamiliarity(player: "Gap Man", position: dc)) {
            try engine.rating(for: p, in: try slot(.D_CL))
        }
    }

    @Test func aMissingAttributeTheSlotDoesNotReadStillRates() throws {
        let full = Player.fixture(familiarity: [dc: 20])
        var p = full
        p.attributes[.finishing] = nil
        let s = try slot(.D_CL)
        #expect(try engine.rating(for: p, in: s).value == engine.rating(for: full, in: s).value)
    }

    // MARK: rules that need a hand-built role or custom tables

    private func probe(_ position: Position, key: [Attribute] = [.passing], preferable: [Attribute] = []) -> SlotAssignment {
        let ip = Role(name: "Probe", phase: .inPossession, positions: [position], key: key, preferable: preferable)
        let oop = Role(name: "Probe", phase: .outOfPossession, positions: [position], key: key, preferable: preferable)
        return SlotAssignment(slot: .AM_C, ipPosition: position, ipRole: ip, oopSlot: .AM_C, oopPosition: position, oopRole: oop)
    }

    @Test func theInPossessionWeightFollowsTheOutOfPossessionPosition() throws {
        func slot(ip: Position, ipSlot: SlotID, oop: Position, oopSlot: SlotID) -> SlotAssignment {
            SlotAssignment(slot: ipSlot, ipPosition: ip, ipRole: probe(ip).ipRole,
                           oopSlot: oopSlot, oopPosition: oop, oopRole: probe(oop).oopRole)
        }
        let p = Player.fixture(familiarity: [.wingBackLeft: 20, .midfielderLeft: 20])
        // Defensive in possession, not out of it: the other-phase weight, 0.7.
        let wingBackToMidfield = try engine.rating(for: p, in: slot(ip: .wingBackLeft, ipSlot: .WB_L, oop: .midfielderLeft, oopSlot: .M_L))
        #expect(wingBackToMidfield.ipWeight == 0.7)
        // Not defensive in possession, defensive out of it: the defensive weight, 0.5.
        let midfieldToWingBack = try engine.rating(for: p, in: slot(ip: .midfielderLeft, ipSlot: .M_L, oop: .wingBackLeft, oopSlot: .WB_L))
        #expect(midfieldToWingBack.ipWeight == 0.5)
        let r = midfieldToWingBack
        #expect(abs(r.value - 2 * (0.5 * r.inPossession.value + 0.5 * r.outOfPossession.value)) < 1e-9)
    }

    @Test func fm27DoesNotRoundAndTheReferenceDoes() throws {
        let attrs: [Attribute: Int] = [.passing: 13, .pace: 7, .tackling: 16, .vision: 4, .strength: 11, .jumpingReach: 17]
        let p = Player.fixture(attributes: attrs, familiarity: [dc: 20], currentAbility: 100)
        let s = try slot(.D_CL)
        let exact = try engine.rating(for: p, in: s).inPossession
        let blended = 0.60 * exact.positionScore + 0.35 * exact.roleScore + 0.05 * exact.consensusBonus
        #expect(abs(exact.base - blended * exact.thresholdFactor) < 1e-12)
        #expect(exact.base != (exact.base * 10).rounded() / 10)
        // The reference also applies thresholds (and the current-ability factor, 1 at CA 100): compare like with like.
        let unrounded = try thresholdsOn.rating(for: p, in: s).inPossession
        let rounded = try reference.rating(for: p, in: s).inPossession
        #expect(rounded.base == (unrounded.base * 10).rounded(.toNearestOrEven) / 10)
        #expect(rounded.base != unrounded.base)
        let combined = try engine.rating(for: p, in: s).value
        #expect(combined != (combined * 10).rounded() / 10)
    }

    @Test func balanceAddsToAnOutfieldConsensusBonusButNotAGoalkeepers() throws {
        func bonus(_ position: Position, balance: Int, key: [Attribute] = [.passing]) throws -> PhaseRating {
            let p = Player.fixture(attributes: [.balance: balance], familiarity: [position: 20])
            return try engine.rating(for: p, in: probe(position, key: key)).inPossession
        }
        let low = try bonus(.attackingMidLeft, balance: 1), high = try bonus(.attackingMidLeft, balance: 20)
        #expect(low.consensusBonus == 0)
        #expect(abs(high.consensusBonus - 1.0) < 1e-9)
        #expect(high.base > low.base)
        // a goalkeeper phase ignores Balance for the bonus
        let gkLow = try bonus(.goalkeeper, balance: 1), gkHigh = try bonus(.goalkeeper, balance: 20)
        #expect(gkLow.consensusBonus == 0 && gkHigh.consensusBonus == 0)
        #expect(gkLow.base == gkHigh.base)
        // Balance already among the role's attributes: no extra bonus
        let flaggedLow = try bonus(.attackingMidLeft, balance: 1, key: [.balance])
        let flaggedHigh = try bonus(.attackingMidLeft, balance: 20, key: [.balance])
        #expect(flaggedLow.consensusBonus == 0 && flaggedHigh.consensusBonus == 0)
    }

    @Test func theConsensusBonusIsCappedAtTenButLowerBonusesPassThrough() throws {
        let tables = RatingTables(
            positionWeights: [.attackingMidCentral: [.passing: 1]],
            consensusBonuses: ["AM(C)|Probe": [.pace: 0.5]], thresholds: [:])
        let capped = RatingEngine(profile: Self.carried.with(tables: tables), parameters: .fm27, configuration: .fm27)
        func bonus(pace: Int) throws -> Double {
            let p = Player.fixture(attributes: [.pace: pace, .balance: 1], familiarity: [.attackingMidCentral: 20])
            return try capped.rating(for: p, in: probe(.attackingMidCentral)).inPossession.consensusBonus
        }
        #expect(try bonus(pace: 20) == 10)
        #expect(abs(try bonus(pace: 3) - 100 * 0.5 * 2.0 / 19) < 1e-9)   // 5.26, below the cap
    }

    @Test func aRoleWithNoAttributesScoresFifty() throws {
        let p = Player.fixture(attributes: [.passing: 20], familiarity: [.attackingMidLeft: 20])
        let none = try engine.rating(for: p, in: probe(.attackingMidLeft, key: [])).inPossession
        #expect(none.roleScore == 50)
        let some = try engine.rating(for: p, in: probe(.attackingMidLeft)).inPossession
        #expect(some.roleScore == 100)
    }

    @Test func theEmptyRoleScoreComesFromTheParameters() throws {
        var parameters = EngineParameters.fm27
        parameters.emptyRoleScore = Parameter(40, .derived, source: "test: lowered empty-role score")
        let lowered = RatingEngine(profile: Self.carried, parameters: parameters, configuration: .fm27)
        let p = Player.fixture(attributes: [.passing: 20], familiarity: [.attackingMidLeft: 20])
        #expect(try lowered.rating(for: p, in: probe(.attackingMidLeft, key: [])).inPossession.roleScore == 40)
        // A role with attributes does not read it.
        #expect(try lowered.rating(for: p, in: probe(.attackingMidLeft)).inPossession.roleScore == 100)
    }

    @Test func balanceHasNoEffectUnderTheFM27ProfileBeyondThePositionScore() throws {
        // The Balance bonus is part of the consensus bonus, whose share is 0 in the FM27 profile.
        func rating(balance: Int) throws -> PhaseRating {
            let p = Player.fixture(attributes: [.balance: balance], familiarity: [.attackingMidLeft: 20])
            return try fm27Engine.rating(for: p, in: probe(.attackingMidLeft)).inPossession
        }
        let low = try rating(balance: 1), high = try rating(balance: 20)
        #expect(high.consensusBonus > low.consensusBonus)
        #expect(high.roleScore == low.roleScore)
        #expect(abs((high.base - low.base) - 0.70 * (high.positionScore - low.positionScore)) < 1e-9)
    }

    @Test(arguments: ["carried-over", "fm27-engine-tests"])
    func ratingsDoNotDependOnDictionaryOrder(_ profileID: String) throws {
        let profile = try RatingProfile.named(profileID)
        let tables = profile.tables
        func reversed<V>(_ table: [Attribute: V]) -> [Attribute: V] {
            var out: [Attribute: V] = [:]
            for (k, v) in table.sorted(by: { $0.key.rawValue > $1.key.rawValue }) { out[k] = v }
            return out
        }
        func reversedOuter<K: Hashable & Comparable, V>(_ table: [K: V], _ inner: (V) -> V) -> [K: V] {
            var out: [K: V] = [:]
            for (k, v) in table.sorted(by: { $0.key > $1.key }) { out[k] = inner(v) }
            return out
        }
        let rebuilt = RatingTables(
            positionWeights: Dictionary(uniqueKeysWithValues: tables.positionWeights.sorted { $0.key.rawValue > $1.key.rawValue }.map { ($0.key, reversed($0.value)) }),
            consensusBonuses: reversedOuter(tables.consensusBonuses, reversed),
            thresholds: reversedOuter(tables.thresholds, reversed))
        let rebuiltCurves = Dictionary(uniqueKeysWithValues: profile.curves.sorted { $0.key.rawValue > $1.key.rawValue }
            .map { ($0.key, Array($0.value.reversed())) })
        // Thresholds on, so the reversed threshold table is read too.
        let a = RatingEngine(profile: profile, parameters: .fm27, configuration: .thresholdsOn)
        let b = RatingEngine(profile: profile.with(tables: rebuilt).with(curves: rebuiltCurves), parameters: .fm27, configuration: .thresholdsOn)
        let assignments = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
            .assignments(catalog: RoleCatalog.fm27())
        var seed: UInt64 = 12345
        func next() -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int((seed >> 33) % 20) + 1 }
        var compared = 0
        for n in 0..<40 {
            let attrs = Dictionary(uniqueKeysWithValues: Attribute.allCases.map { ($0, next()) })
            let fam = Dictionary(uniqueKeysWithValues: Position.allCases.map { ($0, next()) })
            let p = Player.fixture(name: "P\(n)", attributes: attrs, familiarity: fam)
            for s in assignments {
                #expect(try a.rating(for: p, in: s) == b.rating(for: p, in: s))
                compared += 1
            }
        }
        #expect(compared == 40 * assignments.count)
    }
}
