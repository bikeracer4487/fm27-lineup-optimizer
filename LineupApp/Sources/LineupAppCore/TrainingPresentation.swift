import Foundation
import LineupEngine

/// One recommended retraining as its card shows it: who, what to learn and what it covers, in the engine's words,
/// with the engine's reasons (how long it takes among them) and cautions.
public struct RecommendationCard: Identifiable, Equatable, Sendable {
    public var id: RetrainingChoice { choice }
    public let choice: RetrainingChoice
    /// The place in the tactic a suggestion is for; nil for a recommendation for cover.
    public let slot: SlotID?
    public let name: String
    /// "Age 22".
    public let ageText: String
    /// The engine's words: "Learn left back"; a suggestion names the place in the tactic.
    public let headline: String
    /// The engine's words: "Covers left back in Sample 4-2-3-1"; nil when it names no slot.
    public let coversText: String?
    /// The engine's words on where he plays now, how familiar he is there and what he trains; empty for a recommendation
    /// for cover.
    public let nowTexts: [String]
    /// His familiarity at the position, or at the suggested place's two halves, now, beside `TrainingPresentation.familiarityLabel`.
    public let familiarityText: String
    /// The engine's reasons, as written, each with the green plus.
    public let reasons: [MarkedReason]
    /// The engine's cautions, as written.
    public let cautions: [String]
    /// The evidence note in brackets: "(FM26-era numbers)"; nil for FM27 evidence.
    public let noteText: String?
    /// Whether his weeks are the estimate carried over from earlier versions of the game, and not the pace of the
    /// owner's own retrainings: the list then carries the engine's caution about the timings once, over the cards.
    public let hasTimingEstimate: Bool

    /// The card as said to assistive technology.
    public var spokenText: String {
        let parts: [String?] = [name, ageText, headline, coversText,
                                "\(TrainingPresentation.familiarityLabel) \(familiarityText)"]
        return (parts.compactMap { $0 } + nowTexts + reasons.map(\.text) + cautions.map { "Caution: \($0)" }
                + [spokenNote].compactMap { $0 }).joined(separator: ", ")
    }

    private let spokenNote: String?

    /// A suggested retraining from the top list: what it would add to each eleven, in the engine's words.
    init(_ suggestion: RetrainingSuggestion) {
        choice = suggestion.choice
        slot = suggestion.place.slot
        name = suggestion.name
        ageText = "Age \(suggestion.age)"
        headline = AdvisorText.learn(suggestion.place.slot)
        coversText = nil
        familiarityText = AdvisorText.familiarity(suggestion.place)
        nowTexts = [AdvisorText.playsNow(suggestion.staying), AdvisorText.trainsNow(suggestion.staying)].compactMap { $0 }
        // Straight after the gain the engine writes what staying would add, then a line for each player already
        // learning the position: comparisons, not gains, so they are not marked as one.
        let compared = suggestion.rivals.count + (AdvisorText.stayingLine(suggestion) == nil ? 0 : 1)
        reasons = AdvisorText.retrainingReasons(suggestion).enumerated().map { index, text in
            MarkedReason(text: text, direction: index >= 1 && index <= compared ? .unchanged : .raised)
        }
        cautions = suggestion.cautions
        spokenNote = nil
        noteText = nil
        hasTimingEstimate = suggestion.weeksBasis == .estimate
    }

    init(_ recommendation: RetrainingRecommendation) {
        choice = recommendation.choice
        slot = nil
        nowTexts = []
        name = recommendation.name
        ageText = "Age \(recommendation.age)"
        headline = AdvisorText.learn(recommendation.choice.position)
        coversText = AdvisorText.covers(recommendation.needs)
        familiarityText = String(recommendation.currentFamiliarity)
        reasons = recommendation.reasons.map { MarkedReason(text: $0, direction: .raised) }
        cautions = recommendation.cautions
        spokenNote = AdvisorText.note(for: recommendation.basis)
        noteText = spokenNote.map { "(\($0))" }
        // A recommendation for cover carries the caution among its own.
        hasTimingEstimate = false
    }
}

/// Where a retraining under way stands on the game's familiarity scale: where he started, where he is now and the
/// line at which he counts as solid.
public struct RetrainingTrack: Equatable, Sendable {
    public static let lowest = 1
    public static let highest = 20

    /// His familiarity at the first counted observation; nil without one.
    public let start: Int?
    /// His familiarity at the latest counted observation; nil without one.
    public let latest: Int?
    /// The familiarity from which he counts as solid.
    public let solid: Int

    public init(start: Int?, latest: Int?, solid: Int) {
        self.start = start; self.latest = latest; self.solid = solid
    }

