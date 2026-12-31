import Foundation
import LineupEngine

extension AppModel {
    /// Which focus and roles to set for each player the club can train, for the primary tactic, from the advice's
    /// elevens and the retrainings handed to the planner. Worked out when first read after a replan, and kept until the
    /// next.
    public var individualTraining: IndividualTrainingState {
        let state = adviceState
        guard case .ready(let report) = state else { return .notReady(state) }
        _ = training.individualFocusesMovedOn   // observed: a focus moved on from changes the advice
        if let kept = adviceCache?.individualTraining { return kept }
        let advice = workedOutIndividualTraining(elevens: report.elevens)
        adviceCache?.individualTraining = advice
        return advice
    }

    /// The retrainings open to the squad for the primary tactic: every player's rating at each slot if he were natural
    /// there, and the retrainings that would raise the two elevens most, from the advice's elevens, the retrainings
    /// handed to the planner, those turned down and, as not to be suggested, the players Player Removal advises moving on. Worked out when first read after a replan, and kept until the next.
    public var retrainingOptions: RetrainingOptionsState {
        let state = adviceState
        guard case .ready(let report) = state else { return .notReady(state) }
        if let kept = adviceCache?.retrainingOptions { return kept }
        timesRetrainingOptionsWorkedOut += 1
        let options: RetrainingOptionsState
        if let primary = primaryTactic {
            do {
                var trained: [IndividualTrainingAdvice] = []
                if case .ready(let individual) = individualTraining { trained = individual.advice }
                options = .ready(try RetrainingOptions.report(
                    tactic: primary.tactic, players: squad.book.allPlayers, ownClub: ownClub, elevens: report.elevens,
                    accepted: retrainingForPlan, rejected: training.rejected, leaving: report.leaving,
                    weeksToSolid: Dictionary(retrainingReview.compactMap { row in row.weeksLeft.map { (row.choice, $0) } },
                                             uniquingKeysWith: { first, _ in first }),
                    paces: training.paces, trained: trained, catalog: catalog, profile: profile,
                    parameters: planParameters))
            } catch {
                options = .failed([ErrorDescriptions.describe(error)])
            }
        } else {
            options = .failed([Self.noPrimaryTactic])   // the advice is ready only with a primary tactic, so never seen
        }
        adviceCache?.retrainingOptions = options
        return options
    }

    /// What each retraining under way is worth and whether to go on with it (`RetrainingReview`), for the primary
    /// tactic, from the advice's elevens, each retraining's readings and the paces of the owner's own retrainings.
    /// Empty while the advice is not ready, with nothing under way, or where the engine refuses. Worked out when first
    /// read after a replan, and kept until the next.
    public var retrainingReview: [RetrainingUnderWay] {
        guard case .ready(let report) = adviceState, let primary = primaryTactic else { return [] }
        _ = training.paces   // observed: a new reading of the record changes the weeks
        if let kept = adviceCache?.retrainingReview { return kept }
        timesRetrainingReviewWorkedOut += 1
        let accepted = retrainingForPlan
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var progress: [RetrainingChoice: RetrainingProgress] = [:]
        for retraining in accepted {
            guard let player = players[retraining.player] else { continue }
            let choice = TrainingState.choice(retraining)
            progress[choice] = RetrainingTracker.progress(
                of: retraining, observations: training.observations[choice] ?? [], player: player, paces: training.paces,
                parameters: planParameters)
        }
        let review = accepted.isEmpty ? [] : (try? RetrainingReview.report(
            tactic: primary.tactic, players: squad.book.allPlayers, ownClub: ownClub, elevens: report.elevens,
            accepted: accepted, progress: progress, leaving: report.leaving, paces: training.paces,
            catalog: catalog, profile: profile, parameters: planParameters)) ?? []
        adviceCache?.retrainingReview = review
        return review
    }

