import LineupAppCore
import LineupEngine
import SwiftUI

/// Where the Scouting screen starts: which tab, whether every candidate's row is open (`allOpen`), whether every
/// position group of the tab shown is closed, whether the hidden players' list is open, and the All tab's order and
/// switch. The app starts with the defaults; the pictures choose.
public struct ScoutingStart: Sendable {
    public var view: ScoutingView
    public var allOpen: Bool
    /// Every position group of the tab shown closed.
    public var groupsClosed: Bool
    /// The hidden players' list open.
    public var hiddenOpen: Bool
    /// The All tab's order.
    public var order: CandidateOrder
    /// The All tab hiding the players who would make neither eleven.
    public var hidesOutsiders: Bool

    public init(view: ScoutingView = .needs, allOpen: Bool = false, groupsClosed: Bool = false,
                hiddenOpen: Bool = false, order: CandidateOrder = .leaguePoints, hidesOutsiders: Bool = false) {
        self.view = view; self.allOpen = allOpen
        self.groupsClosed = groupsClosed; self.hiddenOpen = hiddenOpen
        self.order = order; self.hidesOutsiders = hidesOutsiders
    }
}

/// What to look for in the market, and how pasted players would answer it: the tactic menu and the six tabs (the
/// needs, every pasted player in one list, then a list for each thing shopped for, each with its count while players
/// are held), the import line under them, then the chosen tab, scrolling down. All of it stands behind the advisor
/// screens' gate.
public struct ScoutingScreen: View {
    let model: AppModel
    @Bindable var navigation: Navigation

    public init(model: AppModel, navigation: Navigation) {
        self.model = model
        self.navigation = navigation
    }

    public var body: some View {
        ScrollView(.vertical) {
            AdviceGate(state: model.adviceState, importLine: model.adviceImportLine) {
                controls
            } content: { _ in
                Group {
                    switch navigation.scoutingView {
                    case .needs: ScoutingNeedsTab(model: model, navigation: navigation)
                    case .all: ScoutingAllTab(model: model, navigation: navigation)
                    case .firstEleven: ScoutingCandidatesTab(list: .firstEleven, model: model, navigation: navigation)
                    case .secondEleven: ScoutingCandidatesTab(list: .secondEleven, model: model, navigation: navigation)
                    case .futureStarter: ScoutingCandidatesTab(list: .futureStarter, model: model, navigation: navigation)
                    case .others: ScoutingCandidatesTab(list: .others, model: model, navigation: navigation)
                    }
                }
                .frame(maxWidth: Theme.Scouting.columnMaximumWidth, alignment: .leading)
            }
            .padding(.bottom, Theme.Spacing.l)
        }
    }

    /// The tactic menu, as the Elevens screen's, and the six tabs, which go under it where the window is narrow.
    private var controls: some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.l, pushesTrailing: false) {
            Picker(ElevensPresentation.tacticMenuLabel, selection: Binding(
                get: { model.scoutingTacticShown(navigation.scoutingTacticID) },
                set: { picked in navigation.scoutingTacticID = picked.flatMap(model.elevensTacticChoice) })) {
                ForEach(model.elevensTacticChoices, id: \.id) { choice in
                    Text(choice.title)
                        .tag(UUID?.some(choice.id))
                }
            }
            .font(Theme.Typeface.text())
            .fixedSize()
        } trailing: {
            BoardTabs(choices: ScoutingView.allCases.map { ($0, model.scoutingTabTitle($0, for: navigation.scoutingTacticID)) },
                      selection: $navigation.scoutingView)
        }
    }
}

/// Why the needs, and so the candidates, cannot be worked out for the tactic shown: the engine's sentences.
struct ScoutingFailed: View {
    let problems: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text(ScoutingPresentation.failedLead)
                .font(Theme.Typeface.text(Theme.TypeSize.noteHeading))
                .foregroundStyle(Theme.Colour.mutedInk)
            ForEach(problems, id: \.self) { CautionLine($0) }
        }
        .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
    }
}

/// A slot's token: its magnet in its line's colour, or idle grey when muted, and "D L" beside it.
struct ScoutingSlotLabel: View {
    let slotText: String
    let line: PitchLine
    var isMuted = false

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.s) {
            Magnet(fill: isMuted ? Theme.Colour.idleMagnet : Theme.Colour.magnet(line).fill,
                   diameter: Theme.Magnet.tableDiameter, shadowOffset: Theme.Magnet.tableShadowOffset,
                   shadowOpacity: Theme.Magnet.tableShadowOpacity)
                .accessibilityHidden(true)
            Text(slotText)
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                .foregroundStyle(isMuted ? Theme.Colour.mutedInk : Theme.Colour.ink)
                .fixedSize()
        }
    }
}

/// A muted sentence that wraps.
struct ScoutingMutedLine: View {
    let text: String
    var size: CGFloat = Theme.TypeSize.body

    var body: some View {
        Text(text)
            .font(Theme.Typeface.text(size))
            .foregroundStyle(Theme.Colour.mutedInk)
            .fixedSize(horizontal: false, vertical: true)
    }
}
