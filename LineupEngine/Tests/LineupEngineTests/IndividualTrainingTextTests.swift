import Foundation
import Testing
@testable import LineupEngine

@Suite struct IndividualTrainingTextTests {
    func advice(slot: SlotID = .D_CL, basis: TrainingSlotBasis = .firstEleven, ipRole: String = "Wide Centre-Back",
                oopRole: String = "Covering Centre-Back",
                worthMost: [Attribute] = [.jumpingReach, .anticipation, .acceleration, .pace],
                ipPosition: Position? = nil, ipRolePosition: Position? = nil, oopPosition: Position? = nil,
                learning: ElevenSlotLearning? = nil) -> IndividualTrainingAdvice {
        let ipPosition = ipPosition ?? slot.position
        return IndividualTrainingAdvice(
            player: PlayerID(key: "a"), name: "A Player", age: 22, squad: .firstTeam, slot: slot, basis: basis,
            ipPosition: ipPosition, ipRolePosition: ipRolePosition ?? ipPosition, oopPosition: oopPosition ?? ipPosition,
            focus: TrainingOption(name: "Quickness", attributes: [.acceleration, .pace], worth: 1.5),
            ipRole: TrainingOption(name: ipRole, attributes: [.heading], worth: 2),
            oopRole: TrainingOption(name: oopRole, attributes: [.marking], worth: 1), oopRoleIsTheTactics: false,
            worthMost: worthMost, learning: learning)
    }