    /// Chooses, for the player, the position the figure in `column` of the retraining table stands for: he starts
    /// learning it, as accepting a recommendation does. With a retraining under way, the figure of a slot that uses the
    /// position he is learning stops it, and any other figure only says he must stop first. Nothing for a figure
    /// that cannot be chosen (he is natural there, or the game would not let him train there), for a player not in the
    /// table, or within `trainingActionInterval` of the last training action.
    public func chooseRetraining(_ player: PlayerID, column: Int) {
        guard case .ready(let options) = retrainingOptions,
              let row = options.rows.first(where: { $0.player == player }), row.cells.indices.contains(column),
              let cell = row.cells[column] else { return }
        if let learning = row.learning {
            // The filled figure stops it, whichever of the slot's two positions he is learning. Another figure does
            // not replace it, which would forget what has been read of it: he is told to stop first.
            if cell.isBeingLearnt {
                stopRetraining(RetrainingChoice(player: player, position: learning))
            } else {
                trainingAction { tellTraining(AdvisorText.alreadyLearning(name: row.name, position: learning)) }
            }
            return
        }
        guard let position = cell.learns else { return }
        accept(RetrainingChoice(player: player, position: position))
    }

    /// Records that the player's individual training is set in the game as the advice has it now, which hides him on
    /// the Individual tab until the advice for him changes, an import finds him out on loan or his loan standing
    /// changes (the game clears his training then); a move between squads keeps it. With it go the game's date, his
    /// name, whether he is the club's own or on loan to it, and his attributes as his squad's last import had them, from
    /// which his growth under the setting is measured; an earlier setting of his ends and is kept as past, and the note
    /// on a focus offered again to him goes. Does not plan again: the
    /// plan does not use it. Nothing happens for a player with no advice, or within `trainingActionInterval` of the
    /// last training action: his row goes at once, so the next row's button moves under the pointer.
    public func markIndividualTrainingSet(_ player: PlayerID) {
        trainingAction {
            guard case .ready(let report) = individualTraining,
                  let advice = report.advice.first(where: { $0.player == player }),
                  let held = squad.book.allPlayers.first(where: { $0.id == player }) else { return }
            let today = settings.currentDate
            let readOn = squad.importedOn[held.squad] ?? today
            let standing = LoanStanding(LoanStatus.of(held, ownClub: ownClub))
            changeTraining(replanning: false) { state in
                state.endIndividualTraining(of: player, on: today, player: held, readOn: readOn)
                state.individualSet[player] = IndividualTrainingMark(
                    setting: advice.setting, squad: advice.squad, setOn: today, name: held.name,
                    readings: [AttributeReading(held, on: readOn)], standing: standing)
                state.individualFocusesOfferedAgain[player] = nil
            }
        }
    }

    /// Says the game reports that the focus set for the player is making no difference: it is not advised for him
    /// again, so the advice moves to the next best focus, or to none, and he is listed again to be set. Kept with the
    /// game's date and the focus's attributes as the squads hold him, from which a fall is measured. Nothing happens for a player who is not set or is set to no focus, for a focus already moved on
    /// from, or within `trainingActionInterval` of the last training action.
    public func changeIndividualFocus(_ player: PlayerID) {
        trainingAction {
            guard let focus = training.individualSet[player]?.setting.focus, focus != TrainingCatalog.noFocus,
                  training.individualFocusesMovedOn[player]?.contains(where: { $0.focus == focus }) != true else { return }
            let today = settings.currentDate
            let values = squad.book.allPlayers.first { $0.id == player }.map { focusValues(focus, of: $0.attributes) }
            changeTraining(replanning: false) {
                $0.individualFocusesMovedOn[player, default: []].append(SpentFocus(focus: focus, on: today, values: values))
            }
            adviceCache?.individualTraining = nil
        }
    }

    /// Lets every focus be advised for the player again, and drops the note on any offered again to him; nothing within
    /// `trainingActionInterval` of the last training action. The days without a rise of the focus he is set to start again.
    public func offerFocusesAgain(_ player: PlayerID) {
        trainingAction {
            let today = settings.currentDate
            changeTraining(replanning: false) {
                if let focus = $0.individualSet[player]?.setting.focus,
                   $0.individualFocusesMovedOn[player]?.contains(where: { $0.focus == focus }) == true {
                    $0.individualFocusWaitsFrom[player] = today
                }
                $0.individualFocusesMovedOn[player] = nil
                $0.individualFocusesOfferedAgain[player] = nil
            }
            adviceCache?.individualTraining = nil
        }
    }

    /// Says the player is not set in the game after all, so he is listed again; his setting is kept as past. Nothing
    /// within `trainingActionInterval` of the last training action.
    public func unsetIndividualTraining(_ player: PlayerID) {
        trainingAction {
            endIndividualTraining { id, _, _ in id == player }
        }
    }

