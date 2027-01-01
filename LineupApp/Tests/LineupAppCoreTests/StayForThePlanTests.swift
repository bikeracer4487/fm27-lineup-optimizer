import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The advice keeps the squad plan's first eleven one season on at home, and the match plan favours it
/// (docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md).
@MainActor @Suite struct StayForThePlanTests {
    private func advice(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) throws -> AdvisorsReport {
        guard case .ready(let report) = model.adviceState else {
            Issue.record("expected the advice, got \(model.adviceState)", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return report
    }

    /// The first eleven the Squad plan tab shows one season on, each player with his slot.
    private func tabsFirstEleven(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) throws -> [PlayerID: SlotID] {
        guard case .ready(let plan) = model.squadPlan(seasons: 1) else {
            Issue.record("expected the plan", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return Dictionary(plan.first.map { ($0.player, $0.slot) }, uniquingKeysWith: { first, _ in first })
    }

    private func inThePlan(_ report: AdvisorsReport) -> [PlayerID: SlotID] {
        var found: [PlayerID: SlotID] = [:]
        for row in report.removal.loanOut.betterStaying {
            if case .inThePlan(let slot)? = row.stayReason { found[row.player] = slot }
        }
        return found
    }

    @Test func theAdvicesElevenIsTheTabsAndNobodyInItIsLoanedOut() throws {
        let root = Captures.repositoryRoot
        for model in [try SampleData.model(repositoryRoot: root), try SampleData.modelWithSquadPlan(repositoryRoot: root),
                      try SampleData.modelWithYoungPlayers(repositoryRoot: root),
                      try SampleData.modelWithContracts(repositoryRoot: root)] {
            let report = try advice(model)
            let planned = report.removal.plannedNextSeason
            #expect(planned.count == 11)
            #expect(planned == (try tabsFirstEleven(model)))
            #expect(!report.removal.loanOut.loanOut.contains { planned[$0.player] != nil })
            for (player, slot) in inThePlan(report) { #expect(planned[player] == slot) }
        }
    }

    @Test func theSampleKeepsAPlayerAtHomeForThePlan() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let report = try advice(model)
        let kept = inThePlan(report)
        let clark = try #require(model.squad.book.allPlayers.first { $0.name == "Ewan Clark" })
        #expect(kept == [clark.id: .AM_L])
        let his = try #require(report.removal.advice.first { $0.player == clark.id })
        #expect(his.action == .develop && his.keepReason == .inThePlan)
        // The Loans tab says why, in the engine's words.
        let row = try #require(model.loansSheet(report).sections.flatMap(\.rows).first { $0.player == clark.id })
        #expect(row.lines.first == "In your first eleven a season on at left attacking midfield (Squad plan): keep him and play him.")
    }

    @Test func turningHisPlaceDownMovesTheAdviceAtOnce() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let before = try advice(model)
        let clark = try #require(model.squad.book.allPlayers.first { $0.name == "Ewan Clark" })
        try #require(inThePlan(before)[clark.id] == .AM_L)
        let advised = model.timesAdvised, planned = model.timesPlanned

        model.turnDownPlanStep(SquadPlanChoice(player: clark.id, slot: .AM_L), seasons: 1)
        let after = try advice(model)
        #expect(model.timesAdvised == advised + 1)
        #expect(model.timesPlanned == planned + 1)
        #expect(after.removal.plannedNextSeason == (try tabsFirstEleven(model)))
        #expect(after.removal.plannedNextSeason[clark.id] != .AM_L)
        #expect(inThePlan(after)[clark.id] == after.removal.plannedNextSeason[clark.id])

        // Allowed again, he is back (the sample's clock moves a second a reading, past the half second between actions).
        model.allowPlanStepAgain(SquadPlanChoice(player: clark.id, slot: .AM_L))
        #expect(model.training.planTurnedDown.isEmpty)
        #expect(inThePlan(try advice(model))[clark.id] == .AM_L)
    }

    /// The review's finding of 1 January 2027: who is in his last year moves with today's date, and so who the plan's
    /// eleven leaves out; the advice reads that eleven, so a change of date alone has it worked out again.
    @Test func aChangeOfTodayWorksTheAdviceOutAgain() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        _ = try advice(model)
        let advised = model.timesAdvised
        model.moveToday(by: 200)
        let after = try advice(model)
        #expect(model.timesAdvised == advised + 1)
        #expect(after.removal.plannedNextSeason == (try tabsFirstEleven(model)))
        #expect(model.planRemoval.map { $0.part.removal.plannedNextSeason == after.removal.plannedNextSeason } ?? true)
    }

    /// A day that moves nobody in or out of the plan's eleven or of those advised to leave plans nothing again: the
    /// fixtures read only those two things of Player Removal, and the day's buttons are pressed often.
    @Test func aDayThatMovesNothingPlansNothingAgain() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let before = try advice(model)
        let advised = model.timesAdvised, planned = model.timesPlanned, used = model.timesAdviceUsedThePlansRemoval
        model.moveToday(by: 1)
        let after = try advice(model)
        try #require(after.removal.plannedNextSeason == before.removal.plannedNextSeason
                     && after.removal.advisedToLeave == before.removal.advisedToLeave)
        #expect(model.timesPlanned == planned)
        // The advice is made for the new day, from Player Removal as it was worked out for it once.
        #expect(model.timesAdvised == advised + 1 && model.timesAdviceUsedThePlansRemoval == used + 1)
        #expect(model.planRemoval?.request == model.advisorsRequest())
    }

    /// With no fixture saved nothing is planned, so nothing plans again: the advice alone is worked out again.
    @Test func turningHisPlaceDownMovesTheAdviceWithNothingToPlan() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        for fixture in model.fixtures { model.deleteFixture(fixture.id) }
        guard case .needsFixtures = model.planState else { Issue.record("expected no plan, got \(model.planState)"); return }
        let before = try advice(model)
        let clark = try #require(model.squad.book.allPlayers.first { $0.name == "Ewan Clark" })
        try #require(inThePlan(before)[clark.id] == .AM_L)
        let advised = model.timesAdvised, planned = model.timesPlanned

        model.turnDownPlanStep(SquadPlanChoice(player: clark.id, slot: .AM_L), seasons: 1)
        let after = try advice(model)
        #expect(model.timesAdvised == advised + 1 && model.timesPlanned == planned)
        #expect(after.removal.plannedNextSeason == (try tabsFirstEleven(model)))
        #expect(after.removal.plannedNextSeason[clark.id] != .AM_L)
        #expect(inThePlan(after)[clark.id] == after.removal.plannedNextSeason[clark.id])
    }

    @Test func theMatchPlanIsHandedTheSameEleven() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let report = try advice(model)
        #expect(model.planRemoval?.part.removal.plannedNextSeason == report.removal.plannedNextSeason)
        // The advice was made from the plan's Player Removal, not worked out a second time.
        #expect(model.timesAdviceUsedThePlansRemoval >= 1)
    }
}
