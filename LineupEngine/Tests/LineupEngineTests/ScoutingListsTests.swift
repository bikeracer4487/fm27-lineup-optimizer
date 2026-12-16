import Foundation
import Testing
@testable import LineupEngine

/// The four lists a pasted player can be on, the slot he is listed under on each, and the position groups.
/// The fixture squad has a first choice at 14 and a second at 12 at every slot of the sample 4-2-3-1.
@Suite struct ScoutingListsTests {
    let base = ScoutingCandidatesTests()

    func listed(_ c: Player, players: [Player]) throws -> [CandidateList: SlotID] {
        try base.judged(c, players: players).listedAt
    }

    /// A hand-built slot: `first` and `second` are the two choices' ratings there.
    func slot(_ id: SlotID, rating: Double, level: CandidateLevel, first: Double?, second: Double?) -> CandidateSlot {
        func rival(_ name: String, _ rating: Double) -> Rival {
            Rival(player: PlayerID(key: name), name: name, age: 27, rating: rating, compared: rating, ability: 100,
                  comparedAbility: 100, isAgeNamed: false)
        }
        return CandidateSlot(slot: id, rating: rating, ipFamiliarity: 20, oopFamiliarity: 20, isSolid: true, level: level,
                             firstChoice: first.map { rival("first", $0) }, secondChoice: second.map { rival("second", $0) },
                             firstChoiceIsOutOfPosition: false, marginOverFirst: first.map { rating / $0 - 1 },
                             stillWeakBy: nil, later: nil, laterAgainstWeakLine: nil, results: nil)
    }

    /// The open row shows every slot he can play, and any other where he makes an eleven today or later; not the rest.
    @Test func otherSlotsShownKeepsPlayableAndElevenSlotsOnly() {
        func outlook(_ id: SlotID, _ level: ReachLevel) -> SlotOutlook {
            SlotOutlook(slot: id, rating: 50, reachRating: 75, isFirstChoice: false, firstChoice: nil, secondChoice: nil,
                        band: nil, pointsNeeded: nil, level: level)
        }
        func unplayable(_ id: SlotID, _ level: CandidateLevel, later: ReachLevel? = nil) -> CandidateSlot {
            let s = slot(id, rating: 60, level: level, first: 100, second: 90)
            return CandidateSlot(slot: id, rating: 60, ipFamiliarity: 1, oopFamiliarity: 1, isSolid: false, level: level,
                                 firstChoice: s.firstChoice, secondChoice: s.secondChoice, firstChoiceIsOutOfPosition: false,
                                 marginOverFirst: s.marginOverFirst, stillWeakBy: nil, later: later.map { outlook(id, $0) },
                                 laterAgainstWeakLine: nil, results: nil, isPlayable: false, needsRetraining: true)
        }
        let slots = [slot(.D_L, rating: 90, level: .wouldMakeSecond, first: 100, second: 85),
                     slot(.D_R, rating: 85, level: .wouldCountAsCover, first: 100, second: 90),
                     unplayable(.D_CL, .belowCover, later: .couldBeCover),
                     unplayable(.D_CR, .belowCover, later: .couldPassFirst),
                     unplayable(.DM_L, .wouldMakeSecond),
                     unplayable(.DM_R, .belowCover, later: .couldMakeSecond),
                     unplayable(.AM_C, .belowCover)]
        let c = Candidate(player: Player.fixture(name: "p", club: "Wrexham"), slots: slots, listedAt: [.secondEleven: .D_L],
                          outlook: nil, isAgeNamed: false, cautions: [], basis: .derived)
        #expect(c.otherSlotsShown(besides: .D_L).map(\.slot) == [.D_R, .D_CR, .DM_L, .DM_R])
        #expect(c.otherSlotsShown(besides: nil).map(\.slot) == [.D_L, .D_R, .D_CR, .DM_L, .DM_R])
    }

    // MARK: Which lists, and under which slot

