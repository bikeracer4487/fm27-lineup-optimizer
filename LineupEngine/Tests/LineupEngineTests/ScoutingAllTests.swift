import Foundation
import Testing
@testable import LineupEngine

/// Every pasted player in one list: the order by league points and by reach, the slot each is shown at, and who the
/// switch for players who would make neither eleven hides.
@Suite struct ScoutingAllTests {
    let base = ScoutingCandidatesTests()

    /// A hand-built slot with a league-points figure against its first choice (nil: no figure, as with no first choice).
    func slot(_ id: SlotID, rating: Double = 70, level: CandidateLevel = .wouldCountAsCover, figure: ResultsFigure?) -> CandidateSlot {
        let first = Rival(player: PlayerID(key: "first"), name: "First", age: 27, rating: 80, compared: 80, ability: 100,
                          comparedAbility: 100, isAgeNamed: false)
        let results = figure.map {
            ResultsComparison(slot: id, against: first.player, againstName: first.name, figure: $0, isGoalkeeperSlot: false,
                              againstIsNextBest: false)
        }
        return CandidateSlot(slot: id, rating: rating, ipFamiliarity: 20, oopFamiliarity: 20, isSolid: true, level: level,
                             firstChoice: figure == nil ? nil : first, secondChoice: nil, firstChoiceIsOutOfPosition: false,
                             marginOverFirst: figure == nil ? nil : rating / 80 - 1, stillWeakBy: nil, later: nil,
                             laterAgainstWeakLine: nil, results: results)
    }

    func candidate(_ name: String, _ slots: [CandidateSlot], ability: Int = 100) -> Candidate {
        let listed = slots.first.map { [CandidateList.others: $0.slot] } ?? [:]
        return Candidate(player: .fixture(name: name, currentAbility: ability, club: "Wrexham"), slots: slots, listedAt: listed,
                         outlook: nil, isAgeNamed: false, cautions: [], basis: .derived)
    }

    func report(_ candidates: [Candidate]) -> CandidatesReport {
        CandidatesReport(candidates: candidates, leftOut: [], hidden: [], basis: .derived, betterPlayerSlots: [],
                         moreDepthSlots: [], tacticSlots: [])
    }

    // MARK: League points

    @Test func heIsPlacedByHisGreatestFigureAndShownAtItsSlot() {
        let two = candidate("two", [slot(.D_L, figure: .points(0.5)), slot(.D_R, figure: .points(2.0))])
        #expect(two.bestLeaguePoints?.slot.slot == .D_R && two.bestLeaguePoints?.points == 2.0)
        // The other way round, and with the lesser slot first in the tactic's order.
        let other = candidate("other", [slot(.D_L, figure: .points(2.0)), slot(.D_R, figure: .points(0.5))])
        #expect(other.bestLeaguePoints?.slot.slot == .D_L)
        // The same figure at both: the earlier slot.
        let same = candidate("same", [slot(.D_L, figure: .points(1)), slot(.D_R, figure: .points(1))])
        #expect(same.bestLeaguePoints?.slot.slot == .D_L)
        // A figure the test did not measure, and a slot with no first choice, are no figure.
        #expect(candidate("none", [slot(.D_L, figure: .notMeasured), slot(.D_R, figure: nil)]).bestLeaguePoints == nil)
        #expect(candidate("nowhere", []).bestLeaguePoints == nil)
        // A cost is a figure too: the smaller cost is the greater.
        let costs = candidate("costs", [slot(.D_L, figure: .points(-2)), slot(.D_R, figure: .points(-0.5))])
        #expect(costs.bestLeaguePoints?.slot.slot == .D_R && costs.bestLeaguePoints?.points == -0.5)
    }

