import LineupAppCore
import LineupEngine
import SwiftUI

/// How often one of the owner's players would start for a club he might be loaned to: the row of controls (the player,
/// the club's name, "Paste squad" and "Clear", the league and the formation), the formation's eleven tokens, each a
/// menu of the fourteen positions but the goalkeeper's, then the engine's verdict, the order at each of his positions
/// with his row marked, and the club's eleven as the tool reads it. Before a paste, or with no player chosen, the
/// engine's line saying what to do; a refused paste, the engine's sentence. Every sentence is the engine's; the sheet is
/// Core's.
public struct LoanFitScreen: View {
    let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        let sheet = LoanFitPresentation.sheet(model: model)
        ScrollView(.vertical) {
            // A plain stack, here and in each part: a lazy stack estimates its length (see `ScrollCheck`).
            VStack(alignment: .leading, spacing: Theme.LoanFit.partGap) {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    LoanFitControls(sheet: sheet, model: model)
                    LoanFitTokens(sheet: sheet, model: model)
                }
                if let problem = sheet.problem {
                    CautionLine(problem)
                        .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
                }
                if let hint = sheet.hint {
                    MutedLines(lines: [hint])
                }
                if !sheet.verdict.isEmpty {
                    LoanFitVerdict(lines: sheet.verdict)
                }
                ForEach(Array(sheet.charts.enumerated()), id: \.offset) { _, chart in
                    LoanFitChartView(chart: chart)
                }
                if !sheet.eleven.isEmpty {
                    LoanFitEleven(rows: sheet.eleven)
                }
            }
            .frame(maxWidth: Theme.LoanFit.columnMaximumWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, Theme.Spacing.l)
        }
    }
}

/// The player, the club's name with "Paste squad" and "Clear", the league and the formation, each with its label,
/// placed in rows that wrap on a narrow window.
private struct LoanFitControls: View {
    let sheet: LoanFitSheet
    let model: AppModel

    var body: some View {
        FlowLayout(spacing: Theme.LoanFit.controlGap, lineSpacing: Theme.Spacing.m) {
            labelled(LoanFitPresentation.playerLabel) {
                Picker(LoanFitPresentation.playerLabel, selection: Binding(
                    get: { sheet.playerMenu.selected },
                    set: { if let id = $0 { model.choosePlayerForLoanFit(id) } })) {
                    if sheet.playerMenu.selected == nil {
                        Text(LoanFitPresentation.choosePlayer).tag(PlayerID?.none)
                    }
                    ForEach(sheet.playerMenu.choices, id: \.id) { choice in
                        Text(choice.label).tag(PlayerID?.some(choice.id))
                    }
                }
                .labelsHidden()
                .font(Theme.Typeface.text())
                .fixedSize()
            }
            HStack(alignment: .center, spacing: Theme.Spacing.m) {
                labelled(LoanFitPresentation.clubLabel) {
                    TextField(LoanFitPresentation.clubLabel,
                              text: Binding(get: { sheet.clubField }, set: { model.setLoanFitClubName($0) }),
                              prompt: Text(sheet.clubPrompt))
                        .labelsHidden()
                        .boardField()
                        .frame(width: Theme.LoanFit.clubFieldWidth)
                }
                Button(LoanFitPresentation.pasteButton) { model.pasteLoanFitSquad() }
                    .buttonStyle(.main)
                    .fixedSize()
                    .disabled(model.isRefreshing)
                Button(LoanFitPresentation.clearButton) { model.clearLoanFitSquad() }
                    .buttonStyle(.secondary)
                    .fixedSize()
                    .disabled(!sheet.canClear)
            }
            labelled(LoanFitPresentation.leagueLabel) {
                LeaguePicker(label: LoanFitPresentation.leagueLabel, menu: sheet.leagueMenu) {
                    model.chooseLoanFitLeague($0)
                }
            }
            // A league abroad is a reputation band, with no games of its own: they are typed here.
            if let season = sheet.seasonFields {
                labelled(LoanFitPresentation.gamesLabel) {
                    CommittingTextField(label: LoanFitPresentation.gamesLabel,
                                        text: Binding(get: { season.games }, set: { model.setLoanFitGames($0) }),
                                        prompt: "")
                        .frame(width: Theme.LoanFit.seasonFieldWidth)
                }
                labelled(LoanFitPresentation.monthsLabel) {
                    CommittingTextField(label: LoanFitPresentation.monthsLabel,
                                        text: Binding(get: { season.months }, set: { model.setLoanFitMonths($0) }),
                                        prompt: "")
                        .frame(width: Theme.LoanFit.seasonFieldWidth)
                }
            }
            labelled(LoanFitPresentation.formationLabel) {
                Picker(LoanFitPresentation.formationLabel, selection: Binding(
                    get: { sheet.formationMenu.selected }, set: { model.chooseLoanFitFormation($0) })) {
                    ForEach(sheet.formationMenu.choices, id: \.self) { Text($0).tag($0) }
                }
                .labelsHidden()
                .font(Theme.Typeface.text())
                .fixedSize()
            }
        }
    }

