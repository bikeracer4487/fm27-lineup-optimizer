import Foundation
import Testing
@testable import LineupEngine

/// Who Player Removal shows the sale sum for (P61, 1 January 2027): a player growing to sell, or one of 24 to 27 in
/// neither eleven; never one in an eleven, getting his matches here or needed for cover, who earns his wage on the
/// pitch (the owner: his second-string midfielder is a net cost by the sum and must not be put up for sale by it).
extension LoanOutRemovalTests {
    static let dollars = MoneyStyle(symbol: "$", period: .yearly)

    /// The fixture's two elevens, all 25 with a world reputation and a wage, and `extra`.
    func saleReport(_ extra: [Player], league: String? = "Premier League", money: MoneyStyle = dollars,
                    without gone: [PlayerID] = []) throws -> RemovalReport {
        let squad = try PlannerFixture.squad().filter { !gone.contains($0.id) }.map { held -> Player in
            var player = held
            player.extras["WorldReputation"] = "3,000"
            player.wagePerWeek = 40_000
            return player
        }
        return try Removal.report(tactic: tactic, players: squad + extra, ownClub: "Oxford City", money: money,
                                  history: StartHistory([]), asOf: asOf, retraining: [], catalog: catalog, profile: profile,
                                  parameters: parameters,
                                  loans: LoanOutInputs(entries: [:], leagues: try LoanLeagueCatalog.bundled()), league: league)
    }

    /// Cover at best here, at 106 of 136, and growing: grown for a sale.
    func sellingLad(reputation: String? = "2,500") -> Player {
        var lad = young("Lad", age: 19, all: 10, professionalism: 15, ability: 106, potential: 136)
        lad.extras["WorldReputation"] = reputation
        lad.wagePerWeek = 5_000
        return lad
    }

    /// 25, outside both elevens and no cover anybody needs.
    func spare(age: Int = 25) -> Player {
        var player = Player.fixture(name: "Spare", age: age, all: 5, familiarity: [.defenderLeft: 12], currentAbility: 100,
                                    potentialAbility: 110)
        player.extras["WorldReputation"] = "2,800"
        player.wagePerWeek = 20_000
        player.monthsLeft = 24
        return player
    }

