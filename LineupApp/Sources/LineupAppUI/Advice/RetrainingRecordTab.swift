import LineupAppCore
import LineupEngine
import SwiftUI

/// The Training area's Record tab: how long learning a position has taken in the save, from the kept imports. The
/// engine's passage, then the owner's retrainings by age band and one by one, then every run of rises by age band and
/// one by one. The kept imports are read when the tab is first shown after an import, the line saying how many while
/// they are; every sentence is the engine's.
struct RetrainingRecordTab: View {
    let model: AppModel

    var body: some View {
        Group {
            switch model.retrainingRecordState {
            case .notRead:
                Color.clear
                    .frame(height: 0)
            case .reading(let imports):
                MutedLines(lines: [RetrainingRecordPresentation.readingLine(imports: imports)])
            case .failed(let sentence):
                CautionLine(sentence)
                    .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
            case .ready(let report):
                RetrainingRecordBody(sheet: model.retrainingRecordSheet(report))
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        // Run when the tab opens and again when an import drops the record while it shows; Core decides what to do.
        .task(id: model.retrainingRecordIsUnread) { await model.retrainingRecordShown() }
    }
}

private struct RetrainingRecordBody: View {
    let sheet: RetrainingRecordSheet

    var body: some View {
        // Plain stacks throughout: a lazy stack estimates its length (see `ScrollCheck`).
        VStack(alignment: .leading, spacing: Theme.RetrainingRecord.partGap) {
            MutedLines(lines: sheet.intro)
            RecordGridView(grid: sheet.runBands)
            RecordGridView(grid: sheet.runs)
            RecordGridView(grid: sheet.spellBands)
            RecordGridView(grid: sheet.spells)
        }
        .frame(maxWidth: Theme.RetrainingRecord.columnMaximumWidth, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One table: its heading, the columns' labels over a heavy rule, then a row for each band, retraining or spell; or the
/// engine's sentence when it has none.
private struct RecordGridView: View {
    let grid: RecordGrid

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BoardHeading(grid.heading, size: Theme.TypeSize.boardTitle)
                .padding(.bottom, Theme.Spacing.s)
            if let empty = grid.emptyText {
                MutedLines(lines: [empty])
            } else {
                HStack(alignment: .bottom, spacing: 0) {
                    Color.clear
                        .frame(minWidth: Theme.RetrainingRecord.nameMinimum, maxWidth: .infinity, maxHeight: 0)
                    ForEach(Array(grid.columns.enumerated()), id: \.offset) { _, column in
                        Text(column.label)
                            .font(Theme.Typeface.text(Theme.TypeSize.caption, weight: .extraBold))
                            .foregroundStyle(Theme.Colour.ink)
                            .multilineTextAlignment(.trailing)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(width: Self.width(of: column), alignment: .trailing)
                    }
                }
                .padding(.bottom, Theme.Spacing.xs)
                // Each row's spoken text names its figures.
                .accessibilityHidden(true)
                HeavyRule()
                ForEach(grid.rows) { row in
                    RecordGridRowView(row: row, columns: grid.columns)
                    FaintRule()
                }
            }
        }
    }

    static func width(of column: RecordGridColumn) -> CGFloat {
        column.isSmall ? Theme.RetrainingRecord.smallColumn : Theme.RetrainingRecord.figureColumn
    }
}

/// A row: its name and figures across, and under them the engine's note on it.
private struct RecordGridRowView: View {
    let row: RecordGridRow
    let columns: [RecordGridColumn]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(row.name)
                    .font(Theme.Typeface.text(weight: .semibold))
                    .foregroundStyle(Theme.Colour.ink)
                    .lineLimit(Theme.Table.wrappedLines)
                    .help(row.name)
                    .frame(minWidth: Theme.RetrainingRecord.nameMinimum, maxWidth: .infinity, alignment: .leading)
                ForEach(Array(zip(columns, row.cells).enumerated()), id: \.offset) { _, cell in
                    Text(cell.1)
                        .font(Theme.Typeface.text())
                        .foregroundStyle(Theme.Colour.ink)
                        .frame(width: RecordGridView.width(of: cell.0), alignment: .trailing)
                }
            }
            if let note = row.note {
                MutedLines(lines: [note], size: Theme.TypeSize.small)
                    .padding(.leading, Theme.RetrainingRecord.rowIndent)
            }
        }
        .padding(.vertical, Theme.Spacing.s)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spokenText)
    }
}
