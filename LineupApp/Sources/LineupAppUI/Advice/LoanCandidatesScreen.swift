import LineupAppCore
import SwiftUI

/// Which players' bids Loan candidates opens with, for the pictures and the scroll check.
public struct LoanCandidatesStart: Sendable {
    public enum Open: Sendable { case none, first, all }
    public var open: Open

    public init(open: Open = .none) { self.open = open }

    func opened(_ sheet: @autoclosure () -> LoanCandidatesSheet) -> LoanCandidatesOpen {
        switch open {
        case .none: LoanCandidatesOpen()
        case .first: .opened(sheet(), all: false)
        case .all: .opened(sheet(), all: true)
        }
    }
}

/// Every club bidding to loan one of the owner's players: "Read bids" and "Fetch all" with the day they were gathered,
/// the clubs that could take two players of one position, then each player with his best bid, a click on whom lists his
/// bids, best first, and the clubs that cannot suit him folded under them. A click on a bid shows how its figure was
/// reached. Every sentence is the engine's; the sheet is Core's.
public struct LoanCandidatesScreen: View {
    let model: AppModel
    @Bindable var navigation: Navigation

    public init(model: AppModel, navigation: Navigation) {
        self.model = model
        self.navigation = navigation
    }

    public var body: some View {
        let sheet = LoanCandidatesPresentation.sheet(model: model)
        ScrollView(.vertical) {
            // A plain stack, here and in each part: a lazy stack estimates its length (see `ScrollCheck`).
            VStack(alignment: .leading, spacing: Theme.LoanCandidates.partGap) {
                LoanCandidatesHeader(sheet: sheet, model: model)
                if let report = model.lastRefresh {
                    RefreshNote(model: model, report: report)
                }
                if let problem = sheet.problem { caution(problem) }
                if let hint = sheet.hint { MutedLines(lines: [hint]) }
                if let dated = sheet.datedLine { caution(dated) }
                if !sheet.clashes.isEmpty {
                    LoanClashes(lines: sheet.clashes, isOpen: $navigation.loanCandidatesOpen.clashes)
                }
                if !sheet.notes.isEmpty { MutedLines(lines: sheet.notes, size: Theme.TypeSize.caption) }
                if !sheet.players.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        HeavyRule()
                        ForEach(sheet.players) { player in
                            LoanCandidatesPlayer(player: player, model: model, open: $navigation.loanCandidatesOpen)
                            FaintRule()
                        }
                    }
                }
            }
            .frame(maxWidth: Theme.LoanCandidates.columnMaximumWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, Theme.Spacing.l)
        }
    }

    private func caution(_ line: String) -> some View {
        CautionLine(line).frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
    }
}

/// The buttons, what was gathered and, while squads are fetched, which.
private struct LoanCandidatesHeader: View {
    let sheet: LoanCandidatesSheet
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            FlowLayout(spacing: Theme.Spacing.m, lineSpacing: Theme.Spacing.s) {
                Button(LoanCandidatesPresentation.readButton) { model.readLoanBids() }
                    .buttonStyle(.main)
                    .fixedSize()
                    .disabled(model.isRefreshing)
                if let title = sheet.fetchAllTitle {
                    Button(title) { Task { await model.fetchAllLoanSquads() } }
                        .buttonStyle(.secondary)
                        .fixedSize()
                        .disabled(model.isRefreshing)
                }
                if let gathered = sheet.gathered {
                    FieldLabel(text: gathered)
                }
            }
            if let progress = model.opponentsProgress {
                MutedLines(lines: [progress.line], size: Theme.TypeSize.caption)
            }
        }
    }
}

/// The clubs that could take two of his players of one position: the first few, and the rest when asked.
private struct LoanClashes: View {
    let lines: [String]
    @Binding var isOpen: Bool

