import LineupAppCore
import LineupEngine
import SwiftUI

/// The squad as last imported from FMRTE: the three imports as cards on the board with what the last one did on a
/// note beside them, then the squad table with its filter and search. The whole screen scrolls, the table's headings
/// staying in view; when the board is narrower than the table, the table scrolls sideways and its headings go with it.
/// Clicking a player opens his advice in a panel beside the whole screen, which scrolls on its own; while it is open the
/// table shows only its first five columns.
public struct SquadScreen: View {
    let model: AppModel
    @Bindable var navigation: Navigation
    @State private var fit = TableFit.wide
    @Environment(\.showScreen) private var showScreen

    public init(model: AppModel, navigation: Navigation) {
        self.model = model
        self.navigation = navigation
    }

    public var body: some View {
        // The panel is built in its own view, so its many reads are observed there and a resize or a keystroke in Find
        // does not build it again.
        let isOpen = model.panelIsOpen(navigation)
        HStack(alignment: .top, spacing: 0) {
            screen(narrow: isOpen)
            if isOpen, let player = navigation.squadSelection {
                Rectangle()
                    .fill(Theme.Colour.faintRule)
                    .frame(width: Theme.PlayerPanel.ruleWidth)
                    .frame(maxHeight: .infinity)
                    .accessibilityHidden(true)
                PlayerPanelView(model: model, navigation: navigation, player: player)
            }
        }
    }

    @ViewBuilder private func screen(narrow: Bool) -> some View {
        if model.players.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                ImportPanel(model: model, navigation: navigation)
                EmptyState("No squad yet. Copy your first team in FMRTE, then import it here.")
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            ScrollView(.vertical) {
                if fit.fits(narrow: narrow) {
                    // A plain stack, so its length is exact: see `PinnedHeadingsTable`.
                    VStack(alignment: .leading, spacing: 0) {
                        top
                        PinnedHeadingsTable {
                            PlayerTable.Headings(sort: $navigation.squadSort, narrow: narrow)
                        } rows: {
                            rowsView(narrow: narrow)
                        }
                    }
                    // As wide as the list is given, never as wide as the table needs: the list's width is what says
                    // whether the table fits, and a table too wide for it would otherwise hold the list at its own
                    // width, so the narrow form below would never be chosen.
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        top
                        ScrollView(.horizontal) {
                            VStack(alignment: .leading, spacing: 0) {
                                PlayerTable.Headings(sort: $navigation.squadSort, narrow: narrow)
                                rowsView(narrow: narrow)
                            }
                            .frame(width: PlayerTable.width(narrow: narrow))
                        }
                    }
                }
            }
            .onGeometryChange(for: TableFit.self) { TableFit($0.size.width) } action: { fit = $0 }
        }
    }

    private func rowsView(narrow: Bool) -> PlayerTable.Rows {
        PlayerTable.Rows(rows: rows, sort: navigation.squadSort, narrow: narrow, chosen: navigation.squadSelection) {
            navigation.select($0)
        }
    }

    private var rows: [SquadRow] {
        model.squadRows(in: navigation.squadShown, matching: navigation.squadSearch)
    }

    /// Everything above the table.
    private var top: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            ImportPanel(model: model, navigation: navigation)
            warnings
            holiday
            titleRow
        }
        .padding(.bottom, Theme.Spacing.m)
    }

    /// The club when it is not known, with the way to set it, and the squad's warnings, on a pink note.
    @ViewBuilder private var warnings: some View {
        let listed = model.listedSquadWarnings
        if model.clubLine.needsSettings || !listed.isEmpty {
            WarningNote(tilt: NoteTilt.degrees(at: 1)) {
                if model.clubLine.needsSettings {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                        Text(model.clubLine.text)
                            .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                        Button("Set your club's name") { showScreen(.settings) }
                            .buttonStyle(.onNote)
                    }
                }
                ForEach(listed, id: \.self) { warning in
                    Text(warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: Theme.Sticky.noticeMaximumWidth, alignment: .leading)
        }
    }

    /// The players Rest says to send on a week's holiday, on a pink note of their own, in the engine's words.
    @ViewBuilder private var holiday: some View {
        if let note = model.holidayNote {
            WarningNote(tilt: NoteTilt.degrees(at: 2)) {
                Text(note.heading)
                    .font(Theme.Typeface.display(Theme.TypeSize.noteHeading))
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(note.lines, id: \.self) { line in
                    Text(line)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: Theme.Sticky.noticeMaximumWidth, alignment: .leading)
        }
    }

    /// The squads to show, and the search.
    private var titleRow: some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.m) {
            BoardTabs(choices: [(Squad?.none, "All squads")] + Squad.allCases.map { (Squad?.some($0), $0.displayName) },
                      selection: $navigation.squadShown)
        } trailing: {
            HStack(spacing: Theme.Spacing.s) {
                Text("Find")
                    .foregroundStyle(Theme.Colour.mutedInk)
                TextField("Find", text: $navigation.squadSearch, prompt: Text("A player's name"))
                    .labelsHidden()
                    .boardField()
                    .frame(width: Theme.Layout.searchFieldWidth)
            }
        }
    }
}

/// Which form of the table the list's width holds: every column, only the five beside the panel, or neither. Kept as
/// this rather than the width, so the screen is drawn again only when a resize crosses a threshold.
private enum TableFit: Equatable {
    case wide, narrow, neither

    init(_ width: CGFloat) {
        self = width >= PlayerTable.leastWidth ? .wide : width >= PlayerTable.narrowWidth ? .narrow : .neither
    }

    func fits(narrow: Bool) -> Bool {
        switch self {
        case .wide: true
        case .narrow: narrow
        case .neither: false
        }
    }
}
