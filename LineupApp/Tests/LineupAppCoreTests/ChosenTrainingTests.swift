import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// Choosing a player and a slot of the primary tactic on the Retraining tab (19 December 2026).
@MainActor @Suite struct ChosenTrainingTests {
    private func squad(_ t: TestModel) throws -> AppModel {
        try t.importFirstTeam()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        t.model.addTactic(named: "4-2-3-1")
        return t.model
    }

    private func options(_ model: AppModel) throws -> RetrainingOptionsReport {
        guard case .ready(let report) = model.retrainingOptions else { throw CancellationError() }
        return report
    }

    private func sheet(_ model: AppModel) throws -> ChosenTrainingSheet { try #require(model.chosenTrainingSheet) }
    private func later(_ t: TestModel) { t.input.uptime += AppModel.trainingActionInterval * 2 }

    private func train(_ t: TestModel, _ player: PlayerID, _ slot: SlotID) {
        later(t)
        t.model.chooseTrainingPlayer(player)
        t.model.chooseTrainingSlot(slot)
        t.model.trainAtChosenSlot()
    }

    /// An outfield player, and a slot he is not natural at, the first asking its In Possession position of him.
    private func learner(_ model: AppModel) throws -> (player: PlayerID, reading: ChosenSlotReading) {
        let report = try options(model)
        for row in report.rows {
            if let reading = report.slots(for: row.player).first(where: {
                [.D_CL, .D_CR].contains($0.slot) && !$0.isNatural && $0.position == .defenderCentral
            }) { return (row.player, reading) }
        }
        throw CancellationError()
    }

    @Test func thereIsNoSheetBeforeTheAdviceIsReady() throws {
        #expect(try TestModel().model.chosenTrainingSheet == nil)
    }

    @Test func thePlayersAreEveryoneWhoCanBeTrainedInAlphabeticalOrder() throws {
        let model = try squad(try TestModel())
        let sheet = try sheet(model), report = try options(model)
        #expect(sheet.players.count == 23 && Set(sheet.players.map(\.id)) == Set(report.rows.map(\.player)))
        let names = sheet.players.map { player in report.rows.first { $0.player == player.id }!.name }
        #expect(names == names.sorted { $0.localizedStandardCompare($1) == .orderedAscending })
        let first = try #require(report.rows.first { $0.player == sheet.players[0].id })
        #expect(sheet.players[0].label == "\(first.name), \(first.age)")
        #expect(sheet.selectedPlayer == nil && sheet.slots.isEmpty && sheet.lines.isEmpty && !sheet.canTrain)
    }

    @Test func twoPlayersOfOneNameStayApartInAFixedOrder() {
        func row(_ key: String, _ name: String) -> RetrainingOptionsRow {
            RetrainingOptionsRow(player: PlayerID(key: key), name: name, age: 17, squad: .u18, cells: [], learning: nil)
        }
        let players = ChosenTrainingSheet.players([row("b", "Sam Cole"), row("z", "ádam Fox"), row("a", "Sam Cole")])
        #expect(players.map(\.id.key) == ["z", "a", "b"])
    }

    @Test func theSlotsAreTheTacticsForHimAndAnotherKindOfPlayerClearsTheChoice() throws {
        let t = try TestModel(), model = try squad(t)
        let report = try options(model)
        let keeper = try #require(report.rows.first { report.slots(for: $0.player).map(\.slot) == [.GK] }).player
        let (player, reading) = try learner(model)
        model.chooseTrainingPlayer(player)
        #expect(try sheet(model).slots.count == 10)
        #expect(try sheet(model).slots.contains { $0.slot == .D_CL && $0.label == "Left centre-back" })
        #expect(try !sheet(model).canTrain)
        model.chooseTrainingSlot(reading.slot)
        #expect(try sheet(model).canTrain)
        #expect(try sheet(model).lines == AdvisorText.chosenSlotLines(reading, learning: nil))
        model.chooseTrainingPlayer(keeper)
        #expect(try sheet(model).selectedSlot == nil && !sheet(model).canTrain)
        #expect(try sheet(model).slots.map(\.slot) == [.GK])
        // Pressed with no slot: nothing.
        later(t)
        model.trainAtChosenSlot()
        #expect(model.training.accepted.isEmpty)
    }

    @Test func trainingHimThereSetsHisTrainingForThatSlotAndEmptiesTheMenus() throws {
        let t = try TestModel(), model = try squad(t)
        let (player, reading) = try learner(model)
        let name = try #require(try options(model).rows.first { $0.player == player }).name
        model.changeTraining { $0.rejected.insert(RetrainingChoice(player: player, position: reading.position)) }
        train(t, player, reading.slot)
        #expect(model.training.accepted == [Retraining(player: player, position: reading.position,
                                                       acceptedOn: model.settings.currentDate, chosenSlot: reading.slot)])
        #expect(model.training.rejected.isEmpty)
        #expect(model.notices.last?.text == AdvisorText.chosenTraining(name: name, slot: reading.slot))
        #expect(model.chosenTrainingPlayer == nil && model.chosenTrainingSlot == nil)
        guard case .ready(let individual) = model.individualTraining else { Issue.record("no individual training"); return }
        let advice = try #require(individual.advice.first { $0.player == player })
        #expect(advice.slot == reading.slot && advice.basis == .chosen)
        guard case .underWay(let rows) = model.trainingParts[1] else { Issue.record("no rows under way"); return }
        #expect(rows.first?.positionText == AdvisorText.trainingFor(reading.slot))
        #expect(rows.first?.verdictText?.contains("Consider stopping") != true)
        // Kept across a restart.
        #expect(t.reopened().training.accepted == model.training.accepted)
    }

    @Test func theOtherSlotOfThePositionKeepsTheDateAndTheReadings() throws {
        let t = try TestModel(), model = try squad(t)
        let (player, _) = try learner(model)
        train(t, player, .D_CL)
        let before = try #require(model.training.accepted.first), readings = model.training.observations
        var settings = model.settings
        settings.currentDate = settings.currentDate.adding(days: 7)
        model.update(settings)
        // The same slot again is nothing to do.
        model.chooseTrainingPlayer(player)
        model.chooseTrainingSlot(.D_CL)
        #expect(try !sheet(model).canTrain)
        #expect(try sheet(model).lines.last == AdvisorText.alreadyTrainingThere)
        train(t, player, .D_CR)
        let after = try #require(model.training.accepted.first)
        #expect(model.training.accepted.count == 1 && after.chosenSlot == .D_CR && after.acceptedOn == before.acceptedOn)
        #expect(model.training.observations == readings && model.training.past.isEmpty)
    }

    @Test func anotherPositionReplacesTheRetrainingUnderWayAndKeepsItsReadings() throws {
        let t = try TestModel(), model = try squad(t)
        let (player, reading) = try learner(model)
        let other = try #require(try options(model).slots(for: player).first {
            !$0.isNatural && $0.position != reading.position
        })
        train(t, player, reading.slot)
        let first = try #require(model.training.accepted.first)
        model.changeTraining { $0.record(5, for: TrainingState.choice(first), on: first.acceptedOn.adding(days: 7)) }
        model.chooseTrainingPlayer(player)
        model.chooseTrainingSlot(other.slot)
        #expect(try sheet(model).lines.last == AdvisorText.chosenSlotLines(other, learning: reading.position).last)
        train(t, player, other.slot)
        #expect(model.training.accepted.map(\.position) == [other.position])
        #expect(model.training.past.map(\.position) == [reading.position])
    }

    @Test func aDoubleClickTrainsOneAndChangesNothingElse() throws {
        let t = try TestModel(), model = try squad(t)
        let (player, reading) = try learner(model)
        t.input.tick = 0
        train(t, player, reading.slot)
        let accepted = model.training.accepted
        model.chooseTrainingPlayer(player)
        model.chooseTrainingSlot(.ST_C)
        model.trainAtChosenSlot()   // within the interval
        #expect(model.training.accepted == accepted)
    }

    @Test func aNaturalCanBeChosen() throws {
        let t = try TestModel(), model = try squad(t)
        let report = try options(model)
        let found = report.rows.lazy.compactMap { row in
            report.slots(for: row.player).first { $0.isNatural }.map { (row.player, $0) }
        }.first
        let (player, reading) = try #require(found)
        train(t, player, reading.slot)
        #expect(model.training.accepted.first?.chosenSlot == reading.slot)
        guard case .ready(let individual) = model.individualTraining else { Issue.record("no individual training"); return }
        #expect(individual.advice.first { $0.player == player }?.slot == reading.slot)
    }

    /// A place the tactic no longer has, or uses otherwise, is not claimed: his training is judged by the position.
    @Test func aPlaceTheTacticDroppedIsNotNamedOnHisRow() throws {
        let t = try TestModel(), model = try squad(t)
        let (player, _) = try learner(model)
        for (position, slot) in [(Position.wingBackLeft, SlotID.WB_L), (.defenderLeft, .ST_C)] {
            model.changeTraining {
                $0.accepted = [Retraining(player: player, position: position, acceptedOn: model.settings.currentDate,
                                          chosenSlot: slot)]
            }
            guard case .underWay(let rows) = model.trainingParts[1] else { Issue.record("no rows under way"); return }
            #expect(rows.first?.positionText == AdvisorText.learning(position))
        }
    }
}
