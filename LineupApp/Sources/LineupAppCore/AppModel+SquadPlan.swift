import Foundation
import LineupEngine

extension AppModel {
    /// The squad plan for the primary tactic, `seasons` seasons on: the elevens of the players who stay, each taken to
    /// his ability then, and what the players in them have to learn. From the advice's elevens and Player Removal's
    /// list, the marks to sell, who is not being renewed, the retrainings handed to the planner and the players and
    /// places turned down here. Worked out for a horizon when first read after a change, and kept until the next. A
    /// number of seasons the plan does not offer is read as the furthest it does.
    public func squadPlan(seasons: Int) -> SquadPlanState {
        let state = adviceState
        guard case .ready(let report) = state else { return .notReady(state) }
        _ = training.planTurnedDown   // observed: turning a step down changes the plan without a replan
        let seasons = SquadPlan.seasonsOffered.contains(seasons) ? seasons : SquadPlan.seasonsOffered.last!
        if let kept = adviceCache?.squadPlan[seasons] { return kept }
        timesSquadPlanWorkedOut += 1
        let plan: SquadPlanState
        if let primary = primaryTactic {
            do {
                let players = squad.book.allPlayers
                let going = SquadPlan.going(players: players, ownClub: ownClub, marks: marks,
                                            advisedToLeave: report.removal.advisedToLeave, notBeingRenewed: notBeingRenewed)
                plan = .ready(try SquadPlan.report(
                    tactic: primary.tactic, players: players, ownClub: ownClub, seasons: seasons, going: going,
                    elevens: report.elevens, accepted: retrainingForPlan, turnedDown: training.planTurnedDown,
                    paces: training.paces, growth: growthContext, catalog: catalog, profile: profile,
                    parameters: planParameters))
            } catch {
                plan = .failed([ErrorDescriptions.describe(error)])
            }
        } else {
            plan = .failed([Self.noPrimaryTactic])   // the advice is ready only with a primary tactic, so never seen
        }
        adviceCache?.squadPlan[seasons] = plan
        return plan
    }

    /// What the Squad plan tab shows for `seasons` seasons on.
    public func squadPlanSheet(seasons: Int) -> SquadPlanSheet {
        switch squadPlan(seasons: seasons) {
        case .notReady(let state): return .notReady(state)
        case .failed(let lines): return .failed(lines)
        case .ready(let report):
            let slots = (try? primaryTactic?.tactic.assignments(catalog: catalog).map(\.slot)) ?? []
            var names = training.names
            for player in squad.book.allPlayers { names[player.id] = player.name }
            return .ready(SquadPlanPresentation.content(report, slots: slots, turnedDown: training.planTurnedDown,
                                                        names: names))
        }
    }

    /// Starts a step of the plan that is to start now: the retraining of the position it asks next, tied to its slot,
    /// as choosing the player and the slot on the Retraining tab would. Nothing for a step that is not in the plan for
    /// `seasons` seasons on or is not to start now, for a player in no squad, or within `trainingActionInterval` of the
    /// last training action.
    public func startPlanStep(_ choice: SquadPlanChoice, seasons: Int) {
        trainingAction {
            guard case .ready(let plan) = squadPlan(seasons: seasons),
                  let step = plan.steps.first(where: { $0.choice == choice && $0.kind == .startNow }),
                  let player = squad.book.allPlayers.first(where: { $0.id == choice.player }) else { return }
            startRetraining(of: player, learning: step.position, at: choice.slot,
                            notice: AdvisorText.squadPlanStarted(name: player.name, slot: choice.slot))
        }
    }

    /// Takes the player and the place out of the plan, which is worked out again without them; a step under way is
    /// left alone, since nothing on this tab ends a retraining. His name is kept for the list of those turned down.
    /// Nothing within `trainingActionInterval` of the last training action.
    public func turnDownPlanStep(_ choice: SquadPlanChoice, seasons: Int) {
        trainingAction {
            guard case .ready(let plan) = squadPlan(seasons: seasons),
                  let step = plan.steps.first(where: { $0.choice == choice && $0.kind != .underWay }) else { return }
            changeTraining(replanning: false) { state in
                state.planTurnedDown.insert(choice)
                state.names[choice.player] = step.name
            }
            squadPlanChanged()
        }
    }

    /// Lets the plan have the player learn the place again. Nothing within `trainingActionInterval` of the last
    /// training action.
    public func allowPlanStepAgain(_ choice: SquadPlanChoice) {
        trainingAction {
            changeTraining(replanning: false) { $0.planTurnedDown.remove(choice) }
            squadPlanChanged()
        }
    }

    /// Leaves the plan to be worked out again when next read, for every horizon.
    func squadPlanChanged() {
        adviceCache?.squadPlan = [:]
    }
}
