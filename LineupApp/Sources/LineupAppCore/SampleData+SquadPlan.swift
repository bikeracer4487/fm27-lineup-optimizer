import Foundation
import LineupEngine

extension SampleData {
    /// The sample with every part of the Squad plan tab to show: of the steps its plan for two seasons on has to start,
    /// the first is started, so it is under way; the last is turned down; and the player of the second goes out on
    /// loan in the sample's copy of the squads, so his step is for when he is back. The sample's own retraining is
    /// stopped first, so the steps are the plan's alone.
    @MainActor public static func modelWithSquadPlan(repositoryRoot: URL) throws -> AppModel {
        let model = try modelBeforeRetraining(repositoryRoot: repositoryRoot)
        guard case .ready(let plan) = model.squadPlan(seasons: 2) else {
            throw SampleDataError(description: "The sample has no squad plan.")
        }
        let toStart = plan.steps.filter { $0.kind == .startNow && !$0.tiesRetraining && $0.replaces == nil }
        guard toStart.count >= 4 else {
            throw SampleDataError(description: "The sample's squad plan has \(toStart.count) steps to start, not 4 or more.")
        }
        model.startPlanStep(toStart[0].choice, seasons: 2)
        model.turnDownPlanStep(toStart[toStart.count - 1].choice, seasons: 2)
        let away = toStart[1].choice.player
        edit(model) { player in
            if player.id == away { player.loanedTo = "Wallingford" }
        }
        guard case .ready(let after) = model.squadPlan(seasons: 2),
              Set(after.steps.map(\.kind)) == [.startNow, .underWay, .whenBack], !after.leftOut.isEmpty,
              !model.training.planTurnedDown.isEmpty else {
            throw SampleDataError(description: "The sample's squad plan does not show every part.")
        }
        return model
    }
}
