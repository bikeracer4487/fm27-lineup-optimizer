import Foundation

/// One column of the retraining table: the slots of the tactic that share their positions and roles in both phases.
public struct RetrainingColumn: Equatable, Sendable {
    /// In the tactic's slot order; more than one when two slots are the same to play.
    public let slots: [SlotID]
    public let ipPosition: Position
    public let ipRole: String
    public let oopPosition: Position
    public let oopRole: String

    public init(slots: [SlotID], ipPosition: Position, ipRole: String, oopPosition: Position, oopRole: String) {
        self.slots = slots
        self.ipPosition = ipPosition
        self.ipRole = ipRole
        self.oopPosition = oopPosition
        self.oopRole = oopRole
    }
}

/// One player at one column: how he rates there now, and how he would as a natural.
public struct RetrainingCell: Equatable, Sendable {
    public let ratingNow: Double
    /// His rating with both of the slot's positions at 20, everything else as it is.
    public let ratingIfNatural: Double
    /// The lower of his ratings at the slot's two positions.
    public let familiarity: Int
    /// The position choosing this cell has him learn: the slot's In Possession position while he is under 20 there,
    /// then its Out of Possession position; nil when he is natural at both.
    public let learns: Position?
    /// His rating at `learns`; 20 when he is natural at both.
    public let learnsFamiliarity: Int
    /// He is learning one of the slot's positions now.
    public let isBeingLearnt: Bool
}

public struct RetrainingOptionsRow: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let squad: Squad
    /// One for each column; nil where the game would not let him train: a goalkeeper outfield, anyone else in goal.
    public let cells: [RetrainingCell?]
    /// The position of his accepted retraining; nil with none.
    public let learning: Position?

    public init(player: PlayerID, name: String, age: Int, squad: Squad, cells: [RetrainingCell?], learning: Position?) {
        self.player = player; self.name = name; self.age = age; self.squad = squad
        self.cells = cells; self.learning = learning
    }
}

/// One of the retrainings that would raise the squad's two best elevens most.
public struct RetrainingSuggestion: Equatable, Sendable {
    public let choice: RetrainingChoice
    public let name: String
    public let age: Int
    public let squad: Squad
    /// His rating at the position now.
    public let familiarity: Int
    /// The slots of the tactic that use the position, in its order.
    public let slots: [SlotID]
    /// What the first eleven's, and the second eleven's, total rating would gain with him natural at the position.
    public let firstElevenGain: Double
    public let secondElevenGain: Double
    public var benefit: Double { firstElevenGain + secondElevenGain }
    /// How long he should take to be solid there (`Training.weeksToSolid`); nil where there is no figure.
    public let weeks: Int?
    /// Where `weeks` comes from; with no weeks, `.measured` when the pace of the owner's own retrainings of his age
    /// band gave none, else nil.
    public let weeksBasis: WeeksBasis?
    /// What to bear in mind: the benefit is counted as a natural, which a player rated low there may never be; a
    /// player of low Versatility learns slowly.
    public let cautions: [String]
    /// Whether a retraining under way was taken as finished in the elevens the gains are counted from, so the gains
    /// are what he adds on top of it.
    public let countsUnderWay: Bool
    /// The players already learning the position, in the order their retrainings were handed in.
    public let rivals: [RetrainingRival]

    public init(choice: RetrainingChoice, name: String, age: Int, squad: Squad, familiarity: Int, slots: [SlotID],
                firstElevenGain: Double, secondElevenGain: Double, weeks: Int?, weeksBasis: WeeksBasis? = nil,
                cautions: [String], countsUnderWay: Bool = false, rivals: [RetrainingRival] = []) {
        self.choice = choice; self.name = name; self.age = age; self.squad = squad; self.familiarity = familiarity
        self.slots = slots; self.firstElevenGain = firstElevenGain; self.secondElevenGain = secondElevenGain
        self.weeks = weeks; self.weeksBasis = weeksBasis ?? (weeks == nil ? nil : .estimate)
        self.cautions = cautions; self.countsUnderWay = countsUnderWay; self.rivals = rivals
    }
}

/// A player already learning the position a suggestion is for, set beside the suggested player.
public struct RetrainingRival: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    /// His rating as a natural less the suggested player's, at the slot where the suggested player would rate best.
    public let ratingGap: Double
    /// How far he is from solid; nil when not known.
    public let weeksToSolid: Int?

    public init(player: PlayerID, name: String, ratingGap: Double, weeksToSolid: Int?) {
        self.player = player; self.name = name; self.ratingGap = ratingGap; self.weeksToSolid = weeksToSolid
    }
}