    var body: some View {
        let first = LoanCandidatesPresentation.clashesShownAtFirst
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            ForEach(Array((isOpen ? lines[...] : lines.prefix(first)).enumerated()), id: \.offset) { _, line in
                CautionLine(line)
            }
            if lines.count > first, !isOpen {
                Button(LoanCandidatesPresentation.moreClashes(lines.count - first)) { isOpen = true }
                    .buttonStyle(.secondary)
                    .fixedSize()
            }
        }
        .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
    }
}

/// A player's line, a click on which lists his bids.
private struct LoanCandidatesPlayer: View {
    let player: LoanCandidatesPlayerSection
    let model: AppModel
    @Binding var open: LoanCandidatesOpen

    var body: some View {
        let isOpen = open.players.contains(player.id)
        VStack(alignment: .leading, spacing: 0) {
            Button { open.players.toggle(player.id) } label: {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Chevron(isOpen: isOpen)
                    VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                        Text(player.name)
                            .font(Theme.Typeface.display(Theme.TypeSize.noteHeading, weight: .bold))
                            .foregroundStyle(Theme.Colour.ink)
                        Text([player.facts, player.bidsLabel].compactMap { $0 }.joined(separator: " · "))
                            .font(Theme.Typeface.text(Theme.TypeSize.small))
                            .foregroundStyle(Theme.Colour.mutedInk)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(player.best)
                        .font(Theme.Typeface.text(weight: player.hasBest ? .bold : .regular))
                        .foregroundStyle(player.hasBest ? Theme.Colour.markerBlue : Theme.Colour.mutedInk)
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.vertical, Theme.Spacing.s)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(RemovalPresentation.openText(isOpen))
            if isOpen {
                VStack(alignment: .leading, spacing: 0) {
                    if !player.rows.isEmpty { LoanCandidateHeadings() }
                    ForEach(player.rows) { row in
                        FaintRule()
                        LoanCandidateRowView(row: row, model: model, isOpen: open.bids.contains(row.id)) { open.bids.toggle(row.id) }
                    }
                    if let title = player.unsuitableTitle {
                        FaintRule()
                        let shown = open.unsuitable.contains(player.id)
                        Button { open.unsuitable.toggle(player.id) } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 0) {
                                Chevron(isOpen: shown)
                                Text(title)
                                    .font(Theme.Typeface.text(weight: .semibold))
                                    .foregroundStyle(Theme.Colour.mutedInk)
                            }
                            .frame(maxWidth: .infinity, minHeight: Theme.LoanCandidates.rowHeight, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(RemovalPresentation.openText(shown))
                        if shown {
                            ForEach(player.unsuitable) { row in
                                FaintRule()
                                LoanCandidateRowView(row: row, model: model, isOpen: open.bids.contains(row.id)) { open.bids.toggle(row.id) }
                            }
                        }
                    }
                }
                .padding(.leading, Theme.LoanCandidates.disclosureColumn)
                .padding(.bottom, Theme.Spacing.m)
            }
        }
    }
}

private struct Chevron: View {
    let isOpen: Bool

    var body: some View {
        Image(systemName: isOpen ? "chevron.down" : "chevron.right")
            .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
            .foregroundStyle(Theme.Colour.mutedInk)
            .frame(width: Theme.LoanCandidates.disclosureColumn, alignment: .leading)
            .accessibilityHidden(true)
    }
}

/// The columns of a bid, for the headings and the rows.
private struct LoanCandidateColumns<Club: View, Cell: View, Action: View>: View {
    @ViewBuilder let club: () -> Club
    /// The league, the games, the starts, the growth and the day, by their place.
    @ViewBuilder let cell: (Int) -> Cell
    @ViewBuilder let action: () -> Action

