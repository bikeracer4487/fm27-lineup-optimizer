import Foundation

/// One choice in one of the game's three individual training menus, with what it is worth to the player.
public struct TrainingOption: Equatable, Sendable {
    /// The focus's or the role's name as the game's menu has it.
    public let name: String
    /// The attributes the training screen marks for it; a role's key attributes first.
    public let attributes: [Attribute]
    /// In rating points at the slot he is judged at: what he would gain if each of its attributes rose a point and that
    /// many points came off his average trainable attribute.
    public let worth: Double
}

/// What is chosen for a player in the game's three individual training menus: the record the app keeps of a player
/// the owner has set, and what the advice is compared with to tell whether it has changed.
public struct TrainingSetting: Hashable, Codable, Sendable {
    /// The focus's name, or `TrainingCatalog.noFocus`.
    public var focus: String
    /// The position the In Possession role is chosen under in the game's menu.
    public var ipRolePosition: Position
    /// The In Possession role's name. Nil only in a record kept before 14 December 2026, when a goalkeeper whose advised
    /// role was the tactic's own was set to the game's "Playing position"; every player's role is named since.
    public var ipRole: String?
    public var oopRole: String

    public init(focus: String, ipRolePosition: Position, ipRole: String?, oopRole: String) {
        self.focus = focus
        self.ipRolePosition = ipRolePosition
        self.ipRole = ipRole
        self.oopRole = oopRole
    }
}

/// Why a player is judged at his slot.
public enum TrainingSlotBasis: Equatable, Sendable {
    /// The slot the owner chose for him (`Retraining.chosenSlot`).
    case chosen
    /// The position of a retraining he has accepted.
    case retraining
    /// A U21 or U18 player: the place he has most potential in (`TrainingTargets`, 26 December 2026).
    case potential
    /// His place in the first, or the second, eleven, which is one of his own slots.
    case firstEleven, secondEleven
    /// The best-rated of his own slots.
    case ownSlot
    /// The tactic has no slot of his own: the slot he rates best at.
    case noOwnSlot
}

/// What to set for one player on the game's individual training screen.
public struct IndividualTrainingAdvice: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let squad: Squad
    /// The slot of the tactic he is judged at.
    public let slot: SlotID
    public let basis: TrainingSlotBasis
    /// The slot's In Possession position.
    public let ipPosition: Position
    /// The position whose In Possession roles he is offered: the slot's own, or the position he is learning when the
    /// tactic uses it only out of possession. The game's role menu is set under this position.
    public let ipRolePosition: Position
    /// The slot's Out of Possession position, whose roles he is offered: the game lists an Out of Possession role under
    /// its group (`PositionText.trainingGroup`).
    public let oopPosition: Position
    public let focus: TrainingOption
    /// Always named, a goalkeeper's too: the game's "Playing position" is never advised (the owner's request of 14
    /// December 2026).
    public let ipRole: TrainingOption
    public let oopRole: TrainingOption
    public let oopRoleIsTheTactics: Bool
    /// Up to `IndividualTraining.attributesNamed` trainable attributes worth more to him than his average, most first.
    public let worthMost: [Attribute]

    /// The advice as it is set in the game's menus.
    /// Where his place in an eleven is at a slot with a position under `depthSolidFamiliarity`: the position the role
    /// advised trains, his rating there now and as a natural (16 December 2026). nil otherwise.
    public var learning: ElevenSlotLearning? = nil
    /// Solid at both halves of the place and not yet natural at both: the half the role trains (31 December 2026).
    public var finishing: PlaceFinishing? = nil
    /// Where he is judged at his target: how he stands against the squad's average there. nil otherwise.
    public var target: TrainingTargetReason? = nil

    public var setting: TrainingSetting {
        TrainingSetting(focus: focus.name, ipRolePosition: ipRolePosition,
                        ipRole: ipRole.name, oopRole: oopRole.name)
    }
}

