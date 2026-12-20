import LineupAppCore
import LineupEngine
import SwiftUI

/// One of the four list tabs (First XI, Second XI, Future Starter, Others): "Paste players" and "Clear", then
/// "Collapse all" and "Expand all", what the paste read and left out, and why a paste was refused; then the list's
/// position groups, each a heading that opens and closes over its players, or the engine's sentence when nobody is on
/// the list; then the players the owner has hidden, closed behind a line of their own, and how far to trust it all.
/// Every candidate's row has "Hide", and every hidden player "Show again". With nothing pasted, the sentence saying
/// how to paste.
struct ScoutingCandidatesTab: View {
    let list: CandidateList
    let model: AppModel
    @Bindable var navigation: Navigation

    var body: some View {
        switch model.candidates(for: navigation.scoutingTacticID) {
        case .notReady:
            // The gate shows why while the advice is not ready.
            EmptyView()
        case .failed(let problems):
            ScoutingFailed(problems: problems)
        case .nothingPasted:
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                pasteRow(groups: nil)
                refusal
                EmptyState(ScoutingPresentation.nothingPasted)
            }
        case .ready(let report):
            if let sheet = model.candidatesSheet(report, list: list, for: navigation.scoutingTacticID) {
                VStack(alignment: .leading, spacing: Theme.Scouting.partGap) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        pasteRow(groups: sheet.groupIDs)
                        refusal
                        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                            ScoutingMutedLine(text: sheet.readLine)
                            if let leftOut = sheet.leftOutLine {
                                ScoutingMutedLine(text: leftOut)
                            }
                        }
                    }
                    if let empty = sheet.emptyLine {
                        EmptyState(empty)
                    } else {
                        let shown = sheet.shown(limit: navigation.scoutingLimit(on: list)) {
                            navigation.isScoutingGroupOpen($0, on: list)
                        }
                        CandidateGroups(sheet: sheet, groups: shown.groups, model: model, navigation: navigation)
                        if let more = shown.more {
                            MoreCandidates(more: more, list: list, navigation: navigation)
                        }
                    }
                    HiddenCandidates(hidden: sheet.hidden, line: sheet.hiddenLine, model: model, navigation: navigation)
                    EvidenceLines(lines: sheet.evidenceLines)
                }
            }
        }
    }

    /// The two paste buttons, and, once there are players to group (`groups` is the list's groups, nil with nothing
    /// pasted), the two that close and open every group.
    private func pasteRow(groups: [String]?) -> some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.xl, pushesTrailing: false) {
            HStack(alignment: .center, spacing: Theme.Spacing.m) {
                Button(ScoutingPresentation.pasteButton) {
                    model.pasteCandidates()
                    navigation.resetScoutingLimits()
                }
                    .buttonStyle(.main)
                    .fixedSize()
                    .disabled(model.isRefreshing)
                Button(ScoutingPresentation.clearButton) {
                    model.clearCandidates()
                    navigation.resetScoutingLimits()
                }
                    .buttonStyle(.secondary)
                    .fixedSize()
                    .disabled(!model.canClearCandidates)
            }
        } trailing: {
            if let groups {
                HStack(alignment: .center, spacing: Theme.Spacing.m) {
                    Button(ScoutingPresentation.collapseAllButton) {
                        navigation.collapseScoutingGroups(groups, on: list)
                    }
                    .buttonStyle(.secondary)
                    .fixedSize()
                    .disabled(!navigation.canCollapseScoutingGroups(groups, on: list))
                    Button(ScoutingPresentation.expandAllButton) {
                        navigation.expandScoutingGroups(on: list)
                    }
                    .buttonStyle(.secondary)
                    .fixedSize()
                    .disabled(!navigation.canExpandScoutingGroups(groups, on: list))
                }
            }
        }
    }

    /// Why the last paste was refused, in the engine's sentence.
    @ViewBuilder private var refusal: some View {
        if let problem = model.scoutingPasteProblem {
            CautionLine(problem)
                .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
        }
    }
}

/// The All tab: "Paste players" and "Clear", then the order of the list and the switch that hides the players who
/// would make neither eleven, what the paste read and left out, and why a paste was refused; then every pasted player
/// in one list in the engine's order, each with the figure it is ordered by and, while closed, only his first line, or
/// the engine's sentence when there is no row; then the players the owner has hidden and how far to trust it all. With nothing pasted, the sentence saying
/// how to paste.
struct ScoutingAllTab: View {
    let model: AppModel
    @Bindable var navigation: Navigation