    var body: some View {
        HStack(alignment: .center, spacing: Theme.LoanCandidates.columnGap) {
            club().frame(minWidth: Theme.LoanCandidates.clubMinimum, maxWidth: .infinity, alignment: .leading)
            cell(0).frame(minWidth: Theme.LoanCandidates.leagueMinimum, maxWidth: .infinity, alignment: .leading)
            cell(1).frame(width: Theme.LoanCandidates.gamesColumn, alignment: .leading)
            cell(2).frame(width: Theme.LoanCandidates.startsColumn, alignment: .leading)
            cell(3).frame(width: Theme.LoanCandidates.growthColumn, alignment: .leading)
            cell(4).frame(width: Theme.LoanCandidates.squadColumn, alignment: .leading)
            action().frame(width: Theme.LoanCandidates.buttonColumn, alignment: .trailing)
        }
    }
}

private struct LoanCandidateHeadings: View {
    var body: some View {
        LoanCandidateColumns {
            heading(0).padding(.leading, Theme.LoanCandidates.disclosureColumn)
        } cell: { heading($0 + 1) } action: { Color.clear.frame(height: 0) }
            .padding(.vertical, Theme.Spacing.xs)
    }

    private func heading(_ index: Int) -> some View {
        Text(LoanCandidatesPresentation.columns[index])
            .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
            .foregroundStyle(Theme.Colour.mutedInk)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// One bid: the columns, why it cannot be used under them, and when open how its figure was reached. The best stands on
/// marker blue; one that could take another of his players of the position has a caution's triangle.
private struct LoanCandidateRowView: View {
    let row: LoanCandidateRow
    let model: AppModel
    let isOpen: Bool
    let toggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LoanCandidateColumns {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Chevron(isOpen: isOpen)
                    Text(row.name)
                        .font(Theme.Typeface.text(weight: row.isBest ? .bold : .semibold))
                        .foregroundStyle(row.isBest ? Theme.Colour.markerBlue : Theme.Colour.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if row.clashes {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
                            .foregroundStyle(Theme.Colour.markerAmber)
                            .padding(.leading, Theme.Spacing.xs)
                            .help(LoanCandidatesPresentation.clashHelp)
                            .accessibilityLabel(LoanCandidatesPresentation.clashHelp)
                    }
                }
            } cell: { index in
                Text([row.league, row.games, row.starts, row.growth, row.squad][index])
                    .font(Theme.Typeface.text(weight: (index == 2 || index == 3) && row.isBest ? .bold : .regular))
                    .foregroundStyle(Theme.Colour.ink)
                    .fixedSize(horizontal: false, vertical: true)
            } action: {
                Button(LoanCandidatesPresentation.fetchButton) { Task { await model.fetchLoanSquad(club: row.club) } }
                    .buttonStyle(.secondary)
                    .fixedSize()
                    .disabled(model.isRefreshing)
                    .accessibilityLabel("\(LoanCandidatesPresentation.fetchButton) \(row.name)")
            }
            .frame(minHeight: Theme.LoanCandidates.rowHeight)
            .padding(.vertical, Theme.Spacing.xxs)
            .contentShape(Rectangle())
            .onTapGesture(perform: toggle)
            .accessibilityAction(named: RemovalPresentation.clickHelp(isOpen), toggle)
            if let caution = row.caution {
                CautionLine(caution)
                    .padding(.leading, Theme.LoanCandidates.disclosureColumn)
                    .padding(.bottom, Theme.Spacing.s)
            }
            if let reason = row.reason {
                MutedLines(lines: [reason], size: Theme.TypeSize.small)
                    .padding(.leading, Theme.LoanCandidates.disclosureColumn)
                    .padding(.bottom, Theme.Spacing.s)
            }
            if isOpen {
                InkLines(lines: row.detail)
                    .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
                    .padding(.leading, Theme.LoanCandidates.disclosureColumn)
                    .padding(.bottom, Theme.Spacing.m)
            }
        }
        .background(row.isBest ? Theme.Colour.markerBlue.opacity(Theme.LoanCandidates.bestRowOpacity) : Color.clear)
    }
}

private extension Set {
    mutating func toggle(_ member: Element) {
        if remove(member) == nil { insert(member) }
    }
}