/// The half of a place a player who is solid at both halves trains until he is natural at both, and the other.
public struct PlaceFinishing: Equatable, Sendable {
    public let position: Position
    public let familiarity: Int
    public let otherPosition: Position
    public let otherFamiliarity: Int

    public init(position: Position, familiarity: Int, otherPosition: Position, otherFamiliarity: Int) {
        self.position = position; self.familiarity = familiarity
        self.otherPosition = otherPosition; self.otherFamiliarity = otherFamiliarity
    }
}

/// A position of the slot a player plays in an eleven that he is under solid at: the In Possession one while he is under
/// solid there, then the Out of Possession one (the order the retraining screen uses).
public struct ElevenSlotLearning: Equatable, Sendable {
    public let position: Position
    public let familiarity: Int
    public let ratingNow: Double
    public let ratingIfNatural: Double

    public init(position: Position, familiarity: Int, ratingNow: Double, ratingIfNatural: Double) {
        self.position = position; self.familiarity = familiarity
        self.ratingNow = ratingNow; self.ratingIfNatural = ratingIfNatural
    }
}

/// Why a player is trained for his target, and what he has still to learn of it.
public struct TrainingTargetReason: Equatable, Sendable {
    /// His rating there as a natural less the squad's average; under 0 when he is below it everywhere.
    public let aboveAverage: Double
    /// His familiarity at the position the role is chosen under, while he is still learning it; nil once he has.
    public let familiarity: Int?
    /// Whether it is held though another place is a little better (`TrainingTarget.isHeld`).
    public let isHeld: Bool

    public init(aboveAverage: Double, familiarity: Int?, isHeld: Bool = false) {
        self.aboveAverage = aboveAverage; self.familiarity = familiarity; self.isHeld = isHeld
    }
}

public struct IndividualTrainingReport: Equatable, Sendable {
    /// By squad, then the tactic's slot order, then name.
    public let advice: [IndividualTrainingAdvice]
    /// The names of players who are an option at no slot of the tactic, by name; they have no advice.
    public let withoutSlot: [String]
}

/// Which focus, In Possession role and Out of Possession role to set for each player, on the reading that an option
/// moves growth toward the attributes it marks and away from the rest (`docs/superpowers/specs/
/// 2026-12-02-fm27-individual-training-advice-design.md`). How much any option trains is not measured: the worths order
/// the options and forecast nothing.
public enum IndividualTraining {
    /// How many attributes `worthMost` names at most.
    static let attributesNamed = 4
    /// The game's highest attribute value: an attribute there cannot rise.
    private static let highestAttribute = 20

