import Foundation
import Testing
@testable import LineupEngine

/// Every sentence of the squad plan (`AdvisorText+SquadPlan.swift`).
@Suite struct SquadPlanTextTests {
    func step(kind: SquadPlanStepKind = .startNow, slot: SlotID = .D_L, eleven: SquadPlanEleven = .first,
              position: Position = .defenderLeft, familiarity: Int = 8, after: Position? = nil,
              holder: SquadPlanHolder? = SquadPlanHolder(name: "Sam Reed", ratingThen: 158.44, going: nil),
              first: Double = 6.61, second: Double = 0, weeks: Int? = 30, basis: WeeksBasis? = .estimate,
              replaces: Position? = nil, ties: Bool = false) -> SquadPlanStep {
        SquadPlanStep(kind: kind, choice: SquadPlanChoice(player: PlayerID(key: "fabrizio beltrame"), slot: slot),
                      name: "Fabrizio Beltrame", age: 19, ageThen: 21, eleven: eleven, position: position,
                      familiarity: familiarity, after: after, ratingIfNaturalNow: 142.04, ratingThen: 171.26,
                      holder: holder, firstElevenGain: first, secondElevenGain: second, weeks: weeks, weeksBasis: basis,
                      replaces: replaces, tiesRetraining: ties, cautions: [])
    }

    @Test func theHorizonIsSaidInWords() {
        #expect(AdvisorText.squadPlanHorizon(seasons: 1) == "in one season")
        #expect(AdvisorText.squadPlanHorizon(seasons: 2) == "in two seasons")
    }

