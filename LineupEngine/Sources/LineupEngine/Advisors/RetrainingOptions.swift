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

/// Another place of the tactic for a player to learn, worth more to the squad's two best elevens than finishing the one he
/// trains for now.
public struct RetrainingSuggestion: Equatable, Sendable {
    /// The position he learns first: the place's In Possession one while he is under 20 there, then the other.
    public let choice: RetrainingChoice
    /// The place, with his familiarity at each half now.
    public let place: PlaceFamiliarity
    public let name: String
    public let age: Int
    public let squad: Squad
    /// His rating now at the position he learns first.
    public var familiarity: Int { place.familiarity(at: choice.position) }
    /// What the first eleven's, and the second eleven's, total rating would gain with him natural at both halves.
    public let firstElevenGain: Double
    public let secondElevenGain: Double
    public var benefit: Double { firstElevenGain + secondElevenGain }
    /// What he does and is worth if he learns no other place.
    public let staying: RetrainingStaying
    /// What learning the place adds beyond staying.
    public var advantage: Double { benefit - staying.benefit }
    /// How long he should take to be solid at the position he learns first (`Training.weeksToSolid`); nil where there is no figure.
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

    public init(choice: RetrainingChoice, name: String, age: Int, squad: Squad, place: PlaceFamiliarity,
                firstElevenGain: Double, secondElevenGain: Double, staying: RetrainingStaying = RetrainingStaying(), weeks: Int?, weeksBasis: WeeksBasis? = nil,
                cautions: [String], countsUnderWay: Bool = false, rivals: [RetrainingRival] = []) {
        self.choice = choice; self.name = name; self.age = age; self.squad = squad; self.place = place
        self.staying = staying; self.firstElevenGain = firstElevenGain; self.secondElevenGain = secondElevenGain
        self.weeks = weeks; self.weeksBasis = weeksBasis ?? (weeks == nil ? nil : .estimate)
        self.cautions = cautions; self.countsUnderWay = countsUnderWay; self.rivals = rivals
    }
}

