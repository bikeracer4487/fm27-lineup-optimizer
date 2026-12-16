import Foundation

/// Where a pasted player would stand at a slot today, best first.
public enum CandidateLevel: String, CaseIterable, Sendable { case wouldStart, wouldMakeSecond, wouldCountAsCover, belowCover }

/// His reach set against the weak line at a slot with no first choice, as the text gives it.
public enum ReachFigure: Equatable, Sendable {
    /// An outfield slot: his reach rating there.
    case rating(Double)
    /// The goalkeeper's slot, measured by ability: his reach as ability.
    case ability(Double)
}

/// Whether a young player's reach clears the weak line at a slot (`WeakLineAverages.reachAgainstLine`).
public struct WeakLineReach: Equatable, Sendable {
    public let reach: ReachFigure
    /// By rating and by ability at an outfield slot; by ability at the goalkeeper's.
    public let clears: Bool
    /// At an outfield slot where his reach rating clears the line and his reach as ability does not: that reach and the
    /// line as ability (`scoutingWeakShare` × the outfield first choices' average (offset + ability), less the offset).
    public let shortByAbility: (reach: Double, line: Double)?

    public init(reach: ReachFigure, clears: Bool, shortByAbility: (reach: Double, line: Double)?) {
        self.reach = reach
        self.clears = clears
        self.shortByAbility = shortByAbility
    }

    public static func == (a: WeakLineReach, b: WeakLineReach) -> Bool {
        a.reach == b.reach && a.clears == b.clears
            && a.shortByAbility?.reach == b.shortByAbility?.reach && a.shortByAbility?.line == b.shortByAbility?.line
    }
}

/// What a player adds over another at a slot in league points a season (`ResultsWorth`), with what the line needs to
/// name them.
public struct ResultsComparison: Equatable, Sendable {
    public let slot: SlotID
    public let against: PlayerID
    public let againstName: String
    public let figure: ResultsFigure
    public let isGoalkeeperSlot: Bool
    /// Contracts only: he is first choice there and `against` is the next best.
    public let againstIsNextBest: Bool

    public init(slot: SlotID, against: PlayerID, againstName: String, figure: ResultsFigure, isGoalkeeperSlot: Bool,
                againstIsNextBest: Bool) {
        self.slot = slot; self.against = against; self.againstName = againstName; self.figure = figure
        self.isGoalkeeperSlot = isGoalkeeperSlot; self.againstIsNextBest = againstIsNextBest
    }
}

/// A pasted player at one slot he can play.
public struct CandidateSlot: Equatable, Sendable {
    public let slot: SlotID
    public let rating: Double
    public let ipFamiliarity: Int
    public let oopFamiliarity: Int
    /// Both familiarities are at or over `depthSolidFamiliarity`.
    public let isSolid: Bool
    public let level: CandidateLevel
    /// The first and second choice among those staying; nil when the slot has none.
    public let firstChoice: Rival?
    public let secondChoice: Rival?
    /// The first choice fills in at the slot out of position (familiarity under `outOfPositionBelow` in a phase).
    public let firstChoiceIsOutOfPosition: Bool
    /// His rating over the first choice's, minus 1; nil with no first choice.
    public let marginOverFirst: Double?
    /// He would start at a slot with a nobody or weak need and is himself on the weak line: his own gap, measured as
    /// the need's is (by ability at the goalkeeper's slot).
    public let stillWeakBy: WeakGap?
    /// His reach at the slot, when he is `developingUpToAge` or under; nil otherwise.
    public let later: SlotOutlook?
    /// With `later` and no first choice, when the outfield first choices have an average: his reach against the weak
    /// line. nil otherwise.
    public let laterAgainstWeakLine: WeakLineReach?
    /// What he would add over the first choice in league points a season, today; nil when the slot has no first choice.
    /// It changes no level and no list; the list of everyone can be ordered by it (`CandidatesReport.everyone`).
    public let results: ResultsComparison?
    /// His familiarity is at least `outOfPositionBelow` at both positions: a slot he can play today. A pasted player is
    /// judged at every slot he could train for (16 December 2026); one he cannot play is never cover and carries no
    /// league-points figure.
    public let isPlayable: Bool
    /// His familiarity is under `depthSolidFamiliarity` at either position: his reach there is grown from
    /// `ratingIfNatural`, and `retraining` says what he would learn.
    public let needsRetraining: Bool
    /// His rating with both of the slot's positions at a natural's familiarity (`RatingEngine.ratingIfNatural`).
    public let ratingIfNatural: Double
    /// What he would learn to be solid there, with the weeks; set only where `needsRetraining` and he is judged later.
    public let retraining: CandidateRetraining?
    /// The slot's two positions in this tactic, for the words; nil in a slot built without them.
    public let ipPosition: Position?
    public let oopPosition: Position?

