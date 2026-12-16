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

    @Test func theSaleValueLine() throws {
        let second = id(.D_L, "second")
        let players = try squad(changing: second) { $0.monthsLeft = 10 }
        let found = try #require(entry(second, in: try report(players, removal: try removal(players, growing: second))))
        #expect(AdvisorText.contractSaleValueLine(found)
                == "Still growing about 9.4 a season: renew to keep his sale value up, since a contract with under "
                + "450 days left cuts his value.")
    }
}
