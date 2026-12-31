import Foundation
import Testing
@testable import LineupEngine

@Suite struct RetrainingOptionsTextTests {
    func suggestion(first: Double, second: Double, familiarity: Int = 6, weeks: Int? = 14,
                    place: PlaceFamiliarity? = nil, staying: RetrainingStaying = RetrainingStaying()) -> RetrainingSuggestion {
        let place = place ?? PlaceFamiliarity(slot: SlotID.D_L, ipPosition: .defenderLeft, ipFamiliarity: familiarity,
                                              oopPosition: .defenderLeft, oopFamiliarity: familiarity)
        return RetrainingSuggestion(choice: RetrainingChoice(player: PlayerID(key: "a"), position: place.ipPosition),
                                    name: "A Player", age: 21, squad: .firstTeam, place: place,
                                    firstElevenGain: first, secondElevenGain: second, staying: staying, weeks: weeks,
                                    cautions: [])
    }

    /// The case the owner asked about on 31 December 2026, in the place a card would have to say it.
    private let midfield = PlaceFamiliarity(slot: .M_CL, ipPosition: .midfielderCentral, ipFamiliarity: 15,
                                            oopPosition: .defensiveMidfielder, oopFamiliarity: 16)
    private let striker = PlaceFamiliarity(slot: .ST_L, ipPosition: .striker, ipFamiliarity: 1,
                                           oopPosition: .attackingMidLeft, oopFamiliarity: 3)

    @Test func aCardSaysWhereHePlaysAndHowFamiliarHeIsAtBothHalves() {
        #expect(AdvisorText.learn(SlotID.M_CL) == "Learn left-centre midfield")
        #expect(AdvisorText.playsNow(RetrainingStaying(playsAt: midfield, eleven: .secondEleven))
            == "Now left-centre midfield in your second eleven: 15 at central midfield in possession, "
                + "16 at defensive midfield out of possession")
        #expect(AdvisorText.playsNow(RetrainingStaying()) == "Now in neither eleven")
        #expect(AdvisorText.trainsNow(RetrainingStaying(playsAt: midfield, eleven: .secondEleven)) == nil)
        // One position in both phases is named once.
        #expect(AdvisorText.familiarity(PlaceFamiliarity(slot: .D_CL, ipPosition: .defenderCentral, ipFamiliarity: 9,
                                                         oopPosition: .defenderCentral, oopFamiliarity: 9)) == "9 at centre-back")
    }

    @Test func theReasonsCompareLearningThePlaceWithFinishingHis() {
        let staying = RetrainingStaying(playsAt: midfield, eleven: .secondEleven, finishes: midfield, secondElevenGain: 0.5)
        #expect(AdvisorText.retrainingReasons(suggestion(first: 0, second: 1.2, weeks: 30, place: striker, staying: staying)) == [
            "As a natural at left striker in both phases he would lift the second eleven's ratings by 1.2 in all",
            "Finishing left-centre midfield instead, he would lift the second eleven's ratings by 0.5 in all: this adds 0.7 more",
            "About 30 weeks to be solid at striker, at his age and Versatility",
            "He learns striker first, then left attacking midfield",
        ])
        let nothing = RetrainingStaying(finishes: midfield)
        #expect(AdvisorText.stayingLine(suggestion(first: 0, second: 1.2, staying: nothing))
            == "Finishing left-centre midfield instead would add nothing to either eleven")
        let done = PlaceFamiliarity(slot: .M_CL, ipPosition: .midfielderCentral, ipFamiliarity: 20,
                                    oopPosition: .defensiveMidfielder, oopFamiliarity: 20)
        #expect(AdvisorText.stayingLine(suggestion(first: 0, second: 1.2, staying: RetrainingStaying(finishes: done)))
            == "He is natural at left-centre midfield already, so there is nothing more to gain by staying")
        #expect(AdvisorText.stayingLine(suggestion(first: 0, second: 1.2)) == nil)
    }

    @Test func theElevenSlotFirstCaution() {
        #expect(AdvisorText.learnElevenSlotFirst(position: .defensiveMidfielder, familiarity: 1, eleven: .firstEleven)
                == "He is 1 at defensive midfield, where he plays in your first eleven: learn that first.")
        #expect(AdvisorText.learnElevenSlotFirst(position: .defenderCentral, familiarity: 9, eleven: .secondEleven)
                == "He is 9 at centre-back, where he plays in your second eleven: learn that first.")
    }

    @Test func theBenefitIsSaidForEachEleven() {
        #expect(AdvisorText.retrainingReasons(suggestion(first: 1.24, second: 0.83)) == [
            "As a natural at left back he would lift the first eleven's ratings by 1.2 in all and the second eleven's by 0.8",
            "About 14 weeks to be solid at left back, at his age and Versatility",
        ])
        #expect(AdvisorText.retrainingReasons(suggestion(first: 1.24, second: 0.83, weeks: 1)).last
            == "About 1 week to be solid at left back, at his age and Versatility")
        #expect(AdvisorText.retrainingReasons(suggestion(first: 0, second: 2.06, weeks: nil))
            == ["As a natural at left back he would lift the second eleven's ratings by 2.1 in all"])
        // What one eleven gains the other may lose, when he moves up.
        #expect(AdvisorText.retrainingReasons(suggestion(first: 3.0, second: -1.26, weeks: nil))
            == ["As a natural at left back he would lift the first eleven's ratings by 3.0 in all and lower the second eleven's by 1.3"])
        // Too little to write as a figure.
        #expect(AdvisorText.retrainingReasons(suggestion(first: 0.02, second: 0.01, weeks: nil))
            == ["As a natural at left back he would lift the two elevens' ratings a little"])
    }

    @Test func theTablesPassageSaysWhatAFigureIsAndWhatPressingItDoes() {
        let lines = AdvisorText.retrainingTableLines
        #expect(lines.count == 3)
        #expect(lines[0] == "Each figure is the player's rating at that slot of the primary tactic if he were natural there, with his position rating now under it.")
        #expect(lines[1].contains("Press a figure"))
        #expect(lines[1].contains("Stop one before choosing another"))
        #expect(AdvisorText.alreadyLearning(name: "A Player", position: .defenderLeft)
            == "A Player is learning left back. Stop that before choosing another position for him.")
        #expect(lines[2].contains("goalkeeper"))
    }
}
