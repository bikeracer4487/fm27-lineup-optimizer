import Foundation
import LineupEngine
import Observation

/// A fixture being added or changed in the Fixtures editor, kept until it is saved or cancelled.
public struct FixtureEditing: Identifiable, Equatable, Sendable {
    /// A new one for each opening of the editor.
    public let id: UUID
    public var draft: FixtureDraft

    public init(draft: FixtureDraft) {
        self.id = UUID(); self.draft = draft
    }
}

/// What the owner has chosen to look at, kept while the app is open so it survives a change of screen: the screen,
/// Match Selection's fixture, selected pick and view, the squad table's filter, search and sort, the tactic shown,
/// a fixture being edited and the fixture whose suggested importance's reasons are shown, the Elevens screen's view,
/// tactic and slot, the Player Removal screen's filter and the rows opened or closed, and the Training screen's tab,
/// the Scouting screen's tab, tactic,
/// order, opened rows and rest part and the Contracts screen's "Not renewing" part.
@MainActor @Observable public final class Navigation {
    public var screen: Screen? { didSet { remember() } }
    /// The fixture shown. While nil, or once it has left the plan, `MatchPresentation.initialFixture`.
    public var matchFixture: FixtureID?
    /// Holds only while its fixture is shown and the same player is in its slot (`MatchPresentation.selectedSlot`).
    public var matchSelection: PickSelection?
    public var matchView: MatchView
    /// Nil: every squad.
    public var squadShown: Squad?
    public var squadSearch: String
    /// Nil: the primary tactic.
    public var tacticID: UUID?
    public var squadSort = SquadSort()
    /// The player whose advice the panel beside the squad table shows; nil: the panel is closed. In memory only: closed
    /// at every launch. A filter or search that hides him leaves his panel open.
    public var squadSelection: PlayerID?
    /// Nil: the editor is closed.
    public var fixtureEditing: FixtureEditing?
    /// The fixture whose suggested importance's reasons are shown under its row; nil: none. One at a time.
    public private(set) var fixtureReasons: FixtureID?
    /// The Elevens screen's view, its tactic (nil: the primary) and the slot chosen in Depth (nil: none chosen).
    public var elevensView: ElevensView = .first { didSet { remember() } }
    public var elevensTacticID: UUID?
    public var elevensSlot: SlotID?
    /// The Player Removal screen's filter, and the rows the owner has opened or closed.
    public var removalFilter: RemovalFilter = .all
    public var removalDisclosure = RemovalDisclosure()
    /// The Training screen's tab.
    public var trainingView: TrainingView = .retraining { didSet { remember() } }
    /// How many seasons ahead the Squad plan tab looks. Two at every launch.
    public private(set) var squadPlanSeasons = 2
    /// Whether the Individual tab lists the players hidden as set.
    public var individualHiddenListed = false
    /// The Scouting screen's tab, its tactic (nil: the primary), the candidates' rows opened to show their other
    /// slots, the position groups closed on each list (by the group's id, so a new paste or a change of tactic leaves
    /// a group as it was, and an id no longer listed is ignored), and whether the hidden players' list is open. Every
    /// group is open and every row closed at every launch.
    public var scoutingView: ScoutingView = .needs
    public var scoutingTacticID: UUID?
    public var scoutingOpen: Set<PlayerID> = []
    /// How many rows each list builds, where the owner has asked for more than it starts with; the All tab is the list
    /// with no name. Read through `scoutingLimit(on:)`.
    public private(set) var scoutingLimits: [CandidateList?: Int] = [:]
    public var scoutingClosed: [CandidateList: Set<String>] = [:]
    /// The order of the All tab's one list, and whether it hides the players who would make neither eleven. League
    /// points and everyone shown at every launch.
    public var scoutingOrder: CandidateOrder = .leaguePoints
    public var scoutingHidesOutsiders = false
    public var scoutingHiddenOpen = false
    /// The Loan record's measure (ability, or the sum of the attributes), the players whose months are open, and the
    /// player it scrolls to when next shown (the panel's link sets him). In memory only: closed at every launch.
    public var loanRecordMeasure: LoanRecordMeasure = .ability
    public var loanRecordOpen: Set<PlayerID> = []
    public var loanRecordFocus: PlayerID?
    /// What is open on Loan candidates. In memory only: closed at every launch.
    public var loanCandidatesOpen = LoanCandidatesOpen()
    /// Whether the Contracts screen's "Not renewing" part is open. In memory only: closed at every launch.
    public var contractsDismissedOpen = false
    /// Whether the Contracts screen's "Not recommended for renewal" part is open. In memory only: closed at every
    /// launch.
    public var contractsNotRecommendedOpen = false
    /// The tab each area last showed, and the eleven last looked at on the Elevens tab. In memory only. They are kept
    /// whenever the screen or one of its two views changes, by a pill, a tab or a button on another screen.
    @ObservationIgnored private var lastTab: [Area: AreaTab] = [:]
    @ObservationIgnored private var lastEleven: ElevensView = .first

