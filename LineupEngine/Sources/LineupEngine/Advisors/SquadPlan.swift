import Foundation

/// The squad plan: the first and second elevens of the squad one or two seasons on, and what each player in them
/// should start learning now (`docs/superpowers/specs/2026-12-20-fm27-squad-plan-design.md`). It is this tool's
/// forecast, not a fact.
public enum SquadPlan {
    /// The horizons the plan is worked out for, in seasons.
    public static let seasonsOffered = [1, 2]

    /// Who is left out of the future squad: a player on loan here, marked to sell, advised to leave by Player Removal,
    /// or in his last year and not being renewed, each once with the first of those reasons. A mark to loan out is no
    /// reason here, unlike in Scouting, since he will be back; `Scouting.going` gives a player one reason and puts a
    /// mark first, so it is handed only the marks to sell, and a player marked to loan out who is advised to leave or
    /// not being renewed is still going.
    public static func going(players: [Player], ownClub: String?, marks: [PlayerID: SaleMark],
                             advisedToLeave: Set<PlayerID>, notBeingRenewed: Set<PlayerID>) -> [Going] {
        let toSell = marks.filter { $0.value == .toSell }
        return Scouting.going(players: players, ownClub: ownClub, marks: toSell, advisedToLeave: advisedToLeave,
                              notBeingRenewed: notBeingRenewed)
    }

    /// Each player in the first eleven of any of `reports`, made for `tactic`, with the positions his places there use in
    /// either phase: whom the planner favours in full while he learns one of them (`PlanRequest.plannedFirstEleven`).
    public static func firstElevenPositions(_ reports: [SquadPlanReport], tactic: Tactic,
                                            catalog: RoleCatalog) throws -> [PlayerID: Set<Position>] {
        let assignments = Dictionary(try tactic.assignments(catalog: catalog).map { ($0.slot, $0) },
                                     uniquingKeysWith: { first, _ in first })
        var found: [PlayerID: Set<Position>] = [:]
        for place in reports.flatMap(\.first) {
            guard let at = assignments[place.slot] else { continue }
            found[place.player, default: []].formUnion([at.ipPosition, at.oopPosition])
        }
        return found
    }

    /// His ability `seasons` seasons on. With a coming season in his reach estimate it is that season's ability, the
    /// last one when the estimate is shorter than the horizon. Otherwise it is his ability less the decline rule's fall
    /// for each of the seasons, begun at his age, his age plus one and so on, never below 0: the horizon counts the
    /// seasons, not `declineRules.seasons`. Throws what `Reach.estimate` throws.
    static func abilityThen(_ player: Player, seasons: Int, growth: GrowthContext,
                            parameters: EngineParameters) throws -> Double {
        try forecast(player, seasons: seasons, growth: growth, parameters: parameters).ability
    }

    /// `abilityThen`, and the training facilities level his reach estimate had to assume, when it did.
    static func forecast(_ player: Player, seasons: Int, growth: GrowthContext,
                         parameters: EngineParameters) throws -> (ability: Double, assumedFacilities: Int?) {
        let reach = try Reach.estimate(for: player, parameters: parameters, growth: growth)
        if reach.bySeason.count > 1 {
            return (reach.bySeason[min(seasons, reach.bySeason.count - 1)], reach.assumedFacilities)
        }
        let rules = parameters.declineRules.value
        var ability = Double(player.currentAbility)
        for season in 0..<seasons { ability -= Renewal.fall(at: player.age + season, rules: rules) }
        return (max(ability, 0), nil)
    }

    /// A rating of his today taken to his ability then, as a young player's reach rating is (`Development.scaled`).
    static func ratingThen(_ rating: Double, of player: Player, abilityThen: Double,
                           parameters: EngineParameters) -> Double {
        Development.scaled(rating, from: Double(player.currentAbility), to: abilityThen, parameters)
    }
}

/// What the squad plan takes off a player's rating as a natural at a slot he would have to learn, in rating points:
/// a part for starting a retraining at all, and a part for each point of position rating he is short of natural at
/// the slot's positions. See `EngineParameters.squadPlanLearningPrice`.
public struct SquadPlanLearningPrice: Equatable, Sendable {
    public var toStart: Double
    public var perPoint: Double

