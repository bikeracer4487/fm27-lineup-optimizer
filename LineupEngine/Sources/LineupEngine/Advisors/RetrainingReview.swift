import Foundation

/// Whether to go on with a retraining under way.
public enum RetrainingVerdict: Equatable, Sendable {
    case keepGoing
    /// As a natural he would lift neither eleven, with no other retraining counted.
    case nothingToGain
    /// He adds nothing on top of the others, and `by`, learning the same position, would rate `ratingGap` higher there
    /// as a natural and is `weeksNearer` weeks nearer to solid (0 or more).
    case overtaken(by: String, ratingGap: Double, weeksNearer: Int)
    /// No gain in his readings over `retrainingStalledAfterWeeks`.
    case stalled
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

    public init(choice: RetrainingChoice, name: String, slot: SlotID, firstElevenGain: Double, secondElevenGain: Double,
                countsOthers: Bool, ratingNow: Double, ratingIfNatural: Double, familiarity: Int, placeToday: PlaceToday,
                weeksLeft: Int?, weeksBasis: WeeksBasis?, verdict: RetrainingVerdict?) {
        self.choice = choice; self.name = name; self.slot = slot; self.firstElevenGain = firstElevenGain
        self.secondElevenGain = secondElevenGain; self.countsOthers = countsOthers; self.ratingNow = ratingNow
        self.ratingIfNatural = ratingIfNatural; self.familiarity = familiarity; self.placeToday = placeToday
        self.weeksLeft = weeksLeft; self.weeksBasis = weeksBasis; self.verdict = verdict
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
    /// **The verdict** is `verdict(alone:onTop:state:overtaker:)`'s. The overtaker handed to it is the best of the
    /// other learners of his position who would rate higher as a natural at his slot, has a pace of his own (readings
    /// with a gain) and is no further from solid.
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
            let best: (offset: Int, slot: SlotID, rating: Double)
            let familiarity: Int
            let weeksLeft: Int?
            let basis: WeeksBasis?
            let hasOwnPace: Bool
        }
        var learners: [Learner] = []
        for retraining in accepted where !leaving.contains(retraining.player) {
            guard let player = byID[retraining.player], worth.place(of: player.id) != nil else { continue }
            let natural = try worth.ratingsAsNatural(player, at: retraining.position)
            // The first of the best: the earlier slot of the tactic wins a tie.
            guard let best = natural.enumerated().max(by: { ($0.element.rating, -$0.offset) < ($1.element.rating, -$1.offset) })?
                .element else { continue }
            guard let familiarity = player.familiarity[retraining.position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: retraining.position)
            }
            let choice = RetrainingChoice(player: player.id, position: retraining.position)
            let read = progress[choice]
            var weeksLeft: Int?
            var basis: WeeksBasis?
            var ownPace = false
            if read?.state == .reached || familiarity >= parameters.depthSolidFamiliarity.value {
                weeksLeft = nil
            } else if let own = read?.weeksToSolid, (read?.gainedPerWeek ?? 0) > 0 {
                (weeksLeft, basis, ownPace) = (own, .ownPace, true)
            } else if let figure = try Training.weeksToSolid(for: player, learning: retraining.position, from: familiarity,
                                                             paces: paces, parameters: parameters) {
                (weeksLeft, basis) = (figure.weeks, figure.basis)
            }
            learners.append(Learner(choice: choice, player: player, natural: natural, best: best,
                                    familiarity: familiarity, weeksLeft: weeksLeft, basis: basis, hasOwnPace: ownPace))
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

            // The best of the others learning his position who would rate higher at his slot, has a pace of his own and
            // is no further from solid.
            var overtaker: (name: String, gap: Double, nearer: Int)?
            for other in learners where other.choice.player != learner.choice.player
                && other.choice.position == learner.choice.position && other.hasOwnPace {
                guard let rating = other.natural.first(where: { $0.slot == learner.best.slot })?.rating,
                      rating > learner.best.rating, let theirs = other.weeksLeft else { continue }
                if let mine = learner.weeksLeft, theirs > mine { continue }
                let gap = rating - learner.best.rating
                if overtaker.map({ gap > $0.gap }) ?? true {
                    overtaker = (other.player.name, gap, learner.weeksLeft.map { $0 - theirs } ?? 0)
                }
            }

            let verdict = Self.verdict(alone: (alone.first - none.first, alone.second - none.second),
                                       onTop: (first, second), state: progress[learner.choice]?.state,
                                       overtaker: overtaker)

            rows.append(RetrainingUnderWay(
                choice: learner.choice, name: learner.player.name, slot: learner.best.slot,
                firstElevenGain: abs(first) <= noise ? 0 : first, secondElevenGain: abs(second) <= noise ? 0 : second,
                countsOthers: counted.count > 1,
                ratingNow: tiers.ratings[learner.player.id]?[learner.best.slot] ?? 0, ratingIfNatural: learner.best.rating,
                familiarity: learner.familiarity, placeToday: place, weeksLeft: learner.weeksLeft, weeksBasis: learner.basis,
                verdict: verdict))
        }
        return rows
    }

    /// Whether to go on, the first that holds. **Nothing to gain:** alone, with no other retraining counted, he would
    /// lift neither eleven by more than the noise of a sum. (Each eleven is looked at by itself: a player who moves up
    /// into the first eleven takes his rating out of the second, so their sum can fall while the first eleven gains.)
    /// A retraining that has **reached solid** and still adds has no verdict: its own words stand. **Overtaken:** on
    /// top of the others he lifts neither eleven, and there is an `overtaker`. **Stalled**, as the tracker reads it.
    /// Else **keep going**.
    static func verdict(alone: (first: Double, second: Double), onTop: (first: Double, second: Double),
                        state: RetrainingProgress.State?,
                        overtaker: (name: String, gap: Double, nearer: Int)?) -> RetrainingVerdict? {
        let noise = RetrainingWorth.gainNoise
        func liftsNeither(_ gain: (first: Double, second: Double)) -> Bool { gain.first <= noise && gain.second <= noise }
        if liftsNeither(alone) { return .nothingToGain }
        if state == .reached { return nil }
        if liftsNeither(onTop), let overtaker {
            return .overtaken(by: overtaker.name, ratingGap: overtaker.gap, weeksNearer: overtaker.nearer)
        }
        if state == .stalled { return .stalled }
        return .keepGoing
    }
}