    /// Forgets every player set in the game, so the Individual tab lists everyone again, keeps each setting as past
    /// and drops the notes on focuses offered again; nothing within `trainingActionInterval` of the last training action.
    public func showAllIndividualTraining() {
        trainingAction {
            endIndividualTraining { _, _, _ in true }
            changeTraining(replanning: false) { $0.individualFocusesOfferedAgain = [:] }
        }
    }

    /// Ends the settings of which it can no longer be said that the game holds them, and offers again the focuses whose
    /// attributes have fallen. A setting ends for a player in no squad, one out on loan (so he is listed the day he
    /// comes back, if an import has seen him away), and one whose loan standing is not what it was when he was set,
    /// since the game clears his training then; a move between squads keeps it. A mark from before the standing was
    /// kept ends if he is loaned in now, and otherwise takes his standing now. The focuses moved on from and the notes
    /// on those offered again are a player's own, and go once he is in no squad. Called after an import (after the last
    /// squad of a refresh, since a player moved to a squad copied later is in none between the two) and when the club's
    /// name changes, which decides who is on loan.
    func settleIndividualTraining() {
        let club = ownClub
        func standing(_ player: Player) -> LoanStanding? { LoanStanding(LoanStatus.of(player, ownClub: club)) }
        endIndividualTraining { _, mark, player in
            guard let player, let now = standing(player) else { return true }
            if let was = mark.standing { return !was.isSame(as: now) }
            return now != .own
        }
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let catalog = trainingCatalog
        let parameters = planParameters
        let today = settings.currentDate
        var adviceChanged = false
        changeTraining(replanning: false) { state in
            for (id, mark) in state.individualSet where mark.standing == nil {
                state.individualSet[id]?.standing = players[id].flatMap(standing)
            }
            state.individualFocusesMovedOn = state.individualFocusesMovedOn.filter { players[$0.key] != nil }
            state.individualFocusesOfferedAgain = state.individualFocusesOfferedAgain.filter { players[$0.key] != nil }
            state.individualFocusWaitsFrom = state.individualFocusWaitsFrom.filter { players[$0.key] != nil }
            for (id, spent) in state.individualFocusesMovedOn.sorted(by: { $0.key.key < $1.key.key }) {
                guard let player = players[id] else { continue }
                let measured = spent.compactMap { focus in focus.values.map { SpentFocusValues(focus: focus.focus, values: $0) } }
                let found = IndividualTraining.offeredAgain(player, spent: measured, training: catalog, parameters: parameters)
                guard !found.isEmpty else { continue }
                let back = Set(found.map(\.focus))
                let left = spent.filter { !back.contains($0.focus) }
                state.individualFocusesMovedOn[id] = left.isEmpty ? nil : left
                state.individualFocusesOfferedAgain[id, default: []].append(contentsOf: found)
                if let focus = state.individualSet[id]?.setting.focus, back.contains(focus) {
                    state.individualFocusWaitsFrom[id] = today
                }
                adviceChanged = true
            }
        }
        if adviceChanged { adviceCache?.individualTraining = nil }
        moveOnFromFocusesWithoutRise()
    }

    /// Moves on, as Change focus does, from the focus of each set player none of whose focus's attributes has risen for
    /// the engine's `focusNoRiseDays`, up to his squad's last import: the next best is advised and he is listed again,
    /// with the reason on his row. A focus already moved on from is left. Called after an import, once the settings
    /// that have ended are gone, and at the start.
    func moveOnFromFocusesWithoutRise() {
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let catalog = trainingCatalog
        let parameters = planParameters
        var spent: [(PlayerID, SpentFocus)] = []
        for id in training.individualSet.keys.sorted(by: { $0.key < $1.key }) {
            guard let player = players[id], let readOn = squad.importedOn[player.squad],
                  let run = training.focusRun(of: id),
                  training.individualFocusesMovedOn[id]?.contains(where: { $0.focus == run.focus }) != true,
                  let days = IndividualTraining.daysWithoutRise(focus: run.focus, readings: run.readings, since: run.since,
                                                                to: readOn, training: catalog),
                  IndividualTraining.hasStoppedPaying(daysWithoutRise: days, parameters: parameters) else { continue }
            spent.append((id, SpentFocus(focus: run.focus, on: settings.currentDate,
                                         values: focusValues(run.focus, of: player.attributes), daysWithoutRise: days)))
        }
        guard !spent.isEmpty else { return }
        changeTraining(replanning: false) { state in
            for (id, focus) in spent { state.individualFocusesMovedOn[id, default: []].append(focus) }
        }
        adviceCache?.individualTraining = nil
    }