    public init(toStart: Double, perPoint: Double) {
        self.toStart = toStart; self.perPoint = perPoint
    }

    /// The price of learning a slot he is `points` short of natural at, over its positions.
    public func price(points: Int) -> Double {
        toStart + perPoint * Double(points)
    }
}

/// A player and the slot of the tactic the plan would have him learn: what "Not him" keeps.
public struct SquadPlanChoice: Hashable, Codable, Sendable {
    public let player: PlayerID
    public let slot: SlotID

    public init(player: PlayerID, slot: SlotID) {
        self.player = player; self.slot = slot
    }
}

public enum SquadPlanEleven: Equatable, Sendable { case first, second }

public enum SquadPlanStepKind: Equatable, Sendable {
    /// He can start learning it today.
    case startNow
    /// He is learning it, in a retraining tied to the step's slot or to one the same to play.
    case underWay
    /// He is out on loan, so it waits until he is back.
    case whenBack
}

/// A player's place in an eleven of the future squad.
public struct SquadPlanPlace: Equatable, Sendable {
    public let slot: SlotID
    public let player: PlayerID
    public let name: String
    public let ageThen: Int
    /// His rating there then, on the familiarity the plan placed him on.
    public let ratingThen: Double
    /// He has a step: he was placed on familiarity he does not have today.
    public let learns: Bool
    /// He is out on loan today.
    public let isOnLoan: Bool

    public init(slot: SlotID, player: PlayerID, name: String, ageThen: Int, ratingThen: Double, learns: Bool,
                isOnLoan: Bool) {
        self.slot = slot; self.player = player; self.name = name; self.ageThen = ageThen
        self.ratingThen = ratingThen; self.learns = learns; self.isOnLoan = isOnLoan
    }
}

/// Who holds a step's place in the same eleven today.
public struct SquadPlanHolder: Equatable, Sendable {
    public let name: String
    /// What he would rate there then, as he is; nil when he is going.
    public let ratingThen: Double?
    public let going: GoingReason?

    public init(name: String, ratingThen: Double?, going: GoingReason?) {
        self.name = name; self.ratingThen = ratingThen; self.going = going
    }
}

/// What a player in a future eleven has to learn for his place.
public struct SquadPlanStep: Equatable, Sendable {
    public let kind: SquadPlanStepKind
    public let choice: SquadPlanChoice
    public let name: String
    public let age: Int
    public let ageThen: Int
    public let eleven: SquadPlanEleven
    /// What he learns next, the In Possession position before the Out of Possession one, and his rating there today.
    public let position: Position
    public let familiarity: Int
    /// The slot's other position, when the plan counts on that too and he is under 20 there.
    public let after: Position?
    /// His rating at the slot today and then, on the familiarity the plan placed him on.
    public let ratingIfNaturalNow: Double
    public let ratingThen: Double
    /// Nil when he holds the place today, or nobody does.
    public let holder: SquadPlanHolder?
    /// What each future eleven's total rating would lose if he never learnt the place.
    public let firstElevenGain: Double
    public let secondElevenGain: Double
    /// The weeks to solid at `position` (`Training.weeksToSolid`); nil when he is solid there, or there is no figure.
    public let weeks: Int?
    public let weeksBasis: WeeksBasis?
    /// A retraining of another position that starting this one would end.
    public let replaces: Position?
    /// He is already learning `position`, not tied to this slot: starting ties that retraining to it.
    public let tiesRetraining: Bool
    public let cautions: [String]

    public init(kind: SquadPlanStepKind, choice: SquadPlanChoice, name: String, age: Int, ageThen: Int,
                eleven: SquadPlanEleven, position: Position, familiarity: Int, after: Position?,
                ratingIfNaturalNow: Double, ratingThen: Double, holder: SquadPlanHolder?, firstElevenGain: Double,
                secondElevenGain: Double, weeks: Int?, weeksBasis: WeeksBasis?, replaces: Position?,
                tiesRetraining: Bool, cautions: [String]) {
        self.kind = kind; self.choice = choice; self.name = name; self.age = age; self.ageThen = ageThen
        self.eleven = eleven; self.position = position; self.familiarity = familiarity; self.after = after
        self.ratingIfNaturalNow = ratingIfNaturalNow; self.ratingThen = ratingThen; self.holder = holder
        self.firstElevenGain = firstElevenGain; self.secondElevenGain = secondElevenGain; self.weeks = weeks
        self.weeksBasis = weeksBasis; self.replaces = replaces; self.tiesRetraining = tiesRetraining
        self.cautions = cautions
    }
}

