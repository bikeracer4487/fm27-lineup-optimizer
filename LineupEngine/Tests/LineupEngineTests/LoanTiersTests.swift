import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanTiersTests {
    private let rules = LoanOutRules.fm27
    private var tiers: LoanTierRules { rules.tiers.value }

    @Test func levelsAndAbilityMapToTiers() {
        #expect(LoanTiers.tier(ofLevel: 18, rules: tiers) == 1)
        #expect(LoanTiers.tier(ofLevel: 16, rules: tiers) == 2)
        #expect(LoanTiers.tier(ofLevel: 13, rules: tiers) == 3)
        // The Tier 4/5 line at level 12 (the owner's choice of 9 December 2026): League One's 11 is Tier 5.
        #expect(LoanTiers.tier(ofLevel: 12, rules: tiers) == 4)
        #expect(LoanTiers.tier(ofLevel: 11, rules: tiers) == 5)
        #expect(LoanTiers.tier(ofLevel: 10, rules: tiers) == 5)
        #expect(LoanTiers.tier(ofLevel: 9, rules: tiers) == 5)
        #expect(LoanTiers.tier(ofLevel: 7, rules: tiers) == 6)
        #expect(LoanTiers.tier(ofLevel: 6, rules: tiers) == 7)
        #expect(LoanTiers.comfortableTier(ability: 85, rules: tiers) == 7)
        #expect(LoanTiers.comfortableTier(ability: 90, rules: tiers) == 6)
        #expect(LoanTiers.comfortableTier(ability: 109, rules: tiers) == 6)
        #expect(LoanTiers.comfortableTier(ability: 110, rules: tiers) == 5)
        #expect(LoanTiers.comfortableTier(ability: 129, rules: tiers) == 5)
        #expect(LoanTiers.comfortableTier(ability: 130, rules: tiers) == 4)
        #expect(LoanTiers.comfortableTier(ability: 145, rules: tiers) == 3)
        #expect(LoanTiers.comfortableTier(ability: 150, rules: tiers) == 2)
    }

    @Test func aRegularStarterGetsAShareOfTheLeaguesMatchesEachMonth() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        let leagueTwo = try #require(catalog.league(named: "Sky Bet League Two"))
        // Thirty games in eight months, as Sweden's top division plays.
        let sweden = ReputationBand.good.league.playing(games: 30, months: 8)
        let inLeagueTwo = try #require(LoanTiers.expectedStarts(league: leagueTwo, rules: rules))
        let inSweden = try #require(LoanTiers.expectedStarts(league: sweden, rules: rules))
        #expect(abs(inLeagueTwo - 3.68) < 0.0001)
        #expect(abs(inSweden - 3.0) < 0.0001)
    }

    @Test func everyRuleIsListedWithItsLabel() {
        let all = rules.all
        #expect(all.count == 13)
        #expect(all.allSatisfy { !$0.source.isEmpty })
        #expect(all.first { $0.name == "tiers" }?.evidence == .derived)
        #expect(all.first { $0.name == "youthContractLoanFromAge" }?.evidence == .fm27Observation)
        #expect(rules.youthContractLoanFromAge.value == 17)
        #expect(all.first { $0.name == "developingGrowthFrom" }?.evidence == .derived)
        #expect(rules.developingGrowthFrom.value == 5)
        #expect(rules.tiers.value.belowNationalLeague.level == 6)
        // The match-points arithmetic and what only fed it are gone (14 December 2026).
        for gone in ["matchPoints", "youthFloor", "youthGamePoints", "stayingFullGames"] {
            #expect(!all.contains { $0.name == gone }, "\(gone)")
        }
    }

    /// The bar and the ages of the save's sentences, measured in the owner's save.
    @Test func theBarAndTheSavesAgesAreMeasured() {
        let all = rules.all
        let bar = all.first { $0.name == "startsAMonth" }
        #expect(rules.startsAMonth.value == 3)
        #expect(bar?.evidence == .fm27Measured)
        #expect(bar?.source.contains("docs/Research/fm27-development-in-the-save.md") == true)
        let save = all.first { $0.name == "save" }
        #expect(rules.save.value == LoanSaveRules(stayInTheU18sToAge: 17, fewStartsWorseToAge: 18,
                                                  firstTeamStartsFromAge: 19, firstTeamStartsToAge: 23))
        #expect(save?.evidence == .fm27Measured)
        #expect(save?.source.contains("docs/Research/fm27-development-in-the-save.md") == true)
        #expect(rules.established.value == EstablishedRule(starts: 11, minutes: 990))
        #expect(all.first { $0.name == "established" }?.evidence == .carriedOverFM26)
        #expect(all.first { $0.name == "established" }?.source.contains("the owner's choice of 14 December 2026") == true)
    }

    @Test func aBarOrAnAgeThatCannotBeUsedIsAProblem() {
        func problems(_ change: (inout LoanOutRules) -> Void) -> [String] {
            var q = EngineParameters.fm27
            var r = q.loanOutRules.value
            change(&r)
            q.loanOutRules = Parameter(r, .derived, source: "test")
            return FitnessModel.problems(in: q)
        }
        #expect(problems { _ in }.isEmpty)
        for bad in [0.0, -1, Double.nan] {
            #expect(problems { $0.startsAMonth = Parameter(bad, .derived, source: "test") }
                .contains { $0.hasPrefix("loanOutRules startsAMonth is") })
        }
        #expect(problems { $0.established = Parameter(EstablishedRule(starts: 0, minutes: 990), .derived, source: "test") }
            == ["loanOutRules established starts is 0, not 1 or more"])
        #expect(problems { $0.established = Parameter(EstablishedRule(starts: 11, minutes: 0), .derived, source: "test") }
            == ["loanOutRules established minutes is 0, not 1 or more"])
        #expect(problems {
            $0.save = Parameter(LoanSaveRules(stayInTheU18sToAge: 17, fewStartsWorseToAge: 18, firstTeamStartsFromAge: 24,
                                              firstTeamStartsToAge: 23), .derived, source: "test")
        } == ["loanOutRules save firstTeamStartsFromAge is 24, above firstTeamStartsToAge, 23"])
    }
}