    /// The tab shown; nil on Settings and with no screen.
    public var tab: AreaTab? {
        AreaTab.shown(screen: screen, elevensView: elevensView, trainingView: trainingView)
    }

    /// The area of the tab shown; nil on Settings and with no screen.
    public var area: Area? { tab?.area }

    /// Shows the tab: its screen and, for Elevens, Depth and Training's three, the view. Elevens shows the eleven
    /// last looked at, never Depth.
    public func show(_ tab: AreaTab) {
        switch tab {
        case .elevens:
            if elevensView == .depth { elevensView = lastEleven }
        case .depth: elevensView = .depth
        case .retraining: trainingView = .retraining
        case .squadPlan: trainingView = .squadPlan
        case .record: trainingView = .record
        case .individual: trainingView = .individual
        case .matchSelection, .fixtures, .league, .rest, .players, .tactics, .scouting, .removal, .loans, .loanRecord,
             .contracts, .loanCandidates:
            break
        }
        screen = tab.screen
    }

    /// Has the Squad plan tab look `seasons` seasons ahead; a number the plan does not offer changes nothing.
    public func showSquadPlan(seasons: Int) {
        guard SquadPlan.seasonsOffered.contains(seasons) else { return }
        squadPlanSeasons = seasons
    }

    /// Opens the panel on the player, or closes it when it already shows him.
    public func select(_ player: PlayerID) {
        squadSelection = squadSelection == player ? nil : player
    }

    public func closePanel() {
        squadSelection = nil
    }

    /// Follows a link of the player panel: sets what the screen needs to open on him (the
    /// eleven he is in and the primary tactic on Elevens, his slot on Depth, every level and his row open on Player
    /// Removal, `rows` being the removal sheet's, his months open and scrolled to on the Loan record), then shows the
    /// tab.
    public func follow(_ link: PanelLink, rows: [RemovalRow]) {
        switch link.tab {
        case .elevens:
            elevensTacticID = nil
            if let eleven = link.eleven { elevensView = eleven }
        case .depth:
            elevensTacticID = nil
            if let slot = link.slot { elevensSlot = slot }
        case .removal where link.opensRemovalRow:
            removalFilter = .all
            if let player = squadSelection, let row = rows.first(where: { $0.id == player }) {
                removalDisclosure.open(row)
            }
        case .loanRecord:
            if let player = squadSelection {
                loanRecordOpen.insert(player)
                loanRecordFocus = player
            }
        case .matchSelection, .fixtures, .league, .rest, .players, .tactics, .retraining, .squadPlan, .record, .individual,
             .scouting, .removal, .loans, .contracts, .loanCandidates:
            break
        }
        show(link.tab)
    }

    /// Shows the area on the tab it last showed, or on its first before any was.
    public func show(_ area: Area) {
        guard let tab = lastTab[area] ?? area.tabs.first else { return }
        show(tab)
    }