/// A player of today's elevens who is in neither future eleven.
public struct SquadPlanLeftOut: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    /// Why he is going; nil when he stays and is no longer among the best.
    public let going: GoingReason?

    public init(player: PlayerID, name: String, going: GoingReason?) {
        self.player = player; self.name = name; self.going = going
    }
}

public struct SquadPlanReport: Equatable, Sendable {
    public let tactic: String
    public let seasons: Int
    /// In the tactic's slot order; a slot nobody could be put at is absent.
    public let first: [SquadPlanPlace]
    public let second: [SquadPlanPlace]
    /// Largest gain first, then the first eleven before the second, then name, then key.
    public let steps: [SquadPlanStep]
    /// Today's first eleven, then its second, each in slot order.
    public let leftOut: [SquadPlanLeftOut]
    /// What is said once over the plan.
    public let notes: [String]
    /// The training facilities level a reach estimate assumed, having none to read; nil when none did.
    public let assumedFacilities: Int?

    public init(tactic: String, seasons: Int, first: [SquadPlanPlace], second: [SquadPlanPlace],
                steps: [SquadPlanStep], leftOut: [SquadPlanLeftOut], notes: [String], assumedFacilities: Int?) {
        self.tactic = tactic; self.seasons = seasons; self.first = first; self.second = second
        self.steps = steps; self.leftOut = leftOut; self.notes = notes; self.assumedFacilities = assumedFacilities
    }
}

extension SquadPlan {
    /// The game's highest position rating: a natural.
    private static let natural = RetrainingWorth.natural
    /// The weeks the plan gives a season of learning.
    static let weeksInASeason = 52

    /// Each player's rating then at every slot: as he is, and as a natural where he may learn the slot.
    /// `[slot][player]`, slots in the tactic's order and players by key.
    private struct Values {
        var asIs: [[Double]]
        var learnt: [[Double?]]
        /// What learning the slot costs him in the solve (`SquadPlanLearningPrice`).
        var price: [[Double]]
    }

    /// The two elevens picked from `Values`: the player at each slot, whether he learns it, and each eleven's total
    /// rating with the price not deducted.
    private struct Solved {
        var first: [Int?]
        var second: [Int?]
        var learns: [[Bool]]
        var firstTotal: Double
        var secondTotal: Double
    }

    /// The elevens of the squad `seasons` seasons on and what each player in them has to learn, for `tactic`.
    ///
    /// **The future squad** is `players` without those in `going` (`SquadPlan.going`): players out on loan and injured
    /// players are in it. **Each rating then** is a rating at full fitness taken to his ability then (`ratingThen`).
    /// A player has a rating **as he is**, with a retraining of his in `accepted` counted as finished (natural at both
    /// positions of its chosen slot while the tactic has that slot and it uses the retraining's position, otherwise
    /// natural at its position), and a rating **as a natural** at both of a slot's positions, where the game would let
    /// him train there, he is not natural at both already and the slot, or one the same to play, is not in
    /// `turnedDown`. At a slot in `turnedDown`, or one the same to play, his rating as he is counts no retraining
    /// either: he is rated there on today's familiarity alone. The elevens are solved as `RatedSquad.tiers()` solves them, a player's value at a slot being the
    /// higher of his rating as he is and his rating as a natural less `squadPlanLearningPrice`, which grows with the
    /// points of position rating he is short of natural over the slot's positions, a retraining under way counted as
    /// finished; placed by the second, he learns the slot.
    ///
    /// **A step** is given for each placed player whom the plan placed on familiarity he does not have today. **Its
    /// gain** is each eleven's total rating less the same total with the elevens solved again with him rated, at the
    /// slot and every slot the same to play, on today's familiarity and nothing else, and with nobody learning
    /// anything the plan does not already have him learn. Without that last part the solve has somebody else learn
    /// the place instead, and the plan's most valuable step shows a gain of nothing (found on the first run of the
    /// tests, 20 December 2026; the design had only "solved again").
    ///
    /// `elevens` are today's, for who holds a place now, who is left out, and the caution to learn first where he
    /// plays today. Throws `DuplicatePlayerError`, what `Tactic.assignments` throws, and `RatingError` for a player
    /// with missing data. `seasons` must be one of `seasonsOffered`.
    public static func report(tactic: Tactic, players: [Player], ownClub: String?, seasons: Int, going: [Going],
                              elevens: ElevensReport, accepted: [Retraining], turnedDown: Set<SquadPlanChoice>,
                              paces: RetrainingPaces, growth: GrowthContext, catalog: RoleCatalog,
                              profile: RatingProfile, parameters: EngineParameters) throws -> SquadPlanReport {
        try work(tactic: tactic, players: players, ownClub: ownClub, seasons: seasons, going: going, elevens: elevens,
                 accepted: accepted, turnedDown: turnedDown, paces: paces, growth: growth, catalog: catalog,
                 profile: profile, parameters: parameters)
    }

