import LineupAppCore
import LineupEngine
import SwiftUI

// Small pieces the Contracts, Loans and Loan record screens share.

/// The engine's sentences, one under another, in ink.
struct InkLines: View {
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            // Keyed by place, so two identical lines are both shown.
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(Theme.Typeface.text())
                    .foregroundStyle(Theme.Colour.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .textSelection(.enabled)
    }
}

/// Sentences, one under another, in muted ink.
struct MutedLines: View {
    let lines: [String]
    var size: CGFloat = Theme.TypeSize.body

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(Theme.Typeface.text(size))
                    .foregroundStyle(Theme.Colour.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
    }
}

/// A field's label: bold in ink beside a field, small and muted beside a club's figure.
struct FieldLabel: View {
    let text: String
    var small = false

    var body: some View {
        Text(text)
            .font(small ? Theme.Typeface.text(Theme.TypeSize.small, weight: .semibold) : Theme.Typeface.text(weight: .bold))
            .foregroundStyle(small ? Theme.Colour.mutedInk : Theme.Colour.ink)
            .fixedSize()
    }
}

/// An amount typed as digits, each keystroke handed on, as the League screen's numbers are; the model keeps the digits
/// and gives the amount back with a comma between each group of three, so the field shows how it was read.
struct AmountField: View {
    let label: String
    let text: String
    let set: @MainActor @Sendable (String) -> Void

    var body: some View {
        TextField(label, text: Binding(get: { text }, set: set), prompt: Text(""))
            .labelsHidden()
            .boardField()
            .multilineTextAlignment(.trailing)
            .frame(width: Theme.Contracts.amountFieldWidth)
    }
}

/// The control that marks a player to sell or to loan out, with his own choices and, under it, the engine's note when he
/// has one. Player Removal and Contracts share it.
struct MarkControl: View {
    let choices: [MarkChoice]
    let mark: SaleMark?
    let note: String?
    let set: (SaleMark?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack(alignment: .center, spacing: Theme.Spacing.m) {
                Text(RemovalPresentation.markLabel)
                    .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .semibold))
                    .foregroundStyle(Theme.Colour.mutedInk)
                BoardTabs(choices: choices.map { ($0.mark, $0.title) },
                          selection: Binding(get: { mark }, set: { set($0) }))
            }
            if let note {
                Text(note)
                    .font(Theme.Typeface.text(Theme.TypeSize.small))
                    .foregroundStyle(Theme.Colour.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// What the agent's figure says against a player's wage limit: a caution when it says to sell him.
struct LimitVerdict: View {
    let line: LimitVerdictLine

    var body: some View {
        if line.isCaution { CautionLine(line.text) } else { InkLines(lines: [line.text]) }
    }
}
