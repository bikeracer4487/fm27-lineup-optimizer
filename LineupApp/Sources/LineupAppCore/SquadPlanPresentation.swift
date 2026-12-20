import Foundation
import LineupEngine

/// One of the horizons the Squad plan tab's switch offers.
public struct SquadPlanHorizon: Identifiable, Equatable, Sendable {
    public var id: Int { seasons }
    public let seasons: Int
    /// "In one season", "In two seasons".
    public let title: String
}

/// A step of the plan as a card: who, the engine's lines and cautions, and which buttons it has.
public struct SquadPlanCard: Identifiable, Equatable, Sendable {
    public var id: SquadPlanChoice { choice }
    public let choice: SquadPlanChoice
    /// "Fabrizio Beltrame, 19".
    public let title: String
    /// The engine's lines, as written.
    public let lines: [String]
    /// The engine's cautions, as written.
    public let cautions: [String]
    /// A step to start now has Start; one under way has no button; one for when he is back has only Not him.
    public let canStart: Bool
    public let canTurnDown: Bool

    /// The card as said to assistive technology.
    public var spokenText: String {
        ([title] + lines + cautions.map { "Caution: \($0)" }).joined(separator: ", ")
    }
}

/// A player's place in an eleven of the plan, as the table writes it.
public struct SquadPlanCell: Equatable, Sendable {
    public let name: String
    /// His age then.
    public let ageText: String
    /// His rating there then, to the whole point, as the Retraining table writes a rating.
    public let ratingText: String
    public let learns: Bool
    public let isOnLoan: Bool

    /// The cell as said to assistive technology.
    public var spokenText: String {
        var parts = [name, "\(SquadPlanPresentation.ageLabel) \(ageText)", "\(SquadPlanPresentation.ratingLabel) \(ratingText)"]
        if learns { parts.append(SquadPlanPresentation.learnsLabel) }
        if isOnLoan { parts.append(SquadPlanPresentation.onLoanLabel) }
        return parts.joined(separator: ", ")
    }
}

/// A slot of the tactic with who holds it in each eleven then; nil where nobody could be put.
public struct SquadPlanRow: Identifiable, Equatable, Sendable {
    public var id: String { place }
    /// The slot as a token writes it: "D L".
    public let place: String
    /// The slot in words, for assistive technology: "left back".
    public let placeSpoken: String
    public let first: SquadPlanCell?
    public let second: SquadPlanCell?

    /// The row as said to assistive technology: the slot in words, then who holds it in each eleven, or that nobody does.
    public var spokenText: String {
        let first = first?.spokenText ?? SquadPlanPresentation.nobodySpoken
        let second = second?.spokenText ?? SquadPlanPresentation.nobodySpoken
        return "\(placeSpoken), \(SquadPlanPresentation.firstHeading): \(first), \(SquadPlanPresentation.secondHeading): \(second)"
    }
}

public struct SquadPlanTable: Equatable, Sendable {
    /// "The elevens in two seasons".
    public let heading: String
    public let rows: [SquadPlanRow]
    /// What the two marks beside a name mean.
    public let legend: [String]
}

/// A player and place the owner turned down, in the engine's words.
public struct SquadPlanTurnedDownRow: Identifiable, Equatable, Sendable {
    public var id: SquadPlanChoice { choice }
    public let choice: SquadPlanChoice
    public let text: String
}

/// One of the tab's parts, in the order the screen shows them. A part with nothing in it is not given.
public enum SquadPlanPart: Identifiable, Equatable, Sendable {
    case steps(SquadPlanStepKind, [SquadPlanCard])
    case elevens(SquadPlanTable)
    /// The engine's sentence for each player of today's elevens who is in neither then.
    case leftOut([String])
    case turnedDown([SquadPlanTurnedDownRow])

    public var id: String { heading }

    public var heading: String {
        switch self {
        case .steps(.startNow, _): "Start now"
        case .steps(.underWay, _): "Under way"
        case .steps(.whenBack, _): "When he is back"
        case .elevens(let table): table.heading
        case .leftOut: "No longer in the elevens"
        case .turnedDown: "Turned down"
        }
    }
}

/// The Squad plan tab once the plan is worked out.
public struct SquadPlanContent: Equatable, Sendable {
    public let seasons: Int
    public let horizons: [SquadPlanHorizon]
    /// The engine's sentence over the plan, and its notes said once.
    public let intro: String
    public let notes: [String]
    public let parts: [SquadPlanPart]
    /// The engine's sentence when nobody has anything to learn; nil when somebody has.
    public let emptyText: String?
}