    private func labelled(_ label: String, @ViewBuilder control: () -> some View) -> some View {
        HStack(alignment: .center, spacing: Theme.Spacing.s) {
            FieldLabel(text: label)
            control()
        }
    }
}

/// The formation's eleven positions as magnets in their lines' colours, goalkeeper first. Each but the goalkeeper's is
/// a menu of the fourteen positions.
private struct LoanFitTokens: View {
    let sheet: LoanFitSheet
    let model: AppModel

    var body: some View {
        HStack(spacing: Theme.LoanFit.tokenGap) {
            ForEach(Array(sheet.tokens.enumerated()), id: \.offset) { index, token in
                let colours = Theme.Colour.magnet(sheet.tokenLines[index])
                let magnet = Magnet(fill: colours.fill, text: colours.text, letters: token,
                                    diameter: Theme.LoanFit.tokenDiameter)
                if !sheet.tokenEditable[index] {
                    magnet
                        .help(sheet.tokenNames[index])
                        .accessibilityLabel(sheet.tokenNames[index])
                } else {
                    Menu {
                        ForEach(sheet.positionChoices, id: \.self) { choice in
                            Button(choice) { model.setLoanFitPosition(token: choice, at: index) }
                        }
                    } label: {
                        magnet
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .help(sheet.tokenNames[index])
                    .accessibilityLabel(sheet.tokenNames[index])
                }
            }
        }
        .padding(.bottom, Theme.Magnet.shadowOffset)
    }
}

/// His place in the display face, then the starts and what the Loans tab asks, in ink.
private struct LoanFitVerdict: View {
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            if let first = lines.first {
                Text(first)
                    .font(Theme.Typeface.display(Theme.TypeSize.heading))
                    .foregroundStyle(Theme.Colour.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            InkLines(lines: Array(lines.dropFirst()))
        }
        .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
        .textSelection(.enabled)
    }
}

/// A position's order: its heading over a heavy rule, then each player with his place, name and CA, and the engine's
/// note on him; the chosen player's row stands on marker blue.
private struct LoanFitChartView: View {
    let chart: LoanFitChartRows

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BoardHeading(chart.heading)
                .padding(.bottom, Theme.Spacing.xs)
            HeavyRule()
            ForEach(Array(chart.rows.enumerated()), id: \.offset) { _, row in
                LoanFitRowView(lead: Text(row.place), name: row.name, ability: row.ability, note: row.note,
                               isHim: row.isHim)
                FaintRule()
            }
        }
        .frame(maxWidth: Theme.LoanFit.tableWidth, alignment: .leading)
    }
}

/// The club's eleven: its heading over a heavy rule, then each place's token, who takes it and his CA.
private struct LoanFitEleven: View {
    let rows: [LoanFitElevenRow]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BoardHeading(LoanFitPresentation.elevenHeading)
                .padding(.bottom, Theme.Spacing.xs)
            HeavyRule()
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .center, spacing: 0) {
                    ScoutingSlotLabel(slotText: row.token, line: row.line)
                        .frame(width: Theme.LoanFit.elevenTokenColumn, alignment: .leading)
                    LoanFitRowView(lead: nil, name: row.name, ability: row.ability ?? "", note: row.note, isHim: false)
                }
                FaintRule()
            }
        }
        .frame(maxWidth: Theme.LoanFit.tableWidth, alignment: .leading)
    }
}

/// A row of a chart or of the eleven: the place when given, the name, the CA, then the note in muted ink.
private struct LoanFitRowView: View {
    let lead: Text?
    let name: String
    let ability: String
    let note: String?
    let isHim: Bool

    var body: some View {
        let ink = isHim ? Theme.Colour.markerBlue : Theme.Colour.ink
        let weight: Theme.Weight = isHim ? .bold : .regular
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if let lead {
                lead
                    .font(Theme.Typeface.text(Theme.TypeSize.body, weight: weight))
                    .foregroundStyle(ink)
                    .frame(width: Theme.LoanFit.placeColumn, alignment: .leading)
            }
            Text(name)
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: isHim ? .bold : .semibold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .help(name)
                .frame(width: Theme.LoanFit.nameColumn, alignment: .leading)
            Text(ability)
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: weight))
                .foregroundStyle(ink)
                .frame(width: Theme.LoanFit.abilityColumn, alignment: .trailing)
            Text(note ?? "")
                .font(Theme.Typeface.text(Theme.TypeSize.small))
                .foregroundStyle(Theme.Colour.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, Theme.Table.columnLead)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Theme.LoanFit.rowInset)
        .padding(.vertical, Theme.Spacing.xs)
        .frame(minHeight: Theme.LoanFit.rowHeight)
        .background(isHim ? Theme.Colour.markerBlue.opacity(Theme.LoanFit.himRowOpacity) : Color.clear)
        .accessibilityElement(children: .combine)
    }
}