    init(slot: SlotID, rating: Double, ipFamiliarity: Int, oopFamiliarity: Int, isSolid: Bool, level: CandidateLevel,
         firstChoice: Rival?, secondChoice: Rival?, firstChoiceIsOutOfPosition: Bool, marginOverFirst: Double?,
         stillWeakBy: WeakGap?, later: SlotOutlook?, laterAgainstWeakLine: WeakLineReach?, results: ResultsComparison?,
         isPlayable: Bool = true, needsRetraining: Bool = false, ratingIfNatural: Double? = nil,
         retraining: CandidateRetraining? = nil, ipPosition: Position? = nil, oopPosition: Position? = nil) {
        self.slot = slot; self.rating = rating; self.ipFamiliarity = ipFamiliarity; self.oopFamiliarity = oopFamiliarity
        self.isSolid = isSolid; self.level = level; self.firstChoice = firstChoice; self.secondChoice = secondChoice
        self.firstChoiceIsOutOfPosition = firstChoiceIsOutOfPosition; self.marginOverFirst = marginOverFirst
        self.stillWeakBy = stillWeakBy; self.later = later; self.laterAgainstWeakLine = laterAgainstWeakLine
        self.results = results; self.isPlayable = isPlayable; self.needsRetraining = needsRetraining
        self.ratingIfNatural = ratingIfNatural ?? rating; self.retraining = retraining
        self.ipPosition = ipPosition; self.oopPosition = oopPosition
    }

    /// His reach rating at the slot over what the first choice there is compared at, minus 1; nil without a reach or a
    /// first choice.
    public var reachMargin: Double? {
        guard let later, let first = later.firstChoice else { return nil }
        return later.reachRating / first.compared - 1
    }

    /// The same slot with his reach.
    func with(later: SlotOutlook, against weakLine: WeakLineReach?, retraining: CandidateRetraining? = nil) -> CandidateSlot {
        CandidateSlot(slot: slot, rating: rating, ipFamiliarity: ipFamiliarity, oopFamiliarity: oopFamiliarity,
                      isSolid: isSolid, level: level, firstChoice: firstChoice, secondChoice: secondChoice,
                      firstChoiceIsOutOfPosition: firstChoiceIsOutOfPosition, marginOverFirst: marginOverFirst,
                      stillWeakBy: stillWeakBy, later: later, laterAgainstWeakLine: weakLine, results: results,
                      isPlayable: isPlayable, needsRetraining: needsRetraining, ratingIfNatural: ratingIfNatural,
                      retraining: retraining ?? self.retraining, ipPosition: ipPosition, oopPosition: oopPosition)
    }
}

/// What a pasted player would learn to be solid at a slot: each position under `depthSolidFamiliarity`, in-possession
/// first (the game's order, as `RetrainingCell.learns`), with the weeks `Training.weeksToSolid` gives.
public struct CandidateRetraining: Equatable, Sendable {
    public struct Step: Equatable, Sendable {
        public let position: Position
        /// nil when there is no estimate: an inversion, or a measured pace of nothing.
        public let weeks: Int?
        public let basis: WeeksBasis?