    /// The advice for every player of `players` the club can train: one out on loan is left out, an injured one kept.
    /// `elevens` are the squad's elevens for `tactic`, and `accepted` the retrainings under way.
    ///
    /// A player is judged at one slot: the one the owner chose for him, while the tactic has it and it uses the position
    /// he is learning (19 December 2026), natural there or not; else the best-rated slot at the position of a retraining he has accepted, when the
    /// tactic has that position, in possession before out of possession; else, in the U21s and U18s, his target in `targets`,
    /// whatever he knows and whichever eleven he is in (26 December 2026); else his place in the first eleven, then the
    /// second, whether or not he has learnt it (16 December 2026: the role advised there trains the position he lacks,
    /// `IndividualTrainingAdvice.learning`, set under that position's menu); else his best-rated own slot; else the slot he rates best at among those he is an option at
    /// (`Depth.isOption`). The earlier slot of the tactic wins a tie.
    ///
    /// At his place in an eleven or his own slot, once solid at both halves, the role is chosen under the half that adds
    /// more until he is natural at both (`placeFinishing`, 31 December 2026).
    ///
    /// What an attribute is worth to him is his rating at that slot with the attribute a point higher, less his rating
    /// now; an attribute at 20 is worth 0. His trainable attributes are those of every focus he is offered and every
    /// role of the slot's two positions, and an option is worth the sum over its attributes of the attribute's worth
    /// less the mean over his trainable attributes. No focus at all is worth 0, and is advised (`TrainingCatalog.noFocus`)
    /// when no focus is worth more. The In Possession roles are those of the slot's In Possession
    /// position, or of the position he is learning when the tactic uses it only out of possession, since the game sets
    /// the trained position through that menu; the tactic's own role is then not among them. The focus worth most is advised, the menu's order breaking a tie;
    /// and of each position's roles the one worth most, the tactic's own winning a tie and then the role's name.
    ///
    /// Throws what `Tactic.assignments` throws, `RatingError.missingAttribute` for a player with no value for a
    /// trainable attribute, and `RatingError` for other missing data.
    ///
    /// `movedOnFrom` holds, for a player, the focuses the owner has said to move on from (the game reports that a
    /// focus is making no difference to him): they are not advised for him, so the next best is, or none.
    public static func report(tactic: Tactic, players: [Player], ownClub: String?, elevens: ElevensReport,
                              accepted: [Retraining], targets: [PlayerID: TrainingTarget] = [:], movedOnFrom: [PlayerID: Set<String>] = [:], catalog: RoleCatalog,
                              training: TrainingCatalog, profile: RatingProfile,
                              parameters: EngineParameters) throws -> IndividualTrainingReport {
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let slotOrder = Dictionary(uniqueKeysWithValues: assignments.enumerated().map { ($0.element.slot, $0.offset) })
        let squadOrder = Dictionary(uniqueKeysWithValues: Squad.allCases.enumerated().map { ($0.element, $0.offset) })
        let learning = Dictionary(accepted.map { ($0.player, $0) }, uniquingKeysWith: { first, _ in first })

        var advice: [IndividualTrainingAdvice] = []
        var withoutSlot: [String] = []
        // Sorting by key makes every list independent of input order.
        for player in players.sorted(by: { $0.id.key < $1.id.key }) {
            if case .loanedOut = LoanStatus.of(player, ownClub: ownClub) { continue }
            let target = player.squad == .firstTeam ? nil : targets[player.id]
            guard let judged = try slot(for: player, learning: learning[player.id], target: target, assignments: assignments,
                                        elevens: elevens, engine: engine, parameters: parameters) else {
                withoutSlot.append(player.name)
                continue
            }
            // At his place in an eleven, what he has still to learn there; the role advised trains it.
            var toLearn: ElevenSlotLearning?
            switch judged.basis {
            case .firstEleven, .secondEleven:
                toLearn = try elevenSlotLearning(player, at: judged.assignment, engine: engine, parameters: parameters)
            case .chosen, .retraining, .potential, .ownSlot, .noOwnSlot:
                break
            }
            // Solid at both halves there, the half that adds more until he is natural at both.
            var finishing: PlaceFinishing?
            switch judged.basis {
            case .firstEleven, .secondEleven, .ownSlot:
                if toLearn == nil {
                    finishing = try placeFinishing(player, at: judged.assignment, engine: engine, parameters: parameters)
                }
            case .chosen, .retraining, .potential, .noOwnSlot:
                break
            }
            // A position learned for the out-of-possession half of a slot is still set under the In Possession menu.
            let menu: Position
            switch judged.basis {
            case .retraining:
                menu = learning[player.id]?.position ?? judged.assignment.ipPosition
            case .chosen:
                // Once he is natural at the position, the slot's own menu.
                let position = learning[player.id]?.position ?? judged.assignment.ipPosition
                menu = (player.familiarity[position] ?? 0) < RetrainingWorth.natural ? position : judged.assignment.ipPosition
            case .potential:
                menu = try targetMenu(player, at: judged.assignment, rules: parameters.trainingTargetRules.value)
            case .firstEleven, .secondEleven, .ownSlot, .noOwnSlot:
                menu = toLearn?.position ?? finishing?.position ?? judged.assignment.ipPosition
            }
            var one = try advise(player, at: judged.assignment, basis: judged.basis, ipRolePosition: menu,
                                 movedOnFrom: movedOnFrom[player.id] ?? [], catalog: catalog, training: training,
                                 engine: engine)
            one.learning = toLearn
            one.finishing = finishing
            if judged.basis == .potential, let target {
                let rules = parameters.trainingTargetRules.value
                let familiarity = player.familiarity[menu] ?? 0
                let isLearning = menu != judged.assignment.ipPosition || familiarity < rules.learnt
                one.target = TrainingTargetReason(aboveAverage: target.aboveAverage, familiarity: isLearning ? familiarity : nil,
                                                  isHeld: target.isHeld)
            }
            advice.append(one)
        }
        advice.sort { a, b in
            let left = (squadOrder[a.squad] ?? 0, slotOrder[a.slot] ?? 0), right = (squadOrder[b.squad] ?? 0, slotOrder[b.slot] ?? 0)
            if left != right { return left < right }
            return a.name != b.name ? a.name < b.name : a.player.key < b.player.key
        }
        return IndividualTrainingReport(advice: advice, withoutSlot: withoutSlot.sorted())
    }

