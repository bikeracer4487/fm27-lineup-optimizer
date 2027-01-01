import LineupAppCore
import LineupEngine
import SwiftUI
import UniformTypeIdentifiers

/// Where the Loan record starts: its measure and whether every player's months are open. The app starts with the
/// default; the pictures choose.
public struct LoanRecordStart: Sendable {
    public var measure: LoanRecordMeasure
    public var allOpen: Bool

    public init(measure: LoanRecordMeasure = .ability, allOpen: Bool = false) {
        self.measure = measure
        self.allOpen = allOpen
    }
}

/// How players developed on loan against how players of their age and room developed at home, from the kept imports:
/// the engine's heading; the choice of ability or the sum of the attributes; the figures by league and by playing time,
/// each with its counts beside it; each club's league for each season, with "Read leagues from a sheet…"; and each
/// player with loan months, his line and, opened, his months. The kept imports are read when the screen is first shown
/// after an import, or opened again after a read that failed, the line saying how many while they are; every sentence
/// is the engine's.
public struct LoanRecordScreen: View {
    let model: AppModel
    @Bindable var navigation: Navigation
    @State private var choosingSheet = false

    public init(model: AppModel, navigation: Navigation) {
        self.model = model
        self.navigation = navigation
    }

    public var body: some View {
        Group {
            switch model.loanRecordState {
            case .notRead:
                Color.clear
            case .reading(let imports):
                MutedLines(lines: [LoanRecordPresentation.readingLine(imports: imports)])
            case .failed(let sentence):
                CautionLine(sentence)
                    .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
            case .ready(let report):
                LoanRecordBody(sheet: model.loanRecordSheet(report, measure: navigation.loanRecordMeasure),
                               model: model, navigation: navigation) { choosingSheet = true }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        // Run when the tab opens and again when an import drops the record while it shows; Core decides whether to read.
        .task(id: model.loanRecordIsUnread) { await model.loanRecordShown() }
        .fileImporter(isPresented: $choosingSheet, allowedContentTypes: [.commaSeparatedText]) { result in
            if case .success(let url) = result { model.readClubLeagueSheet(file: url) }
        }
    }
}

private struct LoanRecordBody: View {
    let sheet: LoanRecordSheet
    let model: AppModel
    @Bindable var navigation: Navigation
    let chooseSheet: () -> Void

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView(.vertical) {
                // Plain stacks throughout: a lazy stack estimates its length (see `ScrollCheck`).
                VStack(alignment: .leading, spacing: Theme.LoanRecord.partGap) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        InkLines(lines: [sheet.heading])
                            .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
                        BoardTabs(choices: LoanRecordPresentation.measures.map {
                            ($0, LoanRecordPresentation.measureLabel($0))
                        }, selection: $navigation.loanRecordMeasure)
                    }
                    RecordTable(table: sheet.byLeague, columns: sheet.columns)
                    RecordTable(table: sheet.byPlayingTime, columns: sheet.columns)
                    ClubLeagues(rows: sheet.clubSeasons, model: model, chooseSheet: chooseSheet)
                    RecordPlayers(rows: sheet.players, navigation: navigation)
                }
                .frame(maxWidth: Theme.LoanRecord.columnMaximumWidth, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, Theme.Spacing.l)
            }
            .onAppear {
                // The panel's link: his months are open; they are brought into sight once.
                if let player = navigation.loanRecordFocus {
                    scroller.scrollTo(player, anchor: .top)
                    navigation.loanRecordFocus = nil
                }
            }
        }
    }
}

/// One of the two tables: its heading, the columns' labels over a heavy rule, then a row for each league or band.
private struct RecordTable: View {
    let table: LoanRecordTable
    let columns: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BoardHeading(table.heading, size: Theme.TypeSize.boardTitle)
                .padding(.bottom, Theme.Spacing.s)
            HStack(alignment: .bottom, spacing: 0) {
                Color.clear
                    .frame(minWidth: Theme.LoanRecord.nameMinimum, maxWidth: .infinity, maxHeight: 0)
                ForEach(Array(columns.enumerated()), id: \.offset) { index, text in
                    Text(text)
                        .font(Theme.Typeface.text(Theme.TypeSize.caption, weight: .extraBold))
                        .foregroundStyle(Theme.Colour.ink)
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: RecordTable.width(ofColumn: index), alignment: .trailing)
                }
            }
            .padding(.bottom, Theme.Spacing.xs)
            HeavyRule()
            ForEach(table.rows) { row in
                RecordRow(row: row)
                FaintRule()
            }
        }
    }

    /// Months, players, the change, the baseline, the months compared, the difference.
    static func width(ofColumn index: Int) -> CGFloat {
        switch index {
        case 0, 1: Theme.LoanRecord.countColumn
        case 4: Theme.LoanRecord.comparedColumn
        default: Theme.LoanRecord.figureColumn
        }
    }
}

