import LineupAppCore
import SwiftUI

/// The card on the board that shows what a pasted season would add, move, change and remove, with Apply and Cancel.
/// It stands in the table's place, and its lines scroll when they are more than the board holds.
struct FixtureReviewCard: View {
    let review: FixtureReview
    let apply: () -> Void
    let cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            BoardHeading(review.heading, size: Theme.TypeSize.boardTitle)
            if let summary = review.summary {
                Text(summary)
                    .font(Theme.Typeface.text())
                    .foregroundStyle(Theme.Colour.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ViewThatFits(in: .vertical) {
                lines
                ScrollView(.vertical) { lines }
            }
            HStack(spacing: Theme.Spacing.s) {
                Spacer()
                Button(FixtureReview.cancelTitle, role: .cancel, action: cancel)
                    .buttonStyle(.secondary)
                    .keyboardShortcut(.cancelAction)
                Button(FixtureReview.applyTitle, action: apply)
                    .buttonStyle(.primary)
                    .disabled(!review.canApply)
            }
        }
        .padding(Theme.Card.padding + Theme.Spacing.xs)
        .frame(maxWidth: Theme.Layout.readingWidth, alignment: .topLeading)
        .boardCard()
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            ForEach(Array(review.notes.enumerated()), id: \.offset) { _, note in
                CautionLine(note)
            }
            ForEach(review.groups) { group in
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(group.title)
                        .font(Theme.Typeface.text(weight: .semibold))
                        .foregroundStyle(Theme.Colour.ink)
                    ForEach(Array(group.lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(Theme.Typeface.text())
                            .foregroundStyle(Theme.Colour.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }
}