    var body: some View {
        switch model.candidates(for: navigation.scoutingTacticID) {
        case .notReady:
            // The gate shows why while the advice is not ready.
            EmptyView()
        case .failed(let problems):
            ScoutingFailed(problems: problems)
        case .nothingPasted:
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                pasteRow(ordered: false)
                refusal
                EmptyState(ScoutingPresentation.nothingPasted)
            }
        case .ready(let report):
            if let sheet = model.allCandidatesSheet(report, order: navigation.scoutingOrder,
                                                    hidingOutsiders: navigation.scoutingHidesOutsiders,
                                                    for: navigation.scoutingTacticID) {
                VStack(alignment: .leading, spacing: Theme.Scouting.partGap) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        pasteRow(ordered: true)
                        refusal
                        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                            ScoutingMutedLine(text: sheet.readLine)
                            if let leftOut = sheet.leftOutLine {
                                ScoutingMutedLine(text: leftOut)
                            }
                            if let outsiders = sheet.outsidersLine {
                                ScoutingMutedLine(text: outsiders)
                            }
                        }
                    }
                    if let empty = sheet.emptyLine {
                        EmptyState(empty)
                    } else {
                        let shown = sheet.shown(limit: navigation.scoutingLimit(on: nil))
                        // A plain stack, so its length is exact: a lazy stack estimates it (see `ScrollCheck`). It
                        // builds every row it holds, so a long list holds its first rows until more are asked for.
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(shown.rows) { row in
                                FaintRule()
                                ScoutingCandidateRowView(row: row, isBrief: sheet.isBrief,
                                                         isOpen: navigation.scoutingOpen.contains(row.id)) {
                                    navigation.toggleScoutingRow(row.id)
                                } hide: {
                                    model.hideCandidate(row.id, for: navigation.scoutingTacticID)
                                }
                            }
                        }
                        if let more = shown.more {
                            MoreCandidates(more: more, list: nil, navigation: navigation)
                        }
                    }
                    HiddenCandidates(hidden: sheet.hidden, line: sheet.hiddenLine, model: model, navigation: navigation)
                    EvidenceLines(lines: sheet.evidenceLines)
                }
            }
        }
    }

    /// The two paste buttons, and, once there are players to order, the order and the switch.
    private func pasteRow(ordered: Bool) -> some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.xl, pushesTrailing: false) {
            HStack(alignment: .center, spacing: Theme.Spacing.m) {
                Button(ScoutingPresentation.pasteButton) {
                    model.pasteCandidates()
                    navigation.resetScoutingLimits()
                }
                    .buttonStyle(.main)
                    .fixedSize()
                    .disabled(model.isRefreshing)
                Button(ScoutingPresentation.clearButton) {
                    model.clearCandidates()
                    navigation.resetScoutingLimits()
                }
                    .buttonStyle(.secondary)
                    .fixedSize()
                    .disabled(!model.canClearCandidates)
            }
        } trailing: {
            if ordered {
                WrappingRow(alignment: .center, spacing: Theme.Spacing.xl, pushesTrailing: false) {
                    // Labelled as the tactic menu is, so it does not read as a second row of tabs.
                    HStack(alignment: .center, spacing: Theme.Spacing.m) {
                        Text(ScoutingPresentation.orderLabel)
                            .font(Theme.Typeface.text())
                            .foregroundStyle(Theme.Colour.ink)
                            .fixedSize()
                        BoardTabs(choices: ScoutingPresentation.orderChoices.map { ($0.order, $0.title) },
                                  selection: $navigation.scoutingOrder)
                    }
                } trailing: {
                    Toggle(ScoutingPresentation.hideOutsidersLabel, isOn: $navigation.scoutingHidesOutsiders)
                        .toggleStyle(.checkbox)
                        .font(Theme.Typeface.text())
                        .fixedSize()
                }
            }
        }
    }

    /// Why the last paste was refused, in the engine's sentence.
    @ViewBuilder private var refusal: some View {
        if let problem = model.scoutingPasteProblem {
            CautionLine(problem)
                .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
        }
    }
}