    /// How far along the track a familiarity sits, from 0 at `lowest` to 1 at `highest`; a figure outside the scale
    /// sits at its end.
    public static func fraction(_ value: Int) -> Double {
        let share = Double(value - lowest) / Double(highest - lowest)
        return min(max(share, 0), 1)
    }

    /// Where each mark sits along the track; nil for a mark without an observation.
    public var startFraction: Double? { start.map(Self.fraction) }
    public var latestFraction: Double? { latest.map(Self.fraction) }
    public var solidFraction: Double { Self.fraction(solid) }

    /// The stretch from the start to now, drawn as his gain; nil when he has gained nothing.
    public var gained: ClosedRange<Double>? {
        guard let start, let latest, latest > start else { return nil }
        return Self.fraction(start)...Self.fraction(latest)
    }

    public var lowestText: String { String(Self.lowest) }
    public var highestText: String { String(Self.highest) }
    /// "Started at 8"; nil without an observation.
    public var startText: String? { start.map { "Started at \($0)" } }
    /// "Now 12"; nil without an observation.
    public var latestText: String? { latest.map { "Now \($0)" } }
    /// "Solid at 15".
    public var solidText: String { "Solid at \(solid)" }
}

/// One accepted retraining: who, what, since when, and how it is going; a player no longer in any squad is shown as
/// such, with nothing about how it is going.
public struct RetrainingRow: Identifiable, Equatable, Sendable {
    public var id: RetrainingChoice { choice }
    public let choice: RetrainingChoice
    public let name: String
    /// The engine's words: "Learning left back", or "Training for left back, your choice" for a slot the owner chose.
    public let positionText: String
    /// "Accepted on 13 Nov".
    public let acceptedText: String
    /// Nil when he is in no squad.
    public let track: RetrainingTrack?
    /// The engine's sentence on how it is going; nil when he is in no squad.
    public let progressText: String?
    /// Whether that sentence is shown as a caution: the retraining has stalled or is well behind its estimate.
    public let progressIsCaution: Bool
    /// The engine's sentence when no thin slot needs this retraining, shown as a caution; nil otherwise.
    public let notNeededText: String?
    /// "No longer in the squad" when he is in no squad; nil otherwise.
    public let departedStamp: StatusStamp?
    /// The engine's sentence when Player Removal advises moving him on, shown as a caution; nil otherwise.
    public let leavingText: String?
    /// The engine's sentence on whether to go on, shown as a caution when it says to consider stopping; nil when he is
    /// in no squad, the review has no entry for him, or he has reached solid and still adds something.
    public let verdictText: String?
    public let verdictIsCaution: Bool
    /// The engine's sentences on what he would add as a natural and where he stands today; nil when he is in no squad
    /// or the review has no entry for him.
    public let worthText: String?
    public let todayText: String?

    /// The row as said to assistive technology.
    public var spokenText: String {
        let parts: [String?] = [name, positionText, acceptedText, departedStamp?.text, verdictText, worthText, todayText,
                                track?.startText,
                                track?.latestText, track?.solidText, progressText, notNeededText, leavingText]
        return parts.compactMap { $0 }.joined(separator: ", ")
    }
}

/// A retraining the owner turned down; a player no longer in any squad is shown as such.
public struct TurnedDownRow: Identifiable, Equatable, Sendable {
    public var id: RetrainingChoice { choice }
    public let choice: RetrainingChoice
    public let name: String
    /// The engine's words: "Learn left back".
    public let positionText: String
    /// "No longer in the squad" when he is in no squad; nil otherwise.
    public let departedStamp: StatusStamp?

    /// The row as said to assistive technology.
    public var spokenText: String {
        [name, positionText, departedStamp?.text].compactMap { $0 }.joined(separator: ", ")
    }
}

/// One of the Training screen's four parts, in the order the screen shows them. The parts about the advice carry the
/// engine's sentence for when they list nothing.
public enum TrainingPart: Identifiable, Equatable, Sendable {
    case recommended([RecommendationCard], emptyText: String?)
    case underWay([RetrainingRow])
    /// The engine's sentence for each need nobody suits, its sentence for those already being retrained for, and its
    /// sentence for when no need is left to recruit for.
    case recruit(needs: [String], alreadyRetraining: String?, emptyText: String?)
    /// Every player's rating at each slot if he were natural there; pressing a figure chooses the position.
    case everyPlayer(RetrainingTable)
    case turnedDown([TurnedDownRow])

    public var id: String { heading }

    public var heading: String {
        switch self {
        case .recommended: "Recommended"
        case .underWay: "Being retrained"
        case .recruit: "Recruit instead"
        case .everyPlayer: "Every player"
        case .turnedDown: "Turned down"
        }
    }

