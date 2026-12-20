import Foundation
import Testing
@testable import LineupEngine

/// What a retraining under way is worth, and whether to go on with it (13 December 2026).
@Suite struct RetrainingReviewTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    let day = Day(iso: "2026-11-13")!
    let striker = Position.striker

    private func outsider(_ name: String, all: Int, age: Int = 25, striker rating: Int = 1) -> Player {
        Player.fixture(name: name, age: age, all: all, familiarity: [.midfielderCentral: 20, .striker: rating])
    }

    private func learning(_ player: Player, _ position: Position? = nil) -> Retraining {
        Retraining(player: player.id, position: position ?? striker, acceptedOn: day)
    }

    private func choice(_ player: Player) -> RetrainingChoice { RetrainingChoice(player: player.id, position: striker) }

    /// Readings that give a pace: `weeks` left to solid.
    private func improving(weeksToSolid weeks: Int) -> RetrainingProgress {
        RetrainingProgress(state: .improving, start: 1, latest: 3, weeks: 10, gainedPerWeek: 0.2, weeksToSolid: weeks)
    }

    private func review(_ players: [Player], _ accepted: [Retraining], progress: [RetrainingChoice: RetrainingProgress] = [:],
                        leaving: Set<PlayerID> = [], paces: RetrainingPaces = .none) throws -> [RetrainingUnderWay] {
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        return try RetrainingReview.report(tactic: tactic, players: players, ownClub: "Oxford City", elevens: elevens,
                                           accepted: accepted, progress: progress, leaving: leaving, paces: paces,
                                           catalog: catalog, profile: profile, parameters: .fm27)
    }

    private func suggestion(_ players: [Player], for player: Player) throws -> RetrainingSuggestion {
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let positions = Set(try tactic.assignments(catalog: catalog).flatMap { [$0.ipPosition, $0.oopPosition] })
        let others = Set(positions.filter { $0 != striker }.map { RetrainingChoice(player: player.id, position: $0) })
        let r = try RetrainingOptions.report(tactic: tactic, players: players, ownClub: "Oxford City", elevens: elevens,
                                             accepted: [], rejected: others, catalog: catalog, profile: profile, parameters: .fm27)
        return try #require(r.top.first { $0.choice.player == player.id })
    }

    // MARK: What he would add

    @Test func oneLearnerAloneIsWorthWhatTheSuggestionSaid() throws {
        let a = outsider("Outsider A", all: 17)
        let players = try PlannerFixture.squad() + [a]
        let suggested = try suggestion(players, for: a)
        let row = try #require(try review(players, [learning(a)]).first)
        #expect(row.choice == choice(a) && row.name == "Outsider A" && row.slot == .ST_C)
        #expect(abs(row.firstElevenGain - suggested.firstElevenGain) < 1e-9)
        #expect(abs(row.secondElevenGain - suggested.secondElevenGain) < 1e-9)
        #expect(!row.countsOthers && row.familiarity == 1)
        #expect(row.ratingIfNatural > row.ratingNow)
        #expect(row.verdict == .keepGoing)
    }

    @Test func twoLearnersOfOnePositionEachAddOnTopOfTheOther() throws {
        let a = outsider("Outsider A", all: 17), b = outsider("Outsider B", all: 16)
        let players = try PlannerFixture.squad() + [a, b]
        let alone = try #require(try review(players, [learning(b)]).first)
        let both = try review(players, [learning(a), learning(b)])
        #expect(both.map(\.name) == ["Outsider A", "Outsider B"])
        let second = both[1]
        #expect(second.countsOthers && both[0].countsOthers)
        #expect(second.firstElevenGain + second.secondElevenGain < alone.firstElevenGain + alone.secondElevenGain)
    }

    // MARK: Where he stands today

    @Test func hisPlaceTodayIsReadFromTheElevens() throws {
        // Rated 20 at striker already and far better than the squad: first choice there today.
        let star = Player.fixture(name: "Star", all: 19, familiarity: [.striker: 19])
        let players = try PlannerFixture.squad() + [star]
        let row = try #require(try review(players, [learning(star)]).first)
        #expect(row.placeToday == .first && row.familiarity == 19)
        let weak = outsider("Weak", all: 8)
        #expect(try review(try PlannerFixture.squad() + [weak], [learning(weak)]).first?.placeToday == .neither)
    }

    // MARK: The verdict

    @Test func aNaturalSignedAtThePositionLeavesNothingToGain() throws {
        // Two naturals at striker far better than him as a natural: he would make neither eleven there.
        let b = outsider("Outsider B", all: 12)
        let stars = [Player.fixture(name: "Star One", all: 19, familiarity: [.striker: 20]),
                     Player.fixture(name: "Star Two", all: 19, familiarity: [.striker: 20])]
        let row = try #require(try review(try PlannerFixture.squad() + stars + [b], [learning(b)]).first)
        #expect(row.verdict == .nothingToGain)
        #expect(row.firstElevenGain == 0 && row.secondElevenGain == 0)
    }

    /// A squad with two at 16 everywhere but a second right back at 15. The second striker could learn right back,
    /// where as a natural he would beat that man; an outsider at 16 is learning striker. Alone, moving the second
    /// striker to right back leaves the striker's place to the outsider out of position, which costs more than it
    /// gains; with the outsider natural at striker, the move lifts the second eleven.
    private func waitingOnAnother() throws -> (players: [Player], mover: Player, b: Player) {
        let striker = PlannerFixture.name(.ST_C, "second"), weak = PlannerFixture.name(.D_R, "second")
        let squad = try PlannerFixture.squad(first: 16, second: 16).map { player -> Player in
            var player = player
            if player.name == striker { player.familiarity[.defenderRight] = 1 }
            if player.name == weak { for attribute in player.attributes.keys { player.attributes[attribute] = 15 } }
            return player
        }
        let mover = outsider("Outsider M", all: 16)
        return (squad + [mover], mover, try #require(squad.first { $0.name == striker }))
    }

    /// The owner's report of 14 December 2026: a player was recommended "with the retrainings under way finished" and,
    /// once accepted, told to consider stopping because alone he would lift neither eleven. The two advisors now agree.
    @Test func aRetrainingWhoseGainWaitsOnAnotherIsSuggestedAndThenKeptGoing() throws {
        let (players, mover, b) = try waitingOnAnother()
        let moving = learning(mover), his = RetrainingChoice(player: b.id, position: .defenderRight)
        // By himself he would lift neither eleven; with the mover's retraining under way he is worth suggesting.
        let alone = try #require(try review(players, [learning(b, .defenderRight)]).first)
        #expect(alone.verdict == .nothingToGain)
        #expect(alone.firstElevenGain == 0 && alone.secondElevenGain == 0)
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let options = try RetrainingOptions.report(tactic: tactic, players: players, ownClub: "Oxford City", elevens: elevens,
                                                   accepted: [moving], rejected: [], catalog: catalog, profile: profile,
                                                   parameters: .fm27)
        let suggested = try #require(options.top.first { $0.choice == his })
        #expect(suggested.countsUnderWay && suggested.secondElevenGain > 0.5)
        // Accepted, his row gives the same gain and tells him to keep going.
        let row = try #require(try review(players, [moving, learning(b, .defenderRight)]).first { $0.choice == his })
        #expect(row.countsOthers)
        #expect(abs(row.secondElevenGain - suggested.secondElevenGain) < 1e-9)
        #expect(row.verdict == .keepGoing)
        let lines = AdvisorText.underWayLines(row)
        #expect(!lines.isCaution)
        #expect(lines.verdict?.contains("Consider stopping") != true)
        #expect(lines.worth.hasPrefix("With the other retrainings under way finished, as a natural at right back he would lift the second eleven's ratings"))
    }

    /// The rule by itself, on the gains it is handed: (alone, on top of the others), each for the first and second
    /// eleven.
    @Test func theVerdictIsTheFirstThatHolds() {
        let rival = (name: "Jaden Dixon", gap: 1.9, nearer: 12)
        typealias Gain = (first: Double, second: Double)
        func verdict(_ alone: Gain, _ onTop: Gain, _ state: RetrainingProgress.State? = .improving,
                     _ overtaker: (name: String, gap: Double, nearer: Int)? = nil) -> RetrainingVerdict? {
            RetrainingReview.verdict(alone: alone, onTop: onTop, state: state, overtaker: overtaker)
        }
        // Something to gain and nothing against it.
        #expect(verdict((0, 5), (0, 5)) == .keepGoing)
        #expect(verdict((0, 5), (0, 5), nil) == .keepGoing)
        #expect(verdict((0, 5), (0, 5), .behind) == .keepGoing)
        #expect(verdict((0, 5), (0, 5), .noData) == .keepGoing)
        // He lifts neither eleven, alone or on top of the others: nothing to gain, whatever else holds.
        #expect(verdict((0, 0), (0, 0)) == .nothingToGain)
        #expect(verdict((0, -3), (0, 0), .stalled, rival) == .nothingToGain)
        #expect(verdict((0, 0), (0, 0), .reached) == .nothingToGain)
        // Alone he lifts neither, but with the others finished he does: his gain waits on another retraining, and the
        // suggestion that offered him counted it too. He keeps going (the owner's report of 14 December 2026: a
        // player recommended and, once accepted, told to consider stopping).
        #expect(verdict((0, 0), (0, 2.2)) == .keepGoing)
        #expect(verdict((0, 0), (2.2, 0)) == .keepGoing)
        #expect(verdict((0, 0), (0, 2.2), .stalled) == .stalled)
        #expect(verdict((0, 0), (0, 2.2), .reached) == nil)
        // The first eleven gains though the two together fall: he moves up and leaves the second. That is a gain.
        #expect(verdict((4.7, -5.7), (4.7, -5.7)) == .keepGoing)
        // Reached solid and still adding: no verdict.
        #expect(verdict((0, 5), (0, 5), .reached) == nil)
        #expect(verdict((0, 5), (0, 0), .reached, rival) == nil)
        // On top of the others he lifts neither, and someone better is no further off: overtaken, before stalled.
        #expect(verdict((0, 5), (0, 0), .improving, rival) == .overtaken(by: "Jaden Dixon", ratingGap: 1.9, weeksNearer: 12))
        #expect(verdict((0, 5), (0, 0), .stalled, rival) == .overtaken(by: "Jaden Dixon", ratingGap: 1.9, weeksNearer: 12))
        // With nobody to overtake him, or while he still adds on top, he is not overtaken.
        #expect(verdict((0, 5), (0, 0), .improving, nil) == .keepGoing)
        #expect(verdict((0, 5), (0, 0.5), .improving, rival) == .keepGoing)
        #expect(verdict((0, 5), (0, 0), .stalled, nil) == .stalled)
        #expect(verdict((0, 5), (0, 5), .stalled, rival) == .stalled)
    }

    /// A squad whose every place but striker has two players at 16, so an outsider at 14 or under is no use out of
    /// position there; the strikers are at 15 and 12. Two outsiders learn striker: one at 14 and one at 13. Alone the
    /// one at 13 would take the second eleven's place; with the one at 14 finished he is behind him and adds nothing.
    private func betterAndMiddling() throws -> (players: [Player], a: Player, b: Player) {
        let strikers = [PlannerFixture.name(.ST_C, "first"), PlannerFixture.name(.ST_C, "second")]
        let squad = try PlannerFixture.squad(first: 16, second: 16).filter { !strikers.contains($0.name) }
            + PlannerFixture.squad(first: 15, second: 12).filter { strikers.contains($0.name) }
        let a = outsider("Outsider A", all: 14), b = outsider("Outsider B", all: 13)
        return (squad + [a, b], a, b)
    }

    @Test func theMiddlingOneAddsSomethingAloneAndNothingOnTopOfTheBetter() throws {
        let (players, a, b) = try betterAndMiddling()
        let alone = try #require(try review(players, [learning(b)]).first)
        #expect(alone.firstElevenGain == 0 && alone.secondElevenGain > 0 && alone.verdict == .keepGoing)
        let rows = try review(players, [learning(a), learning(b)])
        #expect(rows[0].firstElevenGain == 0 && rows[0].secondElevenGain > 0 && rows[0].verdict == .keepGoing)
        #expect(rows[1].firstElevenGain == 0 && rows[1].secondElevenGain == 0)
    }

    @Test func theWeakerOfTwoIsOvertakenWhenTheOtherIsNoFurtherOff() throws {
        let (players, a, b) = try betterAndMiddling()
        let progress = [choice(a): improving(weeksToSolid: 10), choice(b): improving(weeksToSolid: 22)]
        let rows = try review(players, [learning(a), learning(b)], progress: progress)
        let better = try #require(rows.first { $0.name == "Outsider A" }), weaker = try #require(rows.first { $0.name == "Outsider B" })
        #expect(better.verdict == .keepGoing)
        guard case .overtaken(let by, let gap, let nearer)? = weaker.verdict else {
            Issue.record("expected overtaken, got \(String(describing: weaker.verdict))"); return
        }
        #expect(by == "Outsider A" && gap > 0 && nearer == 12)
        #expect(weaker.weeksLeft == 22 && weaker.weeksBasis == .ownPace)
        // The same two with the better one level on weeks: still overtaken, no further off.
        let level = try review(players, [learning(a), learning(b)],
                               progress: [choice(a): improving(weeksToSolid: 22), choice(b): improving(weeksToSolid: 22)])
        #expect(level[1].verdict == .overtaken(by: "Outsider A", ratingGap: gap, weeksNearer: 0))
    }

    @Test func aBetterButSlowerLearnerOvertakesNobodyAndBothKeepGoing() throws {
        let (players, a, b) = try betterAndMiddling()
        let progress = [choice(a): improving(weeksToSolid: 40), choice(b): improving(weeksToSolid: 22)]
        let rows = try review(players, [learning(a), learning(b)], progress: progress)
        #expect(rows.map(\.verdict) == [.keepGoing, .keepGoing])
    }

    @Test func aLearnerWithNoPaceOfHisOwnOvertakesNobody() throws {
        let (players, a, b) = try betterAndMiddling()
        // The better one has no readings yet.
        let rows = try review(players, [learning(a), learning(b)], progress: [choice(b): improving(weeksToSolid: 22)])
        #expect(rows.map(\.verdict) == [.keepGoing, .keepGoing])
    }

    @Test func aLearnerOfAnotherPositionOvertakesNobody() throws {
        let (players, a, b) = try betterAndMiddling()
        let elsewhere = Retraining(player: a.id, position: .attackingMidCentral, acceptedOn: day)
        let progress = [RetrainingChoice(player: a.id, position: .attackingMidCentral): improving(weeksToSolid: 10),
                        choice(b): improving(weeksToSolid: 22)]
        let weaker = try #require(try review(players, [elsewhere, learning(b)], progress: progress).first { $0.name == "Outsider B" })
        #expect(weaker.verdict == .keepGoing)
    }

    // MARK: Who is ahead of him (the review's fixes, 13 December 2026)

    @Test func aLearnersStandingIsHisOwnPaceThenTheFallbackAndReachedIsNoWeeksOff() {
        let fallback: (weeks: Int?, basis: WeeksBasis)? = (30, .estimate)
        let own = RetrainingReview.standing(read: improving(weeksToSolid: 9), familiarity: 3, solid: 12) { fallback }
        #expect(own.weeksLeft == 9 && own.basis == .ownPace && own.hasOwnPace && own.toSolid == 9 && !own.isAtSolid)
        let none = RetrainingReview.standing(read: nil, familiarity: 3, solid: 12) { fallback }
        #expect(none.weeksLeft == 30 && none.basis == .estimate && !none.hasOwnPace && none.toSolid == 30)
        // Reached, by the tracker or by his rating: nothing left, and he counts as having got there at a pace.
        let reached = RetrainingProgress(state: .reached, start: 8, latest: 13, weeks: 20, gainedPerWeek: 0.25, weeksToSolid: nil)
        for standing in [RetrainingReview.standing(read: reached, familiarity: 13, solid: 12) { fallback },
                         RetrainingReview.standing(read: nil, familiarity: 12, solid: 12) { fallback }] {
            #expect(standing.weeksLeft == nil && standing.basis == nil && standing.isAtSolid)
            #expect(standing.hasOwnPace && standing.toSolid == 0)
        }
        // Stalled: no pace of his own, the fallback's weeks.
        let stalled = RetrainingProgress(state: .stalled, start: 1, latest: 1, weeks: 8, gainedPerWeek: 0, weeksToSolid: nil)
        let stuck = RetrainingReview.standing(read: stalled, familiarity: 1, solid: 12) { fallback }
        #expect(!stuck.hasOwnPace && stuck.weeksLeft == 30)
        // No figure from anywhere.
        let unknown = RetrainingReview.standing(read: nil, familiarity: 3, solid: 12) { nil }
        #expect(unknown.weeksLeft == nil && unknown.toSolid == nil && !unknown.hasOwnPace && !unknown.isAtSolid)
    }

    @Test func theOneAheadOvertakesWhenNoFurtherOffAndIsNamedAsLaterWhenFurther() {
        typealias Rival = RetrainingReview.Rival
        func ahead(mine: Int?, _ rivals: [Rival]) -> RetrainingReview.Ahead? {
            RetrainingReview.ahead(of: 100, toSolid: mine, among: rivals)
        }
        let better = Rival(name: "Better", rating: 102, hasOwnPace: true, toSolid: 10)
        #expect(ahead(mine: 22, [better]) == .overtaker(name: "Better", gap: 2, nearer: 12))
        #expect(ahead(mine: 10, [better]) == .overtaker(name: "Better", gap: 2, nearer: 0))
        // Further off: better later, not a reason to stop.
        #expect(ahead(mine: 4, [better]) == .later(name: "Better", gap: 2, further: 6))
        // One who has reached solid is no weeks off.
        #expect(ahead(mine: 22, [Rival(name: "Done", rating: 101, hasOwnPace: true, toSolid: 0)])
            == .overtaker(name: "Done", gap: 1, nearer: 22))
        // No pace of his own, or no figure: later, how far not known.
        #expect(ahead(mine: 22, [Rival(name: "New", rating: 105, hasOwnPace: false, toSolid: 8)])
            == .later(name: "New", gap: 5, further: nil))
        #expect(ahead(mine: 22, [Rival(name: "New", rating: 105, hasOwnPace: true, toSolid: nil)])
            == .later(name: "New", gap: 5, further: nil))
        // His own weeks not known: nobody can be said to be no further off.
        #expect(ahead(mine: nil, [better]) == .later(name: "Better", gap: 2, further: nil))
        // Nobody rates higher: nobody is ahead.
        #expect(ahead(mine: 22, [Rival(name: "Worse", rating: 99, hasOwnPace: true, toSolid: 1)]) == nil)
        #expect(ahead(mine: 22, [Rival(name: "Level", rating: 100, hasOwnPace: true, toSolid: 1)]) == nil)
        #expect(ahead(mine: 22, []) == nil)
        // An overtaker comes before a better one who is later; among overtakers the best.
        let best = Rival(name: "Best", rating: 109, hasOwnPace: true, toSolid: 40)
        let good = Rival(name: "Good", rating: 104, hasOwnPace: true, toSolid: 5)
        #expect(ahead(mine: 22, [best, better, good]) == .overtaker(name: "Good", gap: 4, nearer: 17))
        #expect(ahead(mine: 4, [better, best]) == .later(name: "Best", gap: 9, further: 36))
    }

    @Test func aBetterButSlowerLearnerIsNamedOnTheRowOfTheOneToldToKeepGoing() throws {
        let (players, a, b) = try betterAndMiddling()
        let progress = [choice(a): improving(weeksToSolid: 40), choice(b): improving(weeksToSolid: 22)]
        let rows = try review(players, [learning(a), learning(b)], progress: progress)
        #expect(rows[0].betterLater == nil)
        let later = try #require(rows[1].betterLater)
        #expect(rows[1].verdict == .keepGoing && later.name == "Outsider A" && later.ratingGap > 0 && later.weeksFurther == 18)
        // With no readings of the better one yet, how far he is is not known.
        let unread = try review(players, [learning(a), learning(b)], progress: [choice(b): improving(weeksToSolid: 22)])
        #expect(unread[1].betterLater?.name == "Outsider A" && unread[1].betterLater?.weeksFurther == nil)
        // One who still adds on top of the others has nobody named.
        #expect(try review(players, [learning(b)], progress: progress).first?.betterLater == nil)
    }

    @Test func keepGoingNamesTheBetterLearnerWhoIsLater() {
        func line(_ further: Int?) -> String? {
            AdvisorText.underWayLines(RetrainingUnderWay(
                choice: RetrainingChoice(player: PlayerID(key: "r"), position: .defenderRight), name: "Ross", slot: .D_R,
                firstElevenGain: 0, secondElevenGain: 0, countsOthers: true, ratingNow: 96.31, ratingIfNatural: 104.02,
                familiarity: 5, placeToday: .neither, weeksLeft: 22, weeksBasis: .ownPace, verdict: .keepGoing,
                betterLater: BetterLater(name: "Jaden Dixon", ratingGap: 1.94, weeksFurther: further))).verdict
        }
        #expect(line(18) == "Keep going: about 22 weeks to solid at his pace. Jaden Dixon, also learning right back, "
            + "would rate 1.9 higher there as a natural but is 18 weeks further from solid.")
        #expect(line(1)?.hasSuffix("but is 1 week further from solid.") == true)
        #expect(line(nil) == "Keep going: about 22 weeks to solid at his pace. Jaden Dixon, also learning right back, "
            + "would rate 1.9 higher there as a natural; how far he is from solid is not known yet.")
    }

    @Test func aStalledRetrainingIsToldSoAndNothingToGainComesFirst() throws {
        let a = outsider("Outsider A", all: 17)
        let stalled = RetrainingProgress(state: .stalled, start: 1, latest: 1, weeks: 8, gainedPerWeek: 0, weeksToSolid: nil)
        let row = try #require(try review(try PlannerFixture.squad() + [a], [learning(a)], progress: [choice(a): stalled]).first)
        #expect(row.verdict == .stalled)
        let b = outsider("Outsider B", all: 12)
        let stars = [Player.fixture(name: "Star One", all: 19, familiarity: [.striker: 20]),
                     Player.fixture(name: "Star Two", all: 19, familiarity: [.striker: 20])]
        let both = try #require(try review(try PlannerFixture.squad() + stars + [b], [learning(b)],
                                           progress: [choice(b): stalled]).first)
        #expect(both.verdict == .nothingToGain)
    }

    @Test func aRetrainingThatReachedSolidHasNoVerdictWhileItStillAdds() throws {
        let a = outsider("Outsider A", all: 17, striker: 13)
        let reached = RetrainingProgress(state: .reached, start: 8, latest: 13, weeks: 20, gainedPerWeek: 0.25, weeksToSolid: nil)
        let row = try #require(try review(try PlannerFixture.squad() + [a], [learning(a)], progress: [choice(a): reached]).first)
        #expect(row.verdict == nil && row.weeksLeft == nil)
    }

    @Test func aLeavingPlayerHasNoEntryAndCountsForNobody() throws {
        let a = outsider("Outsider A", all: 17), b = outsider("Outsider B", all: 16)
        let players = try PlannerFixture.squad() + [a, b]
        let alone = try #require(try review(players, [learning(b)]).first)
        let rows = try review(players, [learning(a), learning(b)], leaving: [a.id])
        #expect(rows.map(\.name) == ["Outsider B"])
        #expect(rows[0].firstElevenGain == alone.firstElevenGain && !rows[0].countsOthers)
        // A retraining of a player no longer held, or at a position the tactic does not use, has no entry either.
        let gone = Retraining(player: PlayerID(key: "gone"), position: striker, acceptedOn: day)
        #expect(try review(players, [gone, learning(b, .wingBackLeft)]).isEmpty)
    }

    // MARK: Weeks left

    @Test func weeksLeftUseHisOwnPaceThenTheMeasuredPaceThenTheEstimate() throws {
        let young = outsider("Outsider A", all: 17, age: 19)
        let players = try PlannerFixture.squad() + [young]
        let measured = RetrainingPaces(bands: [BandPace(band: AgeBand(upToAge: 20), count: 6, pointsPerWeek: 0.5,
                                                        estimatedPointsPerWeek: nil)])
        let own = try #require(try review(players, [learning(young)], progress: [choice(young): improving(weeksToSolid: 9)],
                                          paces: measured).first)
        #expect(own.weeksLeft == 9 && own.weeksBasis == .ownPace)
        let band = try #require(try review(players, [learning(young)], paces: measured).first)
        #expect(band.weeksLeft == 22 && band.weeksBasis == .measured(count: 6, band: AgeBand(upToAge: 20), after: nil))
        let estimate = try #require(try review(players, [learning(young)]).first)
        #expect(estimate.weeksBasis == .estimate && estimate.weeksLeft != nil)
    }

    // MARK: The words

    private func row(_ verdict: RetrainingVerdict?, first: Double = 0, second: Double = 5.44, others: Bool = false,
                     place: PlaceToday = .second, weeks: Int? = 29, basis: WeeksBasis? = .ownPace) -> RetrainingUnderWay {
        RetrainingUnderWay(choice: RetrainingChoice(player: PlayerID(key: "r"), position: .defenderRight), name: "Ross",
                           slot: .D_R, firstElevenGain: first, secondElevenGain: second, countsOthers: others,
                           ratingNow: 96.31, ratingIfNatural: 104.02, familiarity: 5, placeToday: place, weeksLeft: weeks,
                           weeksBasis: basis, verdict: verdict)
    }

    @Test func theLinesSayWhatHeAddsWhereHeStandsAndWhetherToGoOn() {
        let keep = AdvisorText.underWayLines(row(.keepGoing))
        #expect(keep.verdict == "Keep going: about 29 weeks to solid at his pace." && !keep.isCaution)
        #expect(keep.worth == "As a natural at right back he would lift the second eleven's ratings by 5.4 in all")
        #expect(keep.today == "Today he rates 96.3 at right back (familiarity 5), second choice there; as a natural he would rate 104.0.")
        let band = AdvisorText.underWayLines(row(.keepGoing, weeks: 60, basis: .measured(count: 6, band: AgeBand(upToAge: 20), after: nil)))
        #expect(band.verdict == "Keep going: about 60 weeks to solid, at the pace of 6 of your retrainings of players of 20 or under.")
        let estimate = AdvisorText.underWayLines(row(.keepGoing, weeks: 1, basis: .estimate))
        #expect(estimate.verdict == "Keep going: about 1 week to solid, by the estimate from earlier versions of the game.")
        #expect(AdvisorText.underWayLines(row(.keepGoing, weeks: nil, basis: nil)).verdict == "Keep going.")
        #expect(AdvisorText.underWayLines(row(nil)).verdict == nil)
        let others = AdvisorText.underWayLines(row(.keepGoing, first: 1.2, second: 0, others: true, place: .first))
        #expect(others.worth == "With the other retrainings under way finished, as a natural at right back he would lift the first eleven's ratings by 1.2 in all")
        #expect(others.today.contains("first choice there"))
        #expect(AdvisorText.underWayLines(row(.keepGoing, place: .neither)).today.contains("in neither eleven there"))
    }

    @Test func theReasonsToStopAreCautions() {
        let nothing = AdvisorText.underWayLines(row(.nothingToGain, second: 0))
        #expect(nothing.verdict == "Consider stopping: as a natural at right back he would lift neither eleven." && nothing.isCaution)
        #expect(nothing.worth == "As a natural at right back he would add nothing to either eleven")
        let overtaken = AdvisorText.underWayLines(row(.overtaken(by: "Jaden Dixon", ratingGap: 1.94, weeksNearer: 12), second: 0, others: true))
        #expect(overtaken.verdict == "Consider stopping: Jaden Dixon, also learning right back, would rate 1.9 higher there as a natural and is 12 weeks nearer to solid.")
        #expect(overtaken.isCaution)
        let level = AdvisorText.underWayLines(row(.overtaken(by: "Jaden Dixon", ratingGap: 0.5, weeksNearer: 0)))
        #expect(level.verdict == "Consider stopping: Jaden Dixon, also learning right back, would rate 0.5 higher there as a natural and is no further from solid.")
        let stalled = AdvisorText.underWayLines(row(.stalled))
        #expect(stalled.verdict == "Consider stopping: his rating there has not moved; check in the game that he is training there." && stalled.isCaution)
    }

    // MARK: A retraining the owner chose for a slot (19 December 2026)

    /// He chose it for what the player may become: neither "he adds nothing today" nor "another is ahead" tells him to
    /// stop, and a stall still does.
    @Test func aRetrainingTheOwnerChoseIsNotCalledWorthless() throws {
        let b = outsider("Prospect", all: 8, age: 16)
        let players = try PlannerFixture.squad() + [b]
        #expect(try review(players, [learning(b)]).first?.verdict == .nothingToGain)
        let mine = Retraining(player: b.id, position: striker, acceptedOn: day, chosenSlot: .ST_C)
        let row = try #require(try review(players, [mine]).first)
        #expect(row.verdict == .keepGoing && row.slot == .ST_C && row.betterLater == nil)
        let still = RetrainingProgress(state: .stalled, start: 1, latest: 1, weeks: 20, gainedPerWeek: 0, weeksToSolid: nil)
        #expect(try review(players, [mine], progress: [choice(b): still]).first?.verdict == .stalled)
        // Solid there: nothing more to say.
        let solid = outsider("Prospect", all: 8, age: 16, striker: 20)
        #expect(try review(try PlannerFixture.squad() + [solid], [mine]).first?.verdict == nil)
    }

    @Test func aRetrainingTheOwnerChoseIsNotOvertaken() throws {
        let a = outsider("Outsider A", all: 17), b = outsider("Prospect", all: 8, age: 16)
        let mine = Retraining(player: b.id, position: striker, acceptedOn: day, chosenSlot: .ST_C)
        let rows = try review(try PlannerFixture.squad() + [a, b], [learning(a), mine],
                              progress: [choice(a): improving(weeksToSolid: 4), choice(b): improving(weeksToSolid: 30)])
        let his = try #require(rows.first { $0.name == "Prospect" })
        #expect(his.verdict == .keepGoing && his.betterLater == nil)
    }

    @Test func theRowIsAtTheSlotTheOwnerChose() throws {
        let b = outsider("Prospect", all: 8, age: 16)
        for slot in [SlotID.D_CL, .D_CR] {
            let mine = Retraining(player: b.id, position: .defenderCentral, acceptedOn: day, chosenSlot: slot)
            #expect(try review(try PlannerFixture.squad() + [b], [mine]).first?.slot == slot)
        }
    }
}