    /// The position a player learning his target has his In Possession role chosen under: the slot's In Possession one
    /// until he is `learnt` there, then its Out of Possession one until `otherHalf`, then the slot's own again. Throws
    /// `RatingError.missingFamiliarity`.
    private static func targetMenu(_ player: Player, at assignment: SlotAssignment, rules: TrainingTargetRules) throws -> Position {
        func familiarity(_ position: Position) throws -> Int {
            guard let value = player.familiarity[position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: position)
            }
            return value
        }
        if try familiarity(assignment.ipPosition) < rules.learnt { return assignment.ipPosition }
        return try familiarity(assignment.oopPosition) < rules.otherHalf ? assignment.oopPosition : assignment.ipPosition
    }

    /// The slot of a retraining under way: the one the owner chose, while the tactic has it and it uses the position,
    /// else the best-rated at the position, in possession before out of possession; nil when the tactic has neither.
    static func retrainingSlot(for player: Player, _ learning: Retraining?, assignments: [SlotAssignment],
                               engine: RatingEngine) throws -> (assignment: SlotAssignment, basis: TrainingSlotBasis)? {
        guard let learning else { return nil }
        if let chosen = learning.chosenSlot, let target = assignments.first(where: {
            $0.slot == chosen && ($0.ipPosition == learning.position || $0.oopPosition == learning.position)
        }) {
            return (target, .chosen)
        }
        let target = try best(assignments.filter { $0.ipPosition == learning.position }, for: player, engine: engine)
            ?? best(assignments.filter { $0.oopPosition == learning.position }, for: player, engine: engine)
        return target.map { ($0, .retraining) }
    }

    /// The best-rated of `candidates`, the earliest winning a tie.
    private static func best(_ candidates: [SlotAssignment], for player: Player, engine: RatingEngine) throws -> SlotAssignment? {
        var found: (assignment: SlotAssignment, rating: Double)?
        for candidate in candidates {
            let rating = try engine.rating(for: player, in: candidate).value
            if found.map({ rating > $0.rating }) ?? true { found = (candidate, rating) }
        }
        return found?.assignment
    }

    /// The slot a player is judged at and why; nil when he is an option at no slot.
    private static func slot(for player: Player, learning: Retraining?, target: TrainingTarget?, assignments: [SlotAssignment],
                             elevens: ElevensReport, engine: RatingEngine, parameters: EngineParameters) throws
        -> (assignment: SlotAssignment, basis: TrainingSlotBasis)? {
        if let place = try retrainingSlot(for: player, learning, assignments: assignments, engine: engine) { return place }
        if let target, let assignment = assignments.first(where: { $0.slot == target.slot }) { return (assignment, .potential) }
        // His place in an eleven, learnt or not (16 December 2026): the role advised there trains what he lacks. Not a
        // place the game would not let him train for: goal for a goalkeeper only, and only goal for him.
        let isGoalkeeper = RatingEngine.isGoalkeeper(player, parameters: parameters)
        for (places, basis) in [(elevens.first, TrainingSlotBasis.firstEleven), (elevens.second, .secondEleven)] {
            if let place = places.first(where: { $0.player == player.id }),
               let assignment = assignments.first(where: { $0.slot == place.slot }),
               (assignment.ipPosition == .goalkeeper || assignment.oopPosition == .goalkeeper) == isGoalkeeper {
                return (assignment, basis)
            }
        }
        let own = try assignments.filter { try Depth.isOwnSlot(player, at: $0, parameters: parameters) }
        if let assignment = try best(own, for: player, engine: engine) { return (assignment, .ownSlot) }
        let options = try assignments.filter { try Depth.isOption(player, at: $0, parameters: parameters) }
        return try best(options, for: player, engine: engine).map { ($0, .noOwnSlot) }
    }

    /// The position of `assignment` he is under `depthSolidFamiliarity` at, the In Possession one first, with his
    /// rating there now and as a natural; nil when he is solid at both. Throws `RatingError.missingFamiliarity`.
    static func elevenSlotLearning(_ player: Player, at assignment: SlotAssignment, engine: RatingEngine,
                                   parameters: EngineParameters) throws -> ElevenSlotLearning? {
        let solid = parameters.depthSolidFamiliarity.value
        for position in [assignment.ipPosition, assignment.oopPosition] {
            guard let value = player.familiarity[position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: position)
            }
            if value < solid {
                return ElevenSlotLearning(position: position, familiarity: value,
                                          ratingNow: try engine.rating(for: player, in: assignment).value,
                                          ratingIfNatural: try engine.ratingIfNatural(for: player, in: assignment))
            }
        }
        return nil
    }

    /// The half of `assignment` that adds more rating for each point of familiarity still to gain, for a player solid at
    /// both and not natural at both; the In Possession half wins a tie. By the point and not in all: what is
    /// left in all shrinks as he gains, and the choice would turn back before he is natural. Nil under solid at either,
    /// natural at both, or where both halves are one position. Throws `RatingError.missingFamiliarity`.
    static func placeFinishing(_ player: Player, at assignment: SlotAssignment, engine: RatingEngine,
                               parameters: EngineParameters) throws -> PlaceFinishing? {
        let place = try PlaceFamiliarity(player, at: assignment)
        let solid = parameters.depthSolidFamiliarity.value
        guard place.ipPosition != place.oopPosition, place.ipFamiliarity >= solid, place.oopFamiliarity >= solid,
              !place.isNatural else { return nil }
        let now = try engine.rating(for: player, in: assignment).value
        func perPoint(_ position: Position) throws -> Double {
            let short = RetrainingWorth.natural - place.familiarity(at: position)
            guard short > 0 else { return -.infinity }
            let natural = RetrainingWorth.asNatural(player, at: position)
            return (try engine.rating(for: natural, in: assignment).value - now) / Double(short)
        }
        let trainsOut = try perPoint(place.oopPosition) > perPoint(place.ipPosition) + RetrainingWorth.gainNoise
        let position = trainsOut ? place.oopPosition : place.ipPosition
        let other = trainsOut ? place.ipPosition : place.oopPosition
        return PlaceFinishing(position: position, familiarity: place.familiarity(at: position),
                              otherPosition: other, otherFamiliarity: place.familiarity(at: other))
    }

    static func advise(_ player: Player, at assignment: SlotAssignment, basis: TrainingSlotBasis,
                               ipRolePosition: Position, movedOnFrom: Set<String>, catalog: RoleCatalog, training: TrainingCatalog, engine: RatingEngine) throws
        -> IndividualTrainingAdvice {
        let focuses = training.focuses(forGoalkeeper: assignment.ipPosition == .goalkeeper)
        let ipRoles = catalog.roles(phase: .inPossession, at: ipRolePosition)
        // The tactic's own role wins a tie in the slot's own menu.
        let tacticsIPRole = ipRolePosition == assignment.ipPosition ? assignment.ipRole.name : nil
        // Nobody is set to the game's "Playing position": it may count an outfield player at another position than the
        // one meant and train another role (the owner's word of 2 December 2026), and a goalkeeper's role is named
        // too (his request of 14 December 2026).
        let oopRoles = catalog.roles(phase: .outOfPossession, at: assignment.oopPosition)

        var trainable = Set(focuses.flatMap(\.attributes))
        for role in ipRoles + oopRoles { trainable.formUnion(training.marked(for: role)) }
        // Sums depend on order, so every sum over attributes runs in this one.
        let ordered = trainable.sorted { $0.rawValue < $1.rawValue }

        let now = try engine.rating(for: player, in: assignment).value
        var worth: [Attribute: Double] = [:]
        for attribute in ordered {
            guard let value = player.attributes[attribute] else {
                throw RatingError.missingAttribute(player: player.name, attribute: attribute)
            }
            guard value < highestAttribute else {
                worth[attribute] = 0
                continue
            }
            var raised = player
            raised.attributes[attribute] = value + 1
            worth[attribute] = try engine.rating(for: raised, in: assignment).value - now
        }
        let average = ordered.isEmpty ? 0 : ordered.reduce(0.0) { $0 + (worth[$1] ?? 0) } / Double(ordered.count)

        func option(_ name: String, _ attributes: [Attribute]) -> TrainingOption {
            let marked = Set(attributes)
            let total = ordered.reduce(0.0) { marked.contains($1) ? $0 + (worth[$1] ?? 0) - average : $0 }
            return TrainingOption(name: name, attributes: attributes, worth: total)
        }
        /// The option worth most: `preferred` on a tie with it, otherwise the earliest.
        func pick(_ options: [TrainingOption], preferred: String? = nil) -> TrainingOption? {
            guard let top = options.map(\.worth).max() else { return nil }
            return options.first { $0.worth == top && $0.name == preferred } ?? options.first { $0.worth == top }
        }

        // No focus moves nothing, so it is worth 0: a focus is advised only when it is worth more than that.
        let none = TrainingOption(name: TrainingCatalog.noFocus, attributes: [], worth: 0)
        // A focus he has moved on from still counts among his trainable attributes: only the choice leaves it out.
        let offered = focuses.filter { !movedOnFrom.contains($0.name) }
        let focus = pick(offered.map { option($0.name, $0.attributes) }).flatMap { $0.worth > 0 ? $0 : nil } ?? none
        // A tactic's slot has its own role in each phase's list.
        let ipRole = pick(ipRoles.map { option($0.name, training.marked(for: $0)) }, preferred: tacticsIPRole)
            ?? option(assignment.ipRole.name, training.marked(for: assignment.ipRole))
        let oopRole = pick(oopRoles.map { option($0.name, training.marked(for: $0)) }, preferred: assignment.oopRole.name)
            ?? option(assignment.oopRole.name, training.marked(for: assignment.oopRole))

        let worthMost = ordered.filter { (worth[$0] ?? 0) > average }
            .sorted { (worth[$0] ?? 0) != (worth[$1] ?? 0) ? (worth[$0] ?? 0) > (worth[$1] ?? 0) : $0.rawValue < $1.rawValue }
            .prefix(attributesNamed)

        return IndividualTrainingAdvice(
            player: player.id, name: player.name, age: player.age, squad: player.squad, slot: assignment.slot, basis: basis,
            ipPosition: assignment.ipPosition, ipRolePosition: ipRolePosition, oopPosition: assignment.oopPosition,
            focus: focus, ipRole: ipRole,
            oopRole: oopRole, oopRoleIsTheTactics: oopRole.name == assignment.oopRole.name, worthMost: Array(worthMost))
    }
}