    /// The muted line the part shows in place of rows when it has none; nil when it has some.
    /// A line under the heading that is true of every row: for the recommendations with an estimate of the weeks, the
    /// engine's caution that the timings are older games'.
    public var noteText: String? {
        switch self {
        case .recommended(let cards, _):
            cards.contains(where: \.hasTimingEstimate) ? AdvisorText.retrainingTimingsCaution : nil
        case .underWay, .recruit, .everyPlayer, .turnedDown: nil
        }
    }

    public var emptyText: String? {
        switch self {
        case .recommended(_, let emptyText): emptyText
        case .underWay(let rows): rows.isEmpty ? "Nobody is being retrained." : nil
        case .recruit(_, _, let emptyText): emptyText
        case .everyPlayer(let table): table.groups.isEmpty ? "Nobody to list." : nil
        case .turnedDown(let rows): rows.isEmpty ? "Nothing has been turned down." : nil
        }
    }
}

public enum TrainingPresentation {
    /// The passage on tactical training, shown as the engine writes it.
    public static var tacticalTraining: [String] { AdvisorText.tacticalTrainingLines }
    public static let explanation =
        "Accepting a retraining, or choosing one yourself, records it and reads his familiarity there at each import. Set it up in the game as well."
    public static let familiarityLabel = "Familiarity now"
    public static let acceptTitle = "Accept"
    public static let notHimTitle = "Not him"
    public static let stopTitle = "Stop"
    public static let offerAgainTitle = "Offer again"
    static let departed = StatusStamp(text: "No longer in the squad", isOut: true)
    /// For a player whose name was never saved, which accepting or turning down always does.
    static let unnamed = "A player no longer in the squad"

    /// A card for each recommendation, in the engine's order.
    public static func cards(_ report: TrainingReport) -> [RecommendationCard] {
        report.recommendations.map(RecommendationCard.init)
    }

    /// A row for each accepted retraining, in the saved order, with each player's name from `inSquads` (the players in
    /// any squad), else as saved. The track runs from the first counted observation to the latest, with the solid line
    /// at `depthSolidFamiliarity`. A player in `advisedToLeave`, Player Removal's list, has the engine's sentence saying so, as has one in `sold`, marked to sell, before it.
    /// For a player in `players` the engine works out what the retraining was estimated to take, so it can say when he
    /// is well behind it; for anyone else it has no estimate. A retraining in `notNeeded`, the advice's list of those no
    /// thin slot needs, has the engine's sentence saying so while he is in a squad. A retraining `review` has an entry
    /// for carries the engine's lines on whether to go on, what he would add and where he stands, while he is in a
    /// squad. With `paces`, what a retraining was expected to take comes from the owner's own retrainings where the
    /// player's age band has a measured pace. `assignments` are the primary tactic's: a slot the owner chose is named
    /// while the tactic has it and it uses the position, and the position alone otherwise.
    public static func underWay(_ state: TrainingState, inSquads names: [PlayerID: String], players: [PlayerID: Player] = [:],
                                parameters: EngineParameters, advisedToLeave: Set<PlayerID> = [],
                                sold: Set<PlayerID> = [],
                                notNeeded: Set<RetrainingChoice> = [], review: [RetrainingUnderWay] = [],
                                paces: RetrainingPaces = .none,
                                assignments: [SlotAssignment] = []) -> [RetrainingRow] {
        let reviewed = Dictionary(review.map { ($0.choice, $0) }, uniquingKeysWith: { first, _ in first })
        return state.accepted.map { retraining in
            let choice = TrainingState.choice(retraining)
            let inSquad = names[retraining.player] != nil
            let observations = state.observations[choice] ?? []
            let progress = players[retraining.player].map {
                RetrainingTracker.progress(of: retraining, observations: observations, player: $0, paces: paces,
                                           parameters: parameters)
            } ?? RetrainingTracker.progress(of: retraining, observations: observations, parameters: parameters)
            let shownName = name(of: retraining.player, inSquads: names, saved: state.names)
            let lines = inSquad ? reviewed[choice].map(AdvisorText.underWayLines) : nil
            // The slot the owner chose, while the tactic has it and it uses the position.
            let chosenSlot = assignments.first {
                $0.slot == retraining.chosenSlot
                    && ($0.ipPosition == retraining.position || $0.oopPosition == retraining.position)
            }?.slot
            return RetrainingRow(
                choice: choice, name: shownName,
                positionText: chosenSlot.map(AdvisorText.trainingFor) ?? AdvisorText.learning(retraining.position),
                acceptedText: "Accepted on \(DayText.dayAndMonth(retraining.acceptedOn))",
                track: inSquad ? RetrainingTrack(start: progress.start, latest: progress.latest,
                                                 solid: parameters.depthSolidFamiliarity.value) : nil,
                progressText: inSquad ? AdvisorText.progress(progress, toward: retraining.position, parameters: parameters) : nil,
                progressIsCaution: inSquad && isOffCourse(progress.state),
                notNeededText: inSquad && notNeeded.contains(choice) ? AdvisorText.notNeededForCover(retraining.position) : nil,
                departedStamp: inSquad ? nil : departed,
                leavingText: sold.contains(retraining.player) ? AdvisorText.markedToSell
                    : advisedToLeave.contains(retraining.player) ? AdvisorText.advisedToLeave(shownName) : nil,
                verdictText: lines?.verdict, verdictIsCaution: lines?.isCaution ?? false, worthText: lines?.worth,
                todayText: lines?.today)
        }
    }

