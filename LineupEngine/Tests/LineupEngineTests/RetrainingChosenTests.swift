import Foundation
import Testing
@testable import LineupEngine

/// What the owner is shown before he chooses a player and a slot himself (19 December 2026).
@Suite struct RetrainingChosenTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()

    private func report(_ players: [Player]) throws -> RetrainingOptionsReport {
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        return try RetrainingOptions.report(tactic: tactic, players: players, ownClub: "Oxford City", elevens: elevens,
                                            accepted: [], rejected: [], catalog: catalog, profile: profile, parameters: .fm27)
    }

    @Test func everySlotHeMayTrainForIsOfferedOnceInThePitchsOrder() throws {
        let r = try report(try PlannerFixture.squad())
        let all = SlotID.allCases.filter(Set(try tactic.assignments(catalog: catalog).map(\.slot)).contains)
        #expect(all.count == 11)
        // Both centre-back slots, though the table merges two that are the same to play.
        #expect(r.slots(for: PlannerFixture.id(.ST_C, "first")).map(\.slot) == all.filter { $0 != .GK })
        #expect(r.slots(for: PlannerFixture.id(.GK, "first")).map(\.slot) == [.GK])
        #expect(r.slots(for: PlayerID(key: "nobody")).isEmpty)
    }

    @Test func aReadingIsOfThePositionTheSlotStillAsksOfHim() throws {
        // The left attacking midfielder defends at left midfield.
        func reading(_ attacking: Int, _ wide: Int) throws -> ChosenSlotReading {
            let p = Player.fixture(name: "Prospect", age: 16, all: 8,
                                   familiarity: [.attackingMidLeft: attacking, .midfielderLeft: wide])
            let r = try report(try PlannerFixture.squad() + [p])
            return try #require(r.slots(for: p.id).first { $0.slot == .AM_L })
        }
        let first = try reading(3, 1)
        #expect(first.position == .attackingMidLeft && first.familiarity == 3 && !first.isNatural)
        #expect(first.ratingIfNatural > first.ratingNow)
        let second = try reading(20, 4)
        #expect(second.position == .midfielderLeft && second.familiarity == 4 && !second.isNatural)
        let natural = try reading(20, 20)
        #expect(natural.position == .attackingMidLeft && natural.familiarity == 20 && natural.isNatural)
        #expect(natural.ratingIfNatural == natural.ratingNow)
    }

    @Test func theLinesSayWhatHeWouldLearnAndWhatItReplaces() {
        let learns = ChosenSlotReading(slot: .AM_L, position: .midfielderLeft, familiarity: 4, ratingNow: 51.24,
                                       ratingIfNatural: 58.8, isNatural: false)
        #expect(AdvisorText.chosenSlotLines(learns, learning: nil) == [
            "At left attacking midfield he would learn left midfield, where he is 4 now. With today's attributes he rates 51.2 in that place, and 58.8 as a natural."])
        #expect(AdvisorText.chosenSlotLines(learns, learning: .defenderLeft).last
            == "He is learning left back: this replaces it.")
        // The position he is learning already goes on.
        #expect(AdvisorText.chosenSlotLines(learns, learning: .midfielderLeft).count == 1)
        let natural = ChosenSlotReading(slot: .D_CL, position: .defenderCentral, familiarity: 20, ratingNow: 60,
                                        ratingIfNatural: 60, isNatural: true)
        #expect(AdvisorText.chosenSlotLines(natural, learning: nil) == [
            "He is natural at left centre-back, where he rates 60.0: his training is worked out for that place."])
    }

    @Test func theNoticeAndTheRowNameThePlace() {
        #expect(AdvisorText.chosenTraining(name: "Alfie Potter", slot: .D_CL)
            == "Alfie Potter is now training for left centre-back, your choice. Set it up in the game as well: the Individual tab has the focus and roles.")
        #expect(AdvisorText.trainingFor(.D_CL) == "Training for left centre-back, your choice")
    }
}