/// A focus the owner has moved on from for a player, with its attributes' values on the day he did.
public struct SpentFocusValues: Equatable, Sendable {
    public let focus: String
    public let values: [Attribute: Int]

    public init(focus: String, values: [Attribute: Int]) {
        self.focus = focus
        self.values = values
    }
}

/// A focus moved on from that is offered again: the attribute that fell, from what to what.
public struct FocusOfferedAgain: Equatable, Codable, Sendable {
    public let focus: String
    public let attribute: Attribute
    public let was: Int
    public let now: Int

    public init(focus: String, attribute: Attribute, was: Int, now: Int) {
        self.focus = focus
        self.attribute = attribute
        self.was = was
        self.now = now
    }
}

extension IndividualTraining {
    /// The focuses of `spent` that are offered again, in its order: those with an attribute now at least
    /// `spentFocusReturnDrop` below its kept value, each naming the first such attribute in the catalogue's order for
    /// the focus. Players' reports name a long injury that cost physical attributes as the one case in which a focus the
    /// staff said to end pays again. A focus not in the catalogue, an attribute with no kept value and one the player
    /// lacks are never a reason.
    public static func offeredAgain(_ player: Player, spent: [SpentFocusValues], training: TrainingCatalog,
                                    parameters: EngineParameters) -> [FocusOfferedAgain] {
        let drop = parameters.spentFocusReturnDrop.value
        return spent.compactMap { entry in
            guard let focus = training.focuses.first(where: { $0.name == entry.focus }) else { return nil }
            for attribute in focus.attributes {
                guard let was = entry.values[attribute], let now = player.attributes[attribute] else { continue }
                if was - now >= drop { return FocusOfferedAgain(focus: entry.focus, attribute: attribute, was: was, now: now) }
            }
            return nil
        }
    }
}