/// The list's position groups in the engine's order, as far as the list is shown: each a heading that opens and
/// closes, with how many players it holds, over the players built for it while it is open.
private struct CandidateGroups: View {
    let sheet: CandidatesSheet
    let groups: [ShownCandidateGroup]
    let model: AppModel
    @Bindable var navigation: Navigation

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
            ForEach(groups) { shown in
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    GroupHeading(group: shown.group, isOpen: shown.isOpen) {
                        navigation.toggleScoutingGroup(shown.id, on: sheet.list)
                    }
                    if shown.isOpen {
                        rows(shown.rows)
                    }
                }
            }
        }
    }

    /// A plain stack, so its length is exact: a lazy stack estimates it (see `ScrollCheck`).
    private func rows(_ rows: [ScoutingCandidateRow]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                FaintRule()
                ScoutingCandidateRowView(row: row, isBrief: sheet.isBrief, isOpen: navigation.scoutingOpen.contains(row.id)) {
                    navigation.toggleScoutingRow(row.id)
                } hide: {
                    model.hideCandidate(row.id, for: navigation.scoutingTacticID)
                }
            }
        }
    }
}

/// Where a long list stops: how many players are not shown yet, and the buttons that show fifty more of them or all.
/// `list` is the tab's list, nil on the All tab.
private struct MoreCandidates: View {
    let more: ScoutingMore
    let list: CandidateList?
    let navigation: Navigation

    var body: some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.l, pushesTrailing: false) {
            ScoutingMutedLine(text: more.line)
        } trailing: {
            HStack(alignment: .center, spacing: Theme.Spacing.m) {
                Button(more.moreButton) { navigation.showMoreScoutingRows(on: list) }
                    .buttonStyle(.secondary)
                    .fixedSize()
                if let all = more.allButton {
                    Button(all) { navigation.showAllScoutingRows(on: list) }
                        .buttonStyle(.secondary)
                        .fixedSize()
                }
            }
        }
        .padding(.leading, Theme.Scouting.disclosureColumn)
    }
}

/// A position group's heading: the mark that shows whether it is open, the engine's heading, and how many players the
/// group holds. A click anywhere on it opens or closes the group.
private struct GroupHeading: View {
    let group: CandidateGroupRows
    let isOpen: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Disclosure(isOpen: isOpen)
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                    BoardHeading(group.heading)
                    Text(group.countText)
                        .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                        .foregroundStyle(Theme.Colour.mutedInk)
                        .fixedSize()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(ScoutingPresentation.groupHelp(isOpen))
        .accessibilityLabel(group.spokenHeading)
        .accessibilityValue(RemovalPresentation.openText(isOpen))
    }
}

/// The players the owner has hidden, under a heading of their own and closed behind a line saying how many: each by
/// name over what the paste says of him, with "Show again". Nothing at all when nobody pasted is hidden.
private struct HiddenCandidates: View {
    let hidden: [ScoutingHiddenRow]
    let line: String?
    let model: AppModel
    @Bindable var navigation: Navigation

    var body: some View {
        if let line {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                // Titled apart, so the list does not read as one more position group.
                BoardHeading(ScoutingPresentation.hiddenHeading, size: Theme.TypeSize.boardTitle)
                    .padding(.top, Theme.Spacing.s)
                RestToggle(line: line, isOpen: navigation.scoutingHiddenOpen) {
                    navigation.scoutingHiddenOpen.toggle()
                }
                if navigation.scoutingHiddenOpen {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(hidden) { row in
                            FaintRule()
                            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                                CandidateIdentity(name: row.name, stamps: [], figureText: nil, detailsText: row.detailsText)
                                    .accessibilityElement(children: .combine)
                                Button(ScoutingPresentation.showAgainButton) {
                                    model.showCandidateAgain(row.id, for: navigation.scoutingTacticID)
                                }
                                .buttonStyle(.secondary)
                                .fixedSize()
                                .accessibilityLabel(ScoutingPresentation.showAgainLabel(row.name))
                            }
                            .padding(.leading, Theme.Scouting.disclosureColumn)
                            .padding(.vertical, Theme.Spacing.m)
                        }
                    }
                }
            }
        }
    }
}

/// How far to trust the tab, in the engine's lines; nothing at all for none.
private struct EvidenceLines: View {
    let lines: [String]

    var body: some View {
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    ScoutingMutedLine(text: line, size: Theme.TypeSize.small)
                }
            }
        }
    }
}

/// A pasted player's name with any stamp and, on the All tab, the figure its list is ordered by; under them, what
/// the paste says of him.
private struct CandidateIdentity: View {
    let name: String
    let stamps: [StatusStamp]
    let figureText: String?
    let detailsText: String

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                Text(name)
                    .font(Theme.Typeface.display(Theme.TypeSize.noteHeading, weight: .bold))
                    .foregroundStyle(Theme.Colour.ink)
                    .lineLimit(Theme.Scouting.nameLines)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(stamps, id: \.self) { StampView(stamp: $0).fixedSize() }
                if let figureText {
                    Text(figureText)
                        .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                        .foregroundStyle(Theme.Colour.mutedInk)
                        .fixedSize()
                }
            }
            Text(detailsText)
                .font(Theme.Typeface.text(Theme.TypeSize.small))
                .foregroundStyle(Theme.Colour.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The line the hidden players are closed behind: how many there are, a click opening or closing it.
struct RestToggle: View {
    let line: String
    let isOpen: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Disclosure(isOpen: isOpen)
                Text(line)
                    .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                    .foregroundStyle(Theme.Colour.ink)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(ScoutingPresentation.groupHelp(isOpen))
        .accessibilityValue(RemovalPresentation.openText(isOpen))
    }
}

