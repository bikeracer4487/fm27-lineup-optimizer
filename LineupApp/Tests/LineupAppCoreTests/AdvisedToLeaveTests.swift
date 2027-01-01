import Foundation
import Testing
@testable import LineupEngine
@testable import LineupAppCore

/// The plan gives no development favour to a player Player Removal advises to move on, worked out from the inputs the
/// advice uses. Each test uses the sample with young players, whose plan favours some of them.
@MainActor @Suite struct AdvisedToLeaveTests {
    private func sample() throws -> AppModel { try SampleData.modelWithYoungPlayers(repositoryRoot: Captures.repositoryRoot) }

    /// Every pick of every planned fixture, in fixture order.
    private func picks(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) -> [Pick] {
        guard case .ready(let plans) = model.planState else {
            Issue.record("expected a ready plan, got \(model.planState)", sourceLocation: sourceLocation)
            return []
        }
        return plans.flatMap { plan -> [Pick] in
            if case .planned(let lineup, _) = plan.body { lineup.picks } else { [] }
        }
    }

    private func isFavoured(_ pick: Pick) -> Bool {
        pick.adjustments.contains { $0.kind == .development || $0.kind == .successor }
    }

    private func report(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) -> AdvisorsReport? {
        guard case .ready(let report) = model.adviceState else {
            Issue.record("expected ready advice, got \(model.adviceState)", sourceLocation: sourceLocation)
            return nil
        }
        return report
    }

    /// Changes the player in every squad held, as an import of the changed squads would, and replans.
    private func edit(_ model: AppModel, _ player: PlayerID, _ change: (inout Player) -> Void) {
        for squad in Squad.allCases {
            guard var players = model.squad.book.current[squad] else { continue }
            for index in players.indices where players[index].id == player { change(&players[index]) }
            _ = model.squad.book.apply(ImportResult(grid: "test", players: players, warnings: [],
                                                    money: model.squad.book.money ?? .weeklyPounds), to: squad)
        }
        model.replan()
    }

    @Test func theSetHandedToThePlannerIsTheAdvicesOwn() throws {
        let model = try sample()
        let advice = try #require(report(model))
        #expect(!advice.removal.advisedToLeave.isEmpty)
        #expect(model.advisedToLeaveForPlan == advice.removal.advisedToLeave)
        for pick in picks(model) where advice.removal.advisedToLeave.contains(pick.player) {
            #expect(!isFavoured(pick), "\(pick.name)")
        }
    }

    @Test func aYoungPlayerTheAdviceSendsAwayIsPlannedWithoutHisFavour() throws {
        let model = try sample()
        let favoured = try #require(picks(model).first(where: isFavoured))
        let young = favoured.player
        #expect(report(model)?.removal.advisedToLeave.contains(young) == false)
        // No contract, Injury Proneness 20, Controversy 20, Temperament 1 (Important Matches 1 and Consistency 1 are
        // cautions, no points): that is 25 with the first eleven's -40, too few to be advised to go, as he meets the
        // first eleven's standard and his lack of a contract counts nothing against him. Every other player's attributes
        // are raised by 4, which raises the standard he is measured by and nothing the plan reads about him: he stays
        // favoured and kept, then, with his faults, no longer meets it, his lack of a contract counts 50 (and he is in
        // the second eleven, -20), and Player Removal advises him to go.
        for squad in Squad.allCases {
            guard var players = model.squad.book.current[squad] else { continue }
            for index in players.indices where players[index].id != young {
                for (attribute, value) in players[index].attributes { players[index].attributes[attribute] = min(value + 4, 20) }
            }
            // Out of his last year, so that under the raised standard he is not sold before his contract runs out (16
            // December 2026) ahead of the step this test is about.
            for index in players.indices where players[index].id == young {
                players[index].monthsLeft = 24
                players[index].contractEnds = players[index].contractEnds?.adding(months: 24)
            }
            _ = model.squad.book.apply(ImportResult(grid: "test", players: players, warnings: [],
                                                    money: model.squad.book.money ?? .weeklyPounds), to: squad)
        }
        model.replan()
        // He is still favoured, and kept, with the squad raised.
        try #require(picks(model).contains { $0.player == young && isFavoured($0) })
        #expect(report(model)?.removal.advisedToLeave.contains(young) == false)
        edit(model, young) { player in
            player.monthsLeft = 0
            player.attributes[.injuryProneness] = 20
            player.attributes[.controversy] = 20
            player.attributes[.importantMatches] = 1
            player.attributes[.temperament] = 1
            player.attributes[.consistency] = 1
        }
        let advice = try #require(report(model)?.removal.advice.first { $0.player == young })
        #expect(advice.worth?.meetsStandard == false)
        #expect(advice.reasons.contains(RemovalReason(text: "No contract: 0 months left", points: 50)))
        #expect(!advice.reasons.contains { $0.text.contains("offer him one") })
        #expect(advice.level == .high || advice.level == .critical)
        #expect(report(model)?.removal.advisedToLeave.contains(young) == true)
        #expect(model.advisedToLeaveForPlan.contains(young))
        #expect(!picks(model).contains { $0.player == young && isFavoured($0) })
    }