        public init(position: Position, weeks: Int?, basis: WeeksBasis?) {
            self.position = position; self.weeks = weeks; self.basis = basis
        }
    }
    public let steps: [Step]

    public init(steps: [Step]) { self.steps = steps }

    /// The weeks of every step, summed in order; nil when any step has none.
    public var totalWeeks: Int? {
        var total = 0
        for step in steps {
            guard let weeks = step.weeks else { return nil }
            total += weeks
        }
        return total
    }
}

/// A hidden attribute of a pasted player on the wrong side of its line.
public struct CandidateCaution: Equatable, Sendable {
    public let attribute: Attribute
    public let value: Int
}

/// A pasted player the owner has hidden, as he is known again in a later paste: his name as pasted and his potential
/// ability. The search grid has no id, and his age changes at his birthday, so neither is used. Every key is required
/// when one is read.
public struct HiddenCandidate: Codable, Hashable, Sendable {
    public let name: String
    public let potentialAbility: Int

    public init(name: String, potentialAbility: Int) {
        self.name = name; self.potentialAbility = potentialAbility
    }

    public init(_ player: Player) {
        self.init(name: player.name, potentialAbility: player.potentialAbility)
    }

    /// The same normalised name and the same potential ability. Two namesakes with one potential ability both match.
    public func matches(_ player: Player) -> Bool {
        potentialAbility == player.potentialAbility && PlayerID.normalise(name) == PlayerID.normalise(player.name)
    }
}

extension Scouting {

    /// Whether a pasted player is one the owner has hidden: some entry of `hidden` matches him.
    public static func isHidden(_ pasted: Player, among hidden: [HiddenCandidate]) -> Bool {
        hidden.contains { $0.matches(pasted) }
    }

    /// Whether a pasted player is one the owner holds: both keys are FMRTE ids and equal; or his club or the club he
    /// is loaned to is `ownClub`; or a held player has the same normalised name, age and potential ability.
    public static func isHeld(_ pasted: Player, among held: [Player], ownClub: String?) -> Bool {
        if let id = pasted.id.fmrteID, held.contains(where: { $0.id.fmrteID == id }) { return true }
        if let own = ownClub.map(PlayerID.normalise) {
            if let club = pasted.club, PlayerID.normalise(club) == own { return true }
            if let loanedTo = pasted.loanedTo, PlayerID.normalise(loanedTo) == own { return true }
        }
        let name = PlayerID.normalise(pasted.name)
        return held.contains {
            PlayerID.normalise($0.name) == name && $0.age == pasted.age && $0.potentialAbility == pasted.potentialAbility
        }
    }