    /// The engine's sentence for each set player whose set focus the app moved on from by itself: why he is listed again.
    public var focusesWithoutRise: [PlayerID: String] {
        var lines: [PlayerID: String] = [:]
        for (id, mark) in training.individualSet {
            guard let spent = training.individualFocusesMovedOn[id]?.last(where: { $0.focus == mark.setting.focus }),
                  let days = spent.daysWithoutRise,
                  let focus = trainingCatalog.focuses.first(where: { $0.name == spent.focus }) else { continue }
            lines[id] = AdvisorText.focusWithoutRise(focus, days: days)
        }
        return lines
    }

    /// The values of `focus`'s attributes among `attributes`.
    private func focusValues(_ focus: String, of attributes: [Attribute: Int]) -> [Attribute: Int] {
        let wanted = trainingCatalog.focuses.first { $0.name == focus }?.attributes ?? []
        return attributes.filter { wanted.contains($0.key) }
    }

    /// Ends each setting `isOver` says is over, given its player as the squads hold him now (nil when they do not),
    /// in the order of the players' keys, each kept as past with a last reading of him.
    private func endIndividualTraining(where isOver: (PlayerID, IndividualTrainingMark, Player?) -> Bool) {
        guard !training.individualSet.isEmpty else { return }
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let today = settings.currentDate
        let imported = squad.importedOn
        changeTraining(replanning: false) { state in
            for (id, mark) in state.individualSet.sorted(by: { $0.key.key < $1.key.key }) where isOver(id, mark, players[id]) {
                let player = players[id]
                state.endIndividualTraining(of: id, on: today, player: player, readOn: player.flatMap { imported[$0.squad] })
            }
        }
    }

    /// Takes a reading of each set player of the squad just imported, on the import's day.
    func recordIndividualReadings(after squad: Squad, on day: Day) {
        guard !training.individualSet.isEmpty else { return }
        let imported = self.squad.book.current[squad] ?? []
        changeTraining(replanning: false) { $0.recordIndividualReadings(imported, on: day) }
    }

    /// For marks saved by the first build with the Set button, which kept no date: each is dated today by the game's
    /// date and given a first reading of its player as the squads hold him, so it can be measured from here on.
    func dateUndatedIndividualTrainingMarks() {
        guard training.individualSet.contains(where: { $0.value.setOn == nil }) else { return }
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let today = settings.currentDate
        let imported = squad.importedOn
        changeTraining(replanning: false) { state in
            for (id, mark) in state.individualSet where mark.setOn == nil {
                guard let player = players[id] else { continue }
                state.individualSet[id]?.setOn = today
                state.individualSet[id]?.name = player.name
                if mark.readings.isEmpty {
                    state.individualSet[id]?.readings = [AttributeReading(player, on: imported[player.squad] ?? today)]
                }
            }
        }
    }

    /// For focuses moved on from before their values were kept: each takes the focus's attributes from the last reading
    /// of the setting of that focus that ended the day it was moved on from, or failing that from the player as the
    /// squads hold him. One whose player is in no squad is left until he goes.
    func fillSpentFocusValues() {
        guard training.individualFocusesMovedOn.values.contains(where: { $0.contains { $0.values == nil } }) else { return }
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        changeTraining(replanning: false) { state in
            for (id, spent) in state.individualFocusesMovedOn {
                for index in spent.indices where spent[index].values == nil {
                    let focus = spent[index]
                    let past = state.individualPast.last {
                        $0.player == id && $0.setting.focus == focus.focus && $0.endedOn == focus.on
                    }?.readings.last?.attributes
                    guard let attributes = past ?? players[id]?.attributes else { continue }
                    state.individualFocusesMovedOn[id]?[index].values = focusValues(focus.focus, of: attributes)
                }
            }
        }
    }