/// The mark before something that opens: pointing right while closed, down while open. The Loan record's players use
/// it too.
struct Disclosure: View {
    let isOpen: Bool

    var body: some View {
        Image(systemName: isOpen ? "chevron.down" : "chevron.right")
            .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
            .foregroundStyle(Theme.Colour.mutedInk)
            .frame(width: Theme.Scouting.disclosureColumn, alignment: .leading)
            .accessibilityHidden(true)
    }
}

/// One candidate: his name with any stamp, what the paste says of him, and "Hide" at the trailing end; then his lines,
/// his cautions and, while closed, the caution on his wage, by label, and, while open, each other slot's lines together
/// and his wage lines. A click on his name opens the row, when he has more to show; "Hide" stands beside that button,
/// never inside it.
private struct ScoutingCandidateRowView: View {
    let row: ScoutingCandidateRow
    let isBrief: Bool
    let isOpen: Bool
    let toggle: () -> Void
    let hide: () -> Void

    var body: some View {
        let opens = row.opens(isBrief: isBrief)
        let lines = row.linesShown(isBrief: isBrief, isOpen: isOpen)
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                if opens {
                    Button(action: toggle) {
                        identity(opens: true)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(ScoutingPresentation.rowHelp(isOpen))
                    .accessibilityValue(RemovalPresentation.openText(isOpen))
                    .accessibilityAddTraits(.isButton)
                } else {
                    identity(opens: false)
                }
                Button(ScoutingPresentation.hideButton, action: hide)
                    .buttonStyle(.secondary)
                    .fixedSize()
                    .accessibilityLabel(ScoutingPresentation.hideLabel(row.name))
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                LabelledLines(label: ScoutingPresentation.todayLabel, lines: lines.today)
                LabelledLines(label: ScoutingPresentation.laterLabel, lines: lines.later)
                if !row.cautions.isEmpty {
                    Labelled(label: ScoutingPresentation.cautionsLabel) {
                        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                            ForEach(Array(row.cautions.enumerated()), id: \.offset) { _, caution in
                                CautionLine(caution)
                            }
                        }
                    }
                }
                if let caution = lines.wageCaution {
                    Labelled(label: ScoutingPresentation.wageLabel) {
                        CautionLine(caution)
                    }
                }
                if !lines.otherSlots.isEmpty {
                    Labelled(label: ScoutingPresentation.otherSlotsLabel) {
                        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                            ForEach(lines.otherSlots) { slot in
                                SentenceLines(lines: slot.lines)
                            }
                        }
                    }
                }
                LabelledLines(label: ScoutingPresentation.wageLabel, lines: lines.wage)
            }
            .padding(.leading, Theme.Scouting.disclosureColumn)
            .textSelection(.enabled)
        }
        .padding(.vertical, Theme.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The disclosure mark, or its room, then his name and stamps over what the paste says of him.
    private func identity(opens: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if opens {
                Disclosure(isOpen: isOpen)
            } else {
                // Its room kept, so every name lines up.
                Disclosure(isOpen: isOpen)
                    .hidden()
            }
            CandidateIdentity(name: row.name, stamps: row.stamps, figureText: row.figureText, detailsText: row.detailsText)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Lines under a label in the column before them; nothing at all for no lines.
private struct LabelledLines: View {
    let label: String
    let lines: [String]

    var body: some View {
        if !lines.isEmpty {
            Labelled(label: label) {
                SentenceLines(lines: lines)
            }
        }
    }
}

/// The engine's sentences, one under another.
private struct SentenceLines: View {
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            // Keyed by place, so two identical lines are both shown.
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(Theme.Typeface.text())
                    .foregroundStyle(Theme.Colour.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// A label in the column the row's labels share, then what it labels beside it.
private struct Labelled<Content: View>: View {
    let label: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(label)
                .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
                .foregroundStyle(Theme.Colour.mutedInk)
                .frame(width: Theme.Scouting.labelColumn, alignment: .leading)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