    /// His judgement at each of his own slots of `tactic` (familiarity at or over `outOfPositionBelow` in both
    /// phases), in the tactic's order. `squad` is the staying squad, the held players without `needs.going`.
    /// Throws `RatingError` for a missing familiarity or attribute.
    static func slotsToday(for candidate: Player, tactic: Tactic, needs: ScoutingNeeds, squad: [Player],
                           ownClub: String?, catalog: RoleCatalog, profile: RatingProfile,
                           parameters: EngineParameters, growth: GrowthContext = .unknown,
                           rivalsAt: [SlotID: Development.Rivals] = [:]) throws -> [CandidateSlot] {
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let solidFrom = parameters.depthSolidFamiliarity.value
        let averages = WeakLineAverages(needs)
        var slots: [CandidateSlot] = []
        let playableFrom = parameters.outOfPositionBelow.value
        for trainable in try trainableSlots(for: candidate, assignments: try tactic.assignments(catalog: catalog),
                                            engine: engine, parameters: parameters) {
            let (assignment, ip, oop, rating) = trainable
            let slot = assignment.slot
            let isPlayable = ip >= playableFrom && oop >= playableFrom
            let rivals = try rivalsAt[slot] ?? Development.rivals(at: slot, tiers: needs.elevens.tiers, squad: squad,
                                                                  ownClub: ownClub, parameters: parameters, growth: growth)
            let level = Self.level(rating: rating, first: rivals.first, second: rivals.second,
                                   secondPlaceIsOpen: secondPlaceIsOpen(at: slot, in: needs.elevens),
                                   isPlayable: isPlayable, parameters: parameters)

            var stillWeakBy: WeakGap?
            if let need = needs.betterPlayers.first(where: { $0.slot == slot }), level == .wouldStart {
                switch need.kind {
                case .nobody, .weak:
                    if let weak = averages.weakGap(isGoalkeeper: isGoalkeeperSlot(assignment), rating: rating,
                                                   ability: candidate.currentAbility, parameters: parameters),
                       isWeak(gap: weak.gap, parameters: parameters) {
                        stillWeakBy = weak
                    }
                case .ageing: break
                }
            }
            let isSolid = ip >= solidFrom && oop >= solidFrom
            var results: ResultsComparison?
            if isPlayable, let first = rivals.first {
                guard let firstPlayer = squad.first(where: { $0.id == first.player }) else {
                    preconditionFailure("The first choice at \(slot.rawValue), \(first.name), is not in the staying squad; "
                                        + "the elevens were built from it")
                }
                results = ResultsComparison(
                    slot: slot, against: first.player, againstName: first.name,
                    figure: try ResultsWorth.figure(of: candidate, over: firstPlayer, in: assignment, parameters: parameters),
                    isGoalkeeperSlot: isGoalkeeperSlot(assignment), againstIsNextBest: false)
            }
            slots.append(CandidateSlot(
                slot: slot, rating: rating, ipFamiliarity: ip, oopFamiliarity: oop, isSolid: isSolid, level: level,
                firstChoice: rivals.first, secondChoice: rivals.second,
                firstChoiceIsOutOfPosition: needs.elevens.first.first { $0.slot == slot }?.isOutOfPosition == true,
                marginOverFirst: rivals.first.map { rating / $0.rating - 1 }, stillWeakBy: stillWeakBy, later: nil,
                laterAgainstWeakLine: nil, results: results, isPlayable: isPlayable,
                needsRetraining: ip < solidFrom || oop < solidFrom,
                ratingIfNatural: ip >= RetrainingWorth.natural && oop >= RetrainingWorth.natural
                    ? rating : try engine.ratingIfNatural(for: candidate, in: assignment),
                ipPosition: assignment.ipPosition, oopPosition: assignment.oopPosition))
        }
        return slots
    }

    /// Where a player rated `rating` at a slot would stand against its first and second choice: he would start at or
    /// over the first choice's rating, or with no first choice; else he would make the second eleven when the second
    /// place is open or he rates at or over the second choice; else he would count as cover within `depthCoverShare`
    /// of the first choice; else he is below cover.
    /// `level`, for a pasted player at a slot: where he cannot play (`CandidateSlot.isPlayable` false) he is never cover.
    /// `level` itself is unchanged, since Contracts reads it for players out on loan.
    static func level(rating: Double, first: Rival?, second: Rival?, secondPlaceIsOpen: Bool, isPlayable: Bool,
                      parameters: EngineParameters) -> CandidateLevel {
        let found = level(rating: rating, first: first, second: second, secondPlaceIsOpen: secondPlaceIsOpen,
                          parameters: parameters)
        return !isPlayable && found == .wouldCountAsCover ? .belowCover : found
    }

    static func level(rating: Double, first: Rival?, second: Rival?, secondPlaceIsOpen: Bool,
                      parameters: EngineParameters) -> CandidateLevel {
        guard let first else { return .wouldStart }
        if rating + roundingNoise >= first.rating { return .wouldStart }
        if secondPlaceIsOpen || second.map({ rating + roundingNoise >= $0.rating }) == true { return .wouldMakeSecond }
        if Depth.isWithinCoverShare(rating: rating, firstChoiceRating: first.rating, parameters: parameters) {
            return .wouldCountAsCover
        }
        return .belowCover
    }

