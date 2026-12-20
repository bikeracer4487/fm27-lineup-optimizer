import Foundation

/// Whether to go on with a retraining under way.
public enum RetrainingVerdict: Equatable, Sendable {
    case keepGoing
    /// As a natural he would lift neither eleven, either with no other retraining counted or on top of the others taken
    /// as finished.
    case nothingToGain
    /// He adds nothing on top of the others, and `by`, learning the same position, would rate `ratingGap` higher there
    /// as a natural and is `weeksNearer` weeks nearer to solid (0 or more).
    case overtaken(by: String, ratingGap: Double, weeksNearer: Int)
    /// No gain in his readings over `retrainingStalledAfterWeeks`.
    case stalled
}

/// Another learner of the same position who would rate higher there as a natural but is further from solid, or whose
/// distance is not known: named on the row of one told to keep going though he adds nothing on top of the others.
public struct BetterLater: Equatable, Sendable {
    public let name: String
    public let ratingGap: Double
    /// How many weeks further from solid he is; nil when either's weeks are not known or he has no pace of his own.
    public let weeksFurther: Int?

    public init(name: String, ratingGap: Double, weeksFurther: Int?) {
        self.name = name; self.ratingGap = ratingGap; self.weeksFurther = weeksFurther
    }
}

/// Where a learner stands today at a slot that uses the position he is learning.
public enum PlaceToday: Equatable, Sendable { case first, second, neither }

/// One retraining under way: what it would add, where he stands today, how far he has to go and whether to go on.
public struct RetrainingUnderWay: Equatable, Sendable {
    public let choice: RetrainingChoice
    public let name: String
    /// The slot using the position where he would rate best as a natural.
    public let slot: SlotID
    /// The rise in each eleven's total rating with him natural at the position, on top of the other retrainings under
    /// way taken as finished.
    public let firstElevenGain: Double
    public let secondElevenGain: Double
    /// Whether another retraining was taken as finished in the elevens the gains are counted from.
    public let countsOthers: Bool
    /// His rating at `slot` today and as a natural.
    public let ratingNow: Double
    public let ratingIfNatural: Double
    /// His rating at the position today.
    public let familiarity: Int
    public let placeToday: PlaceToday
    /// To solid: at his own pace when his readings give one, else at his age band's measured pace, else by the
    /// carried-over estimate; nil with no figure, or once he is solid.
    public let weeksLeft: Int?
    public let weeksBasis: WeeksBasis?
    /// Nil for a retraining that has reached solid and still adds something: its own words stand.
    public let verdict: RetrainingVerdict?
    /// With a verdict to keep going for one who adds nothing on top of the others: the better learner of his position
    /// who is further off, so both go on (the owner's case: a younger player now and a better one later).
    public let betterLater: BetterLater?

    public init(choice: RetrainingChoice, name: String, slot: SlotID, firstElevenGain: Double, secondElevenGain: Double,
                countsOthers: Bool, ratingNow: Double, ratingIfNatural: Double, familiarity: Int, placeToday: PlaceToday,
                weeksLeft: Int?, weeksBasis: WeeksBasis?, verdict: RetrainingVerdict?, betterLater: BetterLater? = nil) {
        self.choice = choice; self.name = name; self.slot = slot; self.firstElevenGain = firstElevenGain
        self.secondElevenGain = secondElevenGain; self.countsOthers = countsOthers; self.ratingNow = ratingNow
        self.ratingIfNatural = ratingIfNatural; self.familiarity = familiarity; self.placeToday = placeToday
        self.weeksLeft = weeksLeft; self.weeksBasis = weeksBasis; self.verdict = verdict; self.betterLater = betterLater
    }
}