public struct RetrainingOptionsReport: Equatable, Sendable {
    public let tactic: String
    public let columns: [RetrainingColumn]
    /// By squad, then name.
    public let rows: [RetrainingOptionsRow]
    /// At most `RetrainingOptions.listed`, largest benefit first.
    public let top: [RetrainingSuggestion]
}

/// Where each player would rate if he learnt a position of the tactic, and which retrainings would help the squad most
/// (`docs/superpowers/specs/2026-12-02-fm27-retraining-by-choice-design.md`). Any player the club can train may learn
/// any position the tactic uses where he is rated under 20, within the game's own limits: a goalkeeper
/// (`RatingEngine.isGoalkeeper`) only in goal, and nobody else there.
public enum RetrainingOptions {
    /// How many retrainings the top list holds at most.
    static let listed = 5
    /// The game's highest position rating: a natural.
    private static let natural = RetrainingWorth.natural
    /// A gain in rating points no larger than this is the noise of a sum.
    private static let gainNoise = RetrainingWorth.gainNoise

    /// The table and the top list for `tactic`, whose elevens for these players are `elevens`. A player out on loan is
    /// left out; one with an accepted retraining (`accepted`) is in the table and not in the top list, and nor is one
    /// in `leaving`, whom Player Removal advises moving on; a pair in `rejected` is not listed either.
    ///
    /// A candidate for the top list is a player and a position he may learn, where his rating as a natural at some slot
    /// using the position beats the second eleven's rating at that slot (or the slot has no second choice), or beats
    /// his own rating at the slot he holds in an eleven. Its benefit is found by solving the two elevens again with his
    /// rating at that one position set to 20: the rise in each eleven's total rating. Largest benefit first, then the
    /// first eleven's rise, then name and position; only benefits above 0 are listed, and a player once, at his best.
    ///
    /// **Retrainings under way are counted as finished** (13 December 2026, the owner's choice): each accepted
    /// retraining of a player the elevens rate, who is not in `leaving`, is taken as natural at its position in the
    /// ratings the benefits are counted from, so a suggestion's gains are what he adds on top of them, and one for a
    /// position somebody is already learning names him (`RetrainingRival`), with `weeksToSolid` for how far off he is.
    /// With none under way everything is as it was.
    ///
    /// Throws what `Tactic.assignments` throws, and `RatingError` for a player with missing data.
    public static func report(tactic: Tactic, players: [Player], ownClub: String?, elevens: ElevensReport,
                              accepted: [Retraining], rejected: Set<RetrainingChoice>, leaving: Set<PlayerID> = [],
                              weeksToSolid: [RetrainingChoice: Int] = [:], paces: RetrainingPaces = .none,
                              catalog: RoleCatalog, profile: RatingProfile,
                              parameters: EngineParameters) throws -> RetrainingOptionsReport {
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let learning = Dictionary(accepted.map { ($0.player, $0.position) }, uniquingKeysWith: { first, _ in first })
        let squadOrder = Dictionary(uniqueKeysWithValues: Squad.allCases.enumerated().map { ($0.element, $0.offset) })

        // Slots that are the same to play share a column, kept in the tactic's order.
        var columns: [RetrainingColumn] = []
        var columnOf: [SlotID: Int] = [:]
        for assignment in assignments {
            if let index = columns.firstIndex(where: {
                $0.ipPosition == assignment.ipPosition && $0.ipRole == assignment.ipRole.name
                    && $0.oopPosition == assignment.oopPosition && $0.oopRole == assignment.oopRole.name
            }) {
                let column = columns[index]
                columns[index] = RetrainingColumn(slots: column.slots + [assignment.slot], ipPosition: column.ipPosition,
                                                  ipRole: column.ipRole, oopPosition: column.oopPosition, oopRole: column.oopRole)
                columnOf[assignment.slot] = index
            } else {
                columnOf[assignment.slot] = columns.count
                columns.append(RetrainingColumn(slots: [assignment.slot], ipPosition: assignment.ipPosition,
                                                ipRole: assignment.ipRole.name, oopPosition: assignment.oopPosition,
                                                oopRole: assignment.oopRole.name))
            }
        }
        // One slot stands for its column: the others rate the same.
        let representatives = columns.map { column in assignments.first { $0.slot == column.slots[0] }! }

        func familiarity(_ player: Player, _ position: Position) throws -> Int {
            guard let value = player.familiarity[position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: position)
            }
            return value
        }
        /// Whether the game lets him train at the slot: goal for goalkeepers only, and only goal for them.
        func mayTrain(_ player: Player, at assignment: SlotAssignment) -> Bool {
            let inGoal = assignment.ipPosition == .goalkeeper || assignment.oopPosition == .goalkeeper
            return inGoal == RatingEngine.isGoalkeeper(player, parameters: parameters)
        }
        func asNatural(_ player: Player, at positions: [Position]) -> Player {
            var copy = player
            for position in positions { copy.familiarity[position] = natural }
            return copy
        }

