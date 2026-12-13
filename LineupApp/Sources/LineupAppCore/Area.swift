/// The four areas of the top row, in its order. Each groups the screens of one thing the owner does: the next match,
/// the squad he has, training, and who comes and goes. Settings is in none: it has a pill of its own.
public enum Area: String, CaseIterable, Identifiable, Sendable {
    case matchDay, squad, training, transfers

    public var id: String { rawValue }

    /// The area's name on its pill.
    public var title: String {
        switch self {
        case .matchDay: "Match day"
        case .squad: "Squad"
        case .training: "Training"
        case .transfers: "Transfers"
        }
    }

    /// The area's tabs, in the order they are drawn. Transfers' are in the order of use: what the squad needs, who
    /// should go, who to loan out and where, how loans have gone, and where a loan would fit.
    public var tabs: [AreaTab] {
        switch self {
        case .matchDay: [.matchSelection, .fixtures, .league, .rest]
        case .squad: [.players, .tactics, .elevens, .depth]
        case .training: [.retraining, .record, .individual]
        case .transfers: [.scouting, .removal, .loans, .loanRecord, .loanFit]
        }
    }
}

/// A tab under an area: a screen, or one view of the Elevens or Training screen. The cases are in the order of the
/// areas and of each area's tabs.
public enum AreaTab: String, CaseIterable, Identifiable, Sendable {
    case matchSelection, fixtures, league, rest
    case players, tactics, elevens, depth
    case retraining, record, individual
    case scouting, removal, loans, loanRecord, loanFit

    public var id: String { rawValue }

    /// The tab's name: its screen's, so that a sentence naming a screen names its tab, except the Squad screen's, which
    /// reads "Players" under the Squad area; Depth and Training's take their view's name.
    public var title: String {
        switch self {
        case .players: "Players"
        case .depth: ElevensView.depth.title
        case .retraining: TrainingView.retraining.title
        case .record: TrainingView.record.title
        case .individual: TrainingView.individual.title
        case .matchSelection, .fixtures, .league, .rest, .tactics, .elevens, .scouting, .removal, .loans, .loanRecord,
             .loanFit:
            screen.title
        }
    }

    public var area: Area {
        switch self {
        case .matchSelection, .fixtures, .league, .rest: .matchDay
        case .players, .tactics, .elevens, .depth: .squad
        case .retraining, .record, .individual: .training
        case .scouting, .removal, .loans, .loanRecord, .loanFit: .transfers
        }
    }

    /// The screen the tab shows.
    public var screen: Screen {
        switch self {
        case .matchSelection: .matchSelection
        case .fixtures: .fixtures
        case .league: .league
        case .rest: .rest
        case .players: .squad
        case .tactics: .tactics
        case .elevens, .depth: .elevens
        case .retraining, .record, .individual: .training
        case .scouting: .scouting
        case .removal: .removal
        case .loans: .loans
        case .loanRecord: .loanRecord
        case .loanFit: .loanFit
        }
    }

    /// The tab that shows this screen with these views: nil for Settings and for no screen. The Elevens screen is the
    /// Depth tab on its Depth view and the Elevens tab on either eleven.
    public static func shown(screen: Screen?, elevensView: ElevensView, trainingView: TrainingView) -> AreaTab? {
        switch screen {
        case nil, .settings: nil
        case .matchSelection: .matchSelection
        case .fixtures: .fixtures
        case .league: .league
        case .rest: .rest
        case .squad: .players
        case .tactics: .tactics
        case .elevens:
            switch elevensView {
            case .first, .second: .elevens
            case .depth: .depth
            }
        case .training:
            switch trainingView {
            case .retraining: .retraining
            case .record: .record
            case .individual: .individual
            }
        case .scouting: .scouting
        case .removal: .removal
        case .loans: .loans
        case .loanRecord: .loanRecord
        case .loanFit: .loanFit
        }
    }
}

extension Screen {
    /// The name a button that leads to the screen uses: its tab's, so "Players" for the Squad screen; any other, its
    /// title.
    public var destinationTitle: String {
        switch self {
        case .squad: AreaTab.players.title
        case .tactics, .fixtures, .league, .matchSelection, .elevens, .rest, .training, .removal, .scouting,
             .loans, .loanRecord, .loanFit, .settings: title
        }
    }
}
