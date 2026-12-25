import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Squad plan tab: its sheet, the horizon, Start, Not him and Allow again (20 December 2026).
@MainActor @Suite struct SquadPlanSheetTests {
    private func squad(_ t: TestModel) throws -> AppModel {
        try t.importFirstTeam()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        t.model.addTactic(named: "4-2-3-1")
        return t.model
    }

    private func report(_ model: AppModel, seasons: Int = 2) throws -> SquadPlanReport {
        guard case .ready(let report) = model.squadPlan(seasons: seasons) else { throw CancellationError() }
        return report
    }

    private func content(_ model: AppModel, seasons: Int = 2) throws -> SquadPlanContent {
        guard case .ready(let content) = model.squadPlanSheet(seasons: seasons) else { throw CancellationError() }
        return content
    }

    private func later(_ t: TestModel) { t.input.uptime += AppModel.trainingActionInterval * 2 }

    /// A step to start now that neither ties nor replaces a retraining.
    private func plainStep(_ model: AppModel) throws -> SquadPlanStep {
        try #require(try report(model).steps.first { $0.kind == .startNow && !$0.tiesRetraining && $0.replaces == nil })
    }

    private func cards(_ content: SquadPlanContent, _ kind: SquadPlanStepKind) -> [SquadPlanCard] {
        content.parts.compactMap { part in
            if case .steps(let found, let cards) = part, found == kind { return cards }
            return nil
        }.flatMap { $0 }
    }

    // MARK: The sheet

    @Test func thereIsNoPlanBeforeTheAdviceIsReady() throws {
        let model = try TestModel().model
        guard case .notReady = model.squadPlan(seasons: 2), case .notReady = model.squadPlanSheet(seasons: 2) else {
            Issue.record("expected not ready")
            return
        }
    }

    @Test func theSheetOpensOnTwoSeasonsWithTheEnginesWords() throws {
        let model = try squad(try TestModel())
        let content = try content(model), report = try report(model)
        #expect(report.seasons == 2 && content.seasons == 2 && Navigation().squadPlanSeasons == 2)
        #expect(content.horizons.map(\.seasons) == [1, 2])
        #expect(content.horizons.map(\.title) == ["In one season", "In two seasons"])
        #expect(content.intro == AdvisorText.squadPlanIntro(seasons: 2))
        #expect(content.notes == report.notes && !content.notes.isEmpty)
    }

    @Test func thePartsAreInOrderAndAnEmptyOneIsAbsent() throws {
        let model = try squad(try TestModel())
        let content = try content(model), report = try report(model)
        // The captured squad has steps to start, nobody under way, nobody out on loan to plan, and players left out.
        #expect(report.steps.contains { $0.kind == .startNow } && !report.steps.contains { $0.kind == .underWay })
        #expect(content.parts.map(\.heading) == ["Start now", "The elevens in two seasons", "No longer in the elevens"])
        #expect(content.emptyText == nil)
    }

    @Test func aCardShowsTheEnginesLinesAndItsButtons() throws {
        let model = try squad(try TestModel())
        let content = try content(model), report = try report(model)
        let steps = report.steps.filter { $0.kind == .startNow }
        let shown = cards(content, .startNow)
        #expect(shown.map(\.choice) == steps.map(\.choice))
        let card = try #require(shown.first), step = try #require(steps.first)
        #expect(card.title == "\(step.name), \(step.age)")
        #expect(card.lines == AdvisorText.squadPlanStepLines(step, seasons: 2))
        #expect(card.cautions == step.cautions)
        #expect(shown.allSatisfy { $0.canStart && $0.canTurnDown })
        #expect(card.spokenText.hasPrefix(card.title + ", " + card.lines[0]))
    }