        let trainable = players.sorted { $0.id.key < $1.id.key }.filter {
            if case .loanedOut = LoanStatus.of($0, ownClub: ownClub) { return false }
            return true
        }

        var rows: [RetrainingOptionsRow] = []
        for player in trainable {
            var cells: [RetrainingCell?] = []
            for assignment in representatives {
                guard mayTrain(player, at: assignment) else {
                    cells.append(nil)
                    continue
                }
                let ip = try familiarity(player, assignment.ipPosition), oop = try familiarity(player, assignment.oopPosition)
                let now = try engine.rating(for: player, in: assignment).value
                let learns: Position? = ip < natural ? assignment.ipPosition : (oop < natural ? assignment.oopPosition : nil)
                let ifNatural = learns == nil ? now : try engine.ratingIfNatural(for: player, in: assignment)
                let position = learning[player.id]
                cells.append(RetrainingCell(
                    ratingNow: now, ratingIfNatural: ifNatural, familiarity: min(ip, oop), learns: learns,
                    learnsFamiliarity: ip < natural ? ip : oop,
                    isBeingLearnt: position != nil && (position == assignment.ipPosition || position == assignment.oopPosition)))
            }
            rows.append(RetrainingOptionsRow(player: player.id, name: player.name, age: player.age, squad: player.squad,
                                      cells: cells, learning: learning[player.id]))
        }
        rows.sort { a, b in
            let left = squadOrder[a.squad] ?? 0, right = squadOrder[b.squad] ?? 0
            if left != right { return left < right }
            return a.name != b.name ? a.name < b.name : a.player.key < b.player.key
        }