/// What the Squad plan tab shows.
public enum SquadPlanSheet: Equatable, Sendable {
    case notReady(AdviceState)
    case failed([String])
    case ready(SquadPlanContent)
}

public enum SquadPlanPresentation {
    public static let title = "Squad plan"
    public static let startTitle = "Start"
    public static let notHimTitle = "Not him"
    public static let allowAgainTitle = "Allow again"
    public static let placeHeading = "Place"
    public static let firstHeading = "First eleven"
    public static let secondHeading = "Second eleven"
    public static let learnsMark = "↑"
    public static let onLoanMark = "●"
    public static let nobody = "–"
    public static let ageHeading = "Age"
    public static let ratingHeading = "Rating"
    static let nobodySpoken = "nobody"
    static let learnsLabel = "has to learn the place"
    static let onLoanLabel = "out on loan today"
    static let ageLabel = "age"
    static let ratingLabel = "rating"
    /// For a player whose name was never saved, which turning down always does.
    static let unnamed = "A player no longer in the squad"

    /// The switch's choices, in the engine's words with a capital.
    public static var horizons: [SquadPlanHorizon] {
        SquadPlan.seasonsOffered.map { seasons in
            let words = AdvisorText.squadPlanHorizon(seasons: seasons)
            return SquadPlanHorizon(seasons: seasons, title: words.prefix(1).uppercased() + words.dropFirst())
        }
    }

    /// The parts of the tab for `report`: the steps to start, those under way and those for when a player is back,
    /// each in the report's order; the two elevens, a row a slot of the tactic in `slots`' order; those left out; and
    /// `turnedDown`, by name then place, each named from `names`.
    public static func content(_ report: SquadPlanReport, slots: [SlotID], turnedDown: Set<SquadPlanChoice>,
                               names: [PlayerID: String]) -> SquadPlanContent {
        func cards(_ kind: SquadPlanStepKind) -> [SquadPlanCard] {
            report.steps.filter { $0.kind == kind }.map { step in
                SquadPlanCard(choice: step.choice, title: "\(step.name), \(step.age)",
                              lines: AdvisorText.squadPlanStepLines(step, seasons: report.seasons), cautions: step.cautions,
                              canStart: kind == .startNow, canTurnDown: kind != .underWay)
            }
        }
        func cell(_ places: [SquadPlanPlace], _ slot: SlotID) -> SquadPlanCell? {
            places.first { $0.slot == slot }.map {
                SquadPlanCell(name: $0.name, ageText: "\($0.ageThen)", ratingText: String(format: "%.0f", $0.ratingThen),
                              learns: $0.learns, isOnLoan: $0.isOnLoan)
            }
        }
        var parts: [SquadPlanPart] = []
        for kind in [SquadPlanStepKind.startNow, .underWay, .whenBack] {
            let found = cards(kind)
            if !found.isEmpty { parts.append(.steps(kind, found)) }
        }
        let rows = slots.map { slot in
            SquadPlanRow(place: slot.displayName, placeSpoken: slot.longName, first: cell(report.first, slot),
                         second: cell(report.second, slot))
        }
        parts.append(.elevens(SquadPlanTable(
            heading: "The elevens \(AdvisorText.squadPlanHorizon(seasons: report.seasons))", rows: rows,
            legend: ["\(learnsMark) \(learnsLabel)", "\(onLoanMark) \(onLoanLabel)"])))
        if !report.leftOut.isEmpty {
            parts.append(.leftOut(report.leftOut.map { AdvisorText.squadPlanLeftOut($0, seasons: report.seasons) }))
        }
        let declined = turnedDown.sorted(by: TrainingState.order).map { choice in
            SquadPlanTurnedDownRow(choice: choice, text: AdvisorText.squadPlanTurnedDown(name: names[choice.player] ?? unnamed,
                                                                                         slot: choice.slot))
        }.sorted { $0.text.localizedStandardCompare($1.text) == .orderedAscending }
        if !declined.isEmpty { parts.append(.turnedDown(declined)) }
        return SquadPlanContent(
            seasons: report.seasons, horizons: horizons, intro: AdvisorText.squadPlanIntro(seasons: report.seasons),
            notes: report.notes, parts: parts,
            emptyText: report.steps.isEmpty ? AdvisorText.squadPlanNothingToLearn(seasons: report.seasons) : nil)
    }
}