    @Test func aPlayerGrowingToSellIsShownTheSum() throws {
        let lad = sellingLad()
        let a = try advice(lad.id, in: try saleReport([lad]))
        try #require(a.growingToSell != nil)
        guard case .outlook(let sale)? = a.sale else { Issue.record("expected the sum, got \(String(describing: a.sale))"); return }
        #expect(sale.expectedGrowth == a.outlook?.estimate.nextSeasonGrowth)
        #expect(sale == SaleValue.reading(for: lad, expectedGrowth: sale.expectedGrowth, league: "Premier League",
                                          money: Self.dollars, parameters: parameters).flatMap { reading -> SaleOutlook? in
            if case .outlook(let found) = reading { found } else { nil }
        })
        // Without his reputation in the import it says so, and assumes nothing.
        let bare = sellingLad(reputation: nil)
        #expect(try advice(bare.id, in: try saleReport([bare])).sale == .reputationMissing)
    }

    @Test func thePlayersInTheElevensAreNeverShownIt() throws {
        let report = try saleReport([sellingLad(), spare()])
        let inEleven = report.advice.filter {
            switch $0.tier {
            case .first?, .second?: true
            case .backup?, nil: false
            }
        }
        // Every one of them is 25 with a reputation and a wage: only his place in an eleven keeps the sum from him.
        #expect(inEleven.count == 22)
        #expect(inEleven.allSatisfy { $0.sale == nil })
    }

    @Test func anOlderPlayerInNeitherElevenIsShownIt() throws {
        let older = spare()
        let a = try advice(older.id, in: try saleReport([older]))
        guard case .outlook(let sale)? = a.sale else { Issue.record("expected the sum, got \(String(describing: a.sale))"); return }
        #expect(sale.expectedGrowth == (try Reach.estimate(for: older, parameters: parameters).nextSeasonGrowth))
        // From 24 to 27 only: at 23 he is judged as a young player, and at 28 the values were not measured.
        for age in [24, 27] { #expect(try advice(older.id, in: try saleReport([spare(age: age)])).sale != nil, "age \(age)") }
        #expect(try advice(older.id, in: try saleReport([spare(age: 28)])).sale == nil)
        // A young player worth developing for the team is not being sold: no sum.
        let prospect = young("Prospect", age: 19)
        #expect(try advice(prospect.id, in: try saleReport([prospect])).sale == nil)
    }

    @Test func itIsGivenOnlyWhereItWasMeasuredAndChangesNoAdvice() throws {
        let lad = sellingLad(), older = spare()
        let shown = try saleReport([lad, older])
        let elsewhere = try saleReport([lad, older], league: nil)
        let pounds = try saleReport([lad, older], money: .weeklyPounds)
        for id in [lad.id, older.id] {
            let here = try advice(id, in: shown)
            #expect(here.sale != nil)
            for other in [try advice(id, in: elsewhere), try advice(id, in: pounds)] {
                #expect(other.sale == nil)
                #expect(other.action == here.action && other.level == here.level && other.score == here.score
                        && other.growingToSell == here.growingToSell)
            }
        }
    }

    /// A player the squad needs as cover is never shown the sum, in the whole report and not only by the rule's own
    /// test: with no other second left back the squad's cover there is thin, he is the cover, and no sum is shown; with
    /// the fixture's second left back in place the same player is a backup nobody needs, and is shown it.
    @Test func aPlayerNeededAsCoverIsNotShownIt() throws {
        // As good as the fixture's second left back, who keeps the second eleven's place by the order of their names.
        var cover = Player.fixture(name: "Spare", age: 25, all: 12, familiarity: [.defenderLeft: 20], currentAbility: 100,
                                   potentialAbility: 110)
        cover.extras["WorldReputation"] = "2,800"
        cover.wagePerWeek = 20_000
        cover.monthsLeft = 24
        let spare = try advice(cover.id, in: try saleReport([cover]))
        try #require(spare.tier == .backup && spare.neededAt == nil)
        #expect(spare.sale != nil)
        let thin = try saleReport([cover], without: [PlannerFixture.id(.D_L, "second")])
        let needed = try advice(cover.id, in: thin)
        try #require(needed.neededAt?.kind == .cover)
        #expect(needed.sale == nil)
    }

    /// A player out on loan whom the Loans advice would recall to an eleven counts as in it, as his row's own line
    /// does: no sum for him (the review's finding of 1 January 2027). One with no place to come back to is shown it.
    @Test func aLoaneeWhoWouldBeRecalledToAnElevenIsNotShownIt() throws {
        func loanee(_ level: Int) throws -> Player {
            let back = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == .D_L })
            var player = Player.fixture(name: "Loanee", age: 25, all: level, currentAbility: 120, potentialAbility: 130,
                                        loanedTo: "Barnet")
            player.familiarity[back.ipPosition] = 20
            player.familiarity[back.oopPosition] = 20
            player.extras["WorldReputation"] = "3,000"
            player.wagePerWeek = 20_000
            player.monthsLeft = 24
            return player
        }
        let starter = try loanee(16)
        let recalled = try saleReport([starter])
        try #require(recalled.loanOut.outOnLoan.first { $0.player == starter.id }?.recallToSquad != nil)
        #expect(try advice(starter.id, in: recalled).sale == nil)
        let weak = try loanee(5)
        let away = try saleReport([weak])
        try #require(away.loanOut.outOnLoan.first { $0.player == weak.id }?.recallToSquad == nil)
        #expect(try advice(weak.id, in: away).sale != nil)
    }

    @Test func whoIsShownTheSum() {
        let rules = parameters.loanOutRules.value.sale.value
        func shown(age: Int = 25, inEleven: Bool = false, growingToSell: Bool = false, matches: Bool = false,
                   needed: Bool = false) -> Bool {
            Removal.showsSale(age: age, inEitherEleven: inEleven, isGrowingToSell: growingToSell, getsHisMatches: matches,
                              isNeededForCover: needed, rules: rules)
        }
        #expect(shown())
        #expect(shown(age: 19, growingToSell: true))
        #expect(!shown(age: 19))
        #expect(!shown(age: 23) && shown(age: 24) && shown(age: 27) && !shown(age: 28))
        // In an eleven, getting his matches here or needed for cover: never, grown for a sale or not.
        for growing in [false, true] {
            #expect(!shown(inEleven: true, growingToSell: growing))
            #expect(!shown(growingToSell: growing, matches: true))
            #expect(!shown(growingToSell: growing, needed: true))
        }
    }
}