    /// The second eleven has nobody at `slot`, or an outfield player stands in goal there. An outfield place filled out
    /// of position is not open: its player's rating holds the measured cost, and a candidate has to rate over him.
    static func secondPlaceIsOpen(at slot: SlotID, in elevens: ElevensReport) -> Bool {
        guard let place = elevens.second.first(where: { $0.slot == slot }) else { return true }
        return place.isOutOfPosition && slot.position == .goalkeeper
    }

    /// One caution for each line he is on the wrong side of, in this order: Consistency, Important Matches, Injury
    /// Proneness, Controversy, Temperament, Professionalism. Throws `RatingError.missingAttribute`.
    static func cautions(for candidate: Player, parameters: EngineParameters) throws -> [CandidateCaution] {
        let rules = parameters.removalRules.value
        func value(_ attribute: Attribute) throws -> Int {
            guard let value = candidate.attributes[attribute] else {
                throw RatingError.missingAttribute(player: candidate.name, attribute: attribute)
            }
            return value
        }
        let consistency = try value(.consistency), importantMatches = try value(.importantMatches)
        let injuryProneness = try value(.injuryProneness), controversy = try value(.controversy)
        let temperament = try value(.temperament), professionalism = try value(.professionalism)
        var found: [CandidateCaution] = []
        if consistency < rules.consistencyLowBelow { found.append(CandidateCaution(attribute: .consistency, value: consistency)) }
        if importantMatches < rules.importantMatchesBelow {
            found.append(CandidateCaution(attribute: .importantMatches, value: importantMatches))
        }
        if injuryProneness > rules.injuryPronenessAbove {
            found.append(CandidateCaution(attribute: .injuryProneness, value: injuryProneness))
        }
        if controversy > rules.controversyAbove { found.append(CandidateCaution(attribute: .controversy, value: controversy)) }
        if temperament < rules.temperamentBelow { found.append(CandidateCaution(attribute: .temperament, value: temperament)) }
        if professionalism < rules.professionalismLowBelow {
            found.append(CandidateCaution(attribute: .professionalism, value: professionalism))
        }
        return found
    }
}

// MARK: The report

public struct Candidate: Equatable, Sendable, Identifiable {
    public var id: PlayerID { player.id }
    /// As pasted.
    public let player: Player
    /// The slots he can play, in the tactic's order; each has `later` when he is `developingUpToAge` or under.
    public let slots: [CandidateSlot]
    /// The slot he is listed under on each list he is on (`Scouting.listings`). A player who can play no slot has no
    /// entry, and is on Others (`isOn`).
    public let listedAt: [CandidateList: SlotID]
    /// `developingUpToAge` or under: his estimate and his slots' outlooks. `best` is the outlook of the slot he is
    /// listed under on the first list he is on, when it has a level; `outlook(at:)` gives it for any slot.
    public let outlook: Outlook?
    /// He is at or over `firstChoiceAgeNamedFrom`.
    public let isAgeNamed: Bool
    public let cautions: [CandidateCaution]
    public let basis: Evidence
    /// The level of the slot he would be listed under if only the slots he can play counted: what the league-points
    /// order reads, since a slot he has not learnt carries no figure (the final review, 16 December 2026). nil for one
    /// built by hand, which reads the slot he is listed under.
    public var leaguePointsLevel: CandidateLevel? = nil

    /// His outlook with `slot`'s as the best, so `AdvisorText.reachWorking` and `standing` read for that slot as they
    /// do for a squad player; nil when he has no estimate.
    public func outlook(at slot: CandidateSlot?) -> Outlook? {
        guard let outlook else { return nil }
        let best = slot?.later.flatMap { $0.level == nil ? nil : $0 }
        return Outlook(player: outlook.player, estimate: outlook.estimate, slots: outlook.slots, best: best,
                       level: best?.level, average: nil)
    }
}

