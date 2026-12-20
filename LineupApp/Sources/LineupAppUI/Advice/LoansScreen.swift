import LineupAppCore
import LineupEngine
import SwiftUI

/// Whom to loan out, where and on what terms: the line when the club's league is not known, then the sections (to
/// loan out, out on loan, better staying, not considered), each a heading over its rows. Each player's
/// lines are the engine's; under them the league menus.
public struct LoansScreen: View {
    let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        AdviceGate(state: model.adviceState, importLine: model.adviceImportLine) { report in
            LoansBody(sheet: model.loansSheet(report), model: model)
        }
    }
}

private struct LoansBody: View {
    let sheet: LoansSheet
    let model: AppModel

    var body: some View {
        ScrollView(.vertical) {
            // A plain stack, here and in each section: a lazy stack estimates its length (see `ScrollCheck`).
            VStack(alignment: .leading, spacing: Theme.Loans.partGap) {
                ForEach(sheet.sections, id: \.title) { section in
                    VStack(alignment: .leading, spacing: 0) {
                        BoardHeading(section.title, size: Theme.TypeSize.boardTitle)
                            .padding(.bottom, Theme.Spacing.s)
                        ForEach(section.rows) { row in
                            FaintRule()
                            LoansRowView(row: row, model: model)
                        }
                    }
                }
            }
            .frame(maxWidth: Theme.Loans.columnMaximumWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, Theme.Spacing.l)
        }
    }
}

/// A row: its title, then its lines indented, then a running loan's league menu.
private struct LoansRowView: View {
    let row: LoansRow
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text(row.title)
                .font(Theme.Typeface.display(Theme.TypeSize.noteHeading, weight: .bold))
                .foregroundStyle(Theme.Colour.ink)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                InkLines(lines: row.lines)
                if row.hasControls, let player = row.player {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                        if let menu = row.loanLeague {
                            FieldLabel(text: LoansPresentation.loanLeagueLabel, small: true)
                            LeagueMenu(label: LoansPresentation.loanLeagueLabel, menu: menu) {
                                model.chooseLoanLeague($0, for: player)
                            }
                        }
                    }
                }
            }
            .padding(.leading, Theme.Loans.rowIndent)
        }
        .padding(.vertical, Theme.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One menu of leagues on a screen, as the system draws a menu: Loan fit's, beside its other menus. A list of rows
/// uses `LeagueMenu`.
struct LeaguePicker: View {
    let label: String
    let menu: LoansMenu
    let choose: @MainActor (String) -> Void

    var body: some View {
        Picker(label, selection: Binding(get: { menu.selected }, set: { choose($0) })) {
            ForEach(menu.choices, id: \.self) { Text($0).tag($0) }
        }
        .labelsHidden()
        .font(Theme.Typeface.text())
        .frame(width: Theme.Loans.menuWidth, alignment: .leading)
    }
}

/// A row's menu of leagues, on Loans and on the Loan record. Drawn as a field showing the league chosen, which opens
/// the system's menu when clicked: a system pop-up button for each row built its whole menu when the screen was
/// drawn, and with 138 of them the Loan record took three and a half seconds to open (19 December 2026).
struct LeagueMenu: View {
    let label: String
    let menu: LoansMenu
    let choose: @MainActor (String) -> Void

    var body: some View {
        Button {
            ChoiceMenu.show(menu.choices, selected: menu.selected, choose: choose)
        } label: {
            HStack(alignment: .center, spacing: Theme.Spacing.s) {
                Text(menu.selected)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.up.chevron.down")
                    .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
                    .accessibilityHidden(true)
            }
            .font(Theme.Typeface.text())
            .foregroundStyle(Theme.Colour.ink)
            .padding(.horizontal, Theme.Field.horizontalPadding)
            .frame(width: Theme.Loans.menuWidth, height: Theme.Field.height, alignment: .leading)
            .background(Theme.Colour.field, in: RoundedRectangle(cornerRadius: Theme.Field.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Field.cornerRadius)
                    .strokeBorder(Theme.Colour.ink, lineWidth: Theme.Field.lineWidth)
            }
            .contentShape(RoundedRectangle(cornerRadius: Theme.Field.cornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(menu.selected)
    }
}