    /// The first eleven of the squad `seasons` seasons on, each placed player with his slot: what `report` gives as
    /// `first`, by the same solve, with no steps, gains or notes worked out. The advice reads it one season on to keep
    /// a player at home and favour him for starts (docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md).
    /// Throws as `report` does; `seasons` must be one of `seasonsOffered`.
    public static func firstEleven(tactic: Tactic, players: [Player], ownClub: String?, seasons: Int, going: [Going],
                                   accepted: [Retraining], turnedDown: Set<SquadPlanChoice>, growth: GrowthContext,
                                   catalog: RoleCatalog, profile: RatingProfile,
                                   parameters: EngineParameters) throws -> [PlayerID: SlotID] {
        let plan = try work(tactic: tactic, players: players, ownClub: ownClub, seasons: seasons, going: going,
                            elevens: nil, accepted: accepted, turnedDown: turnedDown, paces: .none, growth: growth,
                            catalog: catalog, profile: profile, parameters: parameters)
        return Dictionary(plan.first.map { ($0.player, $0.slot) }, uniquingKeysWith: { first, _ in first })
    }

    /// `report`, or with no `elevens` its two elevens alone: the places with `learns` as the report has it, and no
    /// steps, nobody left out. One body, so the elevens the advice reads are the ones the tab shows.
    private static func work(tactic: Tactic, players: [Player], ownClub: String?, seasons: Int, going: [Going],
                             elevens: ElevensReport?, accepted: [Retraining], turnedDown: Set<SquadPlanChoice>,
                             paces: RetrainingPaces, growth: GrowthContext, catalog: RoleCatalog,
                             profile: RatingProfile, parameters: EngineParameters) throws -> SquadPlanReport {
        precondition(seasonsOffered.contains(seasons), "The squad plan looks 1 or 2 seasons ahead, got \(seasons)")
        try DuplicatePlayerError.check(players)
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let learningPrice = parameters.squadPlanLearningPrice.value
        let solid = parameters.depthSolidFamiliarity.value
        let goingReason = Dictionary(going.map { ($0.player, $0.reason) }, uniquingKeysWith: { first, _ in first })
        let staying = players.sorted { $0.id.key < $1.id.key }.filter { goingReason[$0.id] == nil }
        let place = Dictionary(staying.enumerated().map { ($0.element.id, $0.offset) }, uniquingKeysWith: { first, _ in first })
        let byID = Dictionary(players.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let retraining = Dictionary(accepted.map { ($0.player, $0) }, uniquingKeysWith: { first, _ in first })
        let slotIndex = Dictionary(assignments.enumerated().map { ($0.element.slot, $0.offset) },
                                   uniquingKeysWith: { first, _ in first })

        // The slots the same to play as each slot, itself among them.
        let twins: [[Int]] = assignments.map { a in
            assignments.indices.filter { index in
                let b = assignments[index]
                return a.ipPosition == b.ipPosition && a.ipRole.name == b.ipRole.name
                    && a.oopPosition == b.oopPosition && a.oopRole.name == b.oopRole.name
            }
        }
        var barred: [PlayerID: Set<Int>] = [:]
        for choice in turnedDown {
            guard let slot = slotIndex[choice.slot] else { continue }   // a slot the tactic no longer has
            barred[choice.player, default: []].formUnion(twins[slot])
        }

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
        func positions(of assignment: SlotAssignment) -> [Position] {
            assignment.ipPosition == assignment.oopPosition ? [assignment.ipPosition]
                : [assignment.ipPosition, assignment.oopPosition]
        }
        /// The player with his retraining under way counted as finished.
        func counted(_ player: Player) -> Player {
            guard let learning = retraining[player.id] else { return player }
            var copy = player
            copy.familiarity[learning.position] = natural
            if let slot = learning.chosenSlot.flatMap({ slotIndex[$0] }),
               positions(of: assignments[slot]).contains(learning.position) {
                for position in positions(of: assignments[slot]) { copy.familiarity[position] = natural }
            }
            return copy
        }

        // Every rating, today's and then's.
        var scale: [Double] = []
        var assumedFacilities: Int?
        let asCounted = staying.map(counted)
        for player in staying {
            let forecast = try forecast(player, seasons: seasons, growth: growth, parameters: parameters)
            scale.append(ratingThen(1, of: player, abilityThen: forecast.ability, parameters: parameters))
            if assumedFacilities == nil { assumedFacilities = forecast.assumedFacilities }
        }
        var plainNow: [[Double]] = [], asIsNow: [[Double]] = [], naturalNow: [[Double?]] = [], prices: [[Double]] = []
        for (slot, assignment) in assignments.enumerated() {
            var plain: [Double] = [], asIs: [Double] = [], learnt: [Double?] = [], price: [Double] = []
            for (index, player) in staying.enumerated() {
                let own = try engine.rating(for: player, in: assignment).value
                plain.append(own)
                // Turned down there, he is rated on today's familiarity alone: no retraining of his is counted as
                // finished at the slot, or "Not him" would leave a card that rests on one where it was.
                let isBarred = barred[player.id]?.contains(slot) ?? false
                asIs.append(retraining[player.id] == nil || isBarred
                    ? own : try engine.rating(for: asCounted[index], in: assignment).value)
                // The points he is short of natural over the slot's positions, a retraining under way counted as
                // finished: how far he has to go, which the price grows with.
                let short = try positions(of: assignment).reduce(0) { try $0 + max(0, natural - familiarity(asCounted[index], $1)) }
                price.append(learningPrice.price(points: short))
                if short > 0, mayTrain(player, at: assignment), !isBarred {
                    learnt.append(try engine.ratingIfNatural(for: player, in: assignment))
                } else {
                    learnt.append(nil)
                }
            }
            plainNow.append(plain); asIsNow.append(asIs); naturalNow.append(learnt); prices.append(price)
        }
        let values = Values(
            asIs: asIsNow.map { row in row.indices.map { row[$0] * scale[$0] } },
            learnt: naturalNow.map { row in row.indices.map { index in row[index].map { $0 * scale[index] } } },
            price: prices)

        func solve(_ values: Values) -> Solved {
            var priced: [[Double]] = [], learns: [[Bool]] = []
            for slot in assignments.indices {
                var row: [Double] = [], learning: [Bool] = []
                for index in staying.indices {
                    let asIs = values.asIs[slot][index]
                    let price = values.price[slot][index]
                    // More than the last bits of a sum, so equal ratings never flip between the two.
                    if let learnt = values.learnt[slot][index], learnt - price > asIs + RetrainingWorth.gainNoise {
                        row.append(learnt - price); learning.append(true)
                    } else {
                        row.append(asIs); learning.append(false)
                    }
                }
                priced.append(row); learns.append(learning)
            }
            func total(_ chosen: [Int?]) -> Double {
                var sum = 0.0
                for (slot, index) in chosen.enumerated() {
                    guard let index else { continue }
                    sum += learns[slot][index] ? values.learnt[slot][index]! : values.asIs[slot][index]
                }
                return sum
            }
            let first = AssignmentSolver.maximise(values: priced.map { $0.map { Optional($0) } })
            let used = Set(first.compactMap { $0 })
            let remaining = staying.indices.filter { !used.contains($0) }
            let second = AssignmentSolver.maximise(values: priced.map { row in remaining.map { Optional(row[$0]) } })
                .map { $0.map { remaining[$0] } }
            return Solved(first: first, second: second, learns: learns, firstTotal: total(first), secondTotal: total(second))
        }
        let solved = solve(values)
        // The plan's own learning and nothing more: what a step's gain is counted against.
        var planned = values
        for slot in assignments.indices {
            for index in staying.indices where planned.learnt[slot][index] != nil {
                let isPlanned = twins[slot].contains { (solved.first[$0] == index || solved.second[$0] == index) && solved.learns[$0][index] }
                if !isPlanned { planned.learnt[slot][index] = nil }
            }
        }

        // What each player still lacks where he plays today: a step for another position says to learn that first.
        var elevenLearning: [PlayerID: (learning: ElevenSlotLearning, eleven: TrainingSlotBasis)] = [:]
        for (places, eleven) in [(elevens?.first ?? [], TrainingSlotBasis.firstEleven), (elevens?.second ?? [], .secondEleven)] {
            for held in places where elevenLearning[held.player] == nil {
                guard let player = byID[held.player], let slot = slotIndex[held.slot],
                      mayTrain(player, at: assignments[slot]),
                      let learning = try IndividualTraining.elevenSlotLearning(player, at: assignments[slot], engine: engine,
                                                                              parameters: parameters) else { continue }
                elevenLearning[held.player] = (learning, eleven)
            }
        }

        var steps: [SquadPlanStep] = []
        var first: [SquadPlanPlace] = [], second: [SquadPlanPlace] = []
        for (eleven, chosen) in [(SquadPlanEleven.first, solved.first), (.second, solved.second)] {
            for (slot, index) in chosen.enumerated() {
                guard let index else { continue }
                let player = staying[index], assignment = assignments[slot]
                let learns = solved.learns[slot][index]
                let rating = learns ? values.learnt[slot][index]! : values.asIs[slot][index]
                let isOnLoan: Bool
                if case .loanedOut = LoanStatus.of(player, ownClub: ownClub) { isOnLoan = true } else { isOnLoan = false }

                // The positions the plan placed him on that he is under natural at today: the In Possession one first,
                // unless he is already learning the other, which then comes first, so that the plan does not have him
                // replace a retraining of a position the place needs (found on the owner's squad, 20 December 2026).
                let isBarred = barred[player.id]?.contains(slot) ?? false
                var relied = try isBarred ? [] : positions(of: assignment).filter { position in
                    guard try familiarity(player, position) < natural else { return false }
                    return try learns || familiarity(asCounted[index], position) >= natural
                }
                if let underWay = retraining[player.id]?.position, let held = relied.firstIndex(of: underWay), held > 0 {
                    relied.swapAt(0, held)
                }
                func placed(learns hasStep: Bool) -> SquadPlanPlace {
                    SquadPlanPlace(slot: assignment.slot, player: player.id, name: player.name, ageThen: player.age + seasons,
                                   ratingThen: rating, learns: hasStep, isOnLoan: isOnLoan)
                }
                guard let next = relied.first else {
                    if eleven == .first { first.append(placed(learns: false)) } else { second.append(placed(learns: false)) }
                    continue
                }
                if eleven == .first { first.append(placed(learns: true)) } else { second.append(placed(learns: true)) }
                // The elevens alone: no step is worked out, so nothing is solved again.
                guard let elevens else { continue }

                let learning = retraining[player.id]
                let isTied = learning.map { learning in
                    learning.position == next
                        && (learning.chosenSlot.flatMap { slotIndex[$0] }.map { twins[slot].contains($0) } ?? false)
                } ?? false
                let kind: SquadPlanStepKind = isTied ? .underWay : (isOnLoan ? .whenBack : .startNow)

                // What the plan would lose if he never learnt the place.
                var without = planned
                for twin in twins[slot] {
                    without.asIs[twin][index] = plainNow[twin][index] * scale[index]
                    without.learnt[twin][index] = nil
                }
                let lost = solve(without)

                let today = (eleven == .first ? elevens.first : elevens.second).first { $0.slot == assignment.slot }
                var holder: SquadPlanHolder?
                if let today, today.player != player.id {
                    if let reason = goingReason[today.player] {
                        holder = SquadPlanHolder(name: today.name, ratingThen: nil, going: reason)
                    } else {
                        holder = SquadPlanHolder(name: today.name, ratingThen: place[today.player].map { values.asIs[slot][$0] },
                                                 going: nil)
                    }
                }

                let rated = try familiarity(player, next)
                var weeks: Int?, weeksBasis: WeeksBasis?
                var cautions: [String] = []
                // Weeks run to solid: a position he is already solid at counts as none.
                var total = 0, paceGivesNone = false
                for position in relied {
                    let from = try familiarity(player, position)
                    guard from < solid,
                          let toSolid = (try? Training.weeksToSolid(for: player, learning: position, from: from, paces: paces,
                                                                    parameters: parameters)).flatMap({ $0 }) else { continue }
                    if position == next { weeks = toSolid.weeks; weeksBasis = toSolid.basis }
                    if let counted = toSolid.weeks { total += counted } else { paceGivesNone = true }
                }
                if paceGivesNone || total > weeksInASeason * seasons {
                    cautions.append(AdvisorText.squadPlanMayNotFit(seasons: seasons))
                }
                if try relied.contains(where: { try familiarity(player, $0) < parameters.outOfPositionBelow.value }) {
                    cautions.append(AdvisorText.mayNeverBeNatural)
                }
                // Not when the step itself has him learn that position, after the one he is already learning.
                if let held = elevenLearning[player.id], !relied.contains(held.learning.position) {
                    cautions.append(AdvisorText.learnElevenSlotFirst(position: held.learning.position,
                                                                     familiarity: held.learning.familiarity,
                                                                     eleven: held.eleven))
                }
                if let versatility = player.attributes[.versatility],
                   versatility < parameters.learnabilityRules.value.lowVersatilityBelow {
                    cautions.append(AdvisorText.lowVersatilityCaution)
                }

                steps.append(SquadPlanStep(
                    kind: kind, choice: SquadPlanChoice(player: player.id, slot: assignment.slot), name: player.name,
                    age: player.age, ageThen: player.age + seasons, eleven: eleven, position: next, familiarity: rated,
                    after: relied.dropFirst().first,
                    ratingIfNaturalNow: learns ? naturalNow[slot][index]! : asIsNow[slot][index], ratingThen: rating,
                    holder: holder, firstElevenGain: solved.firstTotal - lost.firstTotal,
                    secondElevenGain: solved.secondTotal - lost.secondTotal, weeks: weeks, weeksBasis: weeksBasis,
                    replaces: kind != .underWay && learning != nil && learning?.position != next ? learning?.position : nil,
                    tiesRetraining: kind != .underWay && learning?.position == next, cautions: cautions))
            }
        }
        // Gains are compared to the millionth of a point, so the last bits of two equal sums do not set the order.
        func order(_ step: SquadPlanStep) -> Double {
            ((step.firstElevenGain + step.secondElevenGain) / RetrainingWorth.gainNoise).rounded()
        }
        steps.sort { a, b in
            if order(a) != order(b) { return order(a) > order(b) }
            if a.eleven != b.eleven { return a.eleven == .first }
            if a.name != b.name { return a.name < b.name }
            return a.choice.player.key < b.choice.player.key
        }

        let placedThen = Set((first + second).map(\.player))
        let leftOut = ((elevens?.first ?? []) + (elevens?.second ?? [])).filter { !placedThen.contains($0.player) }.map {
            SquadPlanLeftOut(player: $0.player, name: $0.name, going: goingReason[$0.player])
        }
        return SquadPlanReport(tactic: tactic.name, seasons: seasons, first: first, second: second, steps: steps,
                               leftOut: leftOut,
                               notes: AdvisorText.squadPlanNotes(seasons: seasons, assumedFacilities: assumedFacilities),
                               assumedFacilities: assumedFacilities)
    }
}