    @Test func whenTheAdviceCannotBeWorkedOutThePlanIsMadeWithNobodyLeftOut() throws {
        let model = try sample()
        // Nobody retraining: that favour reads the squad plan, which stops with the advice (the test below).
        model.changeTraining { $0.accepted = [] }
        let before = picks(model)
        let favoured = try #require(before.first(where: isFavoured))
        // A player with no Controversy: Player Removal cannot read him, and the planner does not need it.
        let other = try #require(model.squad.book.allPlayers.first { $0.id != favoured.player && $0.squad == .firstTeam })
        edit(model, other.id) { $0.attributes[.controversy] = nil }
        guard case .failed = model.adviceState else {
            Issue.record("expected the advice to stop, got \(model.adviceState)")
            return
        }
        #expect(model.advisedToLeaveForPlan.isEmpty)
        // The plan is made, the same as before, the favoured young player still favoured.
        // The plan is made with the same players at the same slots, the favoured young player still favoured. The squad
        // plan's first eleven a season on stops with the advice (31 December 2026), so a player favoured for his place
        // in it falls back to the young player's favour; every other pick is as it was.
        let forThePlan = "In your first eleven a season on"
        let after = picks(model)
        #expect(after.map(\.player) == before.map(\.player) && after.map(\.slot) == before.map(\.slot))
        #expect(before.contains { pick in pick.adjustments.contains { $0.reason.hasPrefix(forThePlan) } })
        #expect(!after.contains { pick in pick.adjustments.contains { $0.reason.hasPrefix(forThePlan) } })
        for (was, now) in zip(before, after) where !was.adjustments.contains(where: { $0.reason.hasPrefix(forThePlan) }) {
            #expect(now == was)
        }
        #expect(after.contains { $0.player == favoured.player && isFavoured($0) })
    }

    /// Every retraining is favoured in full in a medium fixture while no squad plan can be worked out (25 December 2026).
    @Test func whenTheAdviceCannotBeWorkedOutEveryRetrainingIsFavouredInFull() throws {
        let model = try sample()
        func factors() -> Set<Double> {
            var found: Set<Double> = []
            for plan in model.fixturePlans where plan.fixture.importance == .medium {
                for (_, slots) in plan.selection?.slotAdjustments ?? [:] {
                    for adjustment in slots.values.joined() where adjustment.kind == .retraining { found.insert(adjustment.factor) }
                }
            }
            return found
        }
        // Turned down at every place, those retraining are out of the plan's first eleven at what they learn.
        let slots = try #require(model.primaryTactic).tactic.assignments(catalog: model.catalog).map(\.slot)
        model.changeTraining { state in
            for retraining in state.accepted {
                for slot in slots { state.planTurnedDown.insert(SquadPlanChoice(player: retraining.player, slot: slot)) }
            }
        }
        try #require(!model.retrainingForPlan.isEmpty && model.planFirstEleven != nil)
        #expect(factors().contains(1.04))
        let other = try #require(model.squad.book.allPlayers.first { $0.squad == .firstTeam })
        edit(model, other.id) { $0.attributes[.controversy] = nil }
        guard case .failed = model.adviceState else {
            Issue.record("expected the advice to stop, got \(model.adviceState)")
            return
        }
        #expect(model.planFirstEleven == nil)
        #expect(factors() == [1.08])
    }

    @Test func withDevelopmentAtZeroWhoIsAdvisedToLeaveIsNotWorkedOut() throws {
        let model = try sample()
        var count = model.timesAdvisedToLeaveWorkedOut
        model.replan()
        #expect(model.timesAdvisedToLeaveWorkedOut == count + 1)
        var settings = model.settings
        settings.plan.development = 0
        model.update(settings)
        count = model.timesAdvisedToLeaveWorkedOut
        model.replan()
        #expect(model.timesAdvisedToLeaveWorkedOut == count)
        #expect(model.advisedToLeaveForPlan.isEmpty)
        #expect(!picks(model).contains(where: isFavoured))
    }

    // MARK: The advice uses what the plan worked out (19 December 2026)

    /// The advice as the engine gives it with nothing handed in, from the model's state now.
    private func fresh(_ model: AppModel) throws -> AdvisorsReport {
        try Advisors.report(try #require(model.advisorsRequest()), money: model.squad.book.moneyStyle,
                            catalog: model.catalog, profile: model.profile, parameters: model.planParameters)
    }

    @Test func theAdviceUsesThePlansElevensAndRemoval() throws {
        let model = try sample()
        model.replan()
        let used = model.timesAdviceUsedThePlansRemoval
        let advice = try #require(report(model))
        #expect(model.timesAdviceUsedThePlansRemoval == used + 1)
        #expect(advice == (try fresh(model)))
    }

    /// A change made without replanning, as the tests make one: the plan's work is for the state it planned, so the
    /// advice works everything out from the state as it is.
    @Test func aChangeThePlanDidNotSeeIsJudgedAfresh() throws {
        let model = try sample()
        model.replan()
        let player = try #require(model.squad.book.allPlayers.first { $0.squad == .firstTeam })
        model.marks[player.id] = .toSell
        let used = model.timesAdviceUsedThePlansRemoval
        let advice = try #require(report(model))
        #expect(model.timesAdviceUsedThePlansRemoval == used)
        #expect(advice.sold == [player.id])
        #expect(advice == (try fresh(model)))
    }

    @Test func aChangedConditionFloorIsJudgedAfresh() throws {
        let model = try sample()
        model.replan()
        model.settings.conditionFloor = 0.91
        let used = model.timesAdviceUsedThePlansRemoval
        let advice = try #require(report(model))
        #expect(model.timesAdviceUsedThePlansRemoval == used)
        #expect(advice == (try fresh(model)))
    }

    @Test func withDevelopmentAtZeroTheAdviceWorksEverythingOut() throws {
        let model = try sample()
        var settings = model.settings
        settings.plan.development = 0
        model.update(settings)
        let used = model.timesAdviceUsedThePlansRemoval
        let advice = try #require(report(model))
        #expect(model.timesAdviceUsedThePlansRemoval == used)
        #expect(advice == (try fresh(model)))
    }
}