/// A player's attributes on one day.
public struct DatedAttributes: Equatable, Sendable {
    public let day: Day
    public let values: [Attribute: Int]

    public init(day: Day, values: [Attribute: Int]) {
        self.day = day
        self.values = values
    }
}

extension IndividualTraining {
    /// How many days up to `today` none of the focus's attributes has risen, for a player on the focus since `start`:
    /// the days since one last passed its highest value of that time, or since `start` when none has. An attribute that
    /// falls and comes back to where it stood has not risen.
    ///
    /// `readings` may be in any order and reach back before `start`: the last one on or before it is where he began, or
    /// the first after it when there is none. Nil for a focus not in the catalogue, a start after `today`, or no
    /// reading by `today`.
    public static func daysWithoutRise(focus: String, readings: [DatedAttributes], since start: Day, to today: Day,
                                       training: TrainingCatalog) -> Int? {
        guard start <= today, let focus = training.focuses.first(where: { $0.name == focus }) else { return nil }
        let seen = readings.filter { $0.day <= today }.sorted { $0.day < $1.day }
        guard let first = seen.last(where: { $0.day <= start }) ?? seen.first else { return nil }
        var highest = first.values
        var last = start
        for reading in seen where reading.day > max(start, first.day) {
            for attribute in focus.attributes {
                guard let value = reading.values[attribute] else { continue }
                if let best = highest[attribute], value > best { last = reading.day }
                highest[attribute] = max(value, highest[attribute] ?? value)
            }
        }
        return last.days(to: today)
    }

    /// Whether `days` without a rise is long enough to move on from a focus (`focusNoRiseDays`).
    public static func hasStoppedPaying(daysWithoutRise days: Int, parameters: EngineParameters) -> Bool {
        days >= parameters.focusNoRiseDays.value
    }
}
