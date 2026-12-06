import LineupAppCore
import LineupEngine
import SwiftUI

/// The squad table written on the board: its headings over a heavy rule, then a row for each player with faint rules
/// between. Clicking a heading sorts by it, and clicking it again turns the order round. The screen lays the parts
/// out, so the headings can stay in view as the rows scroll.
enum PlayerTable {
    /// The width every column needs.
    static let leastWidth: CGFloat = narrowWidth + 2 * Theme.Column.meter + Theme.Column.jadedness
        + Theme.Column.statusMinimum

    /// The width the five columns shown beside the player panel need: name, squad, age, position and ability.
    static let narrowWidth: CGFloat = {
        typealias C = Theme.Column
        return C.nameMinimum + C.squad + C.age + C.position + C.ability
    }()

    /// The width the table needs, narrowed or not.
    static func width(narrow: Bool) -> CGFloat { narrow ? narrowWidth : leastWidth }

    /// The headings and the heavy rule under them, on the board's white so rows scroll out of sight beneath.
    struct Headings: View {
        @Binding var sort: SquadSort
        /// Beside the player panel: the five columns only.
        var narrow = false

        var body: some View {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    heading(.name).frame(minWidth: Theme.Column.nameMinimum, maxWidth: .infinity, alignment: .leading)
                    heading(.squad).frame(width: Theme.Column.squad, alignment: .leading)
                    heading(.age).frame(width: Theme.Column.age, alignment: .trailing)
                    heading(.position).padding(.leading, Theme.Table.columnLead)
                        .frame(width: Theme.Column.position, alignment: .leading)
                    if narrow {
                        heading(.ability).frame(minWidth: Theme.Column.ability, maxWidth: .infinity, alignment: .leading)
                    } else {
                        heading(.ability).frame(width: Theme.Column.ability, alignment: .leading)
                        heading(.condition).frame(width: Theme.Column.meter, alignment: .leading)
                        heading(.sharpness).frame(width: Theme.Column.meter, alignment: .leading)
                        heading(.jadedness).frame(width: Theme.Column.jadedness, alignment: .trailing)
                        heading(.status).padding(.leading, Theme.Table.columnLead)
                            .frame(minWidth: Theme.Column.statusMinimum, maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(height: Theme.Table.headingHeight)
                HeavyRule()
            }
            .background(Theme.Colour.board)
        }

        private func heading(_ column: SquadColumn) -> some View {
            Button { sort = sort.choosing(column) } label: {
                HStack(spacing: Theme.Spacing.xxs) {
                    Text(column.title)
                        .lineLimit(1)
                        .minimumScaleFactor(Theme.Pitch.labelMinimumScale)
                    if sort.column == column {
                        Image(systemName: sort.ascending ? "chevron.up" : "chevron.down")
                            .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
                    }
                }
                .font(Theme.Typeface.text(Theme.TypeSize.caption, weight: .extraBold))
                .foregroundStyle(Theme.Colour.ink)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(column.sortHelp)
            .accessibilityAddTraits(sort.column == column ? .isSelected : [])
        }
    }

    /// A row for each player, in the sort's order, with a faint rule under each. Clicking a row chooses its player for
    /// the panel, or closes the panel when he is already chosen.
    struct Rows: View {
        let rows: [SquadRow]
        let sort: SquadSort
        var narrow = false
        var chosen: PlayerID? = nil
        var choose: (PlayerID) -> Void = { _ in }

        var body: some View {
            ForEach(SquadRow.sorted(rows, using: sort.comparators)) { row in
                PlayerRow(row: row, narrow: narrow, isChosen: chosen == row.id) { choose(row.id) }
                FaintRule()
            }
        }
    }
}

/// One player's row, a button that chooses him for the panel; the chosen row is washed in marker blue.
struct PlayerRow: View {
    let row: SquadRow
    var narrow = false
    var isChosen = false
    var choose: () -> Void = {}

    var body: some View {
        Button(action: choose) { cells }
            .buttonStyle(.plain)
            .background(isChosen ? Theme.PlayerPanel.chosenRow : Color.clear)
            .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }

    private var cells: some View {
        HStack(spacing: 0) {
            Text(row.name)
                .font(Theme.Typeface.display(Theme.TypeSize.noteHeading, weight: .bold))
                .lineLimit(1)
                .help(row.name)
                .frame(minWidth: Theme.Column.nameMinimum, maxWidth: .infinity, alignment: .leading)
            Text(row.squadName)
                .foregroundStyle(Theme.Colour.mutedInk)
                .frame(width: Theme.Column.squad, alignment: .leading)
            Text(String(row.age))
                .frame(width: Theme.Column.age, alignment: .trailing)
            HStack(spacing: Theme.Spacing.s) {
                if let line = row.line {
                    Magnet.table(line)
                        .accessibilityHidden(true)
                }
                Text(row.positions)
                    .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .semibold))
                    .lineLimit(1)
            }
            .padding(.leading, Theme.Table.columnLead)
            .frame(width: Theme.Column.position, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs + Theme.Spacing.xxs) {
                Text(String(row.currentAbility))
                    .font(Theme.Typeface.text(Theme.TypeSize.button, weight: .extraBold))
                Text("of a possible")
                    .foregroundStyle(Theme.Colour.mutedInk)
                Text(String(row.potentialAbility))
                    .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .semibold))
            }
            .lineLimit(1)
            .frame(minWidth: Theme.Column.ability, maxWidth: narrow ? .infinity : Theme.Column.ability, alignment: .leading)
            if !narrow { wideCells }
        }
        .font(Theme.Typeface.text())
        .foregroundStyle(Theme.Colour.ink)
        .frame(height: Theme.Table.rowHeight)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// The columns the narrowed table leaves out; the panel's head shows them.
    @ViewBuilder private var wideCells: some View {
            MeterView(meter: row.conditionMeter, text: row.conditionText)
                .frame(width: Theme.Column.meter, alignment: .leading)
            MeterView(meter: row.sharpnessMeter, text: row.sharpnessText)
                .frame(width: Theme.Column.meter, alignment: .leading)
            Text(row.jadednessText)
                .foregroundStyle(Theme.Colour.mutedInk)
                .frame(width: Theme.Column.jadedness, alignment: .trailing)
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(row.stamps, id: \.self) { StampView(stamp: $0) }
            }
            .padding(.leading, Theme.Table.columnLead)
            .frame(minWidth: Theme.Column.statusMinimum, maxWidth: .infinity, alignment: .leading)
            .clipped()
    }
}