public struct CandidatesReport: Equatable, Sendable {
    /// In paste order, without the players already held.
    public let candidates: [Candidate]
    /// The names of the pasted players already held, in paste order.
    public let leftOut: [String]
    /// The pasted players left out as hidden by the owner, as pasted and in paste order. A player already held is in
    /// `leftOut` and not here. They are not judged and are on no list.
    public let hidden: [Player]
    /// The weakest evidence among the candidates; nil when there are none.
    public let basis: Evidence?
    let betterPlayerSlots: [SlotID]
    let moreDepthSlots: [SlotID]
    /// The tactic's slots in its own order, with each slot's two positions.
    let tacticSlots: [TacticSlot]
}

extension Scouting {
    /// What a pasted player would learn to be solid at a slot: each of its positions under `depthSolidFamiliarity`,
    /// in-possession first, a position shared by both phases once, with `Training.weeksToSolid` from his familiarity
    /// there (the owner's measured pace for his age where `paces` has one). Throws what `weeksToSolid` throws.
    static func retraining(of player: Player, at assignment: SlotAssignment, paces: RetrainingPaces,
                           parameters: EngineParameters) throws -> CandidateRetraining {
        let solid = parameters.depthSolidFamiliarity.value
        var positions: [Position] = []
        for position in [assignment.ipPosition, assignment.oopPosition] where !positions.contains(position) {
            guard let value = player.familiarity[position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: position)
            }
            if value < solid { positions.append(position) }
        }
        return CandidateRetraining(steps: try positions.map { position in
            let found = try Training.weeksToSolid(for: player, learning: position, from: player.familiarity[position]!,
                                                  paces: paces, parameters: parameters)
            return CandidateRetraining.Step(position: position, weeks: found?.weeks, basis: found?.basis)
        })
    }
}

