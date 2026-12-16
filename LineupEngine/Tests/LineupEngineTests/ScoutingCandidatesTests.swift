import Foundation
import Testing
@testable import LineupEngine

@Suite struct ScoutingCandidatesTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()

    func needs(_ players: [Player], going: [Going] = []) throws -> ScoutingNeeds {
        try Scouting.needs(tactic: tactic, players: players, ownClub: "Oxford City", going: going, retraining: [],
                           catalog: catalog, profile: profile, parameters: .fm27WithoutCeiling.withSpecialists())
    }
    /// Familiarity 20 at the slot's two positions, then `also` at each other slot's two positions, then `edit`.
    func candidate(_ slot: SlotID, level: Int, also: [SlotID: Int] = [:], edit: (inout Player) -> Void = { _ in }) -> Player {
        let assignments = try! tactic.assignments(catalog: catalog)
        func set(_ player: inout Player, _ slot: SlotID, _ value: Int) {
            let a = assignments.first { $0.slot == slot }!
            player.familiarity[a.ipPosition] = value
            player.familiarity[a.oopPosition] = value
        }
        var player = Player.fixture(name: "Candidate", all: level, club: "Wrexham")
        set(&player, slot, 20)
        for (other, value) in also.sorted(by: { $0.key.rawValue < $1.key.rawValue }) { set(&player, other, value) }
        edit(&player)
        return player
    }
    func today(_ candidate: Player, players: [Player], going: [Going] = []) throws -> [CandidateSlot] {
        let goingIDs = Set(going.map(\.player))
        let staying = players.filter { !goingIDs.contains($0.id) }
        return try Scouting.slotsToday(for: candidate, tactic: tactic, needs: needs(players, going: going), squad: staying,
                                       ownClub: "Oxford City", catalog: catalog, profile: profile, parameters: .fm27WithoutCeiling)
    }
    /// The fixture squad with the left back's two players at the levels given, as in the needs tests.
    func squadWithAWeakLeftBack(first: Int = 12, second: Int = 10) throws -> [Player] {
        try PlannerFixture.squad().map { p in
            var p = p
            if p.name == PlannerFixture.name(.D_L, "first") { p.attributes = p.attributes.mapValues { _ in first } }
            if p.name == PlannerFixture.name(.D_L, "second") { p.attributes = p.attributes.mapValues { _ in second } }
            return p
        }
    }
    /// The ten first-tier players of the other slots, so that the slot has no first choice at all.
    func firstElevenWithout(_ slot: SlotID) throws -> [Player] {
        try PlannerFixture.squad().filter { p in
            SlotID.allCases.contains { $0 != slot && p.name == PlannerFixture.name($0, "first") }
        }
    }

    @Test func eachLevelTodayOnEachSideOfItsLine() throws {
        let players = try PlannerFixture.squad()                       // first choices at 14, second at 12
        func level(_ all: Int) throws -> CandidateLevel { try #require(today(candidate(.D_L, level: all), players: players).first).level }
        #expect(try level(15) == .wouldStart)
        #expect(try level(14) == .wouldStart)                          // level with the first choice
        #expect(try level(13) == .wouldMakeSecond)
        #expect(try level(12) == .wouldMakeSecond)                     // level with the second choice
        #expect(try level(4) == .belowCover)
    }
    /// Under the second choice (at 13) he is cover down to 80% of the first choice (at 14), and below cover under it.
    @Test func underTheSecondChoiceHeIsCoverDownToTheCoverShare() throws {
        let players = try PlannerFixture.squad(second: 13)
        let cover = try #require(today(candidate(.D_L, level: 12), players: players).first)
        #expect(cover.level == .wouldCountAsCover)
        #expect(try #require(today(candidate(.D_L, level: 9), players: players).first).level == .belowCover)
        let first = try #require(try needs(players).elevens.first.first { $0.slot == .D_L }).rating.value
        #expect(abs((cover.marginOverFirst ?? 0) - (cover.rating / first - 1)) < 1e-9)
        #expect(cover.firstChoice?.name == PlannerFixture.name(.D_L, "first"))
    }
    @Test func withNoSecondChoiceInPositionHeMakesTheSecondEleven() throws {
        let players = try PlannerFixture.squad().filter { $0.name != PlannerFixture.name(.D_L, "second") }
        #expect(try #require(today(candidate(.D_L, level: 9), players: players).first).level == .wouldMakeSecond)
    }
    /// Every outfield slot is judged (16 December 2026); only those at `outOfPositionBelow` (10) in both phases are
    /// playable, and only those at `depthSolidFamiliarity` in both need no retraining.
    @Test func everyOutfieldSlotIsJudgedAndOnlyThePlayableAreMarkedSo() throws {
        let c = candidate(.D_L, level: 14, also: [.D_R: 10, .D_CL: 9])
        let slots = try today(c, players: PlannerFixture.squad())
        let outfield = try tactic.assignments(catalog: catalog).filter { $0.ipPosition != .goalkeeper }.map(\.slot)
        #expect(slots.map(\.slot) == outfield)
        #expect(slots.filter(\.isPlayable).map(\.slot) == [.D_L, .D_R])
        let right = try #require(slots.first { $0.slot == .D_R })
        #expect(right.needsRetraining && !right.isSolid && right.ipFamiliarity == 10)
        let left = try #require(slots.first { $0.slot == .D_L })
        #expect(!left.needsRetraining && left.isSolid)
        #expect(try #require(slots.first { $0.slot == .D_CL }).needsRetraining)
        // At the solid line (15 on the lines these tests use) he needs none; one under it, he does.
        let line = EngineParameters.fm27WithoutCeiling.depthSolidFamiliarity.value
        let atLine = try today(candidate(.D_L, level: 14, also: [.D_R: line]), players: PlannerFixture.squad())
        #expect(try #require(atLine.first { $0.slot == .D_R }).needsRetraining == false)
        let under = try today(candidate(.D_L, level: 14, also: [.D_R: line - 1]), players: PlannerFixture.squad())
        #expect(try #require(under.first { $0.slot == .D_R }).needsRetraining)
    }
    // MARK: The slots he would have to learn (16 December 2026)

    /// A young natural left back, 1 everywhere else.
    func youngLeftBack(also: [SlotID: Int] = [:]) -> Player {
        candidate(.D_L, level: 12, also: also) { $0.age = 19; $0.potentialAbility = 190 }
    }
    func assignment(_ slot: SlotID) throws -> SlotAssignment {
        try #require(try tactic.assignments(catalog: catalog).first { $0.slot == slot })
    }
    func judgedSlot(_ c: Player, _ slot: SlotID, paces: RetrainingPaces = .none) throws -> CandidateSlot {
        let players = try PlannerFixture.squad()
        let r = try Scouting.candidates(pasted: [c], held: players, ownClub: "Oxford City", tactic: tactic,
                                        needs: needs(players), catalog: catalog, profile: profile,
                                        parameters: .fm27WithoutCeiling, paces: paces)
        return try #require(r.candidates.first?.slots.first { $0.slot == slot })
    }

    @Test func atASlotUnderSolidTheReachGrowsFromTheNaturalRating() throws {
        let right = try judgedSlot(youngLeftBack(), .D_R)
        let later = try #require(right.later)
        #expect(right.needsRetraining && abs(later.rating - right.ratingIfNatural) < 1e-9 && later.rating > right.rating)
        let left = try judgedSlot(youngLeftBack(), .D_L)
        #expect(abs(try #require(left.later).rating - left.rating) < 1e-9 && left.retraining == nil)
    }
    @Test func atASlotHeIsSolidAtTheReachIsAsBefore() throws {
        let line = EngineParameters.fm27WithoutCeiling.depthSolidFamiliarity.value
        let right = try judgedSlot(youngLeftBack(also: [.D_R: line]), .D_R)
        #expect(!right.needsRetraining && right.retraining == nil)
        #expect(abs(try #require(right.later).rating - right.rating) < 1e-9)
    }
    @Test func theRetrainingNamesInPossessionFirstWithItsWeeks() throws {
        let c = youngLeftBack()
        let parameters = EngineParameters.fm27WithoutCeiling
        func expected(_ position: Position) throws -> CandidateRetraining.Step {
            let found = try Training.weeksToSolid(for: c, learning: position, from: 1, paces: .none, parameters: parameters)
            return CandidateRetraining.Step(position: position, weeks: found?.weeks, basis: found?.basis)
        }
        // Left attacking midfield: AM (L) in possession, M (L) out of it; both at 1.
        let left = try assignment(.AM_L)
        #expect(left.ipPosition != left.oopPosition)
        let both = try #require(try judgedSlot(c, .AM_L).retraining)
        #expect(both.steps == [try expected(left.ipPosition), try expected(left.oopPosition)])
        #expect(both.totalWeeks == both.steps.compactMap(\.weeks).reduce(0, +) && both.totalWeeks != nil)
        // Natural in possession there: only the out-of-possession position to learn.
        var natural = c
        natural.familiarity[left.ipPosition] = 20
        let one = try #require(try judgedSlot(natural, .AM_L).retraining)
        #expect(one.steps.map(\.position) == [left.oopPosition])
        // A slot of one position in both phases is learnt once.
        let centre = try assignment(.D_CL)
        #expect(centre.ipPosition == centre.oopPosition)
        #expect(try #require(try judgedSlot(c, .D_CL).retraining).steps.map(\.position) == [centre.ipPosition])
    }
    @Test func aStepWithNoEstimateLeavesTheTotalUnknown() {
        let r = CandidateRetraining(steps: [.init(position: .midfielderLeft, weeks: 6, basis: .estimate),
                                            .init(position: .defenderLeft, weeks: nil, basis: nil)])
        #expect(r.totalWeeks == nil)
        #expect(CandidateRetraining(steps: [.init(position: .midfielderLeft, weeks: 6, basis: .estimate),
                                            .init(position: .defenderLeft, weeks: 9, basis: .estimate)]).totalWeeks == 15)
    }
    /// A measured pace of nothing gives no weeks: he is still judged, and the total is unknown.
    @Test func measuredPacesAreUsedWhenGiven() throws {
        func paces(_ pace: Double) -> RetrainingPaces {
            RetrainingPaces(bands: [BandPace(band: AgeBand(upToAge: 20), count: 6, pointsPerWeek: pace, estimatedPointsPerWeek: nil)])
        }
        let line = EngineParameters.fm27WithoutCeiling.depthSolidFamiliarity.value
        let measured = try #require(try judgedSlot(youngLeftBack(), .D_CL, paces: paces(1)).retraining)
        #expect(measured.steps.map(\.weeks) == [line - 1])
        guard case .measured? = measured.steps.first?.basis else { Issue.record("not measured"); return }
        let nothing = try judgedSlot(youngLeftBack(), .D_CL, paces: paces(0))
        #expect(nothing.retraining?.totalWeeks == nil && nothing.later != nil)
    }
    /// The figure against the first choice comes only from slots he can play, so the league-points order reads them alone.
    @Test func theLeaguePointsFigureComesOnlyFromPlayableSlots() throws {
        let players = try PlannerFixture.squad()
        let r = try report([candidate(.ST_C, level: 16), candidate(.D_L, level: 13) { $0.name = "B"; $0.id = PlayerID(key: "b") }],
                           players: players)
        for c in r.candidates {
            let measured = c.slots.filter { $0.results != nil }
            #expect(measured.allSatisfy { $0.isPlayable })
            #expect(c.bestLeaguePoints.map(\.slot.isPlayable) != false)
        }
    }
    /// Listed on First XI at a slot he has not learnt (no figure there), he keeps the figure of the slots he can play:
    /// the league-points order reads the level he stands at among them (the final review, 16 December 2026).
    @Test func listedAtASlotHeHasNotLearntHeKeepsHisFigure() throws {
        let players = try squad(levels: [named(.AM_C, "first"): 3, named(.AM_C, "second"): 3])
        let c = try #require(report([candidate(.D_L, level: 13)], players: players).candidates.first)
        let listed = try #require(c.slot(on: .firstEleven))
        #expect(!listed.isPlayable && listed.results == nil)
        let best = try #require(c.bestLeaguePoints)
        #expect(best.slot.slot == .D_L && best.slot.isPlayable)
        // A candidate listed where he can play reads that level, as before.
        let own = try #require(report([candidate(.D_L, level: 16)], players: PlannerFixture.squad()).candidates.first)
        #expect(own.bestLeaguePoints?.slot.slot == own.slot(on: .firstEleven)?.slot)
    }
    @Test func aGoalkeeperIsJudgedOnlyInGoal() throws {
        #expect(try today(candidate(.GK, level: 14), players: PlannerFixture.squad()).map(\.slot) == [.GK])
    }
    /// At a slot he cannot play he is never cover; at one he can, the cover share alone decides, as before.
    @Test func atASlotHeCannotPlayHeIsNeverCover() throws {
        let first = Rival(player: PlayerID(key: "f"), name: "F", age: 27, rating: 100, compared: 100, ability: 100,
                          comparedAbility: 100, isAgeNamed: false)
        let second = Rival(player: PlayerID(key: "s"), name: "S", age: 27, rating: 95, compared: 95, ability: 100,
                           comparedAbility: 100, isAgeNamed: false)
        func level(_ playable: Bool) -> CandidateLevel {
            Scouting.level(rating: 85, first: first, second: second, secondPlaceIsOpen: false, isPlayable: playable,
                           parameters: .fm27)
        }
        #expect(level(true) == .wouldCountAsCover)
        #expect(level(false) == .belowCover)
        #expect(Scouting.level(rating: 96, first: first, second: second, secondPlaceIsOpen: false, isPlayable: false,
                               parameters: .fm27) == .wouldMakeSecond)
    }
    @Test func theFigureIsGivenOnlyWherePlayable() throws {
        let slots = try today(candidate(.D_L, level: 16), players: PlannerFixture.squad())
        let left = try #require(slots.first { $0.slot == .D_L })
        #expect(left.results != nil)
        let right = try #require(slots.first { $0.slot == .D_R })
        #expect(!right.isPlayable && right.firstChoice != nil && right.results == nil)
    }
    /// His rating as a natural at a slot is his rating with both of its positions at 20; where he is natural, his rating.
    @Test func ratingIfNaturalIsHisRatingWithBothPositionsAtTwenty() throws {
        let c = candidate(.D_L, level: 14)
        let slots = try today(c, players: PlannerFixture.squad())
        let assignment = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == .D_R })
        var natural = c
        natural.familiarity[assignment.ipPosition] = 20
        natural.familiarity[assignment.oopPosition] = 20
        let engine = RatingEngine(profile: profile, parameters: .fm27WithoutCeiling, configuration: .fm27)
        let right = try #require(slots.first { $0.slot == .D_R })
        #expect(abs(right.ratingIfNatural - (try engine.rating(for: natural, in: assignment).value)) < 1e-9)
        #expect(right.ratingIfNatural > right.rating)
        let left = try #require(slots.first { $0.slot == .D_L })
        #expect(abs(left.ratingIfNatural - left.rating) < 1e-9)
        #expect(abs((try engine.ratingIfNatural(for: c, in: assignment)) - right.ratingIfNatural) < 1e-9)
    }
    @Test func atASlotWithNoFirstChoiceAnyoneWouldStart() throws {
        let players = try firstElevenWithout(.D_L)
        #expect(try needs(players).elevens.unfilledFirst == [.D_L])
        let slot = try #require(today(candidate(.D_L, level: 4), players: players).first)
        #expect(slot.level == .wouldStart && slot.firstChoice == nil && slot.marginOverFirst == nil)
        #expect(slot.stillWeakBy != nil)
        #expect(try #require(today(candidate(.D_L, level: 14), players: players).first).stillWeakBy == nil)
    }
    /// With the left back's two players gone, someone fills in there out of position: the candidate is compared with him.
    @Test func aFirstChoiceOutOfPositionIsComparedLikeAnyOther() throws {
        let players = try PlannerFixture.squad().filter { !$0.name.hasPrefix(SlotID.D_L.rawValue + " ") }
        let place = try #require(try needs(players).elevens.first.first { $0.slot == .D_L })
        #expect(place.isOutOfPosition)
        let slot = try #require(today(candidate(.D_L, level: 14), players: players).first)
        #expect(slot.level == .wouldStart && slot.firstChoice?.name == place.name && (slot.marginOverFirst ?? 0) > 0)
    }
    @Test func aCandidateOnLoanAtAThirdClubIsJudged() throws {
        let c = candidate(.D_L, level: 14) { $0.loanedTo = "Barnet" }
        #expect(try today(c, players: PlannerFixture.squad()).filter(\.isPlayable).count == 1)
    }
    @Test func aMissingFamiliarityIsAnErrorNamingThePlayer() throws {
        var c = candidate(.D_L, level: 14)
        let position = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == .D_L }?.ipPosition)
        c.familiarity[position] = nil
        #expect(throws: RatingError.missingFamiliarity(player: "Candidate", position: position)) {
            try today(c, players: PlannerFixture.squad())
        }
    }
    @Test func heldPlayersAreToldByIdClubOrNameAgeAndPotential() throws {
        let held = [Player.fixture(name: "Sam Reed", age: 22, potentialAbility: 130)].map { p in var p = p; p.id = .fmrte(7); return p }
        func pasted(_ edit: (inout Player) -> Void) -> Player { var p = Player.fixture(name: "Other", club: "Wrexham"); edit(&p); return p }
        func isHeld(_ p: Player) -> Bool { Scouting.isHeld(p, among: held, ownClub: "Oxford City") }
        #expect(isHeld(pasted { $0.id = .fmrte(7) }))
        #expect(!isHeld(pasted { $0.id = .fmrte(8) }))
        #expect(isHeld(pasted { $0.club = "oxford  city" }))
        #expect(isHeld(pasted { $0.loanedTo = "Oxford City" }))
        #expect(isHeld(pasted { $0.name = "Sam Reed"; $0.age = 22; $0.potentialAbility = 130 }))
        #expect(!isHeld(pasted { $0.name = "Sam Reed"; $0.age = 23; $0.potentialAbility = 130 }))
    }
    /// A squad imported without the Id column and a search paste both key by name: a namesake at another club stays.
    @Test func aNamesakeAtAnotherClubIsNotHeld() {
        let held = [Player.fixture(name: "Sam Reed", age: 22, potentialAbility: 130)]
        let namesake = Player.fixture(name: "Sam Reed", age: 27, potentialAbility: 110, club: "Wrexham")
        #expect(namesake.id == held[0].id)
        #expect(!Scouting.isHeld(namesake, among: held, ownClub: "Oxford City"))
    }
    @Test func eachCautionOnEachSideOfItsLine() throws {
        func cautions(_ attributes: [Attribute: Int]) throws -> [CandidateCaution] {
            try Scouting.cautions(for: Player.fixture(all: 10, attributes: attributes), parameters: .fm27)
        }
        #expect(try cautions([:]).isEmpty)
        #expect(try cautions([.consistency: 7]) == [CandidateCaution(attribute: .consistency, value: 7)])
        #expect(try cautions([.consistency: 8]).isEmpty)
        #expect(try cautions([.importantMatches: 7]).map(\.attribute) == [.importantMatches])
        #expect(try cautions([.injuryProneness: 15]).map(\.attribute) == [.injuryProneness])
        #expect(try cautions([.injuryProneness: 14]).isEmpty)
        #expect(try cautions([.controversy: 17]).map(\.attribute) == [.controversy])
        #expect(try cautions([.temperament: 7]).map(\.attribute) == [.temperament])
        #expect(try cautions([.professionalism: 7]).map(\.attribute) == [.professionalism])
        #expect(try cautions([.professionalism: 7, .consistency: 3]).map(\.attribute) == [.consistency, .professionalism])
    }
    @Test func aCandidateWithoutAHiddenAttributeIsAnError() {
        var c = Player.fixture(name: "No Data"); c.attributes[.consistency] = nil
        #expect(throws: RatingError.missingAttribute(player: "No Data", attribute: .consistency)) {
            try Scouting.cautions(for: c, parameters: .fm27)
        }
    }

    // MARK: Where a candidate could reach, and the list

    func report(_ pasted: [Player], hidden: [HiddenCandidate] = [], players: [Player],
                going: [Going] = []) throws -> CandidatesReport {
        try Scouting.candidates(pasted: pasted, held: players, hidden: hidden, ownClub: "Oxford City", tactic: tactic,
                                       needs: needs(players, going: going), catalog: catalog, profile: profile,
                                       parameters: .fm27WithoutCeiling)
    }
    @Test func aCandidateOfTwentyThreeHasALaterAndOneOfTwentyFourHasNone() throws {
        let players = try PlannerFixture.squad()
        let young = try #require(report([candidate(.D_L, level: 12) { $0.age = 23; $0.potentialAbility = 160 }], players: players).candidates.first)
        #expect(young.outlook != nil && young.slots[0].later != nil && young.outlook?.best?.slot == .D_L)
        #expect(young.outlook(at: young.slots[0])?.best == young.slots[0].later)
        let older = try #require(report([candidate(.D_L, level: 12) { $0.age = 24; $0.potentialAbility = 160 }], players: players).candidates.first)
        #expect(older.outlook == nil && older.slots[0].later == nil && !older.isAgeNamed)
        #expect(try #require(report([candidate(.D_L, level: 12) { $0.age = 30 }], players: players).candidates.first).isAgeNamed)
    }
    /// His outlook at the slot is what a squad player with his numbers would get there.
    @Test func theLaterIsTheOutlookCodesOwn() throws {
        let players = try PlannerFixture.squad()
        let c = candidate(.D_L, level: 12) { $0.age = 19; $0.potentialAbility = 190 }
        let slot = try #require(report([c], players: players).candidates.first?.slots.first)
        let later = try #require(slot.later)
        #expect(later.level == .couldPassFirst && later.firstChoice?.name == PlannerFixture.name(.D_L, "first"))
        #expect(later.rating == slot.rating && later.reachRating > slot.rating)
        let capped = candidate(.D_L, level: 4) { $0.age = 19; $0.potentialAbility = 101 }
        #expect(try #require(report([capped], players: players).candidates.first?.slots.first?.later).level == .markedlyLower)
    }
    @Test func aFirstChoiceWhoIsDevelopingIsComparedAtHisOwnReach() throws {
        let first = PlannerFixture.name(.D_L, "first")
        let players = try PlannerFixture.squad().map { p in var p = p; if p.name == first { p.age = 19; p.potentialAbility = 190 }; return p }
        let c = candidate(.D_L, level: 13) { $0.age = 22; $0.potentialAbility = 110 }
        let rival = try #require(report([c], players: players).candidates.first?.slots.first?.later?.firstChoice)
        #expect(rival.compared > rival.rating)
    }
    @Test func heldPlayersAreLeftOutAndNamed() throws {
        let players = try PlannerFixture.squad()
        let mine = candidate(.D_L, level: 14) { $0.name = "Mine"; $0.id = PlayerID(key: "mine"); $0.club = "Oxford City" }
        let r = try report([mine, candidate(.D_L, level: 14)], players: players)
        #expect(r.leftOut == ["Mine"] && r.candidates.map(\.player.name) == ["Candidate"])
    }
    @Test func twoPastedNamesakesAreBothJudged() throws {
        let a = candidate(.D_L, level: 14) { $0.id = PlayerID(key: "candidate#120") }
        let b = candidate(.D_L, level: 13) { $0.id = PlayerID(key: "candidate#130"); $0.potentialAbility = 130 }
        let r = try report([a, b], players: PlannerFixture.squad())
        #expect(r.candidates.count == 2 && Set(r.candidates.map(\.id)).count == 2)
        #expect(r.candidates.count == 2 && CandidateList.allCases.map(r.count(on:)).reduce(0, +) == 2)
    }
    @Test func atASlotWithNoFirstChoiceTheReachIsSetAgainstTheWeakLine() throws {
        let players = try firstElevenWithout(.D_L)
        let grower = candidate(.D_L, level: 12) { $0.age = 19; $0.potentialAbility = 190 }
        let r = try #require(report([grower], players: players).candidates.first)
        #expect(r.slots[0].later?.level == nil && r.slots[0].laterAgainstWeakLine?.clears == true)
        let capped = candidate(.D_L, level: 4) { $0.age = 19; $0.potentialAbility = 101 }
        #expect(try #require(report([capped], players: players).candidates.first).slots[0].laterAgainstWeakLine?.clears == false)
    }
    @Test func theSameInputsGiveTheSameReport() throws {
        let players = try squadWithAWeakLeftBack()
        let pasted = [candidate(.D_L, level: 14), candidate(.AM_C, level: 15) { $0.name = "B"; $0.id = PlayerID(key: "b") }]
        #expect(try report(pasted, players: players) == (try report(pasted, players: players.reversed())))
    }
    /// The goalkeeper's reach is taken as ability through the offset (70) against the weak share (0.95) of the outfield
    /// first choices' average of offset + ability (the fixture squad's abilities are 100: 0.95 x 170 = 161.5): a reach
    /// of 92 or more clears it, 91 or less does not. The first goalkeeper reaches exactly 100, which clears it only with
    /// the offset (100 alone is under 161.5); the second is capped at 80, which falls short.
    @Test func atTheGoalkeepersSlotTheReachIsSetAgainstTheWeakLineByAbility() throws {
        let players = try firstElevenWithout(.GK)
        let reaches = candidate(.GK, level: 12) { $0.age = 19; $0.currentAbility = 95; $0.potentialAbility = 100 }
        let r = try #require(report([reaches], players: players).candidates.first)
        #expect(r.listedAt == [.firstEleven: .GK] && r.slots[0].firstChoice == nil && r.slots[0].laterAgainstWeakLine?.clears == true)
        let capped = candidate(.GK, level: 12) { $0.age = 19; $0.currentAbility = 80; $0.potentialAbility = 80 }
        #expect(try #require(report([capped], players: players).candidates.first).slots[0].laterAgainstWeakLine?.clears == false)
    }
    // MARK: Helpers the lists' tests share (`ScoutingListsTests`)

    /// The fixture squad with the named players' every attribute set to the level given, and those in `without` gone.
    func squad(levels: [String: Int] = [:], without: Set<String> = []) throws -> [Player] {
        try PlannerFixture.squad().filter { !without.contains($0.name) }.map { p in
            var p = p
            if let level = levels[p.name] { p.attributes = p.attributes.mapValues { _ in level } }
            return p
        }
    }
    func named(_ slot: SlotID, _ tier: String) -> String { PlannerFixture.name(slot, tier) }
    /// `squad`, with both players of every slot outside `keep` at 20 in every attribute: a candidate is judged at every
    /// slot he could train for (16 December 2026), and this keeps one strong at his own slots from starting at another.
    func strongElsewhere(than keep: Set<SlotID>, levels: [String: Int] = [:], without: Set<String> = []) throws -> [Player] {
        var all = levels
        for slot in SlotID.allCases where !keep.contains(slot) {
            for tier in ["first", "second"] where all[named(slot, tier)] == nil { all[named(slot, tier)] = 20 }
        }
        return try squad(levels: all, without: without)
    }
    func pasted(_ name: String, _ slot: SlotID, _ level: Int, also: [SlotID: Int] = [:], age: Int = 25,
                potential: Int = 120) -> Player {
        candidate(slot, level: level, also: also) {
            $0.name = name; $0.id = PlayerID(key: name); $0.age = age; $0.potentialAbility = potential
        }
    }
    /// Only the training facilities reach a pasted player's estimate: a stall keyed to his id is ignored, as he has no readings.
    @Test func aPastedPlayersEstimateTakesOnlyTheFacilities() throws {
        let players = try squad(levels: [named(.D_L, "first"): 13])
        let young = pasted("grower", .D_L, 12, age: 18, potential: 190)
        func estimate(_ growth: GrowthContext) throws -> ReachEstimate {
            let r = try Scouting.candidates(pasted: [young], held: players, ownClub: "Oxford City", tactic: tactic,
                                            needs: needs(players), catalog: catalog, profile: profile,
                                            parameters: .fm27, growth: growth)
            return try #require(r.candidates.first?.outlook?.estimate)
        }
        let unknown = try estimate(.unknown)
        let best = try estimate(GrowthContext(trainingFacilities: 20, trends: [:]))
        #expect(unknown.facilitiesAssumed && !best.facilitiesAssumed)
        #expect(best.ceiling > unknown.ceiling)
        let stall = GrowthStall(capShare: 0.7, isAtCap: true, since: Day(year: 2026, month: 5, day: 1)!)
        let stalled = try estimate(GrowthContext(trainingFacilities: 20, trends: [young.id: .stalled(stall)]))
        #expect(stalled == best)
    }

    func judged(_ c: Player, players: [Player]) throws -> Candidate {
        try #require(report([c], players: players).candidates.first)
    }

    /// Left back: first choice raised to 20 and no second choice, so at 12 he makes the second eleven only because
    /// nobody in position is there, rating under the cover share. Right back: second raised to 13, so at 12 he is real
    /// cover. The place he holds only by default ranks below cover, so Others lists him at right back.
    @Test func aSecondElevenPlaceUnderTheCoverShareRanksBelowCover() throws {
        let players = try squad(levels: [named(.D_L, "first"): 20, named(.D_R, "second"): 13],
                                without: [named(.D_L, "second")])
        let c = try judged(pasted("p", .D_L, 12, also: [.D_R: 20]), players: players)
        #expect(c.slots.filter(\.isPlayable).map(\.level) == [.wouldMakeSecond, .wouldCountAsCover])
        #expect(c.listedAt == [.others: .D_R])
        // With the right back's second choice at 12, as the fixture has it, he makes the second eleven there in earnest.
        let real = try judged(pasted("p", .D_L, 12, also: [.D_R: 20]),
                              players: squad(levels: [named(.D_L, "first"): 20], without: [named(.D_L, "second")]))
        #expect(real.slots.filter(\.isPlayable).map(\.level) == [.wouldMakeSecond, .wouldMakeSecond] && real.listedAt == [.secondEleven: .D_R])
    }

    // The one-sided tests.
    @Test func cautionsOnTheirLineAreNotGiven() throws {
        func cautions(_ attributes: [Attribute: Int]) throws -> [CandidateCaution] {
            try Scouting.cautions(for: Player.fixture(all: 10, attributes: attributes), parameters: .fm27)
        }
        #expect(try cautions([.importantMatches: 8]).isEmpty)
        #expect(try cautions([.controversy: 16]).isEmpty)
        #expect(try cautions([.temperament: 8]).isEmpty)
        #expect(try cautions([.professionalism: 8]).isEmpty)
    }
    /// The goalkeeper's slot has nobody; at ability 60 against the outfield's 100 he leaves it weak, by ability.
    @Test func atTheGoalkeepersSlotStillWeakIsByAbility() throws {
        let players = try firstElevenWithout(.GK)
        let weak = try #require(today(candidate(.GK, level: 12) { $0.currentAbility = 60 }, players: players).first)
        #expect(weak.stillWeakBy == WeakGap(gap: 1 - 150.0 / 190.0, measure: .ability(his: 60, average: 100)))   // the offset of 90
        #expect(try #require(today(candidate(.GK, level: 12), players: players).first).stillWeakBy == nil)
    }
    @Test func aPastedPlayerOnLoanAtAThirdClubIsNotHeld() throws {
        let c = candidate(.D_L, level: 14) { $0.loanedTo = "Barnet" }
        #expect(!Scouting.isHeld(c, among: try PlannerFixture.squad(), ownClub: "Oxford City"))
        #expect(try report([c], players: PlannerFixture.squad()).candidates.count == 1)
    }
    @Test func theReportCarriesTheWeakestEvidenceAmongItsCandidates() throws {
        let players = try PlannerFixture.squad()
        let mine = candidate(.D_L, level: 14) { $0.club = "Oxford City" }
        #expect(try report([mine], players: players).basis == nil)
        let r = try report([candidate(.D_L, level: 14), pasted("young", .AM_C, 12, age: 19, potential: 150)], players: players)
        #expect(r.basis == Evidence.weakest(r.candidates.map(\.basis)) && r.basis == .derived)
    }

    // MARK: A group for each position in the two mixed parts

    // MARK: Hidden players

    @Test func aHiddenPlayerIsLeftOutAndReturnedApart() throws {
        let players = try PlannerFixture.squad()
        let a = candidate(.D_L, level: 15) { $0.name = "Abdi Sharif"; $0.id = PlayerID(key: "abdi sharif"); $0.potentialAbility = 120 }
        let b = candidate(.D_L, level: 15) { $0.name = "Brad Walker"; $0.id = PlayerID(key: "brad walker"); $0.potentialAbility = 120 }
        let r = try report([a, b], hidden: [HiddenCandidate(a)], players: players)
        #expect(r.candidates.map(\.player.name) == ["Brad Walker"])
        #expect(r.hidden == [a])
        #expect(CandidateList.allCases.flatMap { r.groups(for: $0) }.flatMap(\.candidates).map(\.candidate.player.name) == ["Brad Walker"])
    }
    @Test func withNobodyHiddenTheReportIsAsBefore() throws {
        let players = try PlannerFixture.squad()
        let a = candidate(.D_L, level: 15)
        let r = try report([a], hidden: [], players: players)
        #expect(r.candidates.count == 1 && r.hidden.isEmpty)
        // Hiding somebody else changes nothing for him.
        let other = try report([a], hidden: [HiddenCandidate(name: "Somebody Else", potentialAbility: a.potentialAbility)],
                               players: players)
        #expect(other.candidates == r.candidates && other.hidden.isEmpty)
    }
    @Test func aHiddenPlayerIsKnownByNameAsNormalisedAndPotentialAbilityOnly() {
        let p = candidate(.D_L, level: 15) { $0.name = "Abdi Sharif"; $0.potentialAbility = 120; $0.age = 26 }
        #expect(HiddenCandidate(name: "abdi  SHARIF", potentialAbility: 120).matches(p))   // as PlayerID.normalise compares
        #expect(!HiddenCandidate(name: "Abdi Sharif", potentialAbility: 121).matches(p))   // a namesake
        #expect(!HiddenCandidate(name: "Abdi Sharifi", potentialAbility: 120).matches(p))
        var older = p; older.age = 27
        #expect(HiddenCandidate(p).matches(older))                                          // a birthday changes nothing
        #expect(HiddenCandidate(p) == HiddenCandidate(name: "Abdi Sharif", potentialAbility: 120))   // the name as pasted
        #expect(Scouting.isHidden(p, among: [HiddenCandidate(p)]) && !Scouting.isHidden(p, among: []))
    }
    @Test func aHeldPlayerWhoIsAlsoHiddenIsLeftOutAsHeld() throws {
        let players = try PlannerFixture.squad()
        let own = try #require(players.first)
        let r = try report([own], hidden: [HiddenCandidate(own)], players: players)
        #expect(r.leftOut == [own.name] && r.hidden.isEmpty)
    }
    @Test func hiddenPlayersDoNotCountTowardsTheEvidence() throws {
        let players = try PlannerFixture.squad()
        let a = candidate(.D_L, level: 15)
        let r = try report([a], hidden: [HiddenCandidate(a)], players: players)
        #expect(r.candidates.isEmpty && r.basis == nil && r.hidden.count == 1)
    }
    /// A hidden player is not judged: one who could not be rated stops nothing while he is hidden.
    @Test func aHiddenPlayerIsNotJudged() throws {
        let players = try PlannerFixture.squad()
        let broken = candidate(.D_L, level: 15) { $0.attributes[.consistency] = nil }
        #expect(throws: (any Error).self) { try report([broken], players: players) }
        #expect(try report([broken], hidden: [HiddenCandidate(broken)], players: players).hidden == [broken])
    }
    @Test func aHiddenCandidateRoundTripsAsJSONAndNeedsBothKeys() throws {
        let h = HiddenCandidate(name: "Abdi Sharif", potentialAbility: 120)
        #expect(try JSONDecoder().decode(HiddenCandidate.self, from: JSONEncoder().encode(h)) == h)
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(HiddenCandidate.self, from: Data(#"{"name":"A"}"#.utf8)) }
    }

    // MARK: What he would add in league points

    @Test func aCandidateAtATestedSlotCarriesTheFigureAgainstTheFirstChoice() throws {
        let players = try PlannerFixture.squad()
        let pasted = candidate(.ST_C, level: 16)
        let slot = try #require(today(pasted, players: players).first { $0.slot == .ST_C })
        let first = try #require(slot.firstChoice)
        let firstPlayer = try #require(players.first { $0.id == first.player })
        let assignment = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == .ST_C })
        let expected = try ResultsWorth.figure(of: pasted, over: firstPlayer, in: assignment, parameters: .fm27)
        let results = try #require(slot.results)
        #expect(results.against == first.player && results.againstName == first.name && results.slot == .ST_C)
        #expect(results.figure == expected && !results.isGoalkeeperSlot && !results.againstIsNextBest)
        guard case .points(let points) = results.figure else { Issue.record("not measured"); return }
        #expect(points > 0)
    }

    @Test func theGoalkeepersSlotIsToldAsSuch() throws {
        let slot = try #require(today(candidate(.GK, level: 16), players: try PlannerFixture.squad()).first { $0.slot == .GK })
        #expect(slot.results?.isGoalkeeperSlot == true)
    }

    @Test func aSlotWithNoFirstChoiceCarriesNoFigure() throws {
        let slot = try #require(today(candidate(.D_L, level: 16), players: try firstElevenWithout(.D_L)).first { $0.slot == .D_L })
        #expect(slot.firstChoice == nil && slot.results == nil)
    }

    /// Left attacking midfield in the sample tactic is M (L) out of possession, which no test had a player at. (Left
    /// back was the untested slot until 3 December 2026, when the lab's rows gave the full backs a figure.)
    @Test func anUntestedSlotIsNotMeasured() throws {
        let slot = try #require(today(candidate(.AM_L, level: 16), players: try PlannerFixture.squad()).first { $0.slot == .AM_L })
        #expect(slot.results?.figure == .notMeasured)
        let back = try #require(today(candidate(.D_L, level: 16), players: try PlannerFixture.squad()).first { $0.slot == .D_L })
        guard case .points(let points)? = back.results?.figure else { Issue.record("left back is not measured"); return }
        #expect(points > 0)
    }

    @Test func theFigureDoesNotChangeHisLevelOrTheOrder() throws {
        let players = try PlannerFixture.squad()
        let pasted = [candidate(.ST_C, level: 16), candidate(.D_L, level: 13), candidate(.ST_C, level: 12) { $0.name = "Other" }]
        var emptied = EngineParameters.fm27
        emptied.resultsWorthRules = Parameter(ResultsWorthRules(pointsPerLevel: [:]), .derived, source: "test")
        func judged(_ parameters: EngineParameters) throws -> CandidatesReport {
            try Scouting.candidates(pasted: pasted, held: players, ownClub: "Oxford City", tactic: tactic,
                                    needs: needs(players), catalog: catalog, profile: profile, parameters: parameters)
        }
        let with = try judged(.fm27), without = try judged(emptied)
        #expect(with.candidates.flatMap(\.slots).contains { $0.results?.figure != .notMeasured })
        #expect(without.candidates.flatMap(\.slots).allSatisfy { $0.results == nil || $0.results?.figure == .notMeasured })
        for list in CandidateList.allCases {
            let a = with.groups(for: list), b = without.groups(for: list)
            #expect(a.map { "\($0.id)\($0.candidates.map(\.id.key))" } == b.map { "\($0.id)\($0.candidates.map(\.id.key))" })
        }
        #expect(with.candidates.map { $0.slots.filter(\.isPlayable).map(\.level) } == without.candidates.map { $0.slots.filter(\.isPlayable).map(\.level) })
        #expect(with.candidates.map(\.listedAt) == without.candidates.map(\.listedAt))
    }
}
