import LineupAppCore
import LineupEngine
import SwiftUI

/// The Squad plan tab: the elevens this tool expects one or two seasons on, and what the players in them should start
/// learning. The switch chooses how far ahead; then the steps to start, those under way and those for players out on
/// loan, as cards; the two elevens in a table; who of today's elevens is in neither; and what was turned down.
struct SquadPlanTab: View {
    let model: AppModel
    @Bindable var navigation: Navigation

    var body: some View {
        let seasons = Binding(get: { navigation.squadPlanSeasons }, set: { navigation.showSquadPlan(seasons: $0) })
        AdviceGate(state: model.adviceState, importLine: model.adviceImportLine) {
            BoardTabs(choices: SquadPlanPresentation.horizons.map { ($0.seasons, $0.title) }, selection: seasons)
        } content: { _ in
            switch model.squadPlanSheet(seasons: navigation.squadPlanSeasons) {
            case .notReady:
                EmptyView()
            case .failed(let lines):
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { CautionLine($0.element) }
                }
                .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
            case .ready(let content):
                SquadPlanBody(content: content, model: model)
                    .frame(maxWidth: Theme.Training.columnMaximumWidth, alignment: .leading)
            }
        }
    }
}

private struct SquadPlanBody: View {
    let content: SquadPlanContent
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Training.partGap) {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                InkLines(lines: [content.intro])
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    ForEach(Array(content.notes.enumerated()), id: \.offset) { note in
                        Text(note.element)
                            .font(Theme.Typeface.text(Theme.TypeSize.caption))
                            .foregroundStyle(Theme.Colour.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let empty = content.emptyText {
                    Text(empty)
                        .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                        .foregroundStyle(Theme.Colour.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Theme.Spacing.s)
                }
            }
            ForEach(content.parts) { part in
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    BoardHeading(part.heading, size: Theme.TypeSize.boardTitle)
                    switch part {
                    case .steps(_, let cards):
                        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                            ForEach(cards) { card in
                                SquadPlanCardView(card: card,
                                                  start: { model.startPlanStep(card.choice, seasons: content.seasons) },
                                                  notHim: { model.turnDownPlanStep(card.choice, seasons: content.seasons) })
                            }
                        }
                    case .elevens(let table):
                        SquadPlanTableView(table: table)
                    case .leftOut(let lines):
                        InkLines(lines: lines)
                    case .turnedDown(let rows):
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(rows) { row in
                                WrappingRow(alignment: .center, spacing: Theme.Spacing.xl) {
                                    Text(row.text)
                                        .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                                        .foregroundStyle(Theme.Colour.ink)
                                        .fixedSize(horizontal: false, vertical: true)
                                } trailing: {
                                    Button(SquadPlanPresentation.allowAgainTitle) { model.allowPlanStepAgain(row.choice) }
                                        .buttonStyle(.secondary)
                                        .fixedSize()
                                }
                                .padding(.vertical, Theme.Spacing.s)
                                FaintRule()
                            }
                        }
                    }
                }
            }
        }
    }
}

/// One step on a card: his name and age, where the plan has him, then the engine's lines and cautions, with Start and
/// Not him at the card's top corner, or under the words when the card is too narrow for both. A step under way has no
/// button, and one for a player out on loan only Not him.
private struct SquadPlanCardView: View {
    let card: SquadPlanCard
    let start: () -> Void
    let notHim: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: Theme.Spacing.xl) {
                details
                    .frame(minWidth: Theme.Training.cardWordsMinimumWidth, idealWidth: Theme.Training.cardWordsMinimumWidth,
                           maxWidth: .infinity, alignment: .leading)
                buttons
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                details
                buttons
            }
        }
        .padding(Theme.Card.padding + Theme.Spacing.xxs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .boardCard()
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text(card.title)
                .font(Theme.Typeface.display(Theme.TypeSize.heading, weight: .bold))
                .lineLimit(Theme.Training.nameLines)
                .fixedSize(horizontal: false, vertical: true)
            if let place = card.lines.first {
                Text(place)
                    .font(Theme.Typeface.text(Theme.TypeSize.noteHeading, weight: .extraBold))
                    .foregroundStyle(Theme.Colour.markerBlue)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                // Keyed by place, so two identical sentences are both shown.
                ForEach(Array(card.lines.dropFirst().enumerated()), id: \.offset) { line in
                    Text(line.element)
                        .font(Theme.Typeface.text())
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(Array(card.cautions.enumerated()), id: \.offset) { CautionLine($0.element) }
            }
        }
        .foregroundStyle(Theme.Colour.ink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.spokenText)
    }

    @ViewBuilder private var buttons: some View {
        if card.canStart || card.canTurnDown {
            HStack(spacing: Theme.Spacing.s) {
                if card.canStart {
                    Button(SquadPlanPresentation.startTitle, action: start)
                        .buttonStyle(.main)
                }
                if card.canTurnDown {
                    Button(SquadPlanPresentation.notHimTitle, action: notHim)
                        .buttonStyle(.secondary)
                }
            }
            .fixedSize()
        }
    }
}