    /// Where each player has most potential in `tactic`, holding the targets saved at the last import.
    private func trainingTargets(_ tactic: Tactic) throws -> TrainingTargetsReport {
        try TrainingTargets.report(tactic: tactic, players: squad.book.allPlayers, ownClub: ownClub, kept: training.targets,
                                   catalog: catalog, profile: profile, parameters: planParameters)
    }

    /// Saves each player's target for the primary tactic. Called after an import only (after the last squad of a refresh,
    /// since the averages are of all three), so that trying another tactic moves nobody's. A player in no squad is
    /// forgotten after a refresh that read all three (`forgetting`), and kept otherwise: between two pastes a player
    /// who has moved squads can be in none. With no primary tactic, or a squad the engine refuses, the saved targets stay as they are.
    func keepTrainingTargets(forgetting: Bool) {
        guard let primary = primaryTactic, let report = try? trainingTargets(primary.tactic) else { return }
        changeTraining(replanning: false) { state in
            let now = report.targets.mapValues(\.kept)
            state.targets = forgetting ? now : state.targets.merging(now) { _, new in new }
        }
    }

    /// The position and role to ask a loan club for, by player. Worked out when first read after a replan, and kept
    /// until the next. Empty while the advice is not ready, and for a squad the engine refuses: the Individual tab
    /// says why.
    public var loanAsks: [PlayerID: LoanAsk] {
        guard case .ready = adviceState, let primary = primaryTactic else { return [:] }
        if let kept = adviceCache?.loanAsks { return kept }
        let asks = try? LoanAsk.asks(
            tactic: primary.tactic, players: squad.book.allPlayers, ownClub: ownClub,
            targets: trainingTargets(primary.tactic), accepted: retrainingForPlan, catalog: catalog,
            training: trainingCatalog, profile: profile, parameters: planParameters)
        adviceCache?.loanAsks = asks ?? [:]
        return asks ?? [:]
    }

    private func workedOutIndividualTraining(elevens: ElevensReport) -> IndividualTrainingState {
        timesIndividualTrainingWorkedOut += 1
        guard let primary = primaryTactic else {
            return .failed([Self.noPrimaryTactic])   // the advice is ready only with a primary tactic, so never seen
        }
        do {
            return .ready(try IndividualTraining.report(
                tactic: primary.tactic, players: squad.book.allPlayers, ownClub: ownClub, elevens: elevens,
                accepted: retrainingForPlan, targets: try trainingTargets(primary.tactic).targets,
                movedOnFrom: training.individualFocusesMovedOn.mapValues { Set($0.map(\.focus)) },
                catalog: catalog, training: trainingCatalog, profile: profile, parameters: planParameters))
        } catch {
            return .failed([ErrorDescriptions.describe(error)])
        }
    }

    /// How soon after one training action has finished another is ignored. Accepting or turning down a recommendation
    /// removes its card at once and the model replans before the click is over, so the next card's buttons move up under
    /// the pointer: without this, the second click of a double-click would accept or turn down the next player. The
    /// interval runs from the end of the last action, after its replan, so a click that waited while a slow replan ran
    /// is ignored too.
    public static let trainingActionInterval: TimeInterval = 0.5

    /// Accepts the retraining, dated with the game's current date, with the player's familiarity at the position in the
    /// squads now as its first observation. A player learns one position at a time, so an earlier acceptance of his is
    /// replaced: it ends today, and is kept as past when it had been read on two days. A rejection of the same pair is cleared. Accepting a pair already
    /// accepted keeps its date and observations and only clears a rejection. A notice says what was accepted. Nothing
    /// happens for a player in no squad, or within `trainingActionInterval` of the last training action.
    public func accept(_ choice: RetrainingChoice) {
        trainingAction {
            guard let player = squad.book.allPlayers.first(where: { $0.id == choice.player }) else { return }
            tellTraining(AdvisorText.nowLearning(name: player.name, position: choice.position))
            guard !training.accepted.contains(where: { TrainingState.choice($0) == choice }) else {
                changeTraining { $0.rejected.remove(choice) }
                return
            }
            let today = settings.currentDate
            changeTraining { state in
                for replaced in state.accepted where replaced.player == choice.player {
                    state.end(TrainingState.choice(replaced), on: today)
                }
                state.accepted.append(Retraining(player: choice.player, position: choice.position, acceptedOn: today))
                state.rejected.remove(choice)
                state.names[choice.player] = player.name
                if let familiarity = player.familiarity[choice.position] {
                    state.record(familiarity, for: choice, on: today)
                }
            }
        }
    }