/// What each retraining under way is worth and whether to go on with it
/// (`docs/superpowers/specs/2026-12-13-fm27-retraining-under-way-record-and-advice-design.md`, part B). It advises;
/// nothing stops a retraining but the owner.
public enum RetrainingReview {
    /// One entry for each of `accepted` whose player the elevens rate, who is not out on loan or in `leaving`, and
    /// whose position the tactic uses at a slot the game lets him train at, in `accepted`'s order. `progress` is the
    /// tracker's reading of each; one with none is taken as having no reading yet.
    ///
    /// **The gains** are the two elevens' totals with every such retraining finished, less the totals with every one
    /// but his: what he adds on top of the others.
    ///
    /// **The verdict** is `verdict(alone:onTop:state:overtaker:)`'s, a learner at solid counting as reached whatever
    /// the tracker holds. Who is ahead of him is `ahead(of:toSolid:among:)`'s, among the other learners of his
    /// position by their rating as naturals at his slot: an overtaker is handed to the verdict; one who is better but
    /// later is named on the row (`betterLater`) when the verdict is to keep going and he lifts neither eleven on top
    /// of the others.
    public static func report(tactic: Tactic, players: [Player], ownClub: String?, elevens: ElevensReport,
                              accepted: [Retraining], progress: [RetrainingChoice: RetrainingProgress],
                              leaving: Set<PlayerID> = [], paces: RetrainingPaces = .none, catalog: RoleCatalog,
                              profile: RatingProfile, parameters: EngineParameters) throws -> [RetrainingUnderWay] {
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let trainable = players.filter {
            if case .loanedOut = LoanStatus.of($0, ownClub: ownClub) { return false }
            return true
        }
        let tiers = elevens.tiers
        let worth = RetrainingWorth(assignments: assignments, trainable: trainable, tiers: tiers, engine: engine,
                                    parameters: parameters)
        let byID = Dictionary(trainable.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        struct Learner {
            let choice: RetrainingChoice
            let player: Player
            /// His rating as a natural at each slot using the position.
            let natural: [(offset: Int, slot: SlotID, rating: Double)]
            /// Whether the owner chose him for a slot himself.
            let isChosen: Bool
            /// The slot he is read at: the chosen one while it uses the position, else the one he would rate best at.
            let best: (offset: Int, slot: SlotID, rating: Double)
            let familiarity: Int
            let standing: Standing
        }
        var learners: [Learner] = []
        for retraining in accepted where !leaving.contains(retraining.player) {
            guard let player = byID[retraining.player], worth.place(of: player.id) != nil else { continue }
            let natural = try worth.ratingsAsNatural(player, at: retraining.position)
            // The first of the best: the earlier slot of the tactic wins a tie.
            guard let best = natural.first(where: { $0.slot == retraining.chosenSlot }) ?? natural.enumerated().max(by: { ($0.element.rating, -$0.offset) < ($1.element.rating, -$1.offset) })?
                .element else { continue }
            guard let familiarity = player.familiarity[retraining.position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: retraining.position)
            }
            let choice = RetrainingChoice(player: player.id, position: retraining.position)
            let standing = try Self.standing(read: progress[choice], familiarity: familiarity,
                                             solid: parameters.depthSolidFamiliarity.value) {
                try Training.weeksToSolid(for: player, learning: retraining.position, from: familiarity, paces: paces,
                                          parameters: parameters)
            }
            learners.append(Learner(choice: choice, player: player, natural: natural,
                                    isChosen: retraining.chosenSlot != nil, best: best,
                                    familiarity: familiarity, standing: standing))
        }

        let counted = learners.map(\.choice)
        let none = worth.totals(worth.values)
        let all = try worth.totals(learnt: counted)
        let noise = RetrainingWorth.gainNoise

        var rows: [RetrainingUnderWay] = []
        for learner in learners {
            let without = try worth.totals(learnt: counted.filter { $0 != learner.choice })
            let first = all.first - without.first, second = all.second - without.second
            let alone = try worth.totals(learnt: [learner.choice])

            let usesPosition = Set(learner.natural.map(\.slot))
            let place: PlaceToday
            if tiers.first.contains(where: { usesPosition.contains($0.key) && $0.value == learner.player.id }) {
                place = .first
            } else if tiers.second.contains(where: { usesPosition.contains($0.key) && $0.value == learner.player.id }) {
                place = .second
            } else {
                place = .neither
            }

            let rivals = learners.compactMap { other -> Rival? in
                guard other.choice.player != learner.choice.player, other.choice.position == learner.choice.position,
                      let rating = other.natural.first(where: { $0.slot == learner.best.slot })?.rating else { return nil }
                return Rival(name: other.player.name, rating: rating, hasOwnPace: other.standing.hasOwnPace,
                             toSolid: other.standing.toSolid)
            }
            let ahead = Self.ahead(of: learner.best.rating, toSolid: learner.standing.toSolid, among: rivals)
            var overtaker: (name: String, gap: Double, nearer: Int)?
            if case .overtaker(let name, let gap, let nearer)? = ahead { overtaker = (name, gap, nearer) }

            let verdict = Self.verdict(alone: (alone.first - none.first, alone.second - none.second),
                                       onTop: (first, second),
                                       state: learner.standing.isAtSolid ? .reached : progress[learner.choice]?.state,
                                       overtaker: overtaker, isChosen: learner.isChosen)
            var betterLater: BetterLater?
            if !learner.isChosen, verdict == .keepGoing, first <= noise, second <= noise, case .later(let name, let gap, let further)? = ahead {
                betterLater = BetterLater(name: name, ratingGap: gap, weeksFurther: further)
            }

            rows.append(RetrainingUnderWay(
                choice: learner.choice, name: learner.player.name, slot: learner.best.slot,
                firstElevenGain: abs(first) <= noise ? 0 : first, secondElevenGain: abs(second) <= noise ? 0 : second,
                countsOthers: counted.count > 1,
                ratingNow: tiers.ratings[learner.player.id]?[learner.best.slot] ?? 0, ratingIfNatural: learner.best.rating,
                familiarity: learner.familiarity, placeToday: place, weeksLeft: learner.standing.weeksLeft,
                weeksBasis: learner.standing.basis, verdict: verdict, betterLater: betterLater))
        }
        return rows
    }

    /// How far a learner has to go, and whether the figure is his own.
    struct Standing: Equatable {
        /// What his row shows: nil once he is at solid, or with no figure.
        let weeksLeft: Int?
        let basis: WeeksBasis?
        /// His readings give a pace, or he has reached solid.
        let hasOwnPace: Bool
        let isAtSolid: Bool
        /// The weeks compared between learners: 0 at solid, nil with no figure.
        let toSolid: Int?
    }