extension Scouting {
    /// The pasted players judged, without those already held and those the owner has hidden (`hidden`: nobody by
    /// default, the state before players could be hidden), who are returned apart and not judged.
    /// A pasted player has no readings, so only `growth`'s training facilities reach his estimate. Throws what
    /// `slotsToday`, `cautions` and `Reach.estimate` throw.
    public static func candidates(pasted: [Player], held: [Player], hidden: [HiddenCandidate] = [], ownClub: String?,
                                  tactic: Tactic, needs: ScoutingNeeds, catalog: RoleCatalog, profile: RatingProfile,
                                  parameters: EngineParameters,
                                  growth: GrowthContext = .unknown, paces: RetrainingPaces = .none) throws -> CandidatesReport {
        let goingIDs = Set(needs.going.map(\.player))
        let staying = held.filter { !goingIDs.contains($0.id) }
        let assignments = try tactic.assignments(catalog: catalog)
        let averages = WeakLineAverages(needs)
        let betterSlots = needs.betterPlayers.map(\.slot)
        let depthSlots = needs.moreDepth.map(\.depth.slot)
        // Every candidate is judged at every slot he could train for, so each slot's rivals are worked out once.
        var rivalsAt: [SlotID: Development.Rivals] = [:]
        for assignment in assignments {
            rivalsAt[assignment.slot] = try Development.rivals(at: assignment.slot, tiers: needs.elevens.tiers,
                                                               squad: staying, ownClub: ownClub, parameters: parameters,
                                                               growth: growth)
        }

        var found: [Candidate] = []
        var leftOut: [String] = []
        var hiddenPlayers: [Player] = []
        for player in pasted {
            if isHeld(player, among: held, ownClub: ownClub) { leftOut.append(player.name); continue }
            if isHidden(player, among: hidden) { hiddenPlayers.append(player); continue }
            var slots = try slotsToday(for: player, tactic: tactic, needs: needs, squad: staying, ownClub: ownClub,
                                       catalog: catalog, profile: profile, parameters: parameters, growth: growth,
                                       rivalsAt: rivalsAt)
            var estimate: ReachEstimate?
            if player.age <= parameters.developingUpToAge.value, player.currentAbility > 0 {
                let reach = try Reach.estimate(
                    for: player, parameters: parameters,
                    growth: GrowthContext(trainingFacilities: growth.trainingFacilities, trends: [:]))
                estimate = reach
                slots = try slots.map { slot in
                    let rivals = try rivalsAt[slot.slot] ?? Development.rivals(
                        at: slot.slot, tiers: needs.elevens.tiers, squad: staying, ownClub: ownClub,
                        parameters: parameters, growth: growth)
                    // At a slot he must learn, his reach grows from his rating once retrained to natural there.
                    let later = Development.slotOutlook(
                        for: player, estimate: reach, rating: slot.needsRetraining ? slot.ratingIfNatural : slot.rating,
                        at: slot.slot, rivals: rivals, parameters: parameters)
                    var weakLine: WeakLineReach?
                    if later.firstChoice == nil, let assignment = assignments.first(where: { $0.slot == slot.slot }) {
                        weakLine = averages.reachAgainstLine(isGoalkeeper: isGoalkeeperSlot(assignment),
                                                             reachRating: later.reachRating, reach: reach.reach,
                                                             parameters: parameters)
                    }
                    guard let assignment = assignments.first(where: { $0.slot == slot.slot }) else {
                        preconditionFailure("\(slot.slot.rawValue) is a slot of the tactic; the candidate was judged there")
                    }
                    return slot.with(later: later, against: weakLine,
                                     retraining: slot.needsRetraining
                                         ? try retraining(of: player, at: assignment, paces: paces, parameters: parameters)
                                         : nil)
                }
            }

            let listedAt = listings(of: slots, parameters: parameters)
            var outlook: Outlook?
            if let estimate {
                let shown = CandidateList.allCases.lazy.compactMap { listedAt[$0] }.first
                let best = slots.first { $0.slot == shown }?.later.flatMap { $0.level == nil ? nil : $0 }
                outlook = Outlook(player: player.id, estimate: estimate, slots: slots.compactMap(\.later), best: best,
                                  level: best?.level, average: nil)
            }

            var evidence = [needs.basis, parameters.depthCoverShare.evidence, parameters.depthCoverFamiliarity.evidence,
                            parameters.depthSolidFamiliarity.evidence, parameters.ratingAbilityOffset.evidence,
                            parameters.scoutingWeakShare.evidence, parameters.removalRules.evidence]
            if estimate != nil {
                evidence += [parameters.growthPerSeason.evidence, parameters.growthProfessionalismRates.evidence,
                             parameters.markedlyLowerShare.evidence, parameters.markedlyLowerShareYoungest.evidence,
                             parameters.firstChoiceAgeNamedFrom.evidence]
            }
            // The level he stands at among the slots he can play, for the league-points order.
            let playable = slots.filter(\.isPlayable)
            let playableListing = listings(of: playable, parameters: parameters)
            let standing = CandidateList.allCases.lazy.compactMap { list in
                playableListing[list].flatMap { id in playable.first { $0.slot == id } }
            }.first?.level
            found.append(Candidate(
                player: player, slots: slots, listedAt: listedAt, outlook: outlook, isAgeNamed: player.age >= parameters.firstChoiceAgeNamedFrom.value,
                cautions: try cautions(for: player, parameters: parameters), basis: Evidence.weakest(evidence)!,
                leaguePointsLevel: standing))
        }
        return CandidatesReport(candidates: found, leftOut: leftOut, hidden: hiddenPlayers,
                                basis: Evidence.weakest(found.map(\.basis)),
                                betterPlayerSlots: betterSlots, moreDepthSlots: depthSlots,
                                tacticSlots: assignments.map {
                                    TacticSlot(slot: $0.slot, ipPosition: $0.ipPosition, oopPosition: $0.oopPosition)
                                })
    }
}