    /// Accepts a card of the Retraining tab. A suggestion is for a place in the tactic, so its retraining is tied to it, as
    /// the Squad plan's Start ties one, and the Individual tab trains him for that place; a recommendation for cover is
    /// accepted for its position. Nothing happens for a player in no squad, or within `trainingActionInterval` of the
    /// last training action.
    public func accept(_ card: RecommendationCard) {
        guard let slot = card.slot else { return accept(card.choice) }
        trainingAction {
            guard let player = squad.book.allPlayers.first(where: { $0.id == card.choice.player }) else { return }
            startRetraining(of: player, learning: card.choice.position, at: slot,
                            notice: AdvisorText.chosenTraining(name: player.name, slot: slot))
        }
    }

    /// Turns the retraining down, leaving any acceptance of it alone. A notice says what was turned down. Nothing
    /// happens for a player in no squad, or within `trainingActionInterval` of the last training action.
    public func reject(_ choice: RetrainingChoice) {
        trainingAction {
            guard let player = squad.book.allPlayers.first(where: { $0.id == choice.player }) else { return }
            tellTraining(AdvisorText.notOfferedAgain(name: player.name, position: choice.position))
            changeTraining { state in
                state.rejected.insert(choice)
                state.names[choice.player] = player.name
            }
        }
    }

    /// Ends the acceptance today, the game's date: it is kept as past with its readings when it had been read on two
    /// days, and otherwise forgotten. Takes away the notice an accepting or turning down showed, which may no longer
    /// hold; nothing within `trainingActionInterval` of the last training action.
    public func stopRetraining(_ choice: RetrainingChoice) {
        trainingAction {
            clearTrainingNotice()
            let today = settings.currentDate
            changeTraining { $0.end(choice, on: today) }
        }
    }

    /// Undoes `reject`, and takes away the notice an accepting or turning down showed, which may no longer hold; nothing
    /// within `trainingActionInterval` of the last training action.
    public func allowAgain(_ choice: RetrainingChoice) {
        trainingAction {
            clearTrainingNotice()
            changeTraining { $0.rejected.remove(choice) }
        }
    }

    /// Runs `action` unless it arrives within `trainingActionInterval` of the end of the last training action that ran:
    /// the first always runs. Once it has finished, replan and notices included, the advice is worked out again (it is
    /// otherwise worked out when the screen next reads it), then the clock is read again and that time recorded as the
    /// last action's end, so the interval covers the whole recalculation.
    func trainingAction(_ action: () -> Void) {
        let start = environment.now()
        if let last = lastTrainingAction, start - last < Self.trainingActionInterval { return }
        action()
        _ = adviceState
        lastTrainingAction = environment.now()
    }

    /// Shows `text` as a notice in place of the last one an accepting or turning down showed.
    func tellTraining(_ text: String) {
        clearTrainingNotice()
        let notice = Notice(text: text)
        notices.append(notice)
        trainingNotice = notice.id
    }

    /// Takes away the notice the last accepting or turning down showed, if it is still showing.
    private func clearTrainingNotice() {
        if let showing = trainingNotice { notices.removeAll { $0.id == showing } }
        trainingNotice = nil
    }

    /// The accepted retrainings of players still in any squad, in the training state's order, as the planner is handed
    /// them. A retraining of a player who has left is kept, so it can be shown and stopped, but not handed on.
    var retrainingForPlan: [Retraining] {
        let inSquads = Set(squad.book.allPlayers.map(\.id))
        return training.accepted.filter { inSquads.contains($0.player) }
    }

    /// Records, for each accepted retraining of a player in the imported squad, his familiarity at the position on the
    /// import's day. Saves without replanning: the import replans after.
    func recordFamiliarity(after squad: Squad, on day: Day) {
        let imported = Dictionary((self.squad.book.current[squad] ?? []).map { ($0.id, $0) },
                                  uniquingKeysWith: { first, _ in first })
        changeTraining(replanning: false) { state in
            for retraining in state.accepted {
                guard let familiarity = imported[retraining.player]?.familiarity[retraining.position] else { continue }
                state.record(familiarity, for: TrainingState.choice(retraining), on: day)
            }
        }
    }
}