    /// Whether a retraining in this state has its progress shown as a caution.
    static func isOffCourse(_ state: RetrainingProgress.State) -> Bool {
        switch state {
        case .behind, .stalled: true
        case .noData, .improving, .reached: false
        }
    }

    /// A row for each turned-down pair, in the saved order, named and marked as `underWay` names and marks them.
    public static func turnedDown(_ state: TrainingState, inSquads names: [PlayerID: String]) -> [TurnedDownRow] {
        state.rejected.sorted(by: TrainingState.order).map { choice in
            TurnedDownRow(choice: choice, name: name(of: choice.player, inSquads: names, saved: state.names),
                          positionText: AdvisorText.learn(choice.position),
                          departedStamp: names[choice.player] == nil ? departed : nil)
        }
    }

    /// The needs nobody suits, then those already being retrained for, in the engine's words.
    public static func recruit(_ report: TrainingReport) -> TrainingPart {
        .recruit(needs: report.needsWithoutCandidates.map(AdvisorText.need),
                 alreadyRetraining: AdvisorText.alreadyBeingRetrained(report.needsBeingRetrained),
                 emptyText: AdvisorText.nothingToRecruit(report))
    }

    /// With the advice ready, all four parts; without it, only the parts kept in the saved state that have entries.
    public static func parts(report: TrainingReport?, underWay: [RetrainingRow],
                             turnedDown: [TurnedDownRow]) -> [TrainingPart] {
        guard let report else {
            return (underWay.isEmpty ? [] : [.underWay(underWay)]) + (turnedDown.isEmpty ? [] : [.turnedDown(turnedDown)])
        }
        return [.recommended(cards(report), emptyText: AdvisorText.nothingRecommended(report)), .underWay(underWay),
                recruit(report), .turnedDown(turnedDown)]
    }

    /// The tab by choice (2 December 2026): with the options ready, the top list, those under way, every player and
    /// those turned down; without them, only the parts kept in the saved state that have entries.
    public static func parts(options: RetrainingOptionsReport?, underWay: [RetrainingRow],
                             turnedDown: [TurnedDownRow]) -> [TrainingPart] {
        guard let options else {
            return (underWay.isEmpty ? [] : [.underWay(underWay)]) + (turnedDown.isEmpty ? [] : [.turnedDown(turnedDown)])
        }
        let cards = options.top.map(RecommendationCard.init)
        return [.recommended(cards, emptyText: cards.isEmpty ? nothingToRecommend : nil), .underWay(underWay),
                .everyPlayer(RetrainingTable(options)), .turnedDown(turnedDown)]
    }

    /// The top list's line when no retraining would raise either eleven.
    public static let nothingToRecommend = "No other place in the tactic would raise the elevens more than what each player is training now. Choose one yourself under Every player."

    private static func name(of player: PlayerID, inSquads names: [PlayerID: String], saved: [PlayerID: String]) -> String {
        names[player] ?? saved[player] ?? unnamed
    }
}

extension AppModel {
    /// The Training screen's parts for the advice and the saved retraining choices; a retraining of a player Player
    /// Removal advises moving on says so while the advice is ready.
    public var trainingParts: [TrainingPart] {
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let names = players.mapValues(\.name)
        let report = AdvicePresentation.report(adviceState)
        var options: RetrainingOptionsReport?
        if case .ready(let ready) = retrainingOptions { options = ready }
        // A retraining is the owner's choice now, so none is called unneeded for want of a thin slot.
        return TrainingPresentation.parts(
            options: options,
            underWay: TrainingPresentation.underWay(training, inSquads: names, players: players, parameters: planParameters,
                                                    advisedToLeave: report?.removal.advisedToLeave ?? [],
                                                    sold: report?.sold ?? [],
                                                    review: retrainingReview, paces: training.paces,
                                                    assignments: (try? primaryTactic?.tactic.assignments(catalog: catalog)) ?? []),
            turnedDown: TrainingPresentation.turnedDown(training, inSquads: names))
    }
}
