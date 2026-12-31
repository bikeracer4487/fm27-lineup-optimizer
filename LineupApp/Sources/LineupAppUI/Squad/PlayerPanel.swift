import LineupAppCore
import LineupEngine
import SwiftUI

/// One player's advice beside the squad table: his name and figures at the top, then each part of the advice in the
/// screens' own words, each thing said with a link to the screen it comes from. It scrolls on its own and starts at the
/// top for each player; Close or Esc shuts it.
struct PlayerPanelView: View {
    let model: AppModel
    let navigation: Navigation
    let player: PlayerID

    var body: some View {
        if let panel = model.playerPanel(for: player) {
            content(panel)
        }
    }

    private func content(_ panel: PlayerPanel) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            titleRow(panel)
                .padding(.horizontal, Theme.PlayerPanel.padding)
                .padding(.bottom, Theme.Spacing.s)
            HeavyRule()
            ScrollView(.vertical) {
                // A plain stack, so its length is exact.
                VStack(alignment: .leading, spacing: Theme.PlayerPanel.sectionGap) {
                    PanelHeadView(head: panel.head)
                    ForEach(panel.sections) { section in
                        PanelSectionView(section: section, setFigure: { model.setAgentFigure(text: $0, for: panel.player) }) {
                            model.follow($0, in: navigation)
                        }
                    }
                }
                .padding(Theme.PlayerPanel.padding)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .id(panel.player)
        }
        .frame(width: Theme.PlayerPanel.width)
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(PlayerPanelPresentation.accessibilityLabel(panel.head.name))
    }

    private func titleRow(_ panel: PlayerPanel) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
            Text(panel.head.name)
                .font(Theme.Typeface.display(Theme.TypeSize.boardTitle))
                .foregroundStyle(Theme.Colour.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Button(PlayerPanelPresentation.closeTitle) { navigation.closePanel() }
                .buttonStyle(.secondary)
                .keyboardShortcut(.cancelAction)
        }
    }
}

/// What the squad table shows of him, which the narrowed table leaves out, and his salary and contract.
private struct PanelHeadView: View {
    let head: PanelHead

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.PlayerPanel.lineGap) {
            Text(head.detailLine)
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .semibold))
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs + Theme.Spacing.xxs) {
                Text(head.abilityText)
                    .font(Theme.Typeface.text(Theme.TypeSize.button, weight: .extraBold))
                Text("of a possible")
                    .foregroundStyle(Theme.Colour.mutedInk)
                Text(head.potentialText)
                    .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .semibold))
            }
            if let facts = head.factsLine {
                Text(facts)
                    .foregroundStyle(Theme.Colour.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            figure(SquadColumn.condition.title) { MeterView(meter: head.conditionMeter, text: head.conditionText) }
            figure(SquadColumn.sharpness.title) { MeterView(meter: head.sharpnessMeter, text: head.sharpnessText) }
            figure(SquadColumn.jadedness.title) { Text(head.jadednessText) }
            if !head.stamps.isEmpty {
                HStack(spacing: Theme.Spacing.xs) {
                    ForEach(head.stamps, id: \.self) { StampView(stamp: $0) }
                }
            }
        }
        .font(Theme.Typeface.text())
        .foregroundStyle(Theme.Colour.ink)
    }

    private func figure(_ label: String, @ViewBuilder _ value: () -> some View) -> some View {
        HStack(spacing: Theme.Spacing.s) {
            Text(label)
                .foregroundStyle(Theme.Colour.mutedInk)
                .frame(width: Theme.PlayerPanel.figureLabelWidth, alignment: .leading)
            value()
        }
        .accessibilityElement(children: .combine)
    }
}

/// A part of the advice: its heading, then each block.
private struct PanelSectionView: View {
    let section: PanelSection
    let setFigure: @MainActor @Sendable (String) -> Void
    let follow: (PanelLink) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.PlayerPanel.blockGap) {
            BoardHeading(section.heading)
            ForEach(section.blocks) { block in
                PanelBlockView(block: block, setFigure: setFigure, follow: follow)
            }
        }
    }
}

/// One thing a screen says about him: its title and stamp, its sentences, its note, and its link.
private struct PanelBlockView: View {
    let block: PanelBlock
    let setFigure: @MainActor @Sendable (String) -> Void
    let follow: (PanelLink) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.PlayerPanel.lineGap) {
            if block.title != nil || block.stamp != nil {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.s) {
                    if let title = block.title {
                        Text(title)
                            .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .extraBold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let stamp = block.stamp {
                        StampView(stamp: stamp)
                            .fixedSize()
                    }
                }
            }
            ForEach(Array(block.lines.enumerated()), id: \.offset) { line in
                Text(line.element)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let figure = block.figure {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.s) {
                    FieldLabel(text: figure.label)
                    AmountField(label: figure.label, text: figure.text, set: setFigure)
                }
                if let entered = figure.enteredText {
                    MutedLines(lines: [entered], size: Theme.TypeSize.small)
                }
                if let verdict = figure.verdict { LimitVerdict(line: verdict) }
            }
            if let note = block.note {
                Text(note)
                    .font(Theme.Typeface.text(Theme.TypeSize.caption))
                    .foregroundStyle(Theme.Colour.mutedInk)
            }
            if let link = block.link {
                Button(link.buttonTitle) { follow(link) }
                    .buttonStyle(.onNote)
                    .foregroundStyle(Theme.Colour.markerBlue)
            }
        }
        .font(Theme.Typeface.text())
        .foregroundStyle(Theme.Colour.ink)
    }
}
