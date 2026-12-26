import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The training targets as the app keeps them: saved at an import, held within the margin, and read by the Individual
/// and loan tabs.
@MainActor @Suite struct TrainingTargetsKeptTests {
    /// The tactic first, so that the squads' imports have one to save targets for.
    private func model(_ t: TestModel) throws -> AppModel {
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        t.model.addTactic(named: "4-2-3-1")
        try t.importFirstTeam()
        try t.importU21()
        return t.model
    }

    private func advice(_ model: AppModel) throws -> [IndividualTrainingAdvice] {
        guard case .ready(let report) = model.individualTraining else { throw CancellationError() }
        return report.advice
    }

    @Test func aFileFromBeforeTheTargetsOpensWithNoneAndOneWithThemRoundTrips() throws {
        let state = TrainingState(targets: [PlayerID(key: "a"): KeptTrainingTarget(slot: .M_CL, position: .midfielderCentral)])
        let saved = try JSONEncoder().encode(state)
        #expect(try JSONDecoder().decode(TrainingState.self, from: saved) == state)
        var fields = try #require(try JSONSerialization.jsonObject(with: saved) as? [String: Any])
        #expect(fields["targets"] != nil)
        fields["targets"] = nil
        #expect(try JSONDecoder().decode(TrainingState.self, from: JSONSerialization.data(withJSONObject: fields)).targets.isEmpty)
    }

    @Test func anImportSavesEveryPlayersTargetAndTheU21sAreTrainedThere() throws {
        let t = try TestModel()
        let model = try model(t)
        #expect(Set(model.training.targets.keys) == Set(model.squad.book.allPlayers.map(\.id)))
        #expect(t.reopened().training.targets == model.training.targets)
        let young = try advice(model).filter { $0.squad == .u21 }
        #expect(!young.isEmpty && young.allSatisfy { $0.basis == .potential && $0.slot == model.training.targets[$0.player]?.slot })
        #expect(try advice(model).filter { $0.squad == .firstTeam }.allSatisfy { $0.basis != .potential })
    }

    /// A target saved at a place only a little worse holds; one far worse moves at the next import.
    @Test func aKeptTargetHoldsWithinTheMarginAndIsSavedAgainAtAnImport() throws {
        let t = try TestModel()
        let model = try model(t)
        let tactic = try #require(model.primaryTactic).tactic
        let report = try TrainingTargets.report(tactic: tactic, players: model.squad.book.allPlayers, ownClub: "Oxford City",
                                                kept: [:], catalog: model.catalog, profile: model.profile, parameters: .fm27)
        let slots = try tactic.assignments(catalog: model.catalog)
        var near: (PlayerID, KeptTrainingTarget)?, far: (PlayerID, KeptTrainingTarget)?
        for player in model.squad.book.allPlayers {
            let best = try #require(report.targets[player.id])
            for slot in slots {
                guard slot.ipPosition != best.ipPosition, let margin = report.margins[player.id]?[slot.slot] else { continue }
                let kept = (player.id, KeptTrainingTarget(slot: slot.slot, position: slot.ipPosition))
                let behind = best.aboveAverage - margin
                if behind > 0.01, behind < 0.9, near == nil, far?.0 != player.id { near = kept }
                if behind > 2, far == nil, near?.0 != player.id { far = kept }
            }
        }
        let held = try #require(near), moved = try #require(far)
        model.changeTraining { $0.targets[held.0] = held.1; $0.targets[moved.0] = moved.1 }
        try t.importU21()
        #expect(model.training.targets[held.0] == held.1)
        #expect(model.training.targets[moved.0] == report.targets[moved.0]?.kept)
    }

    @Test func onlyAnImportSavesTargetsAndAPlayerBetweenSquadsKeepsHis() throws {
        let t = try TestModel()
        let model = try model(t)
        let gone = PlayerID(key: "gone")
        model.changeTraining { $0.targets[gone] = KeptTrainingTarget(slot: .GK, position: .goalkeeper) }
        let before = model.training.targets
        model.addTactic(named: "Another")
        var settings = model.settings
        settings.primaryTacticID = model.tactics.last?.id
        model.update(settings)
        _ = model.individualTraining; _ = model.loanAsks
        #expect(model.training.targets == before)
        // No primary tactic: an import leaves them as they are.
        settings.primaryTacticID = nil
        model.update(settings)
        try t.importU21()
        #expect(model.training.targets == before)
        settings.primaryTacticID = model.tactics.first?.id
        model.update(settings)
        try t.importU21()
        // One paste of several: he may only have moved to a squad not pasted yet.
        #expect(model.training.targets[gone] == before[gone] && model.training.targets.count == before.count)
    }

    @Test func theLoanCandidatesPlayersSayWhatToAskFor() throws {
        let model = try SampleData.modelWithLoanCandidates(.bids, repositoryRoot: Captures.repositoryRoot)
        let players = LoanCandidatesPresentation.sheet(model: model).players
        #expect(players.contains { !$0.ask.isEmpty })
        for (shown, held) in zip(players, model.loanCandidatesReport?.players ?? []) {
            #expect(shown.ask == (held.player.flatMap { model.loanAsks[$0.id] }.map(AdvisorText.loanAskLines) ?? []))
        }
    }
}