    @Test func aStepToStartNow() {
        #expect(AdvisorText.squadPlanStepLines(step(), seasons: 2) == [
            "First eleven at left back in two seasons, when he is 21.",
            "Learn left back: he is 8 there. About 30 weeks to be solid there, at his age and Versatility.",
            "As a natural there he rates 142.0 today and 171.3 in two seasons; Sam Reed, who holds the place now, would rate 158.4 then.",
            "In two seasons that would lift the first eleven's ratings by 6.6 in all.",
        ])
    }

    @Test func oneSeasonAndTheSecondEleven() {
        let lines = AdvisorText.squadPlanStepLines(step(eleven: .second, first: 0, second: 2.04, weeks: 1), seasons: 1)
        #expect(lines[0] == "Second eleven at left back in one season, when he is 21.")
        #expect(lines[1] == "Learn left back: he is 8 there. About 1 week to be solid there, at his age and Versatility.")
        #expect(lines[2].hasPrefix("As a natural there he rates 142.0 today and 171.3 in one season; "))
        #expect(lines[3] == "In one season that would lift the second eleven's ratings by 2.0 in all.")
    }

    @Test func theWeeksSayWhosePaceTheyAreOrThatThereAreNone() {
        let band = AgeBand(upToAge: 20)
        let measured = AdvisorText.squadPlanStepLines(step(weeks: 12, basis: .measured(count: 6, band: band, after: nil)), seasons: 2)
        #expect(measured[1] == "Learn left back: he is 8 there. About 12 weeks to be solid there, "
                + AdvisorText.measuredPace(count: 6, band: band, after: nil) + ".")
        let none = AdvisorText.squadPlanStepLines(step(weeks: nil, basis: .measured(count: 6, band: band, after: nil)), seasons: 2)
        #expect(none[1].hasPrefix("Learn left back: he is 8 there. No weeks are given: half or more of your 6 retrainings"))
        #expect(none[1].hasSuffix("gained nothing."))
        // Solid already: no weeks at all.
        #expect(AdvisorText.squadPlanStepLines(step(familiarity: 14, weeks: nil, basis: nil), seasons: 2)[1]
                == "Learn left back: he is 14 there.")
    }

    @Test func theOtherKindsOfStep() {
        #expect(AdvisorText.squadPlanStepLines(step(kind: .underWay), seasons: 2)[1]
                == "He is learning left back: he is 8 there. About 30 weeks to be solid there, at his age and Versatility.")
        #expect(AdvisorText.squadPlanStepLines(step(kind: .whenBack), seasons: 2)[1]
                == "When he is back, have him learn left back: he is 8 there. About 30 weeks to be solid there, at his age and Versatility.")
        #expect(AdvisorText.squadPlanStepLines(step(ties: true), seasons: 2)[1]
                == "He is already learning left back, where he is 8: starting ties that retraining to this place, with its "
                + "date and readings kept. About 30 weeks to be solid there, at his age and Versatility.")
    }

    @Test func theOtherPositionAndTheRetrainingReplaced() {
        let lines = AdvisorText.squadPlanStepLines(
            step(slot: .AM_L, position: .attackingMidLeft, after: .midfielderLeft, replaces: .striker), seasons: 2)
        #expect(lines == [
            "First eleven at left attacking midfield in two seasons, when he is 21.",
            "Learn left attacking midfield: he is 8 there. About 30 weeks to be solid there, at his age and Versatility.",
            "After that, left midfield: the place uses both positions.",
            "He is learning striker: starting this replaces it.",
            "As a natural there he rates 142.0 today and 171.3 in two seasons; Sam Reed, who holds the place now, would rate 158.4 then.",
            "In two seasons that would lift the first eleven's ratings by 6.6 in all.",
        ])
    }

    @Test func theHolderGoingOrMissing() {
        func ratings(_ holder: SquadPlanHolder?) -> String { AdvisorText.squadPlanStepLines(step(holder: holder), seasons: 2)[2] }
        #expect(ratings(SquadPlanHolder(name: "Sam Reed", ratingThen: nil, going: .markedToSell))
                == "As a natural there he rates 142.0 today and 171.3 in two seasons; Sam Reed, who holds the place now, is marked to sell.")
        #expect(ratings(SquadPlanHolder(name: "Sam Reed", ratingThen: nil, going: .notBeingRenewed)).hasSuffix("is not being renewed."))
        #expect(ratings(nil) == "As a natural there he rates 142.0 today and 171.3 in two seasons.")
        #expect(ratings(SquadPlanHolder(name: "Sam Reed", ratingThen: nil, going: nil))
                == "As a natural there he rates 142.0 today and 171.3 in two seasons; Sam Reed holds the place now.")
    }

    @Test func aGainTooSmallToWriteIsNotSaid() {
        #expect(AdvisorText.squadPlanStepLines(step(first: 0.02, second: 0.01), seasons: 2).count == 3)
        #expect(AdvisorText.squadPlanStepLines(step(first: 3.0, second: -1.26), seasons: 2)[3]
                == "In two seasons that would lift the first eleven's ratings by 3.0 in all and lower the second eleven's by 1.3.")
    }

    @Test func noSentenceHoldsASlotsCode() {
        for slot in SlotID.allCases {
            let lines = AdvisorText.squadPlanStepLines(step(slot: slot), seasons: 2)
                + [AdvisorText.squadPlanTurnedDown(name: "A Player", slot: slot),
                   AdvisorText.squadPlanStarted(name: "A Player", slot: slot)]
            for line in lines { #expect(!line.contains(slot.rawValue) && !line.contains("_"), "\(line)") }
        }
    }

    @Test func theNotesSaidOnce() {
        let notes = AdvisorText.squadPlanNotes(seasons: 2, assumedFacilities: nil)
        #expect(notes == [
            "This is this tool's forecast of your squad in two seasons, not a fact: young players grow as their reach "
                + "estimates say, older players fall by an estimate of decline that no test backs, and the rest stay as they are.",
            "A player's whole rating is taken to his ability then, so the forecast does not know which of his attributes will grow.",
            "A player the plan has learn a place is counted as natural there by then. Players you sign are not counted.",
            AdvisorText.retrainingTimingsCaution,
        ])
        #expect(AdvisorText.squadPlanNotes(seasons: 1, assumedFacilities: nil)[0].contains("your squad in one season, not a fact"))
        #expect(AdvisorText.squadPlanNotes(seasons: 2, assumedFacilities: 10)
                == notes + ["Training facilities are not set in Settings, so 10 of 20 is used for the reach estimates."])
    }

    @Test func theOtherLines() {
        #expect(AdvisorText.squadPlanIntro(seasons: 2)
                == "The two elevens this tool expects in two seasons, and what the players in them should start learning.")
        #expect(AdvisorText.squadPlanMayNotFit(seasons: 1) == "This may take longer than one season")
        #expect(AdvisorText.squadPlanMayNotFit(seasons: 2) == "This may take longer than two seasons")
        #expect(AdvisorText.squadPlanNothingToLearn(seasons: 2)
                == "Nobody in the elevens in two seasons has a position to learn for his place.")
        let id = PlayerID(key: "sam reed")
        #expect(AdvisorText.squadPlanLeftOut(SquadPlanLeftOut(player: id, name: "Sam Reed", going: .advisedToLeave), seasons: 2)
                == "Sam Reed, in your elevens today, is advised to leave.")
        #expect(AdvisorText.squadPlanLeftOut(SquadPlanLeftOut(player: id, name: "Sam Reed", going: nil), seasons: 1)
                == "Sam Reed, in your elevens today, is in neither in one season.")
        #expect(AdvisorText.squadPlanTurnedDown(name: "Fabrizio Beltrame", slot: .D_L) == "Fabrizio Beltrame at left back")
        #expect(AdvisorText.squadPlanStarted(name: "Fabrizio Beltrame", slot: .D_L)
                == "Fabrizio Beltrame is now training for left back, as the squad plan has him. Set it up in the game as "
                + "well: the Individual tab has the focus and roles.")
    }

    @Test func theReportCarriesTheNotes() throws {
        let tests = SquadPlanTests()
        let report = try tests.plan(try tests.squad(), seasons: 1)
        // Nobody of the settled squad has a reach estimate that read the facilities.
        #expect(report.assumedFacilities == nil)
        #expect(report.notes == AdvisorText.squadPlanNotes(seasons: 1, assumedFacilities: nil))
        let kid = tests.outsider("Kid", all: 13, age: 19, potential: 135, familiarity: [.defenderLeft: 20])
        let grown = try tests.plan(try tests.squad() + [kid], parameters: .fm27)
        let level = try #require(grown.assumedFacilities)
        #expect(level == EngineParameters.fm27.growthRules.value.neutralFacilities)
        #expect(grown.notes == AdvisorText.squadPlanNotes(seasons: 2, assumedFacilities: level))
    }
}
