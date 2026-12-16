import Foundation
import Testing
@testable import LineupEngine

/// Contracts recommends renewing a player growing to sell, to keep his sale value up
/// (docs/superpowers/specs/2026-12-15-fm27-growing-to-sell-design.md, the owner's choice of 15 December 2026).
extension ContractsTests {
    /// Player Removal's report with `id` growing to sell at 9.47 a season.
    func removal(_ players: [Player], growing id: PlayerID) throws -> RemovalReport {
        var r = try removal(players)
        r = RemovalReport(advice: r.advice.map { a in
                              var a = a
                              if a.player == id { a.growingToSell = 9.47 }
                              return a
                          },
                          loans: r.loans, weeklyWagesAtStake: r.weeklyWagesAtStake,
                          squadAverageAbility: r.squadAverageAbility, money: r.money,
                          advisedToLeave: r.advisedToLeave, loanOut: r.loanOut)
        return r
    }

    @Test func aPlayerGrowingToSellIsRecommended() throws {
        let second = id(.D_L, "second")
        let players = try squad(changing: second) { $0.monthsLeft = 10 }
        // Under the standard and not growing to sell: not recommended, as before.
        let before = try #require(notRecommended(second, in: try report(players)))
        #expect(before.reasons.contains { if case .underStandard = $0 { true } else { false } })
        #expect(before.growingToSell == nil)
        // Growing to sell: recommended, with no reason against him.
        let after = try #require(entry(second, in: try report(players, removal: try removal(players, growing: second))))
        #expect(after.reasons.isEmpty)
        #expect(after.growingToSell == 9.47)
    }

    @Test func markedToSellStillWins() throws {
        let second = id(.D_L, "second")
        let players = try squad(changing: second) { $0.monthsLeft = 10 }
        let r = try report(players, marks: [second: .toSell], removal: try removal(players, growing: second))
        let found = try #require(notRecommended(second, in: r))
        #expect(found.reasons.first == .markedToSell)
        #expect(!found.reasons.contains { if case .underStandard = $0 { true } else { false } })
    }

    @Test func underTheStandardAndNotGrowingIsNotRecommended() throws {
        let second = id(.D_L, "second")
        let players = try squad(changing: second) { $0.monthsLeft = 10 }
        let found = try #require(notRecommended(second, in: try report(players)))
        #expect(found.growingToSell == nil)
        #expect(AdvisorText.contractSaleValueLine(found) == nil)
    }

    /// One who can play no slot of the tactic has no worth: growing to sell, he is recommended all the same.
    @Test func aPlayerGrowingToSellWithNoSlotIsRecommended() throws {
        let lad = player("No Slot", age: 19, familiarity: 1)
        let players = try squad([lad])
        let before = try #require(notRecommended(lad.id, in: try report(players)))
        #expect(before.reasons.contains(.noSlot))
        let after = try #require(entry(lad.id, in: try report(players, removal: try removal(players, growing: lad.id))))
        #expect(after.reasons.isEmpty)
        #expect(after.growingToSell == 9.47)
    }

    // MARK: Out on loan (the owner's follow-up of 15 December 2026)

    /// A player out on loan has no outlook, so whether he would make the team is not read: one of `considerToAge` (23)
    /// or under, under the standard (or with no slot) and growing 5 or more over the next season by his reach estimate
    /// is recommended, with the sale-value line.
    @Test func aPlayerOutOnLoanGrowingToSellIsRecommended() throws {
        let away = loanedOut(all: 11) { $0.age = 19; $0.potentialAbility = 140 }
        let players = try squad([away])
        try #require(try worth(away.id, in: players)?.meetsStandard == false)
        let growth = try Reach.estimate(for: away, parameters: parameters, growth: .unknown).nextSeasonGrowth
        try #require(growth >= 5)
        let e = try #require(entry(away.id, in: try report(players)))
        #expect(e.reasons.isEmpty)
        #expect(e.growingToSell == growth)
        #expect(AdvisorText.contractSaleValueLine(e)?.hasPrefix("Still growing about \(AdvisorText.growthFigure(growth))") == true)
    }

    @Test func aPlayerOutOnLoanGrowingUnderFiveIsNotRecommended() throws {
        let away = loanedOut(all: 11) { $0.age = 19; $0.potentialAbility = 120 }
        let players = try squad([away])
        try #require(try Reach.estimate(for: away, parameters: parameters, growth: .unknown).nextSeasonGrowth < 5)
        let e = try #require(notRecommended(away.id, in: try report(players)))
        #expect(e.growingToSell == nil)
        #expect(e.reasons.contains { if case .underStandard = $0 { true } else { false } })
    }

    @Test func aPlayerOutOnLoanOverTwentyThreeIsNotGrowingToSell() throws {
        let away = loanedOut(all: 11) { $0.age = 24; $0.potentialAbility = 200 }
        let players = try squad([away])
        try #require(try Reach.estimate(for: away, parameters: parameters, growth: .unknown).nextSeasonGrowth >= 5)
        let e = try #require(notRecommended(away.id, in: try report(players)))
        #expect(e.growingToSell == nil)
    }

    @Test func aPlayerOutOnLoanAtTheStandardIsRecommendedWithoutTheLine() throws {
        let away = loanedOut(all: 18) { $0.age = 19; $0.potentialAbility = 140 }
        let e = try #require(entry(away.id, in: try report(try squad([away]))))
        try #require(e.worth?.meetsStandard == true)
        #expect(e.growingToSell == nil && AdvisorText.contractSaleValueLine(e) == nil)
    }

    @Test func aPlayerOutOnLoanMarkedToSellIsStillNotRecommended() throws {
        let away = loanedOut(all: 11) { $0.age = 19; $0.potentialAbility = 140 }
        let e = try #require(notRecommended(away.id, in: try report(try squad([away]), marks: [away.id: .toSell])))
        #expect(e.reasons.first == .markedToSell)
    }

    @Test func theSaleValueLine() throws {
        let second = id(.D_L, "second")
        let players = try squad(changing: second) { $0.monthsLeft = 10 }
        let found = try #require(entry(second, in: try report(players, removal: try removal(players, growing: second))))
        #expect(AdvisorText.contractSaleValueLine(found)
                == "Still growing about 9.4 a season: renew to keep his sale value up, since a contract with under "
                + "450 days left cuts his value.")
    }
}