/// A player already learning the position a suggestion is for, set beside the suggested player.
public struct RetrainingRival: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    /// His rating as a natural less the suggested player's, as naturals at the place suggested.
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
    /// At most `RetrainingOptions.listed`, the most beyond staying first.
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
    /// **The top list is by place** (31 December 2026, the owner: he reads the tab as a place in his tactic, not a
    /// position on the field). Slots with the same two positions are one place. A candidate is a player and a place that is
    /// neither his in an eleven nor the one he is trained for (`trained`, the Individual tab's advice: finishing those is
    /// that tab's work), where as a natural he would beat the second eleven's rating, or his own at the slot he holds. Its
    /// benefit is the rise in each eleven's total with him natural at both halves, the elevens solved again, and it counts
    /// only when he then plays there. It is listed only when that is more than **staying** gives: natural at both halves of
    /// the place he is trained for, or with no advice of his place in an eleven. Most beyond staying first, then the larger
    /// benefit, the first eleven's rise, name and the tactic's order; a player once. A place whose first position to learn
    /// is in `rejected` is not listed.
    ///
    /// **Retrainings under way are counted as finished** (13 December 2026, the owner's choice): each accepted
    /// retraining of a player the elevens rate, who is not in `leaving`, is taken as natural at its position in the
    /// ratings the benefits are counted from, so a suggestion's gains are what he adds on top of them, and one that starts with a
    /// position somebody is already learning names him (`RetrainingRival`), with `weeksToSolid` for how far off he is.
    /// With none under way everything is as it was.
    ///
    /// Throws what `Tactic.assignments` throws, and `RatingError` for a player with missing data.
    public static func report(tactic: Tactic, players: [Player], ownClub: String?, elevens: ElevensReport,
                              accepted: [Retraining], rejected: Set<RetrainingChoice>, leaving: Set<PlayerID> = [],
                              weeksToSolid: [RetrainingChoice: Int] = [:], paces: RetrainingPaces = .none,
                              trained: [IndividualTrainingAdvice] = [], catalog: RoleCatalog, profile: RatingProfile,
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
        /// Slots with the same two positions are one place to learn, in the tactic's order.
        func isSamePlace(_ a: SlotAssignment, _ b: SlotAssignment) -> Bool {
            a.ipPosition == b.ipPosition && a.oopPosition == b.oopPosition
        }
        var places: [[Int]] = []
        for (slot, assignment) in assignments.enumerated() {
            if let held = places.firstIndex(where: { isSamePlace(assignments[$0[0]], assignment) }) {
                places[held].append(slot)
            } else {
                places.append([slot])
            }
        }
        let advised = Dictionary(trained.map { ($0.player, $0) }, uniquingKeysWith: { first, _ in first })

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
            let held = tiers.slot(of: player.id)
            let heldRating = held.flatMap { tiers.ratings[player.id]?[$0.slot] }
            let playsAt = held.flatMap { held in assignments.first { $0.slot == held.slot } }
            let trainsAt = advised[player.id].flatMap { advice in assignments.first { $0.slot == advice.slot } }
            let finishes = (trainsAt ?? playsAt).flatMap { mayTrain(player, at: $0) ? $0 : nil }
            var staying: RetrainingStaying?   // worked out only for a player with a place to compare it with

            for place in places {
                let assignment = assignments[place[0]]
                guard mayTrain(player, at: assignment), !(playsAt.map { isSamePlace($0, assignment) } ?? false),
                      !(trainsAt.map { isSamePlace($0, assignment) } ?? false) else { continue }
                guard let position = try PlaceFamiliarity(player, at: assignment).toLearn.first else { continue }
                let choice = RetrainingChoice(player: player.id, position: position)
                guard !rejected.contains(choice) else { continue }
                let changed = try worth.values(values, candidate: candidate,
                                               naturalAt: [assignment.ipPosition, assignment.oopPosition])
                guard place.contains(where: { slot in
                    let second = tiers.second[assignments[slot].slot].flatMap { tiers.ratings[$0]?[assignments[slot].slot] }
                    let rating = changed[slot][candidate]
                    return second.map { rating > $0 } ?? true || heldRating.map { rating > $0 } ?? false
                }) else { continue }
                let after = worth.solve(changed)
                // A gain he makes at another place is not this one's.
                guard let slot = after.slotOf[candidate], place.contains(slot) else { continue }
                let first = after.first - now.first, second = after.second - now.second
                // More than the last bits of a sum: two elevens that only swap equal slots are no gain.
                guard first + second > gainNoise else { continue }

                let stays: RetrainingStaying
                if let staying {
                    stays = staying
                } else {
                    var gain = (first: 0.0, second: 0.0)
                    if let finishes {
                        let finished = worth.totals(try worth.values(values, candidate: candidate,
                                                                     naturalAt: [finishes.ipPosition, finishes.oopPosition]))
                        gain = (finished.first - now.first, finished.second - now.second)
                    }
                    stays = RetrainingStaying(
                        playsAt: try playsAt.map { try PlaceFamiliarity(player, at: $0) },
                        eleven: held.map { $0.tier == 1 ? .firstEleven : .secondEleven }, training: advised[player.id],
                        finishes: try finishes.map { try PlaceFamiliarity(player, at: $0) },
                        firstElevenGain: gain.first, secondElevenGain: gain.second)
                    staying = stays
                }
                guard first + second - stays.benefit > gainNoise else { continue }

                let there = try PlaceFamiliarity(player, at: assignments[slot])
                let rated = there.familiarity(at: position)
                // From the owner's own retrainings where his age band has a measured pace, else the carried-over estimate.
                let toSolid = (try? Training.weeksToSolid(for: player, learning: position, from: rated, paces: paces,
                                                          parameters: parameters)).flatMap { $0 }
                // That the timings are older games' is true of every estimate, so it is said once over the list
                // (`AdvisorText.retrainingTimingsCaution`), not among each suggestion's cautions.
                var cautions: [String] = []
                if min(there.ipFamiliarity, there.oopFamiliarity) < parameters.outOfPositionBelow.value {
                    cautions.append(AdvisorText.mayNeverBeNatural)
                }
                if let lacks = elevenLearning[player.id], !there.toLearn.contains(lacks.learning.position) {
                    cautions.append(AdvisorText.learnElevenSlotFirst(position: lacks.learning.position,
                                                                     familiarity: lacks.learning.familiarity,
                                                                     eleven: lacks.eleven))
                }
                if let versatility = player.attributes[.versatility],
                   versatility < parameters.learnabilityRules.value.lowVersatilityBelow {
                    cautions.append(AdvisorText.lowVersatilityCaution)
                }
                // Those already learning the position, set beside him as naturals at the place.
                var rivals: [RetrainingRival] = []
                for other in counted where other.position == position && other.player != player.id {
                    guard let rival = byID[other.player], mayTrain(rival, at: assignments[slot]) else { continue }
                    let rating = try engine.ratingIfNatural(for: rival, in: assignments[slot])
                    rivals.append(RetrainingRival(player: rival.id, name: rival.name,
                                                  ratingGap: rating - changed[slot][candidate],
                                                  weeksToSolid: weeksToSolid[other]))
                }
                suggestions.append(RetrainingSuggestion(
                    choice: choice, name: player.name, age: player.age, squad: player.squad, place: there,
                    firstElevenGain: first, secondElevenGain: second, staying: stays, weeks: toSolid.flatMap { $0.weeks },
                    weeksBasis: toSolid?.basis, cautions: cautions, countsUnderWay: !counted.isEmpty, rivals: rivals))
            }
        }
        let slotOrder = Dictionary(uniqueKeysWithValues: assignments.enumerated().map { ($0.element.slot, $0.offset) })
        suggestions.sort { a, b in
            if a.advantage != b.advantage { return a.advantage > b.advantage }
            if a.benefit != b.benefit { return a.benefit > b.benefit }
            if a.firstElevenGain != b.firstElevenGain { return a.firstElevenGain > b.firstElevenGain }
            if a.name != b.name { return a.name < b.name }
            return (slotOrder[a.place.slot] ?? 0) < (slotOrder[b.place.slot] ?? 0)
        }
        // A player learns one position at a time, so he is listed once, at the place that helps most.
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