    @Test func aPlayerWhoWouldStartIsOnFirstElevenOnly() throws {
        // The right back's first choice is raised to 16: at 15 he would start at left back and make the second eleven
        // at right back.
        let players = try base.squad(levels: [base.named(.D_R, "first"): 16])
        let c = try base.judged(base.pasted("p", .D_L, 15, also: [.D_R: 20]), players: players)
        #expect(c.slots.filter(\.isPlayable).map(\.level) == [.wouldStart, .wouldMakeSecond])
        #expect(c.listedAt == [.firstEleven: .D_L])
        #expect(c.isOn(.firstEleven) && !c.isOn(.secondEleven) && !c.isOn(.futureStarter) && !c.isOn(.others))
    }

    @Test func heIsListedWhereHeBeatsTheFirstChoiceByMost() throws {
        let both = base.pasted("p", .D_L, 15, also: [.D_R: 20])
        // The right back's first choice lowered to 13: the greater margin.
        #expect(try listed(both, players: base.squad(levels: [base.named(.D_R, "first"): 13])) == [.firstEleven: .D_R])
        // The same margin at both backs: the earlier slot in the tactic's order.
        #expect(try listed(both, players: PlannerFixture.squad()) == [.firstEleven: .D_L])
        // A slot with no first choice counts as the greatest margin.
        #expect(try listed(both, players: base.squad(without: [base.named(.D_R, "first"), base.named(.D_R, "second")]))
                == [.firstEleven: .D_R])
    }

    @Test func aSecondElevenPlaceWithinTheCoverShareListsHim() throws {
        // Left back: the first choice at 20 and no second, so the second-eleven place is open.
        let players = try base.strongElsewhere(than: [.D_L], levels: [base.named(.D_L, "first"): 20],
                                               without: [base.named(.D_L, "second")])
        let near = try base.judged(base.pasted("p", .D_L, 17), players: players)
        #expect(near.slots.filter(\.isPlayable).map(\.level) == [.wouldMakeSecond])
        #expect(near.listedAt == [.secondEleven: .D_L])
    }

    @Test func aSecondElevenPlaceUnderTheCoverShareDoesNot() throws {
        let players = try base.strongElsewhere(than: [.D_L], levels: [base.named(.D_L, "first"): 20],
                                               without: [base.named(.D_L, "second")])
        let far = try base.judged(base.pasted("p", .D_L, 12), players: players)
        #expect(far.slots.filter(\.isPlayable).map(\.level) == [.wouldMakeSecond])
        #expect(far.listedAt == [.others: .D_L])
    }

    @Test func theCoverShareIsCountedFromItsLine() {
        // 0.80 of a first choice at 100: 80 is within, a hair under is not.
        let p = EngineParameters.fm27
        #expect(p.depthCoverShare.value == 0.80)
        #expect(Scouting.listings(of: [slot(.D_L, rating: 80, level: .wouldMakeSecond, first: 100, second: nil)], parameters: p)
                == [.secondEleven: .D_L])
        #expect(Scouting.listings(of: [slot(.D_L, rating: 79.9, level: .wouldMakeSecond, first: 100, second: nil)], parameters: p)
                == [.others: .D_L])
    }

    @Test func secondElevenListsHimFurthestOverTheSecondChoice() {
        let p = EngineParameters.fm27
        let left = slot(.D_L, rating: 75, level: .wouldMakeSecond, first: 90, second: 60)
        let right = slot(.D_R, rating: 75, level: .wouldMakeSecond, first: 90, second: 70)
        #expect(Scouting.listings(of: [left, right], parameters: p) == [.secondEleven: .D_L])
        #expect(Scouting.listings(of: [right, left], parameters: p) == [.secondEleven: .D_L])
        // The same margin: the earlier of the two as given, which is the tactic's order.
        let twin = slot(.D_R, rating: 75, level: .wouldMakeSecond, first: 90, second: 60)
        #expect(Scouting.listings(of: [left, twin], parameters: p) == [.secondEleven: .D_L])
        // A slot with no second choice counts as the greatest.
        let open = slot(.D_R, rating: 75, level: .wouldMakeSecond, first: 90, second: nil)
        #expect(Scouting.listings(of: [left, open], parameters: p) == [.secondEleven: .D_R])
    }

    @Test func aYoungPlayerIsOnSecondElevenAndFutureStarter() throws {
        // At 13 he is between the two choices at attacking midfield, and at 19 with a potential of 190 could pass the first.
        let grower = try base.judged(base.pasted("grower", .AM_C, 13, age: 19, potential: 190), players: PlannerFixture.squad())
        #expect(grower.slots.first?.level == .wouldMakeSecond && grower.slots.first?.later?.level == .couldPassFirst)
        #expect(grower.listedAt == [.secondEleven: .AM_C, .futureStarter: .AM_C])
        // The same player with a potential he cannot pass the first choice on is on Second XI alone.
        let capped = try base.judged(base.pasted("capped", .AM_C, 13, age: 19, potential: 101), players: PlannerFixture.squad())
        #expect(capped.listedAt == [.secondEleven: .AM_C])
    }

    @Test func eachListHasItsOwnSlotForHim() throws {
        // Left back: both choices at 14, so at 13 he is under the second there, and aged 19 with a potential of 190 he
        // could pass the first. Attacking midfield: the first choice at 15 and the second at 12, so he makes the second
        // eleven there, with a first choice further off than the left back's.
        // Every other slot strong: his reach once retrained elsewhere could otherwise pass a first choice by more.
        let players = try base.strongElsewhere(than: [.D_L, .AM_C],
                                               levels: [base.named(.D_L, "second"): 14, base.named(.AM_C, "first"): 15])
        let c = try base.judged(base.pasted("young", .D_L, 13, also: [.AM_C: 20], age: 19, potential: 190), players: players)
        let left = try #require(c.slots.first { $0.slot == .D_L }), middle = try #require(c.slots.first { $0.slot == .AM_C })
        #expect(left.level == .wouldCountAsCover && middle.level == .wouldMakeSecond)
        #expect(left.later?.level == .couldPassFirst)
        #expect(try #require(left.reachMargin) > (try #require(middle.reachMargin)))
        #expect(c.listedAt == [.secondEleven: .AM_C, .futureStarter: .D_L])
    }

    @Test func futureStarterLeavesOutThoseWhoWouldStart() throws {
        // He could pass the left back later and would start at attacking midfield today.
        let players = try base.squad(levels: [base.named(.D_L, "first"): 16, base.named(.D_L, "second"): 14])
        let c = try base.judged(base.pasted("young", .D_L, 15, also: [.AM_C: 20], age: 19, potential: 190), players: players)
        #expect(try #require(c.slots.first { $0.slot == .D_L }).later?.level == .couldPassFirst)
        #expect(c.listedAt == [.firstEleven: .AM_C])
    }

    @Test func othersTakesWhoeverIsOnNoOtherList() throws {
        // Under the second choice at 12: cover, and too old for a reach.
        let c = try base.judged(base.pasted("p", .AM_C, 11), players: PlannerFixture.squad())
        #expect(c.slots.filter(\.isPlayable).map(\.level) == [.wouldCountAsCover])
        #expect(c.listedAt == [.others: .AM_C] && c.isOn(.others))
        #expect(CandidateList.allCases.filter { $0 != .others }.allSatisfy { !c.isOn($0) })
    }

    @Test func othersListsHimAtTheGreaterMarginThenTheEarlierSlot() throws {
        let both = base.pasted("p", .D_L, 11, also: [.D_R: 20])
        // Cover at both backs with the same margin: the earlier slot.
        let tie = try base.judged(both, players: PlannerFixture.squad())
        #expect(tie.slots.filter(\.isPlayable).map(\.level) == [.wouldCountAsCover, .wouldCountAsCover] && tie.listedAt == [.others: .D_L])
        // The right back's first choice lowered to 13: still cover at both, nearer the first choice at right back.
        let nearer = try base.judged(both, players: base.squad(levels: [base.named(.D_R, "first"): 13]))
        #expect(nearer.slots.filter(\.isPlayable).map(\.level) == [.wouldCountAsCover, .wouldCountAsCover] && nearer.listedAt == [.others: .D_R])
    }

    /// Every outfield player is judged at every outfield slot (16 December 2026), so only a candidate with no slot of
    /// the tactic at all falls in the last group: built by hand here.
    @Test func aPlayerWithNoSlotIsInTheLastGroupOfOthers() throws {
        let cover = base.pasted("cover", .AM_C, 11)
        let judged = try base.report([cover], players: base.strongElsewhere(than: [.AM_C]))
        let nowhere = Candidate(player: Player.fixture(name: "Nowhere", club: "Wrexham"), slots: [], listedAt: [:],
                                outlook: nil, isAgeNamed: false, cautions: [], basis: .derived)
        let r = CandidatesReport(candidates: judged.candidates + [nowhere], leftOut: [], hidden: [], basis: judged.basis,
                                 betterPlayerSlots: judged.betterPlayerSlots, moreDepthSlots: judged.moreDepthSlots,
                                 tacticSlots: judged.tacticSlots)
        #expect(nowhere.isOn(.others))
        #expect(CandidateList.allCases.filter { $0 != .others }.allSatisfy { !nowhere.isOn($0) })
        let groups = r.groups(for: .others)
        #expect(groups.count == 2 && groups.first?.slots == [.AM_C])
        let last = try #require(groups.last)
        #expect(last.id == "none" && last.slots.isEmpty && last.ipPosition == nil && last.oopPosition == nil)
        #expect(last.candidates.map(\.candidate.player.name) == ["Nowhere"] && last.candidates.first?.slot == nil)
        #expect(!last.needsBetterPlayer && !last.needsMoreDepth)
    }

    /// A young player natural at no position of the tactic (familiarity 1 everywhere) could play no slot until
    /// 16 December 2026; now his reach once retrained can pass a first choice, so he is a Future Starter there, and the
    /// slot he is listed under says what he must learn.
    @Test func aPlayerWhoMustLearnTheSlotCanBeAFutureStarter() throws {
        var young = Player.fixture(name: "young", age: 19, all: 12, potentialAbility: 190, club: "Wrexham")
        young.id = PlayerID(key: "young")
        let c = try base.judged(young, players: PlannerFixture.squad())
        #expect(c.isOn(.futureStarter) && !c.isOn(.firstEleven))
        let slot = try #require(c.slot(on: .futureStarter))
        #expect(!slot.isPlayable && slot.needsRetraining && slot.retraining != nil)
        #expect(slot.later?.level == .couldPassFirst && abs((slot.later?.rating ?? 0) - slot.ratingIfNatural) < 1e-9)
    }

    @Test func everyCandidateIsOnAtLeastOneListAndCountedThere() throws {
        // Every slot no candidate is pasted for strong, so each is listed at his own slot (16 December 2026).
        let keep: Set<SlotID> = [.D_L, .D_R, .AM_C, .AM_R, .ST_C]
        let players = try base.strongElsewhere(than: keep, without: [PlannerFixture.name(.D_R, "second")])
        let pasted = [base.pasted("start", .D_L, 15), base.pasted("second", .AM_C, 13),
                      base.pasted("both", .AM_R, 13, age: 19, potential: 190), base.pasted("cover", .ST_C, 11),
                      Player.fixture(name: "Nowhere", club: "Wrexham")]
        let r = try base.report(pasted, players: players)
        var seen: Set<PlayerID> = []
        for list in CandidateList.allCases {
            let ids = r.groups(for: list).flatMap(\.candidates).map(\.id)
            #expect(ids.count == Set(ids).count, "\(list): a player twice")
            #expect(ids.count == r.count(on: list), "\(list)")
            seen.formUnion(ids)
        }
        #expect(seen == Set(r.candidates.map(\.id)) && seen.count == 5)
        // "both" is on two lists; everyone else on one.
        let counted: Int = CandidateList.allCases.map { r.count(on: $0) }.reduce(0, +)
        let onLists: Int = r.candidates.map { (c: Candidate) -> Int in CandidateList.allCases.filter { c.isOn($0) }.count }
            .reduce(0, +)
        #expect(counted == onLists)
        #expect(r.candidates.allSatisfy { c in CandidateList.allCases.contains(where: c.isOn) })
        #expect(r.count(on: .firstEleven) == 1 && r.count(on: .secondEleven) == 2 && r.count(on: .futureStarter) == 1
                    && r.count(on: .others) == 2)
    }

    // MARK: Position groups

    @Test func slotsOfTheSamePositionsAreOneGroup() throws {
        // Both centre-back slots are centre-back in both phases.
        let r = try base.report([base.pasted("a", .D_CL, 15), base.pasted("b", .D_CR, 16)], players: PlannerFixture.squad())
        let groups = r.groups(for: .firstEleven)
        #expect(groups.count == 1)
        #expect(groups.first?.slots == [.D_CL, .D_CR] && groups.first?.ipPosition == .defenderCentral)
        #expect(groups.first?.candidates.map(\.candidate.player.name) == ["b", "a"])
    }

    @Test func groupsFollowTheTacticsOrderAndAnEmptyOneIsNotListed() throws {
        let pasted = [base.pasted("striker", .ST_C, 15), base.pasted("back", .D_L, 15), base.pasted("mid", .AM_C, 15)]
        let r = try base.report(pasted, players: PlannerFixture.squad())
        #expect(r.groups(for: .firstEleven).map { $0.candidates.map(\.candidate.player.name) } == [["back"], ["mid"], ["striker"]])
        #expect(r.groups(for: .secondEleven).isEmpty && r.groups(for: .futureStarter).isEmpty && r.groups(for: .others).isEmpty)
    }

    @Test func aGroupCarriesItsSlotsNeeds() throws {
        let players = try base.squadWithAWeakLeftBack().filter { $0.name != PlannerFixture.name(.D_R, "second") }
        let needs = try base.needs(players)
        #expect(needs.betterPlayers.map(\.slot) == [.D_L] && needs.moreDepth.map(\.depth.slot) == [.D_R])
        let pasted = [base.pasted("left", .D_L, 15), base.pasted("right", .D_R, 15), base.pasted("mid", .AM_C, 15)]
        let groups = try base.report(pasted, players: players).groups(for: .firstEleven)
        // Each candidate is listed where he beats a first choice by most, which may be a slot he has not learnt; every
        // group carries its own slots' needs, whoever is in it.
        #expect(groups.contains { $0.slots == [.D_L] })
        for group in groups {
            #expect(group.needsBetterPlayer == group.slots.contains(.D_L))
            #expect(group.needsMoreDepth == group.slots.contains(.D_R))
        }
    }

    @Test func twoGroupsOfOneInPossessionPositionNameTheOther() {
        let st = Position.striker, am = Position.attackingMidCentral, dc = Position.defenderCentral
        let groups = CandidatesReport.tacticGroups([
            TacticSlot(slot: .D_CL, ipPosition: dc, oopPosition: dc), TacticSlot(slot: .D_CR, ipPosition: dc, oopPosition: dc),
            TacticSlot(slot: .ST_L, ipPosition: st, oopPosition: am), TacticSlot(slot: .ST_C, ipPosition: st, oopPosition: st),
            TacticSlot(slot: .ST_R, ipPosition: st, oopPosition: am)])
        #expect(groups.map(\.slots) == [[.D_CL, .D_CR], [.ST_L, .ST_R], [.ST_C]])
        #expect(groups.map(\.namesOutOfPossession) == [false, true, true])
        #expect(groups.map(\.id) == ["\(dc.rawValue)-\(dc.rawValue)", "\(st.rawValue)-\(am.rawValue)", "\(st.rawValue)-\(st.rawValue)"])
    }

    // MARK: The order inside a group

    func names(_ pasted: [Player], players: [Player], on list: CandidateList) throws -> [[String]] {
        try base.report(pasted, players: players).groups(for: list).map { $0.candidates.map(\.candidate.player.name) }
    }

    @Test func firstElevenOrdersByMarginOverTheFirstChoice() throws {
        let pasted = [base.pasted("good", .D_L, 15), base.pasted("best", .D_L, 17), base.pasted("better", .D_L, 16)]
        #expect(try names(pasted, players: PlannerFixture.squad(), on: .firstEleven) == [["best", "better", "good"]])
    }

    @Test func secondElevenOrdersByMarginOverTheSecondChoice() throws {
        // First choice raised to 18, second at 12: both are between them.
        let players = try base.strongElsewhere(than: [.D_L], levels: [base.named(.D_L, "first"): 18])
        let pasted = [base.pasted("near", .D_L, 15), base.pasted("nearer", .D_L, 16)]
        #expect(try names(pasted, players: players, on: .secondEleven) == [["nearer", "near"]])
    }

    @Test func futureStarterOrdersByReachMargin() throws {
        let pasted = [base.pasted("some", .AM_C, 13, age: 19, potential: 170), base.pasted("most", .AM_C, 13, age: 19, potential: 190)]
        let r = try base.report(pasted, players: PlannerFixture.squad())
        #expect(r.candidates.allSatisfy { $0.isOn(.futureStarter) })
        #expect(r.groups(for: .futureStarter).map { $0.candidates.map(\.candidate.player.name) } == [["most", "some"]])
    }

    @Test func othersOrdersByLevelThenMargin() throws {
        let pasted = [base.pasted("far below", .AM_C, 7), base.pasted("cover", .AM_C, 11), base.pasted("below", .AM_C, 10)]
        let r = try base.report(pasted, players: PlannerFixture.squad())
        #expect(r.candidates.map { $0.slots.first(where: \.isPlayable)?.level } == [.belowCover, .wouldCountAsCover, .belowCover])
        #expect(r.groups(for: .others).map { $0.candidates.map(\.candidate.player.name) } == [["cover", "below", "far below"]])
    }

    @Test func onOthersAnOpenSecondElevenPlaceRanksBelowCover() {
        func slot(_ level: CandidateLevel) -> CandidateSlot { self.slot(.D_L, rating: 50, level: level, first: 100, second: nil) }
        #expect([CandidateLevel.wouldCountAsCover, .wouldMakeSecond, .belowCover].map { CandidatesReport.rankOnOthers(slot($0)) }
                == [2, 3, 4])
        // The same order as the rule that lists him, for every level he can hold on Others.
        let p = EngineParameters.fm27
        for level in [CandidateLevel.wouldCountAsCover, .wouldMakeSecond, .belowCover] {
            #expect(CandidatesReport.rankOnOthers(slot(level)) == Scouting.othersRank(slot(level), parameters: p), "\(level)")
        }
    }

    @Test func thoseWithNoRivalComeFirstByRating() throws {
        // Nobody can play left back, so every candidate there would start with no margin to rank by.
        let players = try base.squad(without: [base.named(.D_L, "first"), base.named(.D_L, "second")])
        let pasted = [base.pasted("weaker", .D_L, 12), base.pasted("stronger", .D_L, 15)]
        #expect(try names(pasted, players: players, on: .firstEleven) == [["stronger", "weaker"]])
    }

    @Test func theKeyBreaksATie() throws {
        let pasted = [base.pasted("b", .D_L, 15), base.pasted("a", .D_L, 15)]
        #expect(try names(pasted, players: PlannerFixture.squad(), on: .firstEleven) == [["a", "b"]])
    }

    @Test func theSameInputsGiveTheSameGroups() throws {
        let pasted = [base.pasted("b", .D_L, 15), base.pasted("a", .D_R, 13), base.pasted("c", .AM_C, 11)]
        let one = try base.report(pasted, players: PlannerFixture.squad()), two = try base.report(pasted, players: PlannerFixture.squad())
        for list in CandidateList.allCases { #expect(one.groups(for: list) == two.groups(for: list)) }
    }
}
