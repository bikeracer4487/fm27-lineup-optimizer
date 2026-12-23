import LineupAppCore
import LineupEngine
import SwiftUI

/// Each banned player on a line of his own: his name, the field that says where he is banned, and what that means for
/// this match.
struct BanLines: View {
    let model: AppModel
    let rows: [BanRow]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            BoardHeading(BanText.heading)
            ForEach(rows) { BanLine(model: model, row: $0) }
        }
    }
}

private struct BanLine: View {
    let model: AppModel
    let row: BanRow
    /// The list while it is open, taken up when it closes, so the match is planned again once and not at every tick.
    @State private var draft: BanDraft?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack(alignment: .center, spacing: Theme.Spacing.m) {
                Text(row.name)
                    .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                Spacer(minLength: Theme.Spacing.m)
                Button { draft = model.banDraft(for: row.player) } label: {
                    MenuField(text: row.field, width: Theme.Match.banFieldWidth)
                }
                .buttonStyle(.plain)
                .help(row.field)
                .accessibilityLabel(BanText.title(row.name))
                .accessibilityValue(row.field)
                .popover(isPresented: isOpen, arrowEdge: .bottom) {
                    if let draft {
                        BanList(name: row.name, draft: Binding(get: { self.draft ?? draft }, set: { self.draft = $0 }),
                                done: close)
                    }
                }
            }
            if row.needsAttention {
                CautionLine(row.sentence)
            } else {
                Text(row.sentence)
                    .font(Theme.Typeface.text())
                    .foregroundStyle(Theme.Colour.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var isOpen: Binding<Bool> {
        Binding(get: { draft != nil }, set: { if !$0 { close() } })
    }

    private func close() {
        guard let said = draft else { return }
        draft = nil
        model.setBan(said, for: row.player)
    }
}

/// The competitions with a checkbox each, and beside a ticked one how many matches he misses there.
struct BanList: View {
    let name: String
    @Binding var draft: BanDraft
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                BoardHeading(BanText.title(name), size: Theme.TypeSize.noteHeading)
                Text(BanText.explanation)
                    .foregroundStyle(Theme.Colour.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HeavyRule()
            ForEach(draft.choices) { choice in
                HStack(spacing: Theme.Spacing.m) {
                    Toggle(choice.title, isOn: Binding(get: { choice.isTicked }, set: { draft.tick(choice.competition, $0) }))
                        .toggleStyle(.checkbox)
                    Spacer(minLength: Theme.Spacing.m)
                    if choice.isTicked {
                        Stepper(BanText.matches(choice.matches),
                                value: Binding(get: { choice.matches }, set: { draft.setMatches($0, in: choice.competition) }),
                                in: BanDraft.matchRange)
                            .fixedSize()
                    }
                }
                .frame(minHeight: Theme.Field.height)
            }
            FaintRule()
            HStack {
                Toggle(BanText.none, isOn: Binding(get: { draft.isNone }, set: { draft.tickNone($0) }))
                    .toggleStyle(.checkbox)
                Spacer(minLength: Theme.Spacing.m)
                Button(BanText.done, action: done)
                    .buttonStyle(.secondary)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .font(Theme.Typeface.text())
        .foregroundStyle(Theme.Colour.ink)
        .padding(Theme.Spacing.l)
        .frame(width: Theme.Match.banListWidth)
        .background(Theme.Colour.board)
        .boardAppearance()
    }
}