        // The top list, counted from the elevens with every retraining under way taken as finished.
        let tiers = elevens.tiers
        let worth = RetrainingWorth(assignments: assignments, trainable: trainable, tiers: tiers, engine: engine,
                                    parameters: parameters)
        let counted = accepted.filter { worth.place(of: $0.player) != nil && !leaving.contains($0.player) }
            .map { RetrainingChoice(player: $0.player, position: $0.position) }
        let values = try worth.values(learnt: counted)
        let now = worth.totals(values)
        let byID = Dictionary(trainable.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        // The positions the tactic uses, in the order its slots first use them.
        var positions: [Position] = []
        for assignment in assignments {
            for position in [assignment.ipPosition, assignment.oopPosition] where !positions.contains(position) {
                positions.append(position)
            }
        }

        // What each player still lacks at his place in an eleven (16 December 2026): a suggestion of another position
        // says to learn that first. Not a place the game would not let him train for.
        var elevenLearning: [PlayerID: (learning: ElevenSlotLearning, eleven: TrainingSlotBasis)] = [:]
        for (places, eleven) in [(elevens.first, TrainingSlotBasis.firstEleven), (elevens.second, .secondEleven)] {
            for place in places where elevenLearning[place.player] == nil {
                guard let player = byID[place.player], let assignment = assignments.first(where: { $0.slot == place.slot }),
                      mayTrain(player, at: assignment),
                      let learning = try IndividualTraining.elevenSlotLearning(player, at: assignment, engine: engine,
                                                                              parameters: parameters) else { continue }
                elevenLearning[place.player] = (learning, eleven)
            }
        }
        var suggestions: [RetrainingSuggestion] = []
        for player in trainable where learning[player.id] == nil && !leaving.contains(player.id) {
            guard let candidate = worth.place(of: player.id) else { continue }
            let held = tiers.slot(of: player.id).flatMap { tiers.ratings[player.id]?[$0.slot] }
            for position in positions {
                let choice = RetrainingChoice(player: player.id, position: position)
                let rated = try familiarity(player, position)
                guard rated < natural, !rejected.contains(choice) else { continue }
                let using = assignments.enumerated().filter {
                    ($0.element.ipPosition == position || $0.element.oopPosition == position) && mayTrain(player, at: $0.element)
                }
                guard !using.isEmpty else { continue }
                let learnt = asNatural(player, at: [position])
                var changed = values
                var couldEnter = false
                for (slot, assignment) in using {
                    let rating = try engine.rating(for: learnt, in: assignment).value
                    changed[slot][candidate] = rating
                    let second = tiers.second[assignment.slot].flatMap { tiers.ratings[$0]?[assignment.slot] }
                    if second.map({ rating > $0 }) ?? true || held.map({ rating > $0 }) ?? false { couldEnter = true }
                }
                guard couldEnter else { continue }
                let after = worth.totals(changed)
                let first = after.first - now.first, second = after.second - now.second
                // More than the last bits of a sum: two elevens that only swap equal slots are no gain.
                guard first + second > gainNoise else { continue }
                // From the owner's own retrainings where his age band has a measured pace, else the carried-over estimate.
                let toSolid = (try? Training.weeksToSolid(for: player, learning: position, from: rated, paces: paces,
                                                          parameters: parameters)).flatMap { $0 }
                let weeks = toSolid.flatMap { $0.weeks }
                // That the timings are older games' is true of every estimate, so it is said once over the list
                // (`AdvisorText.retrainingTimingsCaution`), not among each suggestion's cautions.
                var cautions: [String] = []
                if rated < parameters.outOfPositionBelow.value { cautions.append(AdvisorText.mayNeverBeNatural) }
                if let place = elevenLearning[player.id], place.learning.position != position {
                    cautions.append(AdvisorText.learnElevenSlotFirst(position: place.learning.position,
                                                                     familiarity: place.learning.familiarity,
                                                                     eleven: place.eleven))
                }
                if let versatility = player.attributes[.versatility],
                   versatility < parameters.learnabilityRules.value.lowVersatilityBelow {
                    cautions.append(AdvisorText.lowVersatilityCaution)
                }
                // Those already learning the position, set beside him at the slot where he would rate best.
                var rivals: [RetrainingRival] = []
                if let best = using.max(by: { changed[$0.offset][candidate] < changed[$1.offset][candidate] }) {
                    for other in counted where other.position == position && other.player != player.id {
                        guard let rival = byID[other.player], mayTrain(rival, at: best.element) else { continue }
                        let rating = try engine.rating(for: asNatural(rival, at: [position]), in: best.element).value
                        rivals.append(RetrainingRival(player: rival.id, name: rival.name,
                                                      ratingGap: rating - changed[best.offset][candidate],
                                                      weeksToSolid: weeksToSolid[other]))
                    }
                }
                suggestions.append(RetrainingSuggestion(
                    choice: choice, name: player.name, age: player.age, squad: player.squad, familiarity: rated,
                    slots: using.map(\.element.slot), firstElevenGain: first, secondElevenGain: second, weeks: weeks,
                    weeksBasis: toSolid?.basis, cautions: cautions, countsUnderWay: !counted.isEmpty, rivals: rivals))
            }
        }
        suggestions.sort { a, b in
            if a.benefit != b.benefit { return a.benefit > b.benefit }
            if a.firstElevenGain != b.firstElevenGain { return a.firstElevenGain > b.firstElevenGain }
            if a.name != b.name { return a.name < b.name }
            return a.choice.position.rawValue < b.choice.position.rawValue
        }
        // A player learns one position at a time, so he is listed once, at the position that helps most.
        var seen = Set<PlayerID>()
        let best = suggestions.filter { seen.insert($0.choice.player).inserted }
        return RetrainingOptionsReport(tactic: tactic.name, columns: columns, rows: rows, top: Array(best.prefix(listed)))
    }
}

extension RatingEngine {
    /// His rating at the slot with both of its positions at a natural's familiarity (`RetrainingWorth.natural`),
    /// everything else as it is: the retraining screen's "as a natural" and Scouting's rating once retrained.
    public func ratingIfNatural(for player: Player, in assignment: SlotAssignment) throws -> Double {
        var copy = player
        for position in [assignment.ipPosition, assignment.oopPosition] { copy.familiarity[position] = RetrainingWorth.natural }
        return try rating(for: copy, in: assignment).value
    }
}
