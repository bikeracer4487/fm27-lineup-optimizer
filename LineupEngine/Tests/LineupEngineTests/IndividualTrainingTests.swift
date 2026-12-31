import Foundation
import Testing
@testable import LineupEngine

@Suite struct IndividualTrainingTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let training = try! TrainingCatalog.fm27()
    let profile = try! RatingProfile.standard()

    func report(_ players: [Player], accepted: [Retraining] = [], movedOnFrom: [PlayerID: Set<String>] = [:],
                ownClub: String? = "Oxford City", parameters: EngineParameters = .fm27) throws -> IndividualTrainingReport {
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                         profile: profile, parameters: parameters)
        return try IndividualTraining.report(tactic: tactic, players: players, ownClub: ownClub, elevens: elevens,
                                             accepted: accepted, movedOnFrom: movedOnFrom, catalog: catalog,
                                             training: training, profile: profile, parameters: parameters)
    }

    func squad(_ edit: (inout Player) -> Void = { _ in }, without removed: Set<String> = []) throws -> [Player] {
        try PlannerFixture.squad().filter { !removed.contains($0.name) }.map { p in var p = p; edit(&p); return p }
    }

    func named(_ slot: SlotID, _ tier: String) -> String { PlannerFixture.name(slot, tier) }

    func advice(_ report: IndividualTrainingReport, _ name: String) throws -> IndividualTrainingAdvice {
        try #require(report.advice.first { $0.name == name })
    }

    func assignment(_ slot: SlotID) throws -> SlotAssignment {
        try #require(try tactic.assignments(catalog: catalog).first { $0.slot == slot })
    }

    /// What each trainable attribute is worth to `player` at `slot`, worked out here from the rating alone, and their
    /// mean.
    func worths(_ player: Player, at slot: SlotID) throws -> (worth: [Attribute: Double], mean: Double) {
        let assignment = try assignment(slot)
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        var trainable = Set(training.focuses(forGoalkeeper: slot == .GK).flatMap(\.attributes))
        for role in catalog.roles(phase: .inPossession, at: assignment.ipPosition)
            + catalog.roles(phase: .outOfPossession, at: assignment.oopPosition) {
            trainable.formUnion(training.marked(for: role))
        }
        let now = try engine.rating(for: player, in: assignment).value
        var worth: [Attribute: Double] = [:]
        for attribute in trainable {
            let value = try #require(player.attributes[attribute])
            var raised = player
            raised.attributes[attribute] = value + 1
            worth[attribute] = value >= 20 ? 0 : try engine.rating(for: raised, in: assignment).value - now
        }
        let total = trainable.sorted { $0.rawValue < $1.rawValue }.reduce(0.0) { $0 + worth[$1]! }
        return (worth, total / Double(trainable.count))
    }

    // MARK: - Who is listed, and where he is judged

    @Test func everyPlayerOfTheSquadIsJudgedAtHisPlaceInTheElevens() throws {
        let r = try report(try squad())
        #expect(r.advice.count == 22)
        #expect(r.withoutSlot.isEmpty)
        let first = try advice(r, named(.D_L, "first")), second = try advice(r, named(.D_L, "second"))
        #expect(first.slot == .D_L && first.basis == .firstEleven)
        #expect(second.slot == .D_L && second.basis == .secondEleven)
        #expect(first.age == 25 && first.squad == .firstTeam)
    }

    /// He is judged where he plays in the eleven even when he has not learnt it (16 December 2026, the owner's report on
    /// Christian Wright, first choice at defensive midfield at 1 there): the role advised then trains that position.
    @Test func aPlayerInTheFirstElevenOutOfPositionIsJudgedThere() throws {
        // With no striker, the first eleven fields somebody up front who is rated 1 there.
        let players = try squad(without: [named(.ST_C, "first"), named(.ST_C, "second")])
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let place = try #require(elevens.first.first { $0.slot == .ST_C })
        #expect(place.isOutOfPosition)
        let his = try advice(try report(players), place.name)
        let striker = try assignment(.ST_C)
        #expect(his.slot == .ST_C && his.basis == .firstEleven && his.ipRolePosition == striker.ipPosition)
        let learning = try #require(his.learning)
        #expect(learning.position == striker.ipPosition && learning.familiarity == 1)
        #expect(learning.ratingIfNatural > learning.ratingNow)
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        let player = try #require(players.first { $0.name == place.name })
        #expect(abs(learning.ratingNow - (try engine.rating(for: player, in: striker).value)) < 1e-9)
        #expect(abs(learning.ratingIfNatural - (try engine.ratingIfNatural(for: player, in: striker))) < 1e-9)
    }

    /// An outfield player who fills in at goalkeeper in the eleven is not judged there: the game trains goal for
    /// goalkeepers only, and only goal for them (the retraining screen's rule).
    @Test func anOutfieldPlayerInGoalIsJudgedAsBefore() throws {
        let players = try squad(without: [named(.GK, "first"), named(.GK, "second")])
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let keeper = try #require(elevens.first.first { $0.slot == .GK })
        let his = try advice(try report(players), keeper.name)
        #expect(his.slot != .GK && his.basis == .ownSlot && his.learning == nil)
        #expect(his.focus.name != "GK Shot Stopping")
    }

    /// Natural in possession and under solid out of it: his In Possession roles are listed under the position he learns,
    /// as for a retraining accepted at an out-of-possession position, since the game sets the trained position there.
    @Test func onlyTheOutOfPossessionPositionToLearnListsRolesUnderIt() throws {
        let left = try assignment(.AM_L)
        #expect(left.ipPosition != left.oopPosition)
        let players = try squad { p in
            if p.name == self.named(.AM_L, "first") { p.familiarity[left.oopPosition] = 1 }
        }
        let his = try advice(try report(players), named(.AM_L, "first"))
        #expect(his.slot == .AM_L && his.basis == .firstEleven)
        #expect(his.learning?.position == left.oopPosition && his.learning?.familiarity == 1)
        #expect(his.ipRolePosition == left.oopPosition)
    }

    @Test func aSolidElevenSlotHasNoLearningLine() throws {
        let solid = EngineParameters.fm27.depthSolidFamiliarity.value
        let left = try assignment(.AM_L)
        let his = try leftWinger(ip: 20, oop: solid)
        #expect(his.basis == .firstEleven && his.learning == nil)
        #expect(try leftWinger(ip: 20, oop: solid - 1).learning?.familiarity == solid - 1)
        // Natural at both halves: nothing to say, and the slot's own menu.
        let natural = try leftWinger(ip: 20, oop: 20)
        #expect(natural.finishing == nil && natural.ipRolePosition == left.ipPosition && AdvisorText.judgedAt(natural) == nil)
    }

    // MARK: - The half that adds more, once solid at both (31 December 2026)

    private func leftWinger(ip: Int, oop: Int) throws -> IndividualTrainingAdvice {
        let left = try assignment(.AM_L)
        let players = try squad { p in
            if p.name == self.named(.AM_L, "first") {
                p.familiarity[left.ipPosition] = ip
                p.familiarity[left.oopPosition] = oop
            }
        }
        return try advice(try report(players), named(.AM_L, "first"))
    }

    /// The owner's report on Bailey Westbrooke: 15 in possession and 16 out of it, he was trained in possession for ever.
    @Test func solidAtBothHalvesHeTrainsTheOneThatAddsMoreAPoint() throws {
        let left = try assignment(.AM_L)
        let his = try leftWinger(ip: 15, oop: 16)
        #expect(his.learning == nil && his.ipRolePosition == left.oopPosition)
        #expect(his.finishing == PlaceFinishing(position: left.oopPosition, familiarity: 16, otherPosition: left.ipPosition,
                                                otherFamiliarity: 15))
        #expect(catalog.roles(phase: .inPossession, at: left.oopPosition).map(\.name).contains(his.ipRole.name))
        // It does not turn back as he gains, though what is left there comes to less in all.
        for oop in 17...19 { #expect(try leftWinger(ip: 15, oop: oop).ipRolePosition == left.oopPosition) }
        // Natural there, the other half.
        let next = try leftWinger(ip: 15, oop: 20)
        #expect(next.ipRolePosition == left.ipPosition && next.finishing?.position == left.ipPosition)
        #expect(AdvisorText.judgedAt(his) == "To finish left attacking midfield, this role trains left midfield, where he is 16: "
            + "each point there adds at least as much as one at left attacking midfield, where he is 15.")
        #expect(AdvisorText.judgedAt(next) == "To finish left attacking midfield, this role trains left attacking midfield, "
            + "where he is 15: he is natural at left midfield.")
    }

    @Test func underSolidAtEitherHalfThatHalfComesFirstAsBefore() throws {
        let left = try assignment(.AM_L)
        let his = try leftWinger(ip: 5, oop: 16)
        #expect(his.finishing == nil && his.learning?.position == left.ipPosition && his.ipRolePosition == left.ipPosition)
    }

    @Test func aPlaceWithOnePositionInBothPhasesHasNoHalfToChoose() throws {
        let players = try squad { p in if p.name == self.named(.D_L, "first") { p.familiarity[.defenderLeft] = 16 } }
        let his = try advice(try report(players), named(.D_L, "first"))
        #expect(his.finishing == nil && his.ipRolePosition == .defenderLeft)
    }

    @Test func aPlayerWithNoPlaceInTheElevensIsJudgedAtHisBestOwnSlot() throws {
        // A third left back, weaker than both: in neither eleven. Natural at centre back too, where he rates the same,
        // so the earlier slot of the tactic is kept.
        let third = Player.fixture(name: "Third", all: 8, familiarity: [.defenderLeft: 20, .defenderCentral: 20])
        let his = try advice(try report(try squad() + [third]), "Third")
        #expect(his.basis == .ownSlot)
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        let own: [SlotID] = [.D_L, .D_CL, .D_CR]
        let ratings = try own.map { try engine.rating(for: third, in: try assignment($0)).value }
        let best = try #require(ratings.max())
        #expect(his.slot == own[try #require(ratings.firstIndex(of: best))])
    }

    @Test func aPlayerWithNoOwnSlotIsJudgedWhereHeRatesBestAndTheRowSaysSo() throws {
        // The tactic has no central midfield.
        let midfielder = Player.fixture(name: "Midfielder", all: 6, familiarity: [.midfielderCentral: 20])
        let his = try advice(try report(try squad() + [midfielder]), "Midfielder")
        #expect(his.basis == .noOwnSlot)
        #expect(his.slot != .GK)
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        let outfield = try tactic.assignments(catalog: catalog).filter { $0.slot != .GK }
        let ratings = try outfield.map { try engine.rating(for: midfielder, in: $0).value }
        let best = try #require(ratings.max())
        #expect(his.slot == outfield[try #require(ratings.firstIndex(of: best))].slot)
        // A player with an own slot is not marked so.
        #expect(try advice(try report(try squad()), named(.DM_L, "first")).basis == .firstEleven)
    }

    @Test func anAcceptedRetrainingDecidesTheSlot() throws {
        let name = named(.AM_L, "second")
        let id = PlannerFixture.id(.AM_L, "second")
        let day = try #require(Day(iso: "2026-11-13"))
        let learning = try advice(try report(try squad(), accepted: [Retraining(player: id, position: .defenderLeft, acceptedOn: day)]), name)
        #expect(learning.slot == .D_L && learning.basis == .retraining)
        let roles = Set(catalog.roles(phase: .inPossession, at: .defenderLeft).map(\.name))
        #expect(roles.contains(learning.ipRole.name))
        // A position the tactic does not use decides nothing, and nor does another player's retraining.
        let unused = try advice(try report(try squad(), accepted: [Retraining(player: id, position: .midfielderCentral, acceptedOn: day)]), name)
        #expect(unused.slot == .AM_L && unused.basis == .secondEleven)
        let other = try advice(try report(try squad(), accepted: [Retraining(player: PlannerFixture.id(.AM_R, "second"), position: .defenderLeft, acceptedOn: day)]), name)
        #expect(other.slot == .AM_L && other.basis == .secondEleven)
    }

    @Test func aRetrainingToAPositionTheTacticUsesOnlyOutOfPossessionDecidesTheSlotAndTheRoleMenu() throws {
        // The left attacking midfielder defends at left midfield, which no slot has in possession.
        let name = named(.D_L, "second")
        let day = try #require(Day(iso: "2026-11-13"))
        let accepted = [Retraining(player: PlannerFixture.id(.D_L, "second"), position: .midfielderLeft, acceptedOn: day)]
        let his = try advice(try report(try squad(), accepted: accepted), name)
        #expect(his.slot == .AM_L && his.basis == .retraining)
        // The game sets the trained position through the In Possession role menu, so the role is one of left midfield's.
        #expect(his.ipRolePosition == .midfielderLeft)
        #expect(catalog.roles(phase: .inPossession, at: .midfielderLeft).contains { $0.name == his.ipRole.name })
        #expect(catalog.roles(phase: .outOfPossession, at: .midfielderLeft).contains { $0.name == his.oopRole.name })
        // A position the tactic has in possession keeps that slot's own menu, tactic's role and all.
        let back = [Retraining(player: PlannerFixture.id(.AM_L, "second"), position: .defenderLeft, acceptedOn: day)]
        let learning = try advice(try report(try squad(), accepted: back), named(.AM_L, "second"))
        #expect(learning.slot == .D_L && learning.ipRolePosition == .defenderLeft)
        // And with no retraining the menu is the slot's own.
        #expect(try advice(try report(try squad()), name).ipRolePosition == .defenderLeft)
    }

    @Test func theRoleWorthMostOfTheLearnedPositionIsChosen() throws {
        let players = try squad()
        let back = try #require(players.first { $0.name == named(.D_L, "second") })
        let day = try #require(Day(iso: "2026-11-13"))
        let his = try advice(try report(players, accepted: [Retraining(player: back.id, position: .midfielderLeft, acceptedOn: day)]), back.name)
        let slot = try assignment(.AM_L)
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        let roles = catalog.roles(phase: .inPossession, at: .midfielderLeft)
        var trainable = Set(training.focuses(forGoalkeeper: false).flatMap(\.attributes))
        for role in roles + catalog.roles(phase: .outOfPossession, at: .midfielderLeft) { trainable.formUnion(training.marked(for: role)) }
        let ordered = trainable.sorted { $0.rawValue < $1.rawValue }
        let now = try engine.rating(for: back, in: slot).value
        var worth: [Attribute: Double] = [:]
        for attribute in ordered {
            var raised = back
            raised.attributes[attribute] = try #require(back.attributes[attribute]) + 1
            worth[attribute] = try engine.rating(for: raised, in: slot).value - now
        }
        let mean = ordered.reduce(0.0) { $0 + worth[$1]! } / Double(ordered.count)
        let best = try #require(roles.map { role in
            training.marked(for: role).sorted { $0.rawValue < $1.rawValue }.reduce(0.0) { $0 + worth[$1]! - mean }
        }.max())
        #expect(abs(his.ipRole.worth - best) < 1e-9)
    }

    @Test func aGoalkeeperIsJudgedInGoalAndNobodyElseIs() throws {
        let r = try report(try squad())
        for a in r.advice { #expect((a.slot == .GK) == a.name.hasPrefix("GK")) }
    }

    @Test func aPlayerOutOnLoanIsLeftOutAndOneOnLoanToTheClubIsKept() throws {
        let away = named(.D_R, "second"), borrowed = named(.DM_R, "second")
        let r = try report(try squad { p in
            if p.name == away { p.loanedTo = "Elsewhere" }
            if p.name == borrowed { p.club = "Another Club"; p.loanedTo = "Oxford City" }
        })
        #expect(r.advice.count == 21)
        #expect(!r.advice.contains { $0.name == away })
        #expect(r.advice.contains { $0.name == borrowed })
    }

    @Test func aPlayerWhoIsAnOptionNowhereIsNamedNotDropped() throws {
        var q = EngineParameters.fm27
        q.depthCoverFamiliarity = Parameter(10, .derived, source: "test: the option line at 10")
        let stranger = Player.fixture(name: "Stranger", all: 6)   // rated 1 everywhere
        let r = try report(try squad() + [stranger], parameters: q)
        #expect(r.withoutSlot == ["Stranger"])
        #expect(!r.advice.contains { $0.name == "Stranger" })
        #expect(try report(try squad() + [stranger]).withoutSlot.isEmpty)
    }

    @Test func theAdviceRunsBySquadThenSlotThenNameWhateverOrderThePlayersComeIn() throws {
        let youth = named(.D_L, "second")
        let players = try squad { p in if p.name == youth { p.squad = .u21 } }
        let r = try report(players)
        let slots = try tactic.assignments(catalog: catalog).map(\.slot)
        let expected = slots.flatMap { [named($0, "first"), named($0, "second")] }.filter { $0 != youth } + [youth]
        #expect(r.advice.map(\.name) == expected)
        #expect(try report(players.reversed()) == r)
    }

    // MARK: - What an option is worth

    @Test func anOptionIsWorthItsAttributesWorthAboveHisAverage() throws {
        let players = try squad()
        let winger = try #require(players.first { $0.name == named(.AM_L, "first") })
        let his = try advice(try report(players), winger.name)
        let (worth, mean) = try worths(winger, at: .AM_L)
        #expect(mean > 0)
        let quickness = try #require(worth[.acceleration]) - mean + (try #require(worth[.pace]) - mean)
        #expect(his.focus.name == "Quickness")
        #expect(his.focus.attributes == [.acceleration, .pace])
        #expect(abs(his.focus.worth - quickness) < 1e-9)
        var role = 0.0
        for attribute in his.ipRole.attributes.sorted(by: { $0.rawValue < $1.rawValue }) { role += try #require(worth[attribute]) - mean }
        #expect(abs(his.ipRole.worth - role) < 1e-9)
    }

    @Test func theFocusIsTheOneWorthMostToHim() throws {
        let name = named(.AM_L, "first")
        #expect(try advice(try report(try squad()), name).focus.name == "Quickness")
        // With nothing left to gain in pace, another focus is worth more.
        let fast = try squad { p in if p.name == name { p.attributes[.pace] = 20; p.attributes[.acceleration] = 20 } }
        let his = try advice(try report(fast), name)
        #expect(his.focus.name != "Quickness")
        #expect(his.focus.worth > 0)
        #expect(!his.worthMost.contains(.pace) && !his.worthMost.contains(.acceleration))
    }

    @Test func anAttributeAtTwentyIsWorthNothingSoAPlayerWithNothingToGainTiesEveryOption() throws {
        let name = named(.D_CL, "first")
        let his = try advice(try report(try squad { p in
            if p.name == name { for attribute in Attribute.allCases { p.attributes[attribute] = 20 } }
        }), name)
        #expect(his.focus.worth == 0 && his.ipRole.worth == 0 && his.oopRole.worth == 0)
        // No focus is worth more to him than none, and the tactic's own roles win a tie.
        #expect(his.focus.name == "None" && his.focus.attributes.isEmpty)
        #expect(his.focus.name == TrainingCatalog.noFocus)
        // A player's role is always named, never left to "Playing position".
        #expect(his.ipRole.name == "Ball-Playing Centre-Back")
        #expect(his.setting.ipRole == "Ball-Playing Centre-Back")
        #expect(his.oopRoleIsTheTactics && his.oopRole.name == "Centre-Back")
        #expect(his.worthMost.isEmpty)
    }

    @Test func aFocusIsAdvisedOnlyWhenItIsWorthMoreThanNone() throws {
        // Every player of the fixture gains from some focus, so none of them is told "None".
        let r = try report(try squad())
        #expect(r.advice.allSatisfy { $0.focus.name != TrainingCatalog.noFocus && $0.focus.worth > 0 })
        // A goalkeeper with nothing left to gain in what the goalkeeper's rating reads is told "None": every focus
        // he is offered would move his growth to attributes worth no more than his average.
        let name = named(.GK, "first")
        let done = try squad { p in
            if p.name == name { for attribute in Attribute.allCases { p.attributes[attribute] = 20 } }
        }
        #expect(try advice(try report(done), name).focus.name == TrainingCatalog.noFocus)
    }

    @Test func aFocusTheOwnerHasMovedOnFromGivesWayToTheNextBest() throws {
        let players = try squad()
        let name = named(.AM_L, "first"), id = PlannerFixture.id(.AM_L, "first")
        let first = try advice(try report(players), name)
        #expect(first.focus.name == "Quickness")
        // The game says Quickness is making no difference to him: the next most valuable focus is advised.
        let second = try advice(try report(players, movedOnFrom: [id: ["Quickness"]]), name)
        #expect(second.focus.name != "Quickness" && second.focus.name != TrainingCatalog.noFocus)
        #expect(second.focus.worth > 0 && second.focus.worth <= first.focus.worth)
        // It is the best of what is left.
        let winger = try #require(players.first { $0.name == name })
        let (worth, mean) = try worths(winger, at: .AM_L)
        let rest = training.focuses(forGoalkeeper: false).filter { $0.name != "Quickness" }
            .map { $0.attributes.sorted { $0.rawValue < $1.rawValue }.reduce(0.0) { $0 + worth[$1]! - mean } }
        #expect(abs(second.focus.worth - (try #require(rest.max()))) < 1e-9)
        // His roles are as they were, and nobody else's focus moves.
        #expect(second.ipRole == first.ipRole && second.oopRole == first.oopRole)
        let others = try report(players, movedOnFrom: [id: ["Quickness"]]).advice.filter { $0.name != name }
        #expect(others == (try report(players).advice.filter { $0.name != name }))
        // With every focus worth having moved on from, none is advised.
        let all = Set(training.focuses.map(\.name))
        #expect(try advice(try report(players, movedOnFrom: [id: all]), name).focus.name == TrainingCatalog.noFocus)
        // A name that is no focus changes nothing.
        #expect(try advice(try report(players, movedOnFrom: [id: ["Speed"]]), name).focus == first.focus)
    }

    @Test func theSettingIsWhatIsChosenInTheGamesThreeMenus() throws {
        let r = try report(try squad())
        let winger = try advice(r, named(.AM_L, "first"))
        #expect(winger.setting == TrainingSetting(focus: winger.focus.name, ipRolePosition: .attackingMidLeft,
                                                  ipRole: winger.ipRole.name, oopRole: winger.oopRole.name))
        // A goalkeeper's role is named as any other player's, though it is the tactic's own.
        let keeper = try advice(r, named(.GK, "first"))
        #expect(keeper.setting == TrainingSetting(focus: "GK Shot Stopping", ipRolePosition: .goalkeeper, ipRole: "Goalkeeper",
                                                  oopRole: keeper.oopRole.name))
        // The two left backs are set alike though they are two players at one slot.
        #expect(try advice(r, named(.D_L, "first")).setting == advice(r, named(.D_L, "second")).setting)
        // A setting survives being saved.
        let saved = try JSONDecoder().decode(TrainingSetting.self, from: JSONEncoder().encode(keeper.setting))
        #expect(saved == keeper.setting)
    }

    @Test func eachIsOfferedOnlyHisOwnFocuses() throws {
        let keepers = Set(training.focuses(forGoalkeeper: true).map(\.name))
        let outfield = Set(training.focuses(forGoalkeeper: false).map(\.name))
        let r = try report(try squad())
        for a in r.advice { #expect((a.slot == .GK ? keepers : outfield).contains(a.focus.name)) }
        #expect(try advice(r, named(.GK, "first")).focus.name == "GK Shot Stopping")
    }

    @Test func theRolesAreThoseOfTheSlotsPositionsAndTheTacticsOwnWinsATie() throws {
        let r = try report(try squad())
        for a in r.advice {
            let assignment = try assignment(a.slot)
            #expect(catalog.roles(phase: .inPossession, at: assignment.ipPosition).contains { $0.name == a.ipRole.name })
            #expect(catalog.roles(phase: .outOfPossession, at: assignment.oopPosition).contains { $0.name == a.oopRole.name })
            // Every player's role is named, a goalkeeper's too (the owner's request of 14 December 2026: no "Playing
            // position"), and the Out of Possession role's group is his slot's defending position's.
            #expect(a.setting.ipRole == a.ipRole.name)
            #expect(a.oopPosition == assignment.oopPosition)
            #expect(a.oopRoleIsTheTactics == (a.oopRole.name == assignment.oopRole.name))
        }
        // The training screen marks the three goalkeeper roles alike, so the tactic's own is kept.
        let keeper = try advice(r, named(.GK, "first"))
        #expect(keeper.ipRole.name == "Goalkeeper" && keeper.setting.ipRole == "Goalkeeper")
        #expect(AdvisorText.ipRole(keeper) == "(GK) Goalkeeper")
        #expect(AdvisorText.oopRole(keeper).hasPrefix("(Goalkeepers) "))
        // A centre back's best role is not the tactic's, which marks passing the rating gives nothing.
        let back = try advice(r, named(.D_CL, "first"))
        #expect(back.ipRole.name != (try assignment(.D_CL)).ipRole.name)
        // A left winger defends at left midfield, whose roles he is offered.
        let winger = try advice(r, named(.AM_L, "first"))
        #expect(catalog.roles(phase: .outOfPossession, at: .midfielderLeft).contains { $0.name == winger.oopRole.name })
    }

    @Test func theRoleWorthMostIsChosen() throws {
        let players = try squad()
        let back = try #require(players.first { $0.name == named(.D_CL, "first") })
        let his = try advice(try report(players), back.name)
        let (worth, mean) = try worths(back, at: .D_CL)
        func value(_ role: Role) -> Double {
            training.marked(for: role).sorted { $0.rawValue < $1.rawValue }.reduce(0.0) { $0 + worth[$1]! - mean }
        }
        let best = try #require(catalog.roles(phase: .inPossession, at: .defenderCentral).map(value).max())
        #expect(abs(his.ipRole.worth - best) < 1e-9)
        let bestOOP = try #require(catalog.roles(phase: .outOfPossession, at: .defenderCentral).map(value).max())
        #expect(abs(his.oopRole.worth - bestOOP) < 1e-9)
    }

    @Test func worthMostNamesUpToFourAttributesAboveHisAverageMostFirst() throws {
        let players = try squad()
        let winger = try #require(players.first { $0.name == named(.AM_L, "first") })
        let his = try advice(try report(players), winger.name)
        let (worth, mean) = try worths(winger, at: .AM_L)
        #expect(his.worthMost.count == 4)
        #expect(his.worthMost.allSatisfy { worth[$0]! > mean })
        let values = his.worthMost.map { worth[$0]! }
        #expect(values == values.sorted(by: >))
        #expect(try #require(worth.values.max()) == values[0])
    }

    @Test func aPlayerWithNoValueForATrainableAttributeIsAnError() throws {
        let name = named(.D_R, "first")
        // The rating does not read Long Throws, so only the training advice misses it.
        let players = try squad { p in if p.name == name { p.attributes[.longThrows] = nil } }
        #expect(throws: RatingError.missingAttribute(player: name, attribute: .longThrows)) { try report(players) }
    }

    // MARK: - The captured squads

    @Test func theCapturedSquadsAreAdvised() throws {
        var book = SquadBook()
        book.apply(try Importer.importPlayers(clipboard: Fixtures.text("captures/first-team.tsv"),
                                              fmrteConfig: Fixtures.data("captures/first-team.grids.json"), squad: .firstTeam), to: .firstTeam)
        book.apply(try Importer.importPlayers(clipboard: Fixtures.text("captures/u21.tsv"),
                                              fmrteConfig: Fixtures.data("captures/u21.grids.json"), squad: .u21), to: .u21)
        let ownClub = book.ownClub(override: "Oxford City")
        let r = try report(book.allPlayers, ownClub: ownClub)
        let listed = book.allPlayers.filter { if case .loanedOut = LoanStatus.of($0, ownClub: ownClub) { false } else { true } }
        #expect(r.advice.count == listed.count)
        #expect(r.withoutSlot.isEmpty)
        var focuses: [String: Int] = [:]
        for a in r.advice { focuses[a.focus.name, default: 0] += 1 }
        // As the tester's rules have it: Quickness for nearly everyone. (One player was advised Resistance until the role
        // score's share fell to 0.05 on 3 December 2026; with it went the extra worth his role's attributes had.)
        #expect(focuses == ["Quickness": 22, "GK Shot Stopping": 1])
        #expect(r.advice.allSatisfy { $0.focus.worth > 0 && !$0.worthMost.isEmpty })
    }

    // MARK: A spent focus offered again

    /// The fixture's first outfield player with Jumping Reach and Strength set as given.
    func resistancePlayer(jumping: Int, strength: Int) throws -> Player {
        var player = try #require(try squad().first { !$0.positionsText.contains("GK") })
        player.attributes[.jumpingReach] = jumping
        player.attributes[.strength] = strength
        return player
    }

    func spentResistance(jumping: Int, strength: Int) -> [SpentFocusValues] {
        [SpentFocusValues(focus: "Resistance", values: [.jumpingReach: jumping, .strength: strength])]
    }

    @Test func aDropOfOneDoesNotBringAFocusBackAndADropOfTwoDoes() throws {
        let one = try resistancePlayer(jumping: 12, strength: 10)
        #expect(IndividualTraining.offeredAgain(one, spent: spentResistance(jumping: 12, strength: 11), training: training,
                                                parameters: .fm27).isEmpty)
        let two = try resistancePlayer(jumping: 12, strength: 9)
        #expect(IndividualTraining.offeredAgain(two, spent: spentResistance(jumping: 12, strength: 11), training: training,
                                                parameters: .fm27)
            == [FocusOfferedAgain(focus: "Resistance", attribute: .strength, was: 11, now: 9)])
    }

    @Test func theFirstFallenAttributeInTheFocusesOrderIsNamed() throws {
        let player = try resistancePlayer(jumping: 9, strength: 8)
        let first = try #require(training.focuses.first { $0.name == "Resistance" }?.attributes.first)
        let found = IndividualTraining.offeredAgain(player, spent: spentResistance(jumping: 12, strength: 11),
                                                    training: training, parameters: .fm27)
        #expect(found.map(\.attribute) == [first])
    }

    @Test func aFocusNotInTheCatalogueOrWithoutValuesIsNeverOfferedAgain() throws {
        let player = try resistancePlayer(jumping: 1, strength: 1)
        let spent = [SpentFocusValues(focus: "Nonsense", values: [.strength: 20]),
                     SpentFocusValues(focus: "Quickness", values: [:])]
        #expect(IndividualTraining.offeredAgain(player, spent: spent, training: training, parameters: .fm27).isEmpty)
    }

    @Test func aRiseNeverBringsAFocusBack() throws {
        let player = try resistancePlayer(jumping: 16, strength: 16)
        #expect(IndividualTraining.offeredAgain(player, spent: spentResistance(jumping: 12, strength: 11), training: training,
                                                parameters: .fm27).isEmpty)
    }

    @Test func theDropIsAParameter() throws {
        var parameters = EngineParameters.fm27
        parameters.spentFocusReturnDrop = Parameter(1, .derived, source: "test")
        let one = try resistancePlayer(jumping: 12, strength: 10)
        #expect(IndividualTraining.offeredAgain(one, spent: spentResistance(jumping: 12, strength: 11), training: training,
                                                parameters: parameters).count == 1)
    }

    // MARK: - A focus with no rise (29 December 2026)

    private func quick(_ day: String, _ acceleration: Int, _ pace: Int) throws -> DatedAttributes {
        DatedAttributes(day: try #require(Day(iso: day)), values: [.acceleration: acceleration, .pace: pace, .strength: 10])
    }

    private func wait(_ readings: [DatedAttributes], focus: String = "Quickness", since: String = "2030-01-01",
                      to: String = "2031-01-01") throws -> Int? {
        IndividualTraining.daysWithoutRise(focus: focus, readings: readings, since: try #require(Day(iso: since)),
                                           to: try #require(Day(iso: to)), training: training)
    }

    @Test func theDaysRunFromTheStartWithNoRiseAndFromTheLastRiseOtherwise() throws {
        let start = try quick("2029-12-28", 12, 12)
        #expect(try wait([start]) == 365)
        #expect(try wait([start, quick("2030-06-01", 12, 13)]) == 214)
        // The other attribute's rise counts as well, and the order of the readings does not.
        #expect(try wait([quick("2030-09-01", 13, 13), start, quick("2030-06-01", 12, 13)]) == 122)
    }

    @Test func aFallMadeGoodAndAnotherAttributesRiseAreNoRise() throws {
        #expect(try wait([quick("2029-12-28", 12, 12), quick("2030-04-01", 11, 12), quick("2030-08-01", 12, 12)]) == 365)
        var stronger = try quick("2030-08-01", 12, 12).values
        stronger[.strength] = 14
        let day = try #require(Day(iso: "2030-08-01"))
        #expect(try wait([quick("2029-12-28", 12, 12), DatedAttributes(day: day, values: stronger)]) == 365)
    }

    @Test func aRiseBeforeTheStartOrAfterTodayIsNotCounted() throws {
        #expect(try wait([quick("2029-06-01", 11, 12), quick("2029-12-28", 12, 12), quick("2031-02-01", 13, 12)]) == 365)
    }

    @Test func withNoReadingOrNoSuchFocusThereAreNoDays() throws {
        #expect(try wait([]) == nil)
        #expect(try wait([quick("2031-02-01", 12, 12)]) == nil)
        #expect(try wait([quick("2029-12-28", 12, 12)], focus: "Nonsense") == nil)
        #expect(try wait([quick("2029-12-28", 12, 12)], since: "2031-01-02") == nil)
    }

    @Test func aFocusIsMovedOnFromAtAYearAndTheYearIsAParameter() {
        #expect(!IndividualTraining.hasStoppedPaying(daysWithoutRise: 364, parameters: .fm27))
        #expect(IndividualTraining.hasStoppedPaying(daysWithoutRise: 365, parameters: .fm27))
        var parameters = EngineParameters.fm27
        parameters.focusNoRiseDays = Parameter(300, .derived, source: "test")
        #expect(IndividualTraining.hasStoppedPaying(daysWithoutRise: 300, parameters: parameters))
    }

    @Test func theSentenceNamesTheFocusesAttributes() throws {
        let quickness = try #require(training.focuses.first { $0.name == "Quickness" })
        #expect(AdvisorText.focusWithoutRise(quickness, days: 378)
            == "No rise in Acceleration or Pace for 378 days: Quickness is ruled out for him.")
        let throwing = try #require(training.focuses.first { $0.name == "Long Throws" })
        #expect(AdvisorText.focusWithoutRise(throwing, days: 400)
            == "No rise in Long Throws for 400 days: Long Throws is ruled out for him.")
        #expect(AdvisorText.individualTrainingLines.contains { $0.contains("none of its attributes has risen for 365 days") })
    }

    // MARK: - A slot the owner chose (19 December 2026)

    private func chosen(_ id: PlayerID, _ position: Position, _ slot: SlotID) -> Retraining {
        Retraining(player: id, position: position, acceptedOn: Day(iso: "2026-11-13")!, chosenSlot: slot)
    }

    @Test func theSlotTheOwnerChoseIsTheOneHeIsJudgedAt() throws {
        let name = named(.AM_L, "second"), id = PlannerFixture.id(.AM_L, "second")
        // Of the two centre-back slots, whichever he names, though he rates the same or better at the other.
        for slot in [SlotID.D_CL, .D_CR] {
            let his = try advice(try report(try squad(), accepted: [chosen(id, .defenderCentral, slot)]), name)
            #expect(his.slot == slot && his.basis == .chosen && his.ipRolePosition == .defenderCentral)
        }
    }

    @Test func aNaturalAtTheChosenSlotIsStillJudgedThere() throws {
        // A first-choice left back, kept on for centre-back once he is natural there.
        let name = named(.D_L, "first"), id = PlannerFixture.id(.D_L, "first")
        let players = try squad { if $0.name == name { $0.familiarity[.defenderCentral] = 20 } }
        let his = try advice(try report(players, accepted: [chosen(id, .defenderCentral, .D_CL)]), name)
        #expect(his.slot == .D_CL && his.basis == .chosen)
    }

    @Test func aSlotChosenForItsOutOfPossessionHalfUsesThatMenuUntilHeIsNaturalThere() throws {
        // The left attacking midfielder defends at left midfield.
        let name = named(.D_L, "second"), id = PlannerFixture.id(.D_L, "second")
        for (rating, menu) in [(8, Position.midfielderLeft), (20, .attackingMidLeft)] {
            let players = try squad {
                if $0.name == name { $0.familiarity[.attackingMidLeft] = 20; $0.familiarity[.midfielderLeft] = rating }
            }
            let his = try advice(try report(players, accepted: [chosen(id, .midfielderLeft, .AM_L)]), name)
            #expect(his.slot == .AM_L && his.basis == .chosen && his.ipRolePosition == menu)
        }
    }

    @Test func aChosenSlotTheTacticNoLongerHasOrUsesOtherwiseFallsBackToThePosition() throws {
        let name = named(.AM_L, "second"), id = PlannerFixture.id(.AM_L, "second")
        // The tactic has no WB_L, and its striker's slot does not use left back.
        for slot in [SlotID.WB_L, .ST_C] {
            let his = try advice(try report(try squad(), accepted: [chosen(id, .defenderLeft, slot)]), name)
            #expect(his.slot == .D_L && his.basis == .retraining)
        }
    }

    // MARK: - The U21s and U18s at their target (26 December 2026)

    /// The first-choice centre-back with a striker's attributes, moved to `squad`, judged with targets.
    func atTarget(_ squad: Squad, familiarity: [Position: Int] = [:], target: SlotID = .ST_C, accepted: [Retraining] = []) throws
        -> IndividualTrainingAdvice {
        let him = named(.D_CL, "first")
        let players = try self.squad { p in
            guard p.name == him else { return }
            p.squad = squad
            p.familiarity.merge(familiarity) { _, new in new }
        }
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let slot = try assignment(target)
        let targets = Dictionary(uniqueKeysWithValues: players.map {
            ($0.id, TrainingTarget(slot: slot.slot, ipPosition: slot.ipPosition, oopPosition: slot.oopPosition, aboveAverage: 3))
        })
        return try advice(try IndividualTraining.report(
            tactic: tactic, players: players, ownClub: "Oxford City", elevens: elevens, accepted: accepted, targets: targets,
            catalog: catalog, training: training, profile: profile, parameters: .fm27), him)
    }

    @Test func aYoungPlayerIsTrainedForHisTargetAheadOfHisElevenAndAFirstTeamPlayerIsNot() throws {
        for squad in [Squad.u21, .u18] {
            let one = try atTarget(squad)
            #expect(one.slot == .ST_C && one.basis == .potential && one.ipRolePosition == .striker)
            #expect(one.target == TrainingTargetReason(aboveAverage: 3, familiarity: 1))
        }
        let senior = try atTarget(.firstTeam)
        #expect(senior.basis == .firstEleven && senior.target == nil)
    }

    @Test func aRetrainingComesBeforeTheTarget() throws {
        let id = PlannerFixture.id(.D_CL, "first"), day = Day(year: 2030, month: 1, day: 1)!
        let accepted = try atTarget(.u21, accepted: [Retraining(player: id, position: .defensiveMidfielder, acceptedOn: day)])
        #expect(accepted.basis == .retraining && accepted.ipPosition == .defensiveMidfielder && accepted.target == nil)
        let chosen = try atTarget(.u21, accepted: [Retraining(player: id, position: .defenderLeft, acceptedOn: day, chosenSlot: .D_L)])
        #expect(chosen.basis == .chosen && chosen.slot == .D_L)
    }

    /// The left winger of the tactic defends at left midfield.
    @Test func theInPossessionHalfIsLearntFirstThenTheOther() throws {
        func menu(_ ip: Int, _ oop: Int) throws -> (Position, Int?) {
            let one = try atTarget(.u21, familiarity: [.attackingMidLeft: ip, .midfielderLeft: oop], target: .AM_L)
            return (one.ipRolePosition, one.target?.familiarity)
        }
        #expect(try menu(15, 1) == (.attackingMidLeft, 15))
        #expect(try menu(16, 9) == (.midfielderLeft, 9))
        #expect(try menu(16, 10) == (.attackingMidLeft, nil))
    }
}