/// The two elevens then: a row a slot, side by side when the width allows and one under the other when it does not.
private struct SquadPlanTableView: View {
    let table: SquadPlanTable

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            ViewThatFits(in: .horizontal) {
                rows(first: true, second: true)
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    rows(first: true, second: false)
                    rows(first: false, second: true)
                }
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                ForEach(Array(table.legend.enumerated()), id: \.offset) { line in
                    Text(line.element)
                        .font(Theme.Typeface.text(Theme.TypeSize.small))
                        .foregroundStyle(Theme.Colour.mutedInk)
                }
            }
        }
    }

    private func rows(first: Bool, second: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.SquadPlan.elevenGap) {
                heading(SquadPlanPresentation.placeHeading)
                    .frame(width: Theme.SquadPlan.placeWidth, alignment: .leading)
                if first { elevenHeading(SquadPlanPresentation.firstHeading) }
                if second { elevenHeading(SquadPlanPresentation.secondHeading) }
            }
            .padding(.vertical, Theme.SquadPlan.rowPadding)
            .accessibilityHidden(true)
            FaintRule()
            ForEach(table.rows) { row in
                HStack(alignment: .firstTextBaseline, spacing: Theme.SquadPlan.elevenGap) {
                    Text(row.place)
                        .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                        .foregroundStyle(Theme.Colour.ink)
                        .frame(width: Theme.SquadPlan.placeWidth, alignment: .leading)
                    if first { cell(row.first) }
                    if second { cell(row.second) }
                }
                .padding(.vertical, Theme.SquadPlan.rowPadding)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.spokenText)
                FaintRule()
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(Theme.Typeface.text(Theme.TypeSize.caption, weight: .bold))
            .foregroundStyle(Theme.Colour.mutedInk)
    }

    private func elevenHeading(_ title: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.SquadPlan.columnGap) {
            heading(title).frame(width: Theme.SquadPlan.nameWidth, alignment: .leading)
            heading(SquadPlanPresentation.ageHeading).frame(width: Theme.SquadPlan.ageWidth, alignment: .trailing)
            heading(SquadPlanPresentation.ratingHeading).frame(width: Theme.SquadPlan.ratingWidth, alignment: .trailing)
        }
    }

    private func cell(_ cell: SquadPlanCell?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.SquadPlan.columnGap) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.SquadPlan.markGap) {
                Text(cell?.name ?? SquadPlanPresentation.nobody)
                    .font(Theme.Typeface.text(Theme.TypeSize.body, weight: cell == nil ? .regular : .semibold))
                    .foregroundStyle(cell == nil ? Theme.Colour.mutedInk : Theme.Colour.ink)
                    .lineLimit(Theme.Training.nameLines)
                    .fixedSize(horizontal: false, vertical: true)
                if cell?.learns == true {
                    Text(SquadPlanPresentation.learnsMark)
                        .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .extraBold))
                        .foregroundStyle(Theme.Colour.markerBlue)
                }
                if cell?.isOnLoan == true {
                    Text(SquadPlanPresentation.onLoanMark)
                        .font(Theme.Typeface.text(Theme.TypeSize.small))
                        .foregroundStyle(Theme.Colour.mutedInk)
                }
            }
            .frame(width: Theme.SquadPlan.nameWidth, alignment: .leading)
            Text(cell?.ageText ?? "")
                .font(Theme.Typeface.text(Theme.TypeSize.body))
                .foregroundStyle(Theme.Colour.mutedInk)
                .frame(width: Theme.SquadPlan.ageWidth, alignment: .trailing)
            Text(cell?.ratingText ?? "")
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                .foregroundStyle(Theme.Colour.ink)
                .frame(width: Theme.SquadPlan.ratingWidth, alignment: .trailing)
        }
    }
}