    /// At solid (the tracker says reached, or his rating is there): nothing left, and he counts as having a pace, since
    /// he got there. Else his own pace when his readings have a gain. Else `fallback`'s weeks (the owner's pace for his
    /// age band, or the carried-over estimate), which are not a pace of his own.
    static func standing(read: RetrainingProgress?, familiarity: Int, solid: Int,
                         fallback: () throws -> (weeks: Int?, basis: WeeksBasis)?) rethrows -> Standing {
        if read?.state == .reached || familiarity >= solid {
            return Standing(weeksLeft: nil, basis: nil, hasOwnPace: true, isAtSolid: true, toSolid: 0)
        }
        if let own = read?.weeksToSolid, (read?.gainedPerWeek ?? 0) > 0 {
            return Standing(weeksLeft: own, basis: .ownPace, hasOwnPace: true, isAtSolid: false, toSolid: own)
        }
        let weeks = try fallback().flatMap { figure in figure.weeks.map { ($0, figure.basis) } }
        return Standing(weeksLeft: weeks?.0, basis: weeks?.1, hasOwnPace: false, isAtSolid: false, toSolid: weeks?.0)
    }

    /// Another learner of the position, as a learner is compared with him: his rating as a natural at the learner's
    /// slot, whether he has a pace of his own, and his weeks to solid.
    struct Rival: Equatable {
        let name: String
        let rating: Double
        let hasOwnPace: Bool
        let toSolid: Int?
    }

    enum Ahead: Equatable {
        /// Better, and no further from solid: `nearer` weeks nearer (0 or more).
        case overtaker(name: String, gap: Double, nearer: Int)
        /// Better, but further off (`further` weeks) or how far is not known (nil).
        case later(name: String, gap: Double, further: Int?)
    }

    /// Who is ahead of a learner rated `rating` as a natural with `mine` weeks to solid. Only one who would rate higher
    /// is. **An overtaker** has a pace of his own and weeks no more than the learner's, both known; of several, the
    /// best, the first in `rivals` among equals. With none, the best of the better ones is **later**: by how many weeks
    /// when both figures are known and he has a pace of his own, else not known. A learner whose own weeks are not
    /// known is overtaken by nobody: nobody can be said to be no further off.
    static func ahead(of rating: Double, toSolid mine: Int?, among rivals: [Rival]) -> Ahead? {
        var overtaker: (rival: Rival, nearer: Int)?
        var best: Rival?
        for rival in rivals where rival.rating > rating {
            if best.map({ rival.rating > $0.rating }) ?? true { best = rival }
            guard rival.hasOwnPace, let theirs = rival.toSolid, let mine, theirs <= mine else { continue }
            if overtaker.map({ rival.rating > $0.rival.rating }) ?? true { overtaker = (rival, mine - theirs) }
        }
        if let overtaker {
            return .overtaker(name: overtaker.rival.name, gap: overtaker.rival.rating - rating, nearer: overtaker.nearer)
        }
        guard let best else { return nil }
        var further: Int?
        if best.hasOwnPace, let theirs = best.toSolid, let mine, theirs > mine { further = theirs - mine }
        return .later(name: best.name, gap: best.rating - rating, further: further)
    }

    /// Whether to go on, the first that holds. **Nothing to gain:** he would lift neither eleven by more than the noise
    /// of a sum, either alone, with no other retraining counted, or on top of the others taken as finished. A gain that
    /// shows only on top of the others is a gain: his place today may be one another learner will take, and the
    /// suggestion that offered him counted the retrainings under way too (the owner's report of 14 December 2026, a
    /// player suggested and, once accepted, told to consider stopping). (Each eleven is looked at by itself: a player who
    /// moves up into the first eleven takes his rating out of the second, so their sum can fall while the first eleven gains.)
    /// A retraining that has **reached solid** and still adds has no verdict: its own words stand. **Overtaken:** on
    /// top of the others he lifts neither eleven, and there is an `overtaker`. **Stalled**, as the tracker reads it.
    /// Else **keep going**. One the owner chose for a slot himself (`isChosen`, 19 December 2026) was chosen for what
    /// he may become, so neither having nothing to gain today nor being overtaken is said of it.
    static func verdict(alone: (first: Double, second: Double), onTop: (first: Double, second: Double),
                        state: RetrainingProgress.State?,
                        overtaker: (name: String, gap: Double, nearer: Int)?, isChosen: Bool = false) -> RetrainingVerdict? {
        let noise = RetrainingWorth.gainNoise
        func liftsNeither(_ gain: (first: Double, second: Double)) -> Bool { gain.first <= noise && gain.second <= noise }
        if !isChosen, liftsNeither(alone) && liftsNeither(onTop) { return .nothingToGain }
        if state == .reached { return nil }
        if !isChosen, liftsNeither(onTop), let overtaker {
            return .overtaken(by: overtaker.name, ratingGap: overtaker.gap, weeksNearer: overtaker.nearer)
        }
        if state == .stalled { return .stalled }
        return .keepGoing
    }
}
