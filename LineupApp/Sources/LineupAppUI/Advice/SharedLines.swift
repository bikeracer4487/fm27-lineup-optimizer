import SwiftUI

// Small pieces the Scouting, Loans and Loan record screens share.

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
            .frame(width: Theme.WageFigures.amountFieldWidth)
    }
}
