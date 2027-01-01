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
                plan = .ready(try squadPlanReport(seasons: seasons, tactic: primary.tactic, elevens: report.elevens,
                                                  removal: report.removal, notBeingRenewed: notBeingRenewed))
            } catch {
                plan = .failed([ErrorDescriptions.describe(error)])
            }
        } else {
            plan = .failed([Self.noPrimaryTactic])   // the advice is ready only with a primary tactic, so never seen
        }
        adviceCache?.squadPlan[seasons] = plan
        return plan
    }

    private func squadPlanReport(seasons: Int, tactic: Tactic, elevens: ElevensReport, removal: RemovalReport,
                                 notBeingRenewed: Set<PlayerID>) throws -> SquadPlanReport {
        let players = squad.book.allPlayers
        let going = SquadPlan.going(players: players, ownClub: ownClub, marks: marks,
                                    advisedToLeave: removal.advisedToLeave, notBeingRenewed: notBeingRenewed)
        return try SquadPlan.report(
            tactic: tactic, players: players, ownClub: ownClub, seasons: seasons, going: going, elevens: elevens,
            accepted: retrainingForPlan, turnedDown: training.planTurnedDown, paces: training.paces,
            growth: growthContext, catalog: catalog, profile: profile, parameters: planParameters)
    }

    /// The players the squad plan has in its first eleven at either horizon, each with the positions of his place there,
    /// for the planner's favour to a player who is retraining: the plan the tab shows, from the elevens, the depth and
    /// Player Removal's report that Match Selection's plan has worked out (`planRemoval`), or from the same worked out
    /// here with the Development setting at 0. Nil, and not worked out, when no fixture the plan covers is medium or
    /// nobody is retraining, since only then is it read; nil when it cannot be worked out (the tab says why), and every
    /// retraining is then favoured in full.
    func plannedFirstEleven() -> [PlayerID: Set<Position>]? {
        guard !retrainingForPlan.isEmpty, let asOf = planStartDay, let primary = primaryTactic else { return nil }
        let confirmed = Set(history.map(\.lineup.fixture))
        let covered = fixtures.filter { !confirmed.contains($0.id) && $0.date >= asOf }.prefix(max(0, settings.plan.horizon))
        guard covered.contains(where: { $0.importance == .medium }) else { return nil }
        do {
            let part: AdvisorsRemovalPart
            if let kept = planRemoval?.part {
                part = kept
            } else {
                guard let request = advisorsRequest() else { return nil }
                part = try Advisors.removalPart(request, money: squad.book.moneyStyle, catalog: catalog, profile: profile,
                                                parameters: planParameters)
            }
            let notBeingRenewed = (try? contractsReport(
                tactic: primary.tactic, removal: part.removal, elevens: part.primary.elevens, depth: part.primary.depth,
                withSold: part.withSold))?.notBeingRenewed ?? []
            let reports = try SquadPlan.seasonsOffered.map {
                try squadPlanReport(seasons: $0, tactic: primary.tactic, elevens: part.primary.elevens,
                                    removal: part.removal, notBeingRenewed: notBeingRenewed)
            }
            return try SquadPlan.firstElevenPositions(reports, tactic: primary.tactic, catalog: catalog)
        } catch {
            return nil
        }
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

    /// Leaves the plan to be worked out again when next read, for every horizon. The advice reads the plan's first
    /// eleven one season on (its players stay at home and are favoured for starts), so what the plan is solved from is
    /// part of the advice's request: a place turned down or allowed again, a player not renewed, today's date (by which
    /// Contracts reads who is in his last year). When that has changed the advice is left to be worked out again. The
    /// fixtures read two things of Player Removal, whom it advises to leave and that eleven: where it was worked out
    /// for them from another request it is worked out for this one, and they are planned again only if either has
    /// changed, since a plan takes three times as long as Player Removal does (1.3 s against 0.5 on the owner's squad,
    /// 1 January 2027, and the day's buttons come here). They are also planned again when the plan changed whom they
    /// favour for retraining.
    func squadPlanChanged() {
        adviceCache?.squadPlan = [:]
        let request = advisorsRequest()
        guard case .ready = planState else {
            if adviceCache != nil, advisedRequest != request { adviceNeedsWorkingOut() }
            return
        }
        if let kept = planRemoval, kept.request != request {
            guard let fresh = removalForPlan(),
                  fresh.part.removal.advisedToLeave == kept.part.removal.advisedToLeave,
                  fresh.part.removal.plannedNextSeason == kept.part.removal.plannedNextSeason else {
                replan()
                return
            }
            planRemoval = fresh   // the plan stands, and the advice is made from this
        }
        if plannedFirstEleven() != planFirstEleven {
            replan()
        } else if adviceCache != nil, advisedRequest != request {
            adviceNeedsWorkingOut()
        }
    }
}
