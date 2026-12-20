import Foundation
import LineupEngine

/// "Choose for yourself" on the Retraining tab (19 December 2026): a menu of players, a menu of the primary tactic's
/// slots, what the choice means in the engine's words, and whether the button can be pressed.
public struct ChosenTrainingSheet: Equatable, Sendable {
    public struct PlayerEntry: Identifiable, Equatable, Sendable {
        public let id: PlayerID
        /// "Alfie Potter, 17".
        public let label: String
    }

    public struct SlotEntry: Identifiable, Equatable, Sendable {
        public var id: SlotID { slot }
        public let slot: SlotID
        /// "Left centre-back".
        public let label: String
    }

    public static let heading = "Choose for yourself"
    public static var intro: String { AdvisorText.chosenRetrainingIntro }
    public static let playerLabel = "Player"
    public static let choosePlayer = "Choose a player"
    public static let slotLabel = "Train for"
    public static let chooseSlot = "Choose a position"
    public static let trainTitle = "Train him there"

    public let players: [PlayerEntry]
    public let selectedPlayer: PlayerID?
    /// The slots he may train for; empty until a player is chosen.
    public let slots: [SlotEntry]
    public let selectedSlot: SlotID?
    /// The engine's lines on the chosen slot; empty until both are chosen.
    public let lines: [String]
    public let canTrain: Bool

    /// By name, case and accents aside; two of one name by their keys.
    static func players(_ rows: [RetrainingOptionsRow]) -> [PlayerEntry] {
        rows.sorted {
            let order = $0.name.localizedStandardCompare($1.name)
            return order != .orderedSame ? order == .orderedAscending : $0.player.key < $1.player.key
        }.map { PlayerEntry(id: $0.player, label: "\($0.name), \($0.age)") }
    }

    /// `player` and `slot` are the owner's choices, dropped when the options no longer have them; `accepted` the
    /// retrainings under way.
    init(_ report: RetrainingOptionsReport, player: PlayerID?, slot: SlotID?, accepted: [Retraining]) {
        players = Self.players(report.rows)
        let held = players.contains { $0.id == player } ? player : nil
        selectedPlayer = held
        let readings = held.map(report.slots(for:)) ?? []
        slots = readings.map { reading in
            let name = reading.slot.longName
            return SlotEntry(slot: reading.slot, label: name.prefix(1).uppercased() + name.dropFirst())
        }
        guard let reading = readings.first(where: { $0.slot == slot }) else {
            selectedSlot = nil
            lines = []
            canTrain = false
            return
        }
        selectedSlot = reading.slot
        let underWay = accepted.first { $0.player == held }
        let isSet = underWay?.chosenSlot == reading.slot && underWay?.position == reading.position
        lines = AdvisorText.chosenSlotLines(reading, learning: underWay?.position)
            + (isSet ? [AdvisorText.alreadyTrainingThere] : [])
        canTrain = !isSet
    }
}

extension AppModel {
    /// The part's menus and words for the primary tactic; nil while the options are not ready.
    public var chosenTrainingSheet: ChosenTrainingSheet? {
        guard case .ready(let report) = retrainingOptions else { return nil }
        return ChosenTrainingSheet(report, player: chosenTrainingPlayer, slot: chosenTrainingSlot,
                                   accepted: training.accepted)
    }

    /// Chooses the player in the menu. The slot stays chosen when he may train for it, and is cleared otherwise.
    public func chooseTrainingPlayer(_ player: PlayerID) {
        chosenTrainingPlayer = player
        chosenTrainingSlot = chosenTrainingSheet?.selectedSlot
    }

    public func chooseTrainingSlot(_ slot: SlotID) { chosenTrainingSlot = slot }

    /// Has the chosen player train for the chosen slot: a retraining of the position the slot still asks of him, with
    /// the slot kept on it. Another retraining of his ends today, kept as past when read on two days; one of the same
    /// position keeps its date and readings and only takes the slot. The menus are emptied and a notice says what was
    /// done. Nothing with either menu empty, when he is already set to the slot, or within `trainingActionInterval` of
    /// the last training action.
    public func trainAtChosenSlot() {
        trainingAction {
            guard let sheet = chosenTrainingSheet, sheet.canTrain, let id = sheet.selectedPlayer,
                  let slot = sheet.selectedSlot, case .ready(let report) = retrainingOptions,
                  let reading = report.slots(for: id).first(where: { $0.slot == slot }),
                  let player = squad.book.allPlayers.first(where: { $0.id == id }) else { return }
            chosenTrainingPlayer = nil
            chosenTrainingSlot = nil
            startRetraining(of: player, learning: reading.position, at: slot,
                            notice: AdvisorText.chosenTraining(name: player.name, slot: slot))
        }
    }

    /// Starts the retraining of `position` tied to `slot`, for the Retraining tab's own choice and the Squad plan's
    /// Start. Another retraining of his ends today, kept as past when read on two days; one of the same position keeps
    /// its date and readings and only takes the slot. A turning down of the position on the Retraining tab is cleared,
    /// and `notice` says what was done. The caller runs it inside `trainingAction`.
    func startRetraining(of player: Player, learning position: Position, at slot: SlotID, notice: String) {
        let id = player.id
        let choice = RetrainingChoice(player: id, position: position)
        let today = settings.currentDate
        tellTraining(notice)
        changeTraining { state in
            for replaced in state.accepted where replaced.player == id && replaced.position != choice.position {
                state.end(TrainingState.choice(replaced), on: today)
            }
            state.rejected.remove(choice)
            state.names[id] = player.name
            if let held = state.accepted.firstIndex(where: { TrainingState.choice($0) == choice }) {
                state.accepted[held].chosenSlot = slot
                return
            }
            state.accepted.append(Retraining(player: id, position: choice.position, acceptedOn: today, chosenSlot: slot))
            if let familiarity = player.familiarity[choice.position] {
                state.record(familiarity, for: choice, on: today)
            }
        }
    }
}