    @Test func theLeaguePointsOrderPutsTheUnmeasuredLastAndDropsNobody() {
        let a = candidate("a", [slot(.D_L, figure: .points(0.5)), slot(.D_R, figure: .points(2.0))])
        let b = candidate("b", [slot(.AM_C, figure: .points(1.0))])
        let c = candidate("c", [slot(.AM_C, rating: 80, figure: .notMeasured)])
        let d = candidate("d", [slot(.D_L, rating: 90, figure: nil)])
        let e = candidate("e", [])
        let costly = candidate("costly", [slot(.ST_C, figure: .points(-1.5))])
        let listed = report([e, c, costly, b, d, a]).everyone(orderedBy: .leaguePoints, hidingOutsiders: false)
        // By figure, a cost after every gain; then those with none by rating; then the man with no slot.
        #expect(listed.map(\.candidate.player.name) == ["a", "b", "costly", "d", "c", "e"])
        #expect(listed.map { $0.slot?.slot } == [.D_R, .AM_C, .ST_C, .D_L, .AM_C, nil])
    }

    @Test func ratingThenTheKeyBreakATieInLeaguePoints() {
        let high = candidate("z high", [slot(.D_L, rating: 75, figure: .points(1))])
        let low = candidate("a low", [slot(.D_L, rating: 70, figure: .points(1))])
        let twin = candidate("b twin", [slot(.D_L, rating: 70, figure: .points(1))])
        for order in [[high, low, twin], [twin, low, high], [low, high, twin]] {
            #expect(report(order).everyone(orderedBy: .leaguePoints, hidingOutsiders: false).map(\.candidate.player.name)
                    == ["z high", "a low", "b twin"])
        }
    }

    // MARK: Reach

    @Test func reachIsHisReachOrHisAbilityWhenHeHasNone() throws {
        let players = try PlannerFixture.squad()
        let young = base.pasted("young", .AM_C, 11, age: 19, potential: 190)
        let strong = base.candidate(.AM_C, level: 15) { $0.name = "strong"; $0.id = PlayerID(key: "strong"); $0.age = 28; $0.currentAbility = 199 }
        let weak = base.candidate(.AM_C, level: 15) { $0.name = "weak"; $0.id = PlayerID(key: "weak"); $0.age = 28; $0.currentAbility = 50 }
        let r = try base.report([weak, young, strong], players: players)
        let judged = Dictionary(uniqueKeysWithValues: r.candidates.map { ($0.player.name, $0) })
        let grower = try #require(judged["young"]), reach = try #require(grower.outlook?.estimate.reach)
        #expect(grower.reachAbility == reach && reach > Double(grower.player.currentAbility) && reach < 199)
        #expect(judged["strong"]?.outlook == nil && judged["strong"]?.reachAbility == 199)
        #expect(judged["weak"]?.reachAbility == 50)
        let listed = r.everyone(orderedBy: .reach, hidingOutsiders: false)
        #expect(listed.map(\.candidate.player.name) == ["strong", "young", "weak"])
        // Shown at the slot he is listed under on the first tab he is on.
        for one in listed {
            let first = CandidateList.allCases.compactMap { one.candidate.slot(on: $0) }.first
            #expect(one.slot == first)
        }
        // The league-points order of the same three is another order: the weak man at 15 adds what the strong one does.
        #expect(r.everyone(orderedBy: .leaguePoints, hidingOutsiders: false).map(\.candidate.player.name) != ["strong", "young", "weak"])
    }

    @Test func abilityThenTheKeyBreakATieInReach() {
        let a = candidate("b", [], ability: 90), b = candidate("a", [], ability: 90), c = candidate("c", [], ability: 120)
        #expect(report([a, b, c]).everyone(orderedBy: .reach, hidingOutsiders: false).map(\.candidate.player.name) == ["c", "a", "b"])
    }

    // MARK: Who makes an eleven

    @Test func heMakesAnElevenWhenHeWouldStartOrHoldARealSecondElevenPlace() throws {
        let players = try PlannerFixture.squad()
        #expect(try base.judged(base.pasted("start", .D_L, 15), players: players).makesAnEleven)
        #expect(try base.judged(base.pasted("second", .AM_C, 13), players: players).makesAnEleven)
        // Cover, and too old for a reach.
        let cover = try base.judged(base.pasted("cover", .AM_C, 11), players: players)
        #expect(cover.slots.map(\.level) == [.wouldCountAsCover] && !cover.makesAnEleven)
        // A second-eleven place held only because it is open, under the cover share of the first choice.
        let thin = try base.squad(levels: [base.named(.D_L, "first"): 20], without: [base.named(.D_L, "second")])
        let open = try base.judged(base.pasted("open", .D_L, 12), players: thin)
        #expect(open.slots.map(\.level) == [.wouldMakeSecond] && !open.makesAnEleven)
        #expect(!(try base.judged(Player.fixture(name: "Nowhere", club: "Wrexham"), players: players)).makesAnEleven)
    }

    @Test func aReachThatCouldMakeEitherElevenKeepsHimThoughHeIsOnOthers() throws {
        let players = try PlannerFixture.squad()
        // Cover today at 11. Somewhere between a potential he cannot grow on and one that passes the first choice, his
        // reach makes the second eleven and no more.
        var found: [ReachLevel: Candidate] = [:]
        for potential in stride(from: 101, through: 199, by: 2) {
            let c = try base.judged(base.pasted("grower", .AM_C, 11, age: 19, potential: potential), players: players)
            #expect(c.slots.map(\.level) == [.wouldCountAsCover])
            if let level = c.slots.first?.later?.level, found[level] == nil { found[level] = c }
        }
        let second = try #require(found[.couldMakeSecond], "no potential leaves his reach at the second eleven: \(found.keys)")
        #expect(second.isOn(.others) && second.makesAnEleven)
        let first = try #require(found[.couldPassFirst])
        #expect(first.isOn(.futureStarter) && first.makesAnEleven)
        // A reach that stops at cover, or below it, does not keep him.
        let lesser = [ReachLevel.couldBeCover, .markedlyLower].compactMap { found[$0] }
        #expect(!lesser.isEmpty && lesser.allSatisfy { !$0.makesAnEleven })
    }

    @Test func theSwitchHidesThoseWhoMakeNeitherElevenAndCountsThem() throws {
        let players = try PlannerFixture.squad()
        let pasted = [base.pasted("cover", .AM_C, 11), base.pasted("start", .D_L, 15), base.pasted("second", .AM_C, 13),
                      Player.fixture(name: "Nowhere", club: "Wrexham")]
        let r = try base.report(pasted, players: players)
        #expect(r.outsiderCount == 2)
        for order in CandidateOrder.allCases {
            let everyone = r.everyone(orderedBy: order, hidingOutsiders: false)
            let kept = r.everyone(orderedBy: order, hidingOutsiders: true)
            #expect(Set(everyone.map(\.candidate.player.name)) == ["cover", "start", "second", "Nowhere"], "\(order)")
            #expect(Set(kept.map(\.candidate.player.name)) == ["start", "second"], "\(order)")
            // The switch takes players out and moves nobody.
            #expect(kept.map(\.id) == everyone.map(\.id).filter { id in kept.contains { $0.id == id } })
        }
        // With nobody outside, the switch changes nothing.
        let inside = try base.report([base.pasted("start", .D_L, 15)], players: players)
        #expect(inside.outsiderCount == 0)
        #expect(inside.everyone(orderedBy: .leaguePoints, hidingOutsiders: true) == inside.everyone(orderedBy: .leaguePoints, hidingOutsiders: false))
    }

    @Test func theSameInputsGiveTheSameList() throws {
        let players = try PlannerFixture.squad()
        let pasted = [base.pasted("b", .D_L, 15), base.pasted("a", .D_R, 13), base.pasted("c", .AM_C, 11)]
        let one = try base.report(pasted, players: players), two = try base.report(pasted.reversed(), players: players)
        for order in CandidateOrder.allCases {
            #expect(one.everyone(orderedBy: order, hidingOutsiders: false).map(\.id) == two.everyone(orderedBy: order, hidingOutsiders: false).map(\.id))
        }
    }
}
