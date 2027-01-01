import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanTiersTests {
    private let rules = LoanOutRules.fm27
    private var tiers: LoanTierRules { rules.tiers.value }

    // MARK: One tier per English league, by the game's lines (15 December 2026)

    @Test func spansFromTheBundledReputations() throws {
        #expect(try LoanTiers.spans(in: .bundled(), rules: tiers)
                == [163...200, 123...162, 100...122, 84...99, 71...83, 56...70, 0...55])
    }

    @Test func northAndSouthDifferingUseTheirMean() throws {
        let catalog = try LoanLeagueCatalog.bundled().settingReputations(["Enterprise North": 63, "Enterprise South": 57],
                                                                         tiers: tiers)
        let spans = try LoanTiers.spans(in: catalog, rules: tiers)
        #expect(spans[4] == 70...83 && spans[5] == 55...69 && spans[6] == 0...54)
    }

    @Test func bandsLandBesideTheirEnglishLeague() throws {
        let spans = try LoanTiers.spans(in: .bundled(), rules: tiers)
        let offered = { (band: ReputationBand) in LoanTiers.tiersOffered(band.league, spans: spans) }
        #expect(offered(.superb) == [1] && offered(.excellent) == [1, 2] && offered(.impressive) == [2])
        #expect(offered(.good) == [2, 3] && offered(.fairlyGood) == [3] && offered(.decent) == [4, 5])
        #expect(offered(.average) == [5, 6] && offered(.belowAverage) == [6, 7] && offered(.poor) == [7])
        #expect(offered(.noRating) == [7])
    }

    @Test func eachEnglishLeagueIsAloneInItsTier() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        let spans = try LoanTiers.spans(in: catalog, rules: tiers)
        func offered(_ name: String) throws -> [Int] { LoanTiers.tiersOffered(try #require(catalog.league(named: name)), spans: spans) }
        #expect(try offered("Premier League") == [1] && offered("Sky Bet Championship") == [2])
        #expect(try offered("Sky Bet League One") == [3] && offered("Sky Bet League Two") == [4])
        #expect(try offered("Enterprise National") == [5] && offered("Enterprise North") == [6] && offered("Enterprise South") == [6])
        #expect(try offered("Below Enterprise North/South") == [7])
    }

    @Test func ownTierOnEachLine() {
        let lines = rules.gameLeagues.value
        #expect([128, 127, 116, 115, 105, 104, 95, 94, 84, 83, 0].map { LoanTiers.ownTier(ability: $0, lines: lines) }
                == [1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6])
    }

    @Test func aimIsTheLeagueAboveFrom84Up() {
        let lines = rules.gameLeagues.value
        #expect((1...6).map { LoanTiers.aimAndFallback(ownTier: $0, lines: lines, tierCount: 7) }.map { [$0.aim, $0.fallback] }
                == [[1, 2], [1, 2], [2, 3], [3, 4], [4, 5], [6, 7]])
    }

    @Test func aMissingTierLeagueIsAnError() throws {
        let partial = try LoanLeagueCatalog(leagues: try LoanLeagueCatalog.bundled().leagues.filter { $0.name != "Enterprise National" })
        #expect(throws: LoanLeagueError.tierLeagueMissing("Enterprise National")) {
            try LoanTiers.spans(in: partial, rules: tiers)
        }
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
        // With the growth estimate, which the list had left out, and the sale value's fit (1 January 2027).
        #expect(all.count == 17)
        #expect(all.first { $0.name == "growth" }?.evidence == .fm27Measured)
        #expect(all.first { $0.name == "sale" }?.evidence == .fm27Observation)
        #expect(all.allSatisfy { !$0.source.isEmpty })
        #expect(all.first { $0.name == "tiers" }?.evidence == .derived)
        #expect(all.first { $0.name == "youthContractLoanFromAge" }?.evidence == .fm27Observation)
        #expect(rules.youthContractLoanFromAge.value == 17)
        #expect(all.first { $0.name == "developingGrowthFrom" }?.evidence == .derived)
        #expect(rules.developingGrowthFrom.value == 5)
        #expect(rules.tiers.value.tierLeagues.count == 7)
        let lines = all.first { $0.name == "gameLeagues" }
        #expect(lines?.evidence == .fm27Observation)
        #expect(lines?.source.contains("docs/Research/fm27-loans-by-league-in-the-save.md") == true)
        #expect(rules.gameLeagues.value.map(\.minimumAbility) == [128, 116, 105, 95, 84, 0])
        #expect(rules.gameLeagues.value.map(\.gameName) == ["Premier League", "Sky Bet Championship", "Sky Bet League One",
                                                             "Sky Bet League Two", "Enterprise National", "Enterprise North/South"])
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
        #expect(rules.save.value == LoanSaveRules(stayInTheU18sToAge: 17, fewStartsWorseToAge: 17,
                                                  firstTeamStartsFromAge: 19, firstTeamStartsToAge: 23,
                                                  leagueAboveGainPerMonth: 0.3, planStartsYoungToAge: 18, planStartsYoung: 3))
        #expect(save?.source.contains("docs/Research/fm27-loans-by-league-in-the-save.md") == true)
        #expect(save?.evidence == .fm27Measured)
        #expect(save?.source.contains("docs/Research/fm27-development-in-the-save.md") == true)
        #expect(!all.contains { $0.name == "established" })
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
        #expect(problems {
            $0.save = Parameter(LoanSaveRules(stayInTheU18sToAge: 17, fewStartsWorseToAge: 17, firstTeamStartsFromAge: 24,
                                              firstTeamStartsToAge: 23, leagueAboveGainPerMonth: 0.3, planStartsYoungToAge: 18, planStartsYoung: 3), .derived, source: "test")
        } == ["loanOutRules save firstTeamStartsFromAge is 24, above firstTeamStartsToAge, 23"])
    }

    @Test func tierRulesNeedSevenTiersAndLinesEndingAtZero() {
        func problems(_ change: (inout LoanOutRules) -> Void) -> [String] {
            var q = EngineParameters.fm27
            var r = q.loanOutRules.value
            change(&r)
            q.loanOutRules = Parameter(r, .derived, source: "test")
            return FitnessModel.problems(in: q)
        }
        #expect(problems { _ in }.isEmpty)
        #expect(problems { $0.tiers = Parameter(LoanTierRules(tierLeagues: Array(tiers.tierLeagues.prefix(6))), .derived, source: "test") }
            == ["loanOutRules' tiers do not hold seven tiers, or the game's lines do not end at ability 0 within them"])
        #expect(problems {
            $0.gameLeagues = Parameter(Array(rules.gameLeagues.value.dropLast()), .derived, source: "test")
        } == ["loanOutRules' tiers do not hold seven tiers, or the game's lines do not end at ability 0 within them"])
    }
}
