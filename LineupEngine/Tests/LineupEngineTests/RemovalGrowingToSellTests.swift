import Foundation
import Testing
@testable import LineupEngine

/// A young player who will not make the team but grows 5 or more a season is kept to grow for a sale
/// (docs/superpowers/specs/2026-12-15-fm27-growing-to-sell-design.md).
extension RemovalTests {
    /// Like Brendan Clark on 1 July 2032: 16, on a youth contract in the U18s with 23 months left, Professionalism 15,
    /// no slot he can play, so compared with the first team's average; current ability 50 and potential `potential`
    /// (52: markedly lower; 90: could come close to the first team, no more).
    func growing(potential: Int = 90, attributes: [Attribute: Int] = [:]) -> Player {
        target("Growing", age: 16, attributes: [.professionalism: 15].merging(attributes) { _, new in new },
               currentAbility: 50, potentialAbility: potential) { p in
            p.contractType = .youth; p.monthsLeft = 23; p.squad = .u18
        }
    }

    func suffix(_ growth: Double) -> String {
        ": not counted against him while he grows about \(AdvisorText.growthFigure(growth)) a season, to sell later"
    }

    @Test func aPlayerGrowingToSellIsNotSold() throws {
        // Growing about 1 a season: as before, his reach's 70 points make him high, and he is sold.
        let slow = try advice(growing(potential: 52))
        try #require(slow.outlook?.level == .markedlyLower)
        #expect(slow.growingToSell == nil)
        #expect(slow.level == .high && slow.action == .sell)
        // Growing well over 5: his reach is not counted, and his youth contract keeps him from a loan until 17.
        let players = try squad([growing()])
        let r = try report(players)
        let fast = try #require(r.advice.first { $0.player == growing().id })
        let growth = try #require(fast.growingToSell)
        #expect(growth >= 5)
        #expect(fast.outlook?.level == .couldBeCover)
        let line = try #require(fast.reasons.first { $0.text.hasPrefix("Could come close to the level of the first team") })
        #expect(line.points == 0)
        #expect(line.text.hasSuffix(suffix(growth)))
        #expect(fast.level == .keep)
        #expect(fast.action == .develop && fast.keepReason == .youthContract)
        #expect(!r.advisedToLeave.contains(fast.player))
        #expect(AdvisorText.name(for: fast) == "Keep and develop to sell")
        #expect(AdvisorText.why(fast.action, for: fast)
                == "He is growing about \(AdvisorText.growthFigure(growth)) a season and will not make your team: "
                + "keep him growing to sell. He is too young to be loaned out on a youth contract.")
    }

    @Test func coverLevelCountsToo() throws {
        let probe = youngster(potentialAbility: 80)
        let (his, first, _) = try ratings(of: probe.id, at: .D_L, in: try squad([probe]))
        let cover = youngster(age: 19, potentialAbility: potential(reaching: 0.8 * first, his: his)) { $0.monthsLeft = 24 }
        let a = try advice(cover, history: sixMatches(starting: cover.id, starts: 0))
        try #require(a.outlook?.level == .couldBeCover && a.tier == .backup)
        let growth = try #require(a.growingToSell)
        let line = try #require(a.reasons.first { $0.text.hasPrefix("Could become cover") })
        #expect(line.points == 0 && line.text.hasSuffix(suffix(growth)))
        #expect(a.action == .loanForMatches || a.action == .develop)
        #expect(a.watchReason == nil)
    }

    @Test func theGrowingToSellWords() {
        let p = "He is growing about 9.4 a season and will not make your team: "
        #expect(AdvisorText.whyGrowingToSell(.develop, keepReason: .youthContract, growth: 9.47)
                == p + "keep him growing to sell. He is too young to be loaned out on a youth contract.")
        #expect(AdvisorText.whyGrowingToSell(.develop, keepReason: .stayingBetter, growth: 9.47)
                == p + "keep him growing to sell. Staying is better for his growth: see Loans.")
        #expect(AdvisorText.whyGrowingToSell(.develop, keepReason: .shortContract, growth: 9.47)
                == p + "keep him growing to sell. Renew his contract before a loan.")
        #expect(AdvisorText.whyGrowingToSell(.loanForMatches, keepReason: nil, growth: 9.47)
                == p + "a loan gives him the matches to grow before a sale. See Loans for where and on what terms.")
        // Other actions have no words of their own: nil, and `why` says what it says today.
        for action in [RemovalAction.sell, .release, .terminate, .monitor, .play, .keep] {
            #expect(AdvisorText.whyGrowingToSell(action, keepReason: nil, growth: 9.47) == nil)
        }
        // Rounded down, so a growth just under the line never reads as at it.
        #expect(AdvisorText.growthFigure(4.99) == "4.9" && AdvisorText.growthFigure(5.0 - 1e-12) == "5.0")
    }

    @Test func theLineIsFiveWithRoundingNoise() {
        let rules = parameters.loanOutRules.value
        #expect(Removal.isGrowingToSell(worthDeveloping: false, growth: 5.0, rules: rules))
        #expect(Removal.isGrowingToSell(worthDeveloping: false, growth: 5.0 - 1e-12, rules: rules))
        #expect(!Removal.isGrowingToSell(worthDeveloping: false, growth: 4.9, rules: rules))
        // A player worth developing is never growing to sell, however fast he grows.
        #expect(!Removal.isGrowingToSell(worthDeveloping: true, growth: 20, rules: rules))
    }

    @Test func growingToSellWithOtherFaultsIsStillSold() throws {
        // Controversy 17 (+25), Temperament 7 (+15) and Injury Proneness 15 (+25): high on those alone.
        let a = try advice(growing(attributes: [.controversy: 17, .temperament: 7, .injuryProneness: 15]))
        let growth = try #require(a.growingToSell)
        #expect(a.level == .high && a.action == .sell)
        let line = try #require(a.reasons.first { $0.text.hasSuffix(suffix(growth)) })
        #expect(line.points == 0)
    }

    @Test func aPlayerWorthDevelopingIsUnchanged() throws {
        let bar = parameters.markedlyLowerShare.value
        let (players, id) = try weakSecond(age: 19, potential: try weakSecondPotential(reaching: bar, age: 19))
        let a = try #require(try report(players, history: sixMatches(starting: id, starts: 0)).advice
            .first { $0.player == id })
        try #require(a.outlook?.level == .couldMakeSecond)
        #expect(a.growingToSell == nil)
        #expect(a.action == .loanForMatches)
        #expect(AdvisorText.name(for: a) == "Loan for matches")
        #expect(a.reasons.allSatisfy { !$0.text.contains("to sell later") })
    }

    @Test func growingToSellGettingMatchesIsKeptToPlay() throws {
        let probe = youngster(potentialAbility: 80)
        let (his, first, _) = try ratings(of: probe.id, at: .D_L, in: try squad([probe]))
        let cover = youngster(age: 19, potentialAbility: potential(reaching: 0.8 * first, his: his)) { $0.monthsLeft = 24 }
        let a = try advice(cover, history: sixMatches(starting: cover.id, starts: 2))
        try #require(a.matchesHere?.isEnough == true)
        #expect(a.growingToSell != nil)
        #expect(a.action == .play)
        #expect(AdvisorText.name(for: a) == "Keep and play")
    }

    @Test func growingToSellFollowsTheWorthDevelopingOrder() throws {
        // Just under the bar to make the second eleven, so not worth developing, and growing from ability 40.
        let bar = parameters.markedlyLowerShareYoungest.value
        let under = try weakSecondPotential(reaching: bar, age: 16) - 1
        // Needed for cover (no spare left back): watched as needed, in the words for a player a loan would leave short.
        let (thin, thinID) = try weakSecond(age: 16, potential: under, spare: false)
        let needed = try #require(try report(thin, history: sixMatches(starting: thinID, starts: 0)).advice
            .first { $0.player == thinID })
        try #require(needed.growingToSell != nil && needed.outlook.map(Removal.isWorthDeveloping) == false)
        #expect(needed.action == .monitor && needed.watchReason == .neededForCover)
        #expect(AdvisorText.why(needed.action, for: needed) == "He is needed as cover here, so a loan would leave the squad short.")
        // Markedly lower, not needed and not getting matches: his reach is not counted, and the Loans advice, which
        // considers him as it considers a prospect, loans him out.
        let (spare, spareID) = try weakSecond(age: 16, potential: under)
        let a = try #require(try report(spare, history: sixMatches(starting: spareID, starts: 0)).advice
            .first { $0.player == spareID })
        try #require(a.outlook?.level == .markedlyLower)
        let growth = try #require(a.growingToSell)
        // In the second eleven his place's line wins the tie with a reach line at 0, so no reach line is shown.
        #expect(a.reasons.allSatisfy { !$0.text.hasPrefix("Not expected to reach") || $0.points == 0 })
        #expect(a.level == .keep)
        #expect(a.action == .loanForMatches)
        #expect(AdvisorText.name(for: a) == "Loan out to grow for a sale")
        #expect(AdvisorText.why(a.action, for: a)
                == "He is growing about \(AdvisorText.growthFigure(growth)) a season and will not make your team: "
                + "a loan gives him the matches to grow before a sale. See Loans for where and on what terms.")
    }

    /// Two of the owner's players had each grown 10 in the past year and were sold for estimates of 4.7 and 4.9 (30
    /// December 2026).
    @Test func growthHeHasShownCountsWhereTheEstimateFallsShort() throws {
        func his(_ shown: Int?, potential: Int = 56, stalled: Bool = false) throws -> RemovalAdvice {
            let p = growing(potential: potential)
            let trends: [PlayerID: GrowthTrend] = stalled
                ? [p.id: .stalled(GrowthStall(capShare: 0.85, isAtCap: true, since: asOf.adding(days: -200)))] : [:]
            let context = GrowthContext(trainingFacilities: nil, trends: trends, shown: shown.map { [p.id: $0] } ?? [:])
            let r = try Removal.report(tactic: tactic, players: try squad([p]), ownClub: "Oxford City", money: .weeklyPounds,
                                       history: StartHistory([]), asOf: asOf, retraining: [], catalog: catalog,
                                       profile: profile, parameters: parameters, growth: context)
            return try #require(r.advice.first { $0.player == p.id })
        }
        for short in [nil, 4] {
            let sold = try his(short)
            try #require(sold.outlook!.estimate.nextSeasonGrowth < 5)
            #expect(sold.growingToSell == nil && sold.action == .sell && !sold.isStillDeveloping)
        }
        let kept = try his(8)
        #expect(kept.growingToSell == 8 && kept.growthIsShown && kept.isStillDeveloping && kept.level == .keep)
        #expect(kept.action == .develop && AdvisorText.name(for: kept) == "Keep and develop to sell")
        #expect(kept.reasons.contains {
            $0.points == 0 && $0.text.hasSuffix(": not counted against him while he grows (8 points in the past year), to sell later")
        })
        #expect(AdvisorText.why(kept.action, for: kept).hasPrefix("He has grown 8 points in the past year and will not make your team: "))
        // Only 4 points left below his potential, or stalled since: nothing to wait for.
        #expect(try his(20, potential: 54).action == .sell)
        #expect(try his(8, stalled: true).growingToSell == nil)
        // The estimate is said where it is enough by itself.
        let fast = try his(8, potential: 90)
        #expect(fast.growingToSell != nil && !fast.growthIsShown)
    }
}
