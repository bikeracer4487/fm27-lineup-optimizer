import LineupAppCore
import LineupEngine
import SwiftUI

/// "Choose for yourself" on the Retraining tab: the engine's line, the player's menu, the slot's and the button, in
/// rows that wrap on a narrow window, and what the choice means.
struct ChosenTrainingPart: View {
    let sheet: ChosenTrainingSheet
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            BoardHeading(ChosenTrainingSheet.heading, size: Theme.TypeSize.boardTitle)
            MutedLines(lines: [ChosenTrainingSheet.intro])
            FlowLayout(spacing: Theme.Training.chosenControlGap, lineSpacing: Theme.Spacing.m) {
                labelled(ChosenTrainingSheet.playerLabel) {
                    Picker(ChosenTrainingSheet.playerLabel, selection: Binding(
                        get: { sheet.selectedPlayer }, set: { if let id = $0 { model.chooseTrainingPlayer(id) } })) {
                        if sheet.selectedPlayer == nil {
                            Text(ChosenTrainingSheet.choosePlayer).tag(PlayerID?.none)
                        }
                        ForEach(sheet.players) { Text($0.label).tag(PlayerID?.some($0.id)) }
                    }
                }
                labelled(ChosenTrainingSheet.slotLabel) {
                    Picker(ChosenTrainingSheet.slotLabel, selection: Binding(
                        get: { sheet.selectedSlot }, set: { if let slot = $0 { model.chooseTrainingSlot(slot) } })) {
                        if sheet.selectedSlot == nil {
                            Text(ChosenTrainingSheet.chooseSlot).tag(SlotID?.none)
                        }
                        ForEach(sheet.slots) { Text($0.label).tag(SlotID?.some($0.slot)) }
                    }
                    .disabled(sheet.slots.isEmpty)
                }
                Button(ChosenTrainingSheet.trainTitle) { model.trainAtChosenSlot() }
                    .buttonStyle(.main)
                    .fixedSize()
                    .disabled(!sheet.canTrain)
            }
            if !sheet.lines.isEmpty { MutedLines(lines: sheet.lines) }
        }
    }

    private func labelled(_ label: String, @ViewBuilder control: () -> some View) -> some View {
        HStack(alignment: .center, spacing: Theme.Spacing.s) {
            FieldLabel(text: label)
            control()
                .labelsHidden()
                .font(Theme.Typeface.text())
                .fixedSize()
        }
    }
}