/// A row: its name and figures across, and under them the engine's notes on it. A row whose figures do not count shows
/// its counts, then the engine's "(not counted)" from the change's column on, clear of the counts.
private struct RecordRow: View {
    let row: LoanRecordTableRow

    var body: some View {
        let figures = row.isCounted
            ? [row.months, row.players, row.change, row.baseline, row.compared, row.difference]
            : [row.months, row.players]
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(row.name)
                    .font(Theme.Typeface.text(weight: .semibold))
                    .foregroundStyle(Theme.Colour.ink)
                    .lineLimit(Theme.Table.wrappedLines)
                    .help(row.name)
                    .frame(minWidth: Theme.LoanRecord.nameMinimum, maxWidth: .infinity, alignment: .leading)
                ForEach(Array(figures.enumerated()), id: \.offset) { index, figure in
                    Text(figure)
                        .font(Theme.Typeface.text())
                        .foregroundStyle(Theme.Colour.ink)
                        .frame(width: RecordTable.width(ofColumn: index), alignment: .trailing)
                }
                if !row.isCounted {
                    Text(row.change)
                        .font(Theme.Typeface.text())
                        .foregroundStyle(Theme.Colour.mutedInk)
                        .padding(.leading, Theme.Table.columnLead)
                        .frame(width: (2..<6).map(RecordTable.width(ofColumn:)).reduce(0, +), alignment: .leading)
                }
            }
            if !row.notes.isEmpty {
                MutedLines(lines: row.notes, size: Theme.TypeSize.small)
                    .padding(.leading, Theme.LoanRecord.rowIndent)
            }
        }
        .padding(.vertical, Theme.Spacing.s)
        .accessibilityElement(children: .combine)
    }
}

/// Each club and season a player was on loan at, with its league's menu; "Read leagues from a sheet…" beside the
/// heading.
private struct ClubLeagues: View {
    let rows: [LoanRecordClubSeasonRow]
    let model: AppModel
    let chooseSheet: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.l) {
                BoardHeading(LoanRecordPresentation.clubLeaguesHeading, size: Theme.TypeSize.boardTitle)
                Button(LoanRecordPresentation.readSheetTitle, action: chooseSheet)
                    .buttonStyle(.secondary)
                    .fixedSize()
            }
            .padding(.bottom, Theme.Spacing.s)
            ForEach(rows) { row in
                FaintRule()
                HStack(alignment: .center, spacing: Theme.Spacing.m) {
                    Text(row.title)
                        .font(Theme.Typeface.text())
                        .foregroundStyle(Theme.Colour.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    LeagueMenu(label: row.title, menu: row.league) { model.chooseClubLeague($0, for: row.clubSeason) }
                }
                .padding(.vertical, Theme.Spacing.xs)
            }
        }
        .frame(maxWidth: Theme.LoanRecord.clubListWidth, alignment: .leading)
    }
}

/// Each player with loan months: a click on his name opens or closes his months under it.
private struct RecordPlayers: View {
    let rows: [LoanRecordPlayerRow]
    @Bindable var navigation: Navigation

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BoardHeading(LoanRecordPresentation.playersHeading, size: Theme.TypeSize.boardTitle)
                .padding(.bottom, Theme.Spacing.s)
            ForEach(rows) { row in
                let isOpen = navigation.loanRecordOpen.contains(row.id)
                FaintRule()
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Button { navigation.toggleLoanRecordRow(row.id) } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 0) {
                            Disclosure(isOpen: isOpen)
                            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                                Text(row.name)
                                    .font(Theme.Typeface.display(Theme.TypeSize.noteHeading, weight: .bold))
                                    .foregroundStyle(Theme.Colour.ink)
                                if let summary = row.summary {
                                    Text(summary)
                                        .font(Theme.Typeface.text(Theme.TypeSize.small))
                                        .foregroundStyle(Theme.Colour.mutedInk)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                ForEach(row.expectationLines, id: \.self) { line in
                                    Text(line)
                                        .font(Theme.Typeface.text(Theme.TypeSize.small))
                                        .foregroundStyle(Theme.Colour.mutedInk)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(RemovalPresentation.openText(isOpen))
                    if isOpen {
                        InkLines(lines: row.months)
                            .padding(.leading, Theme.Scouting.disclosureColumn + Theme.LoanRecord.rowIndent)
                    }
                }
                .padding(.vertical, Theme.Spacing.m)
                .id(row.id)
            }
        }
    }
}