    /// Where he plays in an eleven at a position under solid, the line says the role trains it (16 December 2026).
    @Test func anElevenPlaceHeHasNotLearntSaysTheRoleTrainsIt() {
        let learning = ElevenSlotLearning(position: .defensiveMidfielder, familiarity: 1, ratingNow: 68.4, ratingIfNatural: 73.6)
        #expect(AdvisorText.judgedAt(advice(slot: .DM_L, basis: .firstEleven, ipPosition: .defensiveMidfielder,
                                            learning: learning))
            == "He plays left defensive midfield in your first eleven but is 1 at defensive midfield: this role trains it. "
                + "As a natural there he would rate 74 (68 now).")
        #expect(AdvisorText.judgedAt(advice(slot: .DM_L, basis: .secondEleven, ipPosition: .defensiveMidfielder,
                                            learning: learning))
            == "He plays left defensive midfield in your second eleven but is 1 at defensive midfield: this role trains it. "
                + "As a natural there he would rate 74 (68 now).")
    }

    /// A U21 or U18 player's line says where he is trained for, how he stands there and what he has to learn.
    @Test func aTargetSaysHowHeStandsAgainstTheSquad() {
        func line(_ above: Double, _ familiarity: Int?, menu: Position? = nil, held: Bool = false) -> String? {
            var one = advice(slot: .M_L, basis: .potential, ipPosition: .midfielderLeft, ipRolePosition: menu)
            one.target = TrainingTargetReason(aboveAverage: above, familiarity: familiarity, isHeld: held)
            return AdvisorText.judgedAt(one)
        }
        let start = "Trained for left midfield, where he has most potential: "
        #expect(line(3.2, 1) == start + "3 points above your squad's average there. He is 1 there now.")
        #expect(line(1, nil) == start + "1 point above your squad's average there.")
        #expect(line(-12.4, 5) == start + "the least below your squad's average (12 points). He is 5 there now.")
        // Held behind another place: not his best, nor the least below.
        let kept = "Trained for left midfield, kept as his target since no other place is clearly better: "
        #expect(line(-0.6, nil, held: true) == kept + "1 point below your squad's average there.")
        #expect(line(2, 1, held: true) == kept + "2 points above your squad's average there. He is 1 there now.")
        #expect(line(-0.3, nil) == start + "level with your squad's average there.")
        #expect(line(3, 2, menu: .defenderLeft) == start + "3 points above your squad's average there. That place defends at "
            + "left back, where he is 2: choose his In Possession role under left back.")
    }

    /// The In Possession role is written with the position the game's menu lists it under (the owner's request of 14
    /// December 2026: "(ST) Centre Forward"), every player's named, a goalkeeper's too.
    @Test func theInPossessionRoleIsNamedWithItsPosition() {
        #expect(AdvisorText.ipRole(advice()) == "(D C) Wide Centre-Back")
        #expect(AdvisorText.ipRole(advice(slot: .ST_C, ipRole: "Centre Forward")) == "(ST) Centre Forward")
        #expect(AdvisorText.ipRole(advice(slot: .GK, ipRole: "Goalkeeper")) == "(GK) Goalkeeper")
        #expect(AdvisorText.ipRole(advice(slot: .AM_L, ipRole: "Inside Forward")) == "(AM L) Inside Forward")
        // The position is the one the role is chosen under, which a retraining can set apart from the slot's own.
        #expect(AdvisorText.ipRole(advice(slot: .AM_L, ipRole: "Wide Midfielder", ipRolePosition: .midfielderLeft))
            == "(M L) Wide Midfielder")
        // The game's name for following the tactic is kept only to say what an earlier setting was.
        #expect(AdvisorText.playingPosition == "Playing position")
    }

    /// The Out of Possession role is written with the group the game's menu lists it in: "(Attackers) Wide Outlet Winger".
    @Test func theOutOfPossessionRoleIsNamedWithItsGroup() {
        #expect(AdvisorText.oopRole(advice()) == "(Defenders) Covering Centre-Back")
        #expect(AdvisorText.oopRole(advice(slot: .AM_L, oopRole: "Wide Outlet Winger")) == "(Attackers) Wide Outlet Winger")
        // The group is the Out of Possession position's: a left winger who defends at left midfield.
        #expect(AdvisorText.oopRole(advice(slot: .AM_L, oopRole: "Tracking Wide Midfielder", oopPosition: .midfielderLeft))
            == "(Attackers) Tracking Wide Midfielder")
        #expect(AdvisorText.oopRole(advice(slot: .DM_L, oopRole: "Screening Defensive Midfielder", ipPosition: .defensiveMidfielder))
            == "(Midfielders) Screening Defensive Midfielder")
        #expect(AdvisorText.oopRole(advice(slot: .GK, oopRole: "Sweeper Keeper")) == "(Goalkeepers) Sweeper Keeper")
    }

    /// The game's training screen groups the 36 outfield Out of Possession roles as Defenders (12), Midfielders (9) and
    /// Attackers (15) (docs/Research/fm27-individual-training-focuses-and-roles.md): the wide midfielders' roles are
    /// among the Attackers, the wing-backs' among the Defenders.
    @Test func everyPositionHasAShortNameAndATrainingGroup() throws {
        let short: [Position: String] = [
            .goalkeeper: "GK", .defenderLeft: "D L", .defenderCentral: "D C", .defenderRight: "D R", .wingBackLeft: "WB L",
            .wingBackRight: "WB R", .defensiveMidfielder: "DM", .midfielderLeft: "M L", .midfielderCentral: "M C",
            .midfielderRight: "M R", .attackingMidLeft: "AM L", .attackingMidCentral: "AM C", .attackingMidRight: "AM R",
            .striker: "ST"]
        let group: [Position: String] = [
            .goalkeeper: "Goalkeepers", .defenderLeft: "Defenders", .defenderCentral: "Defenders", .defenderRight: "Defenders",
            .wingBackLeft: "Defenders", .wingBackRight: "Defenders", .defensiveMidfielder: "Midfielders",
            .midfielderCentral: "Midfielders", .midfielderLeft: "Attackers", .midfielderRight: "Attackers",
            .attackingMidLeft: "Attackers", .attackingMidCentral: "Attackers", .attackingMidRight: "Attackers",
            .striker: "Attackers"]
        for position in Position.allCases {
            #expect(PositionText.short(position) == short[position], "\(position)")
            #expect(PositionText.trainingGroup(position) == group[position], "\(position)")
        }
        // The catalogue's roles fall in the groups in the game's numbers.
        let catalog = try RoleCatalog.fm27()
        var names: [String: Set<String>] = [:]
        for position in Position.allCases {
            for role in catalog.roles(phase: .outOfPossession, at: position) {
                names[PositionText.trainingGroup(position), default: []].insert(role.name)
            }
        }
        #expect(names["Defenders"]?.count == 12 && names["Midfielders"]?.count == 9 && names["Attackers"]?.count == 15)
        #expect(names["Goalkeepers"]?.count == 3)
    }

    @Test func worthMostListsTheAttributesInOrder() {
        #expect(AdvisorText.worthMost(advice())
            == "Worth most to him at centre-back: Jumping Reach, Anticipation, Acceleration and Pace")
        #expect(AdvisorText.worthMost(advice(slot: .ST_C, worthMost: [.pace, .finishing]))
            == "Worth most to him at striker: Pace and Finishing")
        #expect(AdvisorText.worthMost(advice(slot: .GK, worthMost: [.agility])) == "Worth most to him at goalkeeper: Agility")
        #expect(AdvisorText.worthMost(advice(worthMost: [])) == nil)
    }

    @Test func aSlotChosenForAnUnusualReasonIsExplained() {
        #expect(AdvisorText.judgedAt(advice(slot: .D_L, basis: .retraining))
            == "Judged at left back, the position he is learning.")
        #expect(AdvisorText.judgedAt(advice(slot: .D_L, basis: .noOwnSlot))
            == "He is out of position at every slot of the tactic: judged at left back, where he rates best.")
        // A position the tactic uses only out of possession: the role menu is the learned position's.
        #expect(AdvisorText.judgedAt(advice(slot: .AM_L, basis: .retraining, ipPosition: .attackingMidLeft,
                                            ipRolePosition: .midfielderLeft))
            == "Judged at left attacking midfield, which defends at left midfield, the position he is learning: "
            + "choose his In Possession role under left midfield.")
        for basis in [TrainingSlotBasis.firstEleven, .secondEleven, .ownSlot] {
            #expect(AdvisorText.judgedAt(advice(basis: basis)) == nil)
        }
    }

    @Test func playersWithNoSlotAreNamed() {
        #expect(AdvisorText.noSlotToJudge(["A", "B"]) == "No slot of the tactic to judge them at: A and B.")
        #expect(AdvisorText.noSlotToJudge(["A"]) == "No slot of the tactic to judge him at: A.")
        #expect(AdvisorText.noSlotToJudge([]) == nil)
    }

    @Test func theExplanationSaysWhatTheAdviceRestsOnAndWhatItCannotSee() {
        let lines = AdvisorText.individualTrainingLines
        #expect(lines.count == 7)
        #expect(lines[6] == "When your staff recommend ending a player's individual training, as unlikely to bring further "
            + "improvement, list the hidden players and press Change focus: the next best focus is advised, which may be none. "
            + "A focus moved on from is offered again if one of its attributes falls by 2 or more from where it stood, as "
            + "after a long injury.")
        #expect(lines[0].contains("worth most to his rating"))
        #expect(lines.contains { $0.contains("not measured") })
        #expect(lines.contains { $0.contains("Out of Possession") && $0.contains("FM26") })
        #expect(lines[3] == "Every player is given a named role, never \"Playing position\": the game may not count him at the "
            + "position you mean, and would then train another role. The In Possession role is written with the position "
            + "the game lists it under, and the Out of Possession role with its group (Goalkeepers, Defenders, Midfielders "
            + "or Attackers).")
        #expect(lines[5] == "This app cannot read what is set in the game. Press Set when a player's training is as "
            + "advised: he is then hidden until the advice for him changes, an import finds him out on loan, or he joins or "
            + "leaves the club's own players by a loan (the game clears his training then). A move between your squads "
            + "keeps it.")
        #expect(lines[2] == "Players in the U21s and U18s are trained for the place in your tactic where they have most potential: "
            + "where they would rate furthest above your squad's average as naturals, or least below it, whatever they know now. "
            + "The aim is to learn it before they go on loan. A retraining you chose comes first.")
    }

    @Test func theFocusesMovedOnFromAreListed() {
        #expect(AdvisorText.movedOnFrom(["Quickness"]) == "Moved on from Quickness")
        #expect(AdvisorText.movedOnFrom(["Quickness", "Resistance", "Endurance"]) == "Moved on from Quickness, Resistance and Endurance")
        #expect(AdvisorText.movedOnFrom([]) == nil)
    }

    @Test func whatChangedSinceThePlayerWasSetIsNamed() {
        let now = advice()   // Quickness, Wide Centre-Back under centre-back, Covering Centre-Back
        let same = TrainingSetting(focus: "Quickness", ipRolePosition: .defenderCentral, ipRole: "Wide Centre-Back",
                                   oopRole: "Covering Centre-Back")
        #expect(now.setting == same)
        #expect(AdvisorText.changedSinceSet(now, was: same) == nil)
        var was = same
        was.focus = "Resistance"
        #expect(AdvisorText.changedSinceSet(now, was: was) == "Changed since you set him: Focus (was Resistance).")
        was.oopRole = "Centre-Back"
        #expect(AdvisorText.changedSinceSet(now, was: was)
            == "Changed since you set him: Focus (was Resistance) and Out of Possession role (was Centre-Back).")
        was.ipRole = nil
        #expect(AdvisorText.changedSinceSet(now, was: was)
            == "Changed since you set him: Focus (was Resistance), In Possession role (was Playing position) and "
            + "Out of Possession role (was Centre-Back).")
        // The same role under another position is another entry of the game's menu.
        var moved = same
        moved.ipRolePosition = .defenderRight
        #expect(AdvisorText.changedSinceSet(now, was: moved)
            == "Changed since you set him: In Possession role (was Wide Centre-Back under right back).")
    }

    @Test func aFocusOfferedAgainIsSaidWithTheAttributeAndBothValues() {
        #expect(AdvisorText.focusOfferedAgain(FocusOfferedAgain(focus: "Resistance", attribute: .strength, was: 12, now: 9))
            == "Strength fell from 12 to 9 since Resistance was ended: it is offered again.")
    }

    @Test func thePassageSaysAMoveKeepsASettingAndALoanChangeEndsIt() {
        let lines = AdvisorText.individualTrainingLines
        #expect(lines[5].contains("A move between your squads keeps it."))
        #expect(lines[5].contains("joins or leaves the club's own players by a loan"))
        #expect(!lines[5].contains("he moves to another squad"))
        #expect(lines[6].contains("falls by 2 or more"))
    }

    @Test func aSlotTheOwnerChoseSaysSo() {
        #expect(AdvisorText.judgedAt(advice(slot: .D_CL, basis: .chosen))
            == "Judged at left centre-back, the place you chose for him.")
        #expect(AdvisorText.judgedAt(advice(slot: .AM_L, basis: .chosen, ipRolePosition: .midfielderLeft))
            == "Judged at left attacking midfield, the place you chose for him: choose his In Possession role under left midfield.")
    }
}
