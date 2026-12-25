import Foundation
import Testing
@testable import LineupEngine

/// The squad plan's elevens and steps (`docs/superpowers/specs/2026-12-20-fm27-squad-plan-design.md`, "The plan").
/// The squad is the planner fixture's: two naturals a slot, every attribute 14 and 12. On it a natural left back with
/// every attribute at 12, 13, 14 and 16 rates about 135.7, 144.4, 153.2 and 170.7, and one rated 1 there about 6.6 less.
@Suite struct SquadPlanTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    let parameters = EngineParameters.fm27WithoutCeiling
    let club = "Oxford City"
    let day = Day(year: 2031, month: 7, day: 1)!

    // MARK: - Building

    /// The fixture's squad with nobody left to grow, so only the players a test adds or changes move; without the
    /// first choices of `open`, so those slots are held by a player rated 12.
    func squad(open: [SlotID] = []) throws -> [Player] {
        let gone = Set(open.map { PlannerFixture.id($0, "first") })
        return try PlannerFixture.squad().filter { !gone.contains($0.id) }.map(settled)
    }

    func settled(_ player: Player) -> Player {
        var copy = player
        copy.potentialAbility = copy.currentAbility
        return copy
    }

    /// A player rated 1 everywhere unless `familiarity` says otherwise, with no room to grow unless `potential` is given.
    func outsider(_ name: String = "Outsider", all: Int = 16, age: Int = 25, potential: Int = 100,
                  attributes: [Attribute: Int] = [:], familiarity: [Position: Int] = [:],
                  loanedTo: String? = nil) -> Player {
        Player.fixture(name: name, age: age, all: all, attributes: attributes, familiarity: familiarity,
                       currentAbility: 100, potentialAbility: potential, loanedTo: loanedTo)
    }

    func plan(_ players: [Player], seasons: Int = 2, going: [Going] = [], accepted: [Retraining] = [],
              turnedDown: Set<SquadPlanChoice> = [], paces: RetrainingPaces = .none,
              parameters: EngineParameters? = nil) throws -> SquadPlanReport {
        let q = parameters ?? self.parameters
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: club, catalog: catalog,
                                         profile: profile, parameters: q)
        return try SquadPlan.report(tactic: tactic, players: players, ownClub: club, seasons: seasons, going: going,
                                    elevens: elevens, accepted: accepted, turnedDown: turnedDown, paces: paces,
                                    growth: .unknown, catalog: catalog, profile: profile, parameters: q)
    }

    /// Every player and slot but `allowed`, as choices turned down, so that only those may be planned: the fixture's
    /// players are alike in every attribute, and left free the plan has one of them learn whatever another may not.
    func only(_ allowed: [SquadPlanChoice], among players: [Player]) throws -> Set<SquadPlanChoice> {
        let slots = try tactic.assignments(catalog: catalog).map(\.slot)
        return Set(players.flatMap { player in slots.map { SquadPlanChoice(player: player.id, slot: $0) } })
            .subtracting(allowed)
    }

    func assignment(_ slot: SlotID) throws -> SlotAssignment {
        try #require(try tactic.assignments(catalog: catalog).first { $0.slot == slot })
    }

    var engine: RatingEngine { RatingEngine(profile: profile, parameters: parameters, configuration: .fm27) }

    func name(_ places: [SquadPlanPlace], _ slot: SlotID) -> String? { places.first { $0.slot == slot }?.name }

    func step(_ report: SquadPlanReport, _ player: Player) -> SquadPlanStep? {
        report.steps.first { $0.choice.player == player.id }
    }

    func first(_ slot: SlotID) -> String { PlannerFixture.name(slot, "first") }
    func second(_ slot: SlotID) -> String { PlannerFixture.name(slot, "second") }

    // MARK: - Whom the planner favours in full

    @Test func theFirstElevensPositionsAreThoseOfEachPlayersSlotInBothPhases() throws {
        let report = try plan(try squad())
        let found = try SquadPlan.firstElevenPositions([report], tactic: tactic, catalog: catalog)
        #expect(Set(found.keys) == Set(report.first.map(\.player)))
        for place in report.first {
            let at = try assignment(place.slot)
            #expect(found[place.player] == [at.ipPosition, at.oopPosition], "\(place.slot)")
        }
        #expect(report.second.allSatisfy { found[$0.player] == nil })
        #expect(try SquadPlan.firstElevenPositions([], tactic: tactic, catalog: catalog).isEmpty)
    }

    @Test func aPlayerInTheFirstElevenOfOnlyOneHorizonCounts() throws {
        let kid = kid(potential: 135), players = try squad() + [kid]
        let one = try plan(players, seasons: 1), two = try plan(players, seasons: 2)
        func found(_ reports: [SquadPlanReport]) throws -> Set<Position>? {
            try SquadPlan.firstElevenPositions(reports, tactic: tactic, catalog: catalog)[kid.id]
        }
        #expect(try found([one]) == nil)
        #expect(try found([one, two])?.contains(.defenderLeft) == true)
    }

    // MARK: - Growth and decline

    private func kid(potential: Int) -> Player {
        outsider("Kid", all: 13, age: 19, potential: potential, familiarity: [.defenderLeft: 20])
    }

    @Test func growthPutsAProspectInTheFirstElevenAtTwoSeasonsAndTheSecondAtOne() throws {
        let players = try squad() + [kid(potential: 135)]
        let one = try plan(players, seasons: 1), two = try plan(players, seasons: 2)
        #expect(name(one.first, .D_L) == first(.D_L) && name(one.second, .D_L) == "Kid")
        #expect(name(two.first, .D_L) == "Kid" && name(two.second, .D_L) == first(.D_L))
        #expect(one != two)
        // He is natural there, so nobody has anything to learn.
        #expect(one.steps.isEmpty && two.steps.isEmpty)
        let place = try #require(two.first.first { $0.slot == .D_L })
        #expect(place.ageThen == 21 && !place.learns && !place.isOnLoan)
        let today = try engine.rating(for: kid(potential: 135), in: assignment(.D_L)).value
        let then = try SquadPlan.abilityThen(kid(potential: 135), seasons: 2, growth: .unknown, parameters: parameters)
        #expect(abs(place.ratingThen - today * (90 + then) / 190) < 1e-9)
        #expect(two.seasons == 2 && one.seasons == 1 && two.tactic == tactic.name)
    }

    @Test func aProspectWithNoRoomStaysWhereHeIs() throws {
        let players = try squad() + [kid(potential: 100)]
        for seasons in [1, 2] {
            let report = try plan(players, seasons: seasons)
            #expect(name(report.first, .D_L) == first(.D_L) && name(report.second, .D_L) == "Kid")
        }
    }

    private func withVeteran(age: Int) throws -> [Player] {
        let rival = outsider("Rival", all: 13, age: 27, familiarity: [.defenderLeft: 20])
        return try squad().map { player in
            guard player.id == PlannerFixture.id(.D_L, "first") else { return player }
            var veteran = player
            veteran.age = age
            return veteran
        } + [rival]
    }

    @Test func declineTakesAFirstChoiceOfThirtyThreeOutAtTwoSeasons() throws {
        let players = try withVeteran(age: 33)
        #expect(name(try plan(players, seasons: 1).first, .D_L) == first(.D_L))
        let two = try plan(players, seasons: 2)
        #expect(name(two.first, .D_L) == "Rival" && name(two.second, .D_L) == first(.D_L))
    }

    @Test func aFirstChoiceOfTwentyNineIsNotPassed() throws {
        let two = try plan(try withVeteran(age: 29), seasons: 2)
        #expect(name(two.first, .D_L) == first(.D_L) && name(two.second, .D_L) == "Rival")
    }

    // MARK: - The price

    /// The left back's first choice, with `familiarity` at left back.
    private func nearly(_ familiarity: Int) throws -> (players: [Player], player: Player, gain: Double) {
        let player = outsider("Nearly", all: 14, familiarity: [.defenderLeft: familiarity])
        let gain = try engine.ratingIfNatural(for: player, in: assignment(.D_L))
            - engine.rating(for: player, in: assignment(.D_L)).value
        return (try squad(open: [.D_L]) + [player], player, gain)
    }

    @Test func aGainUnderThePriceIsNotPlanned() throws {
        let (players, player, gain) = try nearly(19)
        #expect(gain > 0.1 && gain < 1)
        let report = try plan(players)
        let place = try #require(report.first.first { $0.slot == .D_L })
        #expect(place.name == "Nearly" && !place.learns)
        #expect(abs(place.ratingThen - (try engine.rating(for: player, in: assignment(.D_L)).value)) < 1e-9)
        #expect(report.steps.isEmpty)
    }

    @Test func aGainOverThePriceIsPlanned() throws {
        let (players, player, gain) = try nearly(14)
        #expect(gain > 1)
        let report = try plan(players)
        let place = try #require(report.first.first { $0.slot == .D_L })
        #expect(place.name == "Nearly" && place.learns)
        #expect(abs(place.ratingThen - (try engine.ratingIfNatural(for: player, in: assignment(.D_L)))) < 1e-9)
        let step = try #require(step(report, player))
        #expect(step.kind == .startNow && step.choice == SquadPlanChoice(player: player.id, slot: .D_L))
        #expect(step.eleven == .first && step.position == .defenderLeft && step.familiarity == 14 && step.after == nil)
        #expect(step.name == "Nearly" && step.age == 25 && step.ageThen == 27)
        #expect(abs(step.ratingThen - place.ratingThen) < 1e-9 && abs(step.ratingIfNaturalNow - place.ratingThen) < 1e-9)
        #expect(abs(step.firstElevenGain - gain) < 1e-9 && abs(step.secondElevenGain) < 1e-9)
        #expect(step.replaces == nil && !step.tiesRetraining)
    }

    @Test func withNoPriceTheSmallGainIsPlanned() throws {
        var free = parameters
        free.squadPlanLearningPrice = Parameter(SquadPlanLearningPrice(toStart: 0, perPoint: 0), .derived, source: "test")
        let (players, _, _) = try nearly(19)
        // Nothing holds the plan back: the fixture's players, alike in every attribute, are moved about for fractions.
        #expect(try plan(players).steps.isEmpty)
        #expect(try !plan(players, parameters: free).steps.isEmpty)
    }

    // MARK: - The price grows with how far he has to go

    /// The parameters with the price given.
    private func priced(toStart: Double, perPoint: Double) -> EngineParameters {
        var q = parameters
        q.squadPlanLearningPrice = Parameter(SquadPlanLearningPrice(toStart: toStart, perPoint: perPoint), .derived,
                                             source: "test")
        return q
    }

    @Test func thePriceIsCountedOnThePointsShortOfNatural() throws {
        // At 10 he has 10 points to gain: planned while the gain beats ten times the price of a point, and not after.
        let (players, player, gain) = try nearly(10)
        let allowed = try only([SquadPlanChoice(player: player.id, slot: .D_L)], among: players)
        let under = try plan(players, turnedDown: allowed, parameters: priced(toStart: 0, perPoint: gain / 10 * 0.99))
        let over = try plan(players, turnedDown: allowed, parameters: priced(toStart: 0, perPoint: gain / 10 * 1.01))
        #expect(under.first.first { $0.slot == .D_L }?.learns == true && step(under, player) != nil)
        #expect(over.first.first { $0.slot == .D_L }?.learns == false && over.steps.isEmpty)
    }

    @Test func thePartToStartIsAddedToThePartForThePoints() throws {
        let (players, player, gain) = try nearly(10)
        let allowed = try only([SquadPlanChoice(player: player.id, slot: .D_L)], among: players)
        // Half the gain for the points: planned with a little under the other half to start, and not with a little over.
        let under = try plan(players, turnedDown: allowed, parameters: priced(toStart: gain * 0.49, perPoint: gain / 20))
        let over = try plan(players, turnedDown: allowed, parameters: priced(toStart: gain * 0.51, perPoint: gain / 20))
        #expect(step(under, player) != nil)
        #expect(over.steps.isEmpty)
    }

    @Test func thePointsOfBothOfASlotsPositionsAreAddedUp() throws {
        // 15 at each of the left wing's two positions: 10 points to gain, not 5.
        let (players, player) = try winger(familiarity: [.attackingMidLeft: 15, .midfielderLeft: 15])
        let gain = try engine.ratingIfNatural(for: player, in: assignment(.AM_L))
            - engine.rating(for: player, in: assignment(.AM_L)).value
        #expect(gain > 0.5)
        let allowed = try only([SquadPlanChoice(player: player.id, slot: .AM_L)], among: players)
        let under = try plan(players, turnedDown: allowed, parameters: priced(toStart: 0, perPoint: gain / 10 * 0.99))
        let over = try plan(players, turnedDown: allowed, parameters: priced(toStart: 0, perPoint: gain / 10 * 1.01))
        #expect(step(under, player)?.choice.slot == .AM_L)
        #expect(over.steps.isEmpty)
    }

    @Test func aPositionHeIsAlreadyLearningAddsNothingToThePrice() throws {
        // Learning the In Possession position, he is counted natural there: the price is for the 19 points of the other.
        let (players, player) = try winger()
        let learning = Retraining(player: player.id, position: .attackingMidLeft, acceptedOn: day)
        var counted = player
        counted.familiarity[.attackingMidLeft] = 20
        let gain = try engine.ratingIfNatural(for: player, in: assignment(.AM_L))
            - engine.rating(for: counted, in: assignment(.AM_L)).value
        #expect(gain > 0.5)
        let allowed = try only([SquadPlanChoice(player: player.id, slot: .AM_L)], among: players)
        let under = try plan(players, accepted: [learning], turnedDown: allowed,
                             parameters: priced(toStart: 0, perPoint: gain / 19 * 0.99))
        let over = try plan(players, accepted: [learning], turnedDown: allowed,
                            parameters: priced(toStart: 0, perPoint: gain / 19 * 1.01))
        #expect(under.first.first { $0.slot == .AM_L }?.name == player.name)
        #expect(step(under, player)?.after == .midfielderLeft)
        // Over the price he is placed as he is, on the retraining under way alone.
        #expect(over.first.first { $0.slot == .AM_L }?.name == player.name)
        #expect(step(over, player)?.after == nil)
    }

    /// Two players for the open left back: Far a little the better as a natural and at 1 there, Near at 15.
    private func nearAndFar(near: Int, far: Int) throws -> (players: [Player], near: Player, far: Player, edge: Double) {
        let nearer = outsider("Near", all: 14, familiarity: [.defenderLeft: near])
        let farther = outsider("Far", all: 14, attributes: [.strength: 15], familiarity: [.defenderLeft: far])
        let edge = try engine.ratingIfNatural(for: farther, in: assignment(.D_L))
            - engine.ratingIfNatural(for: nearer, in: assignment(.D_L))
        return (try squad(open: [.D_L]) + [nearer, farther], nearer, farther, edge)
    }

    @Test func theNearerPlayerIsPlannedBeforeOneALittleBetterFromFarther() throws {
        let (players, near, far, edge) = try nearAndFar(near: 15, far: 1)
        // The scenario: Far is the better natural by less than his 14 more points cost.
        #expect(edge > 0.05 && edge < 1.4)
        let allowed = try only([SquadPlanChoice(player: near.id, slot: .D_L), SquadPlanChoice(player: far.id, slot: .D_L)],
                               among: players)
        let report = try plan(players, turnedDown: allowed)
        #expect(name(report.first, .D_L) == "Near" && name(report.second, .D_L) == "Far")
        #expect(step(report, near)?.eleven == .first && step(report, far)?.eleven == .second)
        // With one price whatever the distance, the better natural has the place.
        let flat = try plan(players, turnedDown: allowed, parameters: priced(toStart: 1, perPoint: 0))
        #expect(name(flat.first, .D_L) == "Far" && name(flat.second, .D_L) == "Near")
    }

    @Test func twoPlayersAsFarAsEachOtherAreChosenByRatingWhateverThePrice() throws {
        let (players, near, far, edge) = try nearAndFar(near: 10, far: 10)
        #expect(edge > 0.05)
        let allowed = try only([SquadPlanChoice(player: near.id, slot: .D_L), SquadPlanChoice(player: far.id, slot: .D_L)],
                               among: players)
        for q in [parameters, priced(toStart: 1, perPoint: 0), priced(toStart: 0, perPoint: 0.3)] {
            let report = try plan(players, turnedDown: allowed, parameters: q)
            #expect(name(report.first, .D_L) == "Far" && name(report.second, .D_L) == "Near")
        }
    }

    // MARK: - Two retrainings that only pay off together

    /// A left back whose attributes suit a striker a little better, and a striker whose attributes suit a left back:
    /// each is the first choice where he is natural, and either moving alone leaves the other out of position.
    private func swappers() throws -> (players: [Player], a: Player, b: Player) {
        let a = outsider("Aaron", all: 14, attributes: [.finishing: 20, .stamina: 11], familiarity: [.defenderLeft: 20])
        let b = outsider("Boris", all: 14, attributes: [.finishing: 9], familiarity: [.striker: 20])
        return (try squad(open: [.D_L, .ST_C]) + [a, b], a, b)
    }

    @Test func twoRetrainingsThatOnlyPayOffTogetherAreBothPlanned() throws {
        let (players, a, b) = try swappers()
        func rating(_ player: Player, _ slot: SlotID, natural: Bool) throws -> Double {
            natural ? try engine.ratingIfNatural(for: player, in: assignment(slot))
                : try engine.rating(for: player, in: assignment(slot)).value
        }
        let together = try rating(a, .ST_C, natural: true) + rating(b, .D_L, natural: true)
            - rating(a, .D_L, natural: false) - rating(b, .ST_C, natural: false)
        let aAlone = try rating(a, .ST_C, natural: true) + rating(b, .D_L, natural: false)
            - rating(a, .D_L, natural: false) - rating(b, .ST_C, natural: false)
        let bAlone = try rating(a, .ST_C, natural: false) + rating(b, .D_L, natural: true)
            - rating(a, .D_L, natural: false) - rating(b, .ST_C, natural: false)
        // The scenario: the swap is worth more than two prices, and neither half is worth one.
        #expect(together > 2.5 && aAlone < 0 && bAlone < 0)

        let swap = [SquadPlanChoice(player: a.id, slot: .ST_C), SquadPlanChoice(player: b.id, slot: .D_L)]
        let report = try plan(players, turnedDown: only(swap, among: players))
        #expect(name(report.first, .ST_C) == "Aaron" && name(report.first, .D_L) == "Boris")
        let stepA = try #require(step(report, a)), stepB = try #require(step(report, b))
        #expect(stepA.choice.slot == .ST_C && stepA.position == .striker)
        #expect(stepB.choice.slot == .D_L && stepB.position == .defenderLeft)
        #expect(abs(stepA.firstElevenGain - together) < 1e-9 && abs(stepB.firstElevenGain - together) < 1e-9)
        // Without either, neither.
        for allowed in swap {
            let without = try plan(players, turnedDown: only([allowed], among: players))
            #expect(without.steps.isEmpty)
            #expect(name(without.first, .D_L) == "Aaron" && name(without.first, .ST_C) == "Boris")
        }
    }

    // MARK: - Going, and out on loan

    @Test func aPlayerWhoIsGoingHoldsNoPlaceWhateverHisRating() throws {
        let star = outsider("Star", all: 18, familiarity: [.defenderLeft: 20])
        let players = try squad() + [star]
        #expect(try plan(players).first.contains { $0.player == star.id })
        let going = [Going(player: star.id, name: "Star", reason: .markedToSell)]
        let report = try plan(players, going: going)
        #expect(report.first.map(\.player) == (try plan(try squad()).first.map(\.player)))
        #expect(!(report.first + report.second).contains { $0.player == star.id })
        #expect(report.leftOut.contains(SquadPlanLeftOut(player: star.id, name: "Star", going: .markedToSell)))
    }

    @Test func aStepNamesTodaysHolderWithHisRatingThenOrWhyHeIsGoing() throws {
        // Rated 13 and 1 everywhere, he is in today's second eleven; grown, he takes a first-eleven place by learning it.
        let learner = outsider("Prospect", all: 13, age: 19, potential: 160)
        let players = try squad() + [learner]
        let staying = try #require(step(try plan(players), learner))
        #expect(staying.eleven == .first)
        let slot = staying.choice.slot
        let holderRating = try engine.rating(for: #require(players.first { $0.name == first(slot) }), in: assignment(slot)).value
        #expect(staying.holder == SquadPlanHolder(name: first(slot), ratingThen: holderRating, going: nil))

        let holder = PlannerFixture.id(.ST_C, "first")
        let going = [Going(player: holder, name: first(.ST_C), reason: .notBeingRenewed)]
        let leaving = try #require(step(try plan(players, going: going), learner))
        #expect(leaving.choice.slot == .ST_C && leaving.eleven == .first)
        #expect(leaving.holder == SquadPlanHolder(name: first(.ST_C), ratingThen: nil, going: .notBeingRenewed))
    }

    @Test func aPlayerOutOnLoanIsPlacedAndHisStepIsForWhenHeIsBack() throws {
        let natural = outsider("Away", familiarity: [.defenderLeft: 20], loanedTo: "Wallingford")
        let placed = try plan(try squad() + [natural])
        let place = try #require(placed.first.first { $0.slot == .D_L })
        #expect(place.name == "Away" && place.isOnLoan && !place.learns)
        #expect(placed.steps.isEmpty)

        let learner = outsider("Away", loanedTo: "Wallingford")
        let report = try plan(try squad(open: [.D_L]) + [learner])
        let step = try #require(step(report, learner))
        #expect(step.kind == .whenBack && step.choice.slot == .D_L)
        #expect(try #require(report.first.first { $0.slot == .D_L }).isOnLoan)
        // The same player at home is to start now.
        #expect(self.step(try plan(try squad(open: [.D_L]) + [outsider("Away")]), outsider("Away"))?.kind == .startNow)
    }

    // MARK: - Retrainings under way

    /// The left wing is open, and its In Possession and Out of Possession positions differ.
    private func winger(familiarity: [Position: Int] = [:]) throws -> (players: [Player], player: Player) {
        let player = outsider(familiarity: familiarity)
        return (try squad(open: [.AM_L]) + [player], player)
    }

    @Test func theInPossessionPositionIsLearntFirst() throws {
        let (players, player) = try winger()
        let step = try #require(step(try plan(players), player))
        #expect(step.choice.slot == .AM_L && step.kind == .startNow)
        #expect(step.position == .attackingMidLeft && step.familiarity == 1 && step.after == .midfielderLeft)
    }

    @Test func aNaturalInPossessionLearnsTheOutOfPossessionPosition() throws {
        let (players, player) = try winger(familiarity: [.attackingMidLeft: 20])
        let step = try #require(step(try plan(players), player))
        #expect(step.choice.slot == .AM_L && step.position == .midfielderLeft && step.after == nil)
    }

    /// Found on the owner's squad, 20 December 2026: a player at 2 in a retraining of the Out of Possession position
    /// was told to start the In Possession one first and replace it.
    @Test func aPositionHeIsAlreadyLearningComesBeforeTheOther() throws {
        let (players, player) = try winger()
        let learning = Retraining(player: player.id, position: .midfielderLeft, acceptedOn: day)
        // At a price that still has him learn the other position: natural beside it, 19 points gain him too little for
        // the price that grows with them.
        let cheap = priced(toStart: 1, perPoint: 0)
        #expect(self.step(try plan(players, accepted: [learning]), player)?.after == nil)
        let step = try #require(step(try plan(players, accepted: [learning], parameters: cheap), player))
        #expect(step.choice.slot == .AM_L && step.position == .midfielderLeft && step.after == .attackingMidLeft)
        #expect(step.kind == .startNow && step.tiesRetraining && step.replaces == nil)
        // He plays there today, under solid at both positions: the caution to learn the In Possession one first would
        // contradict the card, which has him go on with the one he is learning (the final review, 20 December 2026).
        #expect(!step.cautions.contains { $0.contains("learn that first") })
        // Tied to the slot, it is under way.
        let tied = Retraining(player: player.id, position: .midfielderLeft, acceptedOn: day, chosenSlot: .AM_L)
        let under = try #require(self.step(try plan(players, accepted: [tied]), player))
        #expect(under.kind == .underWay && under.position == .midfielderLeft && under.after == .attackingMidLeft)
    }

    @Test func aRetrainingWithNoSlotCountsItsPositionAndStartingTiesIt() throws {
        let (players, player) = try winger()
        let learning = Retraining(player: player.id, position: .attackingMidLeft, acceptedOn: day)
        let step = try #require(step(try plan(players, accepted: [learning]), player))
        #expect(step.choice.slot == .AM_L && step.position == .attackingMidLeft && step.after == .midfielderLeft)
        #expect(step.kind == .startNow && step.tiesRetraining && step.replaces == nil)
    }

    @Test func aRetrainingTiedToTheSlotIsUnderWayAndCountsBothPositions() throws {
        let (players, player) = try winger()
        let learning = Retraining(player: player.id, position: .attackingMidLeft, acceptedOn: day, chosenSlot: .AM_L)
        let report = try plan(players, accepted: [learning])
        let step = try #require(step(report, player))
        #expect(step.kind == .underWay && !step.tiesRetraining && step.replaces == nil)
        #expect(step.position == .attackingMidLeft && step.after == .midfielderLeft)
        let place = try #require(report.first.first { $0.slot == .AM_L })
        #expect(place.learns)
        #expect(abs(place.ratingThen - (try engine.ratingIfNatural(for: player, in: assignment(.AM_L)))) < 1e-9)
    }

    @Test func aRetrainingTiedToASlotTheSameToPlayIsUnderWay() throws {
        let player = outsider()
        let players = try squad(open: [.D_CL]) + [player]
        let learning = Retraining(player: player.id, position: .defenderCentral, acceptedOn: day, chosenSlot: .D_CR)
        let step = try #require(step(try plan(players, accepted: [learning]), player))
        #expect([.D_CL, .D_CR].contains(step.choice.slot) && step.kind == .underWay)
    }

    @Test func aChosenSlotThatDoesNotUseThePositionCountsAsThePositionOnly() throws {
        let (players, player) = try winger()
        for slot in [SlotID.DM_L, .M_C] {   // one that does not use the position, and one the tactic lacks
            let learning = Retraining(player: player.id, position: .attackingMidLeft, acceptedOn: day, chosenSlot: slot)
            let step = try #require(step(try plan(players, accepted: [learning]), player))
            #expect(step.choice.slot == .AM_L && step.kind == .startNow && step.tiesRetraining)
        }
    }

    @Test func aRetrainingOfAnotherPositionIsNamedAsReplaced() throws {
        let (players, player) = try winger()
        let learning = Retraining(player: player.id, position: .striker, acceptedOn: day)
        let step = try #require(step(try plan(players, accepted: [learning]), player))
        #expect(step.choice.slot == .AM_L && step.kind == .startNow)
        #expect(step.replaces == .striker && !step.tiesRetraining)
    }

    @Test func aStepsGainIsTheSameBeforeAndAfterItIsStarted() throws {
        let (players, player) = try winger()
        let before = try #require(step(try plan(players), player))
        let learning = Retraining(player: player.id, position: .attackingMidLeft, acceptedOn: day, chosenSlot: .AM_L)
        let after = try #require(step(try plan(players, accepted: [learning]), player))
        #expect(before.kind == .startNow && after.kind == .underWay)
        let lift = try engine.ratingIfNatural(for: player, in: assignment(.AM_L))
            - engine.rating(for: player, in: assignment(.AM_L)).value
        #expect(lift > 1 && abs(before.firstElevenGain - lift) < 1e-9)
        #expect(abs(before.firstElevenGain - after.firstElevenGain) < 1e-9)
        #expect(abs(before.secondElevenGain - after.secondElevenGain) < 1e-9)
    }

    // MARK: - Slots the same to play, and turned down

    @Test func theGainBarsBothSlotsThatAreTheSameToPlay() throws {
        let player = outsider()
        let step = try #require(step(try plan(try squad(open: [.D_CL]) + [player]), player))
        #expect([.D_CL, .D_CR].contains(step.choice.slot))
        // Barred from one of the two alone he would learn the other, and the gain would be nothing.
        #expect(step.firstElevenGain > 1)
    }

    @Test func aTurnedDownSlotAndItsTwinAreNotPlanned() throws {
        let player = outsider()
        let players = try squad(open: [.D_CL]) + [player]
        let report = try plan(players, turnedDown: [SquadPlanChoice(player: player.id, slot: .D_CL)])
        let step = try #require(step(report, player))
        // He is planned somewhere that is not the same to play.
        #expect(![.D_CL, .D_CR].contains(step.choice.slot))
    }

    /// The final review, 20 December 2026: "Not him" took away only his rating as a natural, so a player placed on a
    /// retraining counted as finished kept his place and his card.
    @Test func aTurnedDownSlotIsNotPlannedOnARetrainingUnderWayEither() throws {
        let (players, player) = try winger()
        let learning = Retraining(player: player.id, position: .attackingMidLeft, acceptedOn: day)
        let choice = SquadPlanChoice(player: player.id, slot: .AM_L)
        // Nobody else may learn anything, so the fixture's players, alike in every attribute, do not stand in for him.
        let before = try #require(step(try plan(players, accepted: [learning], turnedDown: only([choice], among: players)),
                                       player))
        #expect(before.choice == choice && before.tiesRetraining)
        let report = try plan(players, accepted: [learning], turnedDown: only([], among: players))
        #expect(report.steps.isEmpty)
        // The plan still puts him there, as he is today, with nothing to learn.
        let place = try #require((report.first + report.second).first { $0.player == player.id })
        #expect(place.slot == .AM_L && !place.learns)
        #expect(abs(place.ratingThen - (try engine.rating(for: player, in: assignment(.AM_L)).value)) < 1e-9)
    }

    /// Review focus 3.
    @Test func aTurnedDownSlotTheTacticLacksChangesNothing() throws {
        let player = outsider()
        let players = try squad(open: [.D_CL]) + [player]
        #expect(try plan(players, turnedDown: [SquadPlanChoice(player: player.id, slot: .M_C)]) == plan(players))
    }

    // MARK: - Goalkeepers

    @Test func anOutfieldPlayerIsNeverPlannedInGoal() throws {
        let player = outsider()
        let report = try plan(try squad(open: [.GK]) + [player])
        #expect(name(report.first, .GK) == second(.GK))
        #expect(step(report, player).map { $0.choice.slot != .GK } ?? true)
        #expect(!report.steps.contains { $0.choice.slot == .GK })
    }

    @Test func aGoalkeeperIsNeverPlannedOutfield() throws {
        let keepers = [outsider("Keeper A", all: 18, familiarity: [.goalkeeper: 20]),
                       outsider("Keeper B", all: 17, familiarity: [.goalkeeper: 20])]
        let report = try plan(try squad(open: [.ST_C]) + keepers)
        #expect(name(report.first, .GK) == "Keeper A" && name(report.second, .GK) == "Keeper B")
        // The fixture's keepers are left over, and are put outfield as they are, as today's elevens would put them;
        // as naturals there they would rate far higher, but the game would not train them.
        let spare = [PlannerFixture.id(.GK, "first"), PlannerFixture.id(.GK, "second")]
        #expect((report.first + report.second).contains { spare.contains($0.player) })
        #expect(!report.steps.contains { spare.contains($0.choice.player) })
        #expect((report.first + report.second).filter { spare.contains($0.player) }.allSatisfy { !$0.learns })
    }

    // MARK: - Weeks and cautions

    private func paces(_ pointsPerWeek: Double) -> RetrainingPaces {
        RetrainingPaces(bands: [BandPace(band: AgeBand(upToAge: nil), count: 6, pointsPerWeek: pointsPerWeek,
                                         estimatedPointsPerWeek: nil)])
    }

    private func leftBack(_ familiarity: Int, versatility: Int = 10, seasons: Int = 2,
                          paces: RetrainingPaces = .none) throws -> SquadPlanStep {
        let player = outsider(attributes: [.versatility: versatility], familiarity: [.defenderLeft: familiarity])
        let players = try squad(open: [.D_L]) + [player]
        let allowed = [SquadPlanChoice(player: player.id, slot: .D_L)]
        return try #require(step(try plan(players, seasons: seasons, turnedDown: only(allowed, among: players),
                                          paces: paces), player))
    }

    @Test func theWeeksAreTheEstimateToSolid() throws {
        let step = try leftBack(1)
        let player = outsider(attributes: [.versatility: 10])
        let expected = try #require(try Training.weeksToSolid(for: player, learning: .defenderLeft, from: 1, paces: .none,
                                                              parameters: parameters))
        #expect(step.weeks == expected.weeks && step.weeks != nil && step.weeksBasis == .estimate)
        #expect(!step.cautions.contains(AdvisorText.squadPlanMayNotFit(seasons: 2)))
    }

    @Test func aPlayerAlreadySolidHasNoWeeksAndNoCautionAboutTime() throws {
        let solid = parameters.depthSolidFamiliarity.value
        for pace in [RetrainingPaces.none, paces(0)] {
            let step = try leftBack(solid, paces: pace)
            #expect(step.position == .defenderLeft && step.familiarity == solid)
            #expect(step.weeks == nil && step.weeksBasis == nil)
            #expect(step.cautions.isEmpty)
        }
    }

    @Test func weeksPastTheHorizonCarryTheCaution() throws {
        // 14 points to solid at a fifth of a point a week: 70 weeks.
        let one = try leftBack(1, seasons: 1, paces: paces(0.2)), two = try leftBack(1, seasons: 2, paces: paces(0.2))
        #expect(one.weeks == 70 && two.weeks == 70)
        #expect(one.cautions.contains(AdvisorText.squadPlanMayNotFit(seasons: 1)))
        #expect(!two.cautions.contains(AdvisorText.squadPlanMayNotFit(seasons: 2)))
    }

    @Test func aMeasuredPaceOfNothingCarriesTheCaution() throws {
        let step = try leftBack(1, paces: paces(0))
        #expect(step.weeks == nil)
        #expect(step.cautions.contains(AdvisorText.squadPlanMayNotFit(seasons: 2)))
    }

    @Test func twoPositionsWeeksAreAddedUp() throws {
        // Each position is 70 weeks: 140 is past two seasons, though either alone is not.
        let (players, player) = try winger()
        let step = try #require(step(try plan(players, paces: paces(0.2)), player))
        #expect(step.weeks == 70)
        #expect(step.cautions.contains(AdvisorText.squadPlanMayNotFit(seasons: 2)))
    }

    @Test func aPlayerOutOfPositionMayNeverBeNatural() throws {
        #expect(try leftBack(9).cautions.contains(AdvisorText.mayNeverBeNatural))
        #expect(try !leftBack(10).cautions.contains(AdvisorText.mayNeverBeNatural))
    }

    @Test func lowVersatilityIsACaution() throws {
        #expect(try leftBack(1, versatility: 9).cautions.contains(AdvisorText.lowVersatilityCaution))
        #expect(try !leftBack(1, versatility: 10).cautions.contains(AdvisorText.lowVersatilityCaution))
    }

    @Test func aPlayerUnderSolidWhereHePlaysTodayIsToldToLearnThatFirst() throws {
        // He plays attacking midfield today, rated 12 there, while its first choice is out on loan. Then that player is
        // back and the striker has gone, so the plan has him learn striker.
        let mover = outsider("Mover", familiarity: [.attackingMidCentral: 12])
        let home = try squad(open: [.AM_C]) + [mover]
        let back = try #require(try squad().first { $0.id == PlannerFixture.id(.AM_C, "first") })
        var away = back
        away.loanedTo = "Wallingford"
        let players = home + [away]
        let going = [Going(player: PlannerFixture.id(.ST_C, "first"), name: first(.ST_C), reason: .markedToSell)]
        let allowed = [SquadPlanChoice(player: mover.id, slot: .ST_C), SquadPlanChoice(player: mover.id, slot: .AM_C)]
        let step = try #require(step(try plan(players, going: going, turnedDown: only(allowed, among: players)), mover))
        #expect(step.choice.slot == .ST_C && step.position == .striker)
        #expect(step.cautions.contains(AdvisorText.learnElevenSlotFirst(position: .attackingMidCentral, familiarity: 12,
                                                                        eleven: .firstEleven)))
        // Planned where he plays today, there is nothing to learn first.
        let stays = try #require(self.step(try plan(home, turnedDown: only(allowed, among: home)), mover))
        #expect(stays.choice.slot == .AM_C && stays.position == .attackingMidCentral && stays.familiarity == 12)
        #expect(!stays.cautions.contains { $0.contains("learn that first") })
    }

    // MARK: - Left out, order and small squads

    @Test func aPlayerOfTodaysElevensInNeitherThenIsLeftOut() throws {
        // Back from his loan he takes the left back's place, the first choice drops to the second eleven, and the
        // second choice of today is in neither.
        let away = outsider("Away", familiarity: [.defenderLeft: 20], loanedTo: "Wallingford")
        let report = try plan(try squad() + [away])
        #expect(name(report.first, .D_L) == "Away" && name(report.second, .D_L) == first(.D_L))
        #expect(report.leftOut == [SquadPlanLeftOut(player: PlannerFixture.id(.D_L, "second"), name: second(.D_L),
                                                   going: nil)])
        #expect(try plan(try squad()).leftOut.isEmpty)
    }

    @Test func theStepsAreInOrderOfGain() throws {
        let players = try squad(open: [.D_L, .ST_C]) + [outsider("Zed", all: 17), outsider("Abe", all: 16)]
        let report = try plan(players)
        #expect(report.steps.count == 2)
        let gains = report.steps.map { $0.firstElevenGain + $0.secondElevenGain }
        #expect(gains[0] > gains[1] && gains[1] > 1)
    }

    /// Review focus 1.
    @Test func aPlaceWithNobodyIsAbsent() throws {
        let oneKeeper = try squad().filter { $0.id != PlannerFixture.id(.GK, "second") }
        let report = try plan(oneKeeper)
        #expect(report.first.count == 11 && report.second.count == 10)
        #expect(!report.second.contains { $0.slot == .GK })

        let fifteen = Array(try squad().prefix(15))
        let small = try plan(fifteen)
        #expect(small.first.count == 11 && small.second.count == 4)
        #expect(Set((small.first + small.second).map(\.player)).count == 15)
    }

    /// Review focus 5.
    @Test func twoPlayersOfOneNameStayApartWhateverTheOrderHandedIn() throws {
        var a = outsider("Twin"), b = outsider("Twin")
        a.id = PlayerID(key: "twin a")
        b.id = PlayerID(key: "twin b")
        // The two centre-back places are the same to play, so the twins' gains are equal and the key decides.
        let base = try squad(open: [.D_CL, .D_CR])
        let report = try plan(base + [a, b])
        #expect(Set(report.steps.map(\.choice.player)) == [a.id, b.id])
        #expect(try plan(base + [b, a]) == report)
        #expect(report.steps.map(\.choice.player) == [a.id, b.id])
    }

    @Test func theOrderOfThePlayersHandedInDoesNotChangeThePlan() throws {
        let (pair, _, _) = try swappers()
        let players = pair + [kid(potential: 135), outsider("Away", loanedTo: "Wallingford")]
        #expect(try plan(players.reversed()) == plan(players))
        #expect(try plan(players.shuffled()) == plan(players))
    }

    @Test func twoPlayersWithOneIdAreRefused() throws {
        let players = try squad() + [outsider("Same"), outsider("Same")]
        #expect(throws: DuplicatePlayerError.self) { try plan(players) }
    }

    @Test func thePlanOfASettledSquadIsTodaysElevens() throws {
        let players = try squad()
        let report = try plan(players)
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: club, catalog: catalog,
                                         profile: profile, parameters: parameters)
        #expect(report.first.map(\.player) == elevens.first.map(\.player))
        #expect(report.second.map(\.player) == elevens.second.map(\.player))
        #expect(report.steps.isEmpty && report.leftOut.isEmpty)
    }
}
