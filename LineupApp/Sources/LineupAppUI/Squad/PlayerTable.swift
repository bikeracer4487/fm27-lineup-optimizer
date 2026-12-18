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

    /// The width the six columns shown beside the player panel need: name, squad, age, position and the two abilities.
    static let narrowWidth: CGFloat = {
        typealias C = Theme.Column
        return C.nameMinimum + C.squad + C.age + C.position + C.ability + C.maximumAbility
    }()

    /// The width the table needs, narrowed or not.
    static func width(narrow: Bool) -> CGFloat { narrow ? narrowWidth : leastWidth }

    /// The headings and the heavy rule under them, on the board's white so rows scroll out of sight beneath.
    struct Headings: View {
        @Binding var sort: SquadSort
        /// Beside the player panel: the first six columns only.
        var narrow = false

        var body: some View {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    heading(.name).frame(minWidth: Theme.Column.nameMinimum, maxWidth: .infinity, alignment: .leading)
                    heading(.squad).frame(width: Theme.Column.squad, alignment: .leading)
                    heading(.age).frame(width: Theme.Column.age, alignment: .trailing)
                    heading(.position).padding(.leading, Theme.Table.columnLead)
                        .frame(width: Theme.Column.position, alignment: .leading)
                    heading(.ability).frame(width: Theme.Column.ability, alignment: .leading)
                    if narrow {
                        heading(.maximumAbility)
                            .frame(minWidth: Theme.Column.maximumAbility, maxWidth: .infinity, alignment: .leading)
                    } else {
                        heading(.maximumAbility).frame(width: Theme.Column.maximumAbility, alignment: .leading)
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
            Text(String(row.currentAbility))
                .font(Theme.Typeface.text(Theme.TypeSize.button, weight: .extraBold))
                .frame(width: Theme.Column.ability, alignment: .leading)
            Text(row.maximumAbilityText)
                .font(Theme.Typeface.text(Theme.TypeSize.button, weight: .semibold))
                .frame(minWidth: Theme.Column.maximumAbility,
                       maxWidth: narrow ? .infinity : Theme.Column.maximumAbility, alignment: .leading)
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