    @Test func theElevensTableHasARowASlotAndADashWhereNobodyIs() throws {
        let model = try squad(try TestModel())
        let content = try content(model), report = try report(model)
        let table = try #require(content.parts.compactMap { part -> SquadPlanTable? in
            if case .elevens(let table) = part { return table }
            return nil
        }.first)
        #expect(table.rows.count == 11)
        #expect(table.rows.map(\.place) == ["GK", "D L", "D CL", "D CR", "D R", "DM L", "DM R", "AM L", "AM C", "AM R", "ST"])
        let place = try #require(report.first.first), cell = try #require(table.rows[0].first)
        #expect(cell.name == place.name && cell.ageText == "\(place.ageThen)")
        #expect(cell.ratingText == String(format: "%.0f", place.ratingThen))
        #expect(cell.learns == place.learns && cell.isOnLoan == place.isOnLoan)
        // Review focus 1: the captured squad cannot fill the second eleven.
        #expect(report.second.count < 11)
        #expect(table.rows.filter { $0.second == nil }.count == 11 - report.second.count)
        #expect(table.rows.allSatisfy { $0.first != nil })
        #expect(table.legend == ["↑ has to learn the place", "● out on loan today"])
        let spoken = table.rows[0].spokenText
        #expect(spoken.hasPrefix("goalkeeper, First eleven: \(place.name), age \(place.ageThen), rating "))
        let empty = try #require(table.rows.first { $0.second == nil })
        #expect(empty.spokenText.hasSuffix("Second eleven: nobody"))
    }

    @Test func thoseLeftOutAreSaidInTheEnginesWords() throws {
        let model = try squad(try TestModel())
        let content = try content(model), report = try report(model)
        let lines = content.parts.compactMap { part -> [String]? in
            if case .leftOut(let lines) = part { return lines }
            return nil
        }.first
        #expect(lines == report.leftOut.map { AdvisorText.squadPlanLeftOut($0, seasons: 2) })
    }

    // MARK: The horizon

    @Test func eachHorizonIsWorkedOutOnceUntilSomethingChanges() throws {
        let t = try TestModel(), model = try squad(t)
        let before = model.timesSquadPlanWorkedOut
        _ = try report(model); _ = try content(model)
        #expect(model.timesSquadPlanWorkedOut == before + 1)
        #expect(try report(model, seasons: 1).seasons == 1 && content(model, seasons: 1).seasons == 1)
        #expect(try content(model, seasons: 1).parts.map(\.heading).contains("The elevens in one season"))
        #expect(model.timesSquadPlanWorkedOut == before + 2)
        #expect(try report(model).seasons == 2)
        #expect(model.timesSquadPlanWorkedOut == before + 2)
        // A change works it out again.
        let step = try plainStep(model)
        later(t)
        model.turnDownPlanStep(step.choice, seasons: 2)
        _ = try report(model)
        #expect(model.timesSquadPlanWorkedOut == before + 3)
    }

    @Test func theSwitchKeepsToTheHorizonsThePlanOffers() {
        let navigation = Navigation()
        navigation.showSquadPlan(seasons: 1)
        #expect(navigation.squadPlanSeasons == 1)
        navigation.showSquadPlan(seasons: 3)
        #expect(navigation.squadPlanSeasons == 1)
        navigation.showSquadPlan(seasons: 2)
        #expect(navigation.squadPlanSeasons == 2)
    }

    // MARK: Start

    @Test func startBeginsTheRetrainingTiedToThePlace() throws {
        let t = try TestModel(), model = try squad(t)
        let step = try plainStep(model)
        later(t)
        model.startPlanStep(step.choice, seasons: 2)
        #expect(model.training.accepted == [Retraining(player: step.choice.player, position: step.position,
                                                       acceptedOn: model.settings.currentDate, chosenSlot: step.choice.slot)])
        #expect(model.notices.last?.text == AdvisorText.squadPlanStarted(name: step.name, slot: step.choice.slot))
        // He is then under way at the place, and his card has no button.
        let after = try #require(try report(model).steps.first { $0.choice.player == step.choice.player })
        #expect(after.kind == .underWay && after.choice == step.choice)
        let card = try #require(cards(try content(model), .underWay).first { $0.choice == step.choice })
        #expect(!card.canStart && !card.canTurnDown)
        #expect(try content(model).parts.map(\.heading).contains("Under way"))
        // The Individual tab judges him there, and Being retrained does not tell him to stop for adding nothing.
        #expect(model.retrainingReview.first { $0.choice.player == step.choice.player }?.verdict != .nothingToGain)
    }

    /// Review focus 5.
    @Test func aSecondPressWithinHalfASecondDoesNothing() throws {
        let t = try TestModel(), model = try squad(t)
        let steps = try report(model).steps.filter { $0.kind == .startNow }
        #expect(steps.count >= 2)
        later(t)
        t.input.tick = 0   // the clock holds, so the presses that follow arrive within the interval
        model.startPlanStep(steps[0].choice, seasons: 2)
        model.startPlanStep(steps[1].choice, seasons: 2)
        model.turnDownPlanStep(steps[1].choice, seasons: 2)
        #expect(model.training.accepted.map(\.player) == [steps[0].choice.player])
        #expect(model.training.planTurnedDown.isEmpty)
    }

    @Test func startTiesARetrainingOfTheSamePositionAndKeepsItsDate() throws {
        let t = try TestModel(), model = try squad(t)
        let step = try plainStep(model)
        later(t)
        model.accept(RetrainingChoice(player: step.choice.player, position: step.position))
        let before = try #require(model.training.accepted.first)
        #expect(before.chosenSlot == nil)
        var settings = model.settings
        settings.currentDate = settings.currentDate.adding(days: 7)
        model.update(settings)
        let tied = try #require(try report(model).steps.first { $0.choice.player == step.choice.player })
        #expect(tied.kind == .startNow && tied.tiesRetraining && tied.position == step.position)
        later(t)
        model.startPlanStep(tied.choice, seasons: 2)
        let after = try #require(model.training.accepted.first)
        #expect(model.training.accepted.count == 1 && after.chosenSlot == tied.choice.slot)
        #expect(after.acceptedOn == before.acceptedOn && after.position == before.position)
    }

    @Test func startEndsARetrainingOfAnotherPosition() throws {
        let t = try TestModel(), model = try squad(t)
        let step = try plainStep(model)
        let other = try #require(Position.allCases.first { $0 != step.position && $0 != .goalkeeper })
        later(t)
        model.accept(RetrainingChoice(player: step.choice.player, position: other))
        guard let again = try report(model).steps.first(where: { $0.choice.player == step.choice.player && $0.kind == .startNow }) else {
            return   // with the other position counted as learnt the plan no longer has a step for him to start
        }
        later(t)
        model.startPlanStep(again.choice, seasons: 2)
        #expect(model.training.accepted.map(\.position) == [again.position])
        #expect(model.training.accepted.first?.chosenSlot == again.choice.slot)
    }

    @Test func aStepThatIsNotToStartCannotBeStarted() throws {
        let t = try TestModel(), model = try squad(t)
        let step = try plainStep(model)
        later(t)
        model.startPlanStep(SquadPlanChoice(player: step.choice.player, slot: .M_C), seasons: 2)   // no such step
        #expect(model.training.accepted.isEmpty)
    }

    // MARK: Not him and Allow again

    @Test func notHimTakesTheStepOutAndAllowAgainBringsItBack() throws {
        let t = try TestModel(), model = try squad(t)
        let step = try plainStep(model)
        later(t)
        model.turnDownPlanStep(step.choice, seasons: 2)
        #expect(model.training.planTurnedDown == [step.choice])
        #expect(try !report(model).steps.contains { $0.choice == step.choice })
        let rows = try content(model).parts.compactMap { part -> [SquadPlanTurnedDownRow]? in
            if case .turnedDown(let rows) = part { return rows }
            return nil
        }.first
        #expect(rows?.map(\.choice) == [step.choice])
        #expect(rows?.first?.text == AdvisorText.squadPlanTurnedDown(name: step.name, slot: step.choice.slot))
        #expect(try content(model).parts.last?.heading == "Turned down")
        // Kept across a relaunch, with his name.
        let reopened = t.reopened()
        #expect(reopened.training.planTurnedDown == [step.choice])
        #expect(reopened.training.names[step.choice.player] == step.name)
        later(t)
        model.allowPlanStepAgain(step.choice)
        #expect(model.training.planTurnedDown.isEmpty)
        #expect(try report(model).steps.contains { $0.choice == step.choice })
        #expect(t.reopened().training.planTurnedDown.isEmpty)
    }

    /// The final review: a card that rests on a retraining already under way must go when it is turned down.
    @Test func notHimTakesOutACardThatRestsOnARetrainingUnderWay() throws {
        let t = try TestModel(), model = try squad(t)
        let step = try plainStep(model)
        later(t)
        model.accept(RetrainingChoice(player: step.choice.player, position: step.position))
        let tied = try #require(try report(model).steps.first { $0.choice.player == step.choice.player })
        #expect(tied.kind == .startNow && tied.tiesRetraining)
        later(t)
        model.turnDownPlanStep(tied.choice, seasons: 2)
        #expect(model.training.planTurnedDown == [tied.choice])
        #expect(try !report(model).steps.contains { $0.choice == tied.choice })
        // The retraining itself is left alone.
        #expect(model.training.accepted.count == 1)
    }

    @Test func aStepUnderWayCannotBeTurnedDown() throws {
        let t = try TestModel(), model = try squad(t)
        let step = try plainStep(model)
        later(t)
        model.startPlanStep(step.choice, seasons: 2)
        later(t)
        model.turnDownPlanStep(step.choice, seasons: 2)
        #expect(model.training.planTurnedDown.isEmpty && model.training.accepted.count == 1)
    }

    /// Review focus 3.
    @Test func aTurnedDownPlaceTheTacticLacksIsKeptAndRaisesNothing() throws {
        let t = try TestModel(), model = try squad(t)
        let before = try report(model)
        let player = try #require(before.first.first).player
        let stray = SquadPlanChoice(player: player, slot: .M_C)
        model.changeTraining(replanning: false) { $0.planTurnedDown.insert(stray) }
        model.squadPlanChanged()
        #expect(try report(model) == before)
        #expect(model.training.planTurnedDown == [stray])
        #expect(t.reopened().training.planTurnedDown == [stray])
    }

    // MARK: Match Selection's favour for retraining (25 December 2026)

    /// The captured squad with one medium fixture, the step of a first-eleven player started, and the reason he is
    /// given at the step's slot when the owner picks him there.
    private func favoured(_ t: TestModel) throws -> (model: AppModel, step: SquadPlanStep, reason: () -> String?) {
        let model = try squad(t)
        model.addFixture(date: try #require(model.planStartDay), opponent: "Fulham", importance: .medium)
        let fixture = try #require(model.fixtures.first)
        let step = try #require(try report(model).steps.first {
            $0.kind == .startNow && $0.eleven == .first && !$0.tiesRetraining && $0.replaces == nil
        })
        later(t)
        model.startPlanStep(step.choice, seasons: 2)
        let id = fixture.id
        return (model, step, {
            model.candidates(for: step.choice.slot, in: id).first { $0.player == step.choice.player }?
                .working.first { $0.hasPrefix("Retraining at") }
        })
    }

    @Test func aFirstElevenStepUnderWayIsFavouredInFullInAMediumFixture() throws {
        let t = try TestModel(), (model, step, reason) = try favoured(t)
        let positions = try #require(model.planFirstEleven?[step.choice.player])
        #expect(positions.contains(step.position))
        let line = try #require(reason())
        #expect(line.contains("where the squad plan has him in the first eleven") && line.hasSuffix("(×1.08)"))
    }

    @Test func aChangeToTheSquadPlanPlansTheFixturesAgainOnlyWhenItMovesTheFavour() throws {
        let t = try TestModel(), (model, step, reason) = try favoured(t)
        let planned = model.timesPlanned
        model.squadPlanChanged()
        #expect(model.timesPlanned == planned)
        // Barred from every place, he is in neither eleven to learn one, and is favoured less.
        let slots = try #require(model.primaryTactic).tactic.assignments(catalog: model.catalog).map(\.slot)
        model.changeTraining(replanning: false) { state in
            for slot in slots { state.planTurnedDown.insert(SquadPlanChoice(player: step.choice.player, slot: slot)) }
        }
        model.squadPlanChanged()
        #expect(model.timesPlanned == planned + 1)
        #expect(model.planFirstEleven?[step.choice.player]?.contains(step.position) != true)
        #expect(try #require(reason()).hasSuffix("(×1.04)"))
    }

    @Test func theFavourFollowsThePlanWithDevelopmentAtNothingAndIsNotWorkedOutWhereItIsNotRead() throws {
        let t = try TestModel(), (model, step, reason) = try favoured(t)
        var settings = model.settings
        settings.plan.development = 0
        model.update(settings)
        #expect(model.planRemoval == nil)
        #expect(model.planFirstEleven?[step.choice.player]?.contains(step.position) == true)
        #expect(try #require(reason()).hasSuffix("(×1.08)"))
        // No medium fixture, then nobody retraining.
        var fixture = model.fixtures[0]
        fixture.importance = .low
        model.update(fixture)
        #expect(model.planFirstEleven == nil)
        fixture.importance = .medium
        model.update(fixture)
        #expect(model.planFirstEleven != nil)
        later(t)
        model.stopRetraining(RetrainingChoice(player: step.choice.player, position: step.position))
        #expect(model.planFirstEleven == nil)
    }

    // MARK: What changes the plan

    @Test func aMarkToSellTakesAPlayerOutOfThePlan() throws {
        let t = try TestModel(), model = try squad(t)
        let placed = try #require(try report(model).first.first { !$0.isOnLoan })
        model.setMark(.toSell, for: placed.player)
        #expect(try !(report(model).first + report(model).second).contains { $0.player == placed.player })
    }

    @Test func aMarkToLoanOutLeavesHimInThePlan() throws {
        let t = try TestModel(), model = try squad(t)
        let before = try report(model)
        let placed = try #require(before.first.first { place in
            !place.isOnLoan && model.marks[place.player] == nil
        })
        model.setMark(.toLoanOut, for: placed.player)
        guard model.marks[placed.player] == .toLoanOut else { return }   // a youth contract bars the mark
        #expect(try (report(model).first + report(model).second).contains { $0.player == placed.player })
        _ = t
    }

    @Test func aPlayerNotBeingRenewedIsOutOfThePlanWhenNextRead() throws {
        let t = try TestModel(), model = try squad(t)
        let placed = try report(model).first + report(model).second
        guard let expiring = model.notBeingRenewed.first(where: { id in placed.contains { $0.player == id } }) else {
            // Nobody the plan places is in his last year and unrenewed: those who are must already be out of it.
            #expect(model.notBeingRenewed.allSatisfy { id in !placed.contains { $0.player == id } })
            return
        }
        Issue.record("\(expiring.key) is not being renewed and is in the plan")
        _ = t
    }

    @Test func aNewImportChangesThePlan() throws {
        let t = try TestModel(), model = try squad(t)
        let before = try report(model)
        let placed = try #require(before.first.first { $0.slot != .GK && !$0.isOnLoan })
        // He comes back from the game with every attribute at 1.
        for target in [Squad.firstTeam, .u21] {
            model.changePlayers(of: target) { players in
                for index in players.indices where players[index].id == placed.player {
                    for attribute in players[index].attributes.keys { players[index].attributes[attribute] = 1 }
                }
            }
        }
        #expect(try report(model) != before)
    }

    /// Review focus 4.
    @Test func aPlayerTheForecastCannotReadFailsThisTabOnly() throws {
        let t = try TestModel(), model = try squad(t)
        let old = try #require(model.squad.book.allPlayers.filter { $0.age >= 30 }.max { $0.age < $1.age })
        let target = try #require(Squad.allCases.first { model.squad.book.current[$0]?.contains { $0.id == old.id } == true })
        model.changePlayers(of: target) { players in
            for index in players.indices where players[index].id == old.id {
                players[index].attributes[.ambition] = nil
            }
        }
        guard case .ready = model.adviceState else { return }   // the advice itself needed it: nothing to tell apart
        #expect(model.squadPlan(seasons: 2) == .failed([ErrorDescriptions.describe(
            RatingError.missingAttribute(player: old.name, attribute: .ambition))]))
        guard case .failed(let lines) = model.squadPlanSheet(seasons: 2) else {
            Issue.record("expected the sheet to fail")
            return
        }
        #expect(lines.count == 1 && lines[0].contains(old.name))
        guard case .ready = model.retrainingOptions else {
            Issue.record("the Retraining tab should still show")
            return
        }
        _ = t
    }

    // MARK: The tab

    @Test func theTabStandsAfterRetrainingUnderTraining() {
        #expect(Area.training.tabs == [.retraining, .squadPlan, .record, .individual])
        #expect(AreaTab.squadPlan.title == "Squad plan" && TrainingView.squadPlan.title == "Squad plan")
        #expect(AreaTab.squadPlan.area == .training && AreaTab.squadPlan.screen == AreaTab.retraining.screen)
        let navigation = Navigation()
        navigation.show(.squadPlan)
        #expect(navigation.trainingView == .squadPlan && navigation.tab == .squadPlan)
        #expect(AppModel.title(.squadPlan, count: 3) == "Squad plan")
        #expect(AppModel.accessibilityLabel(.squadPlan, count: 3) == "Squad plan")
    }
}