    private func remember() {
        if screen == .elevens, elevensView != .depth { lastEleven = elevensView }
        if let tab { lastTab[tab.area] = tab }
    }

    /// Opens the player's months on the Loan record, or closes them when open.
    public func toggleLoanRecordRow(_ id: PlayerID) {
        if loanRecordOpen.contains(id) { loanRecordOpen.remove(id) } else { loanRecordOpen.insert(id) }
    }

    /// Opens the candidate's row, or closes it when open.
    public func toggleScoutingRow(_ id: PlayerID) {
        if scoutingOpen.contains(id) { scoutingOpen.remove(id) } else { scoutingOpen.insert(id) }
    }

    /// How many rows `list` builds (nil: the All tab): `ScoutingPresentation.rowsShownAtFirst` until more are asked for.
    public func scoutingLimit(on list: CandidateList?) -> Int {
        scoutingLimits[list] ?? ScoutingPresentation.rowsShownAtFirst
    }

    /// Builds as many rows again on `list` as it started with.
    public func showMoreScoutingRows(on list: CandidateList?) {
        let (more, overflowed) = scoutingLimit(on: list).addingReportingOverflow(ScoutingPresentation.rowsShownAtFirst)
        scoutingLimits[list] = overflowed ? Int.max : more
    }

    /// Builds every row of `list`.
    public func showAllScoutingRows(on list: CandidateList?) {
        scoutingLimits[list] = Int.max
    }

    /// Every list back to the rows it starts with: for a new paste, and when the players are cleared.
    public func resetScoutingLimits() {
        scoutingLimits = [:]
    }

    /// Whether the position group shows its players on `list`.
    public func isScoutingGroupOpen(_ id: String, on list: CandidateList) -> Bool {
        scoutingClosed[list]?.contains(id) != true
    }

    /// Closes the position group on `list`, or opens it when closed.
    public func toggleScoutingGroup(_ id: String, on list: CandidateList) {
        if scoutingClosed[list]?.contains(id) == true {
            scoutingClosed[list]?.remove(id)
        } else {
            scoutingClosed[list, default: []].insert(id)
        }
    }

    /// Closes the groups given, the list's as it is shown, and leaves every other list as it is.
    public func collapseScoutingGroups(_ ids: [String], on list: CandidateList) {
        scoutingClosed[list, default: []].formUnion(ids)
    }

    /// Opens every group of `list`.
    public func expandScoutingGroups(on list: CandidateList) {
        scoutingClosed[list] = []
    }

    /// Whether "Collapse all" would change anything: one of the groups shown is open.
    public func canCollapseScoutingGroups(_ ids: [String], on list: CandidateList) -> Bool {
        ids.contains { isScoutingGroupOpen($0, on: list) }
    }

    /// Whether "Expand all" would change anything: one of the groups shown is closed.
    public func canExpandScoutingGroups(_ ids: [String], on list: CandidateList) -> Bool {
        ids.contains { !isScoutingGroupOpen($0, on: list) }
    }

    public init(screen: Screen? = .squad, matchFixture: FixtureID? = nil, matchSelection: PickSelection? = nil,
                matchView: MatchView = .teamSheet, squadShown: Squad? = nil, squadSearch: String = "",
                tacticID: UUID? = nil) {
        self.screen = screen; self.matchFixture = matchFixture; self.matchSelection = matchSelection
        self.matchView = matchView; self.squadShown = squadShown; self.squadSearch = squadSearch; self.tacticID = tacticID
        remember()
    }

    /// Shows the fixture's reasons in place of any others shown, or hides them when they are the ones shown.
    public func toggleReasons(of fixture: FixtureID) {
        fixtureReasons = fixtureReasons == fixture ? nil : fixture
    }

    public func showsReasons(of fixture: FixtureID) -> Bool {
        fixtureReasons == fixture
    }
}
