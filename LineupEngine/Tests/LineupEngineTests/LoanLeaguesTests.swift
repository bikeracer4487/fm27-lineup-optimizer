import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanLeaguesTests {
    private func json(_ leagues: [String]) -> Data {
        Data(("{\"leagues\": [" + leagues.joined(separator: ",") + "]}").utf8)
    }

    private func league(_ name: String = "X", reputation: Int = 100, games: Int = 46, months: Int = 10) -> String {
        "{\"name\": \"\(name)\", \"nation\": \"England\", \"reputation\": \(reputation), \"gamesPerSeason\": \(games), "
            + "\"monthsPerSeason\": \(months), \"evidence\": \"derived\", \"source\": \"test\"}"
    }

    @Test func theBundledFileReads() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        #expect(catalog.leagues.count == 18)
        // Reputation ÷ 10, rounded down: League One 110 → 11, the Premier League 190 → 19, Enterprise National 79 → 7.
        #expect(catalog.league(named: "Sky Bet League One")?.level == 11)
        #expect(catalog.league(named: "Premier League")?.level == 19)
        #expect(catalog.league(named: "Enterprise National")?.level == 7)
        #expect(catalog.leagues.allSatisfy { !$0.source.isEmpty })
        #expect(catalog.leagues.prefix(8).allSatisfy { $0.nation == "England" })
    }

    /// The game's names and the owner's measured reputations (the design of 9 December 2026).
    @Test func theTableHoldsTheGamesNames() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        #expect(catalog.league(named: "Second League (Portugal)") == nil)
        #expect(catalog.league(named: "Liga Portugal 2") == nil)
        #expect(catalog.league(named: "Below Enterprise North/South")?.reputation == 49)
        #expect(catalog.english.allSatisfy { $0.evidence == .fm27Measured })
        #expect(catalog.english.allSatisfy { $0.source.contains("docs/Research/fm27-league-reputations-in-the-save.md") })
        // England first, then the bands, highest first.
        let abroad = catalog.leagues.dropFirst(8).map(\.reputation)
        #expect(abroad == abroad.sorted(by: >) && abroad.count == 10)
    }

    /// The tiers belong to the English leagues by name, in the table's order (15 December 2026).
    @Test func theTiersNameTheTablesEnglishLeagues() throws {
        let names = LoanOutRules.fm27.tiers.value.tierLeagues.flatMap { $0 }
        #expect(names == (try LoanLeagueCatalog.bundled()).english.map(\.name))
    }

    @Test func settingReputationsRefusesAnOrderTheTiersCannotHold() throws {
        let tiers = LoanOutRules.fm27.tiers.value
        #expect(throws: LoanLeagueError.reputationNotAbove(league: "Sky Bet League Two", value: 78, next: "Enterprise National",
                                                           nextValue: 79)) {
            try LoanLeagueCatalog.bundled().settingReputations(["Sky Bet League Two": 78], tiers: tiers)
        }
        #expect(throws: LoanLeagueError.reputationNotAbove(league: "Sky Bet League Two", value: 79, next: "Enterprise National",
                                                           nextValue: 79)) {
            try LoanLeagueCatalog.bundled().settingReputations(["Sky Bet League Two": 79], tiers: tiers)
        }
        #expect(ErrorDescriptions.describe(LoanLeagueError.reputationNotAbove(
            league: "Sky Bet League Two", value: 78, next: "Enterprise National", nextValue: 79))
            == "Sky Bet League Two's reputation, 78, must be above Enterprise National's, 79.")
        #expect(ErrorDescriptions.describe(LoanLeagueError.reputationNotAbove(
            league: "Enterprise National", value: 59, next: "Enterprise North and Enterprise South", nextValue: 60.5))
            == "Enterprise National's reputation, 59, must be above Enterprise North and Enterprise South's, 60.5.")
        #expect(ErrorDescriptions.describe(LoanLeagueError.tierLeagueMissing("Enterprise National"))
            == "The table of leagues has no Enterprise National, which the loan tiers need.")
    }

    @Test func settingReputationsInOrderIsKept() throws {
        let set = try LoanLeagueCatalog.bundled().settingReputations(["Sky Bet League Two": 92, "Enterprise National": 80],
                                                                     tiers: LoanOutRules.fm27.tiers.value)
        #expect(set.league(named: "Sky Bet League Two")?.reputation == 92)
        #expect(set.league(named: "Enterprise National")?.reputation == 80)
    }

    @Test func levelIsReputationOverTenRoundedDown() throws {
        let catalog = try LoanLeagueCatalog.decode(json([league("A", reputation: 9), league("B", reputation: 135)]))
        #expect(catalog.league(named: "A")?.level == 1)
        #expect(catalog.league(named: "B")?.level == 13)
    }

    @Test func aReputationOutOfRangeNamesTheLeague() {
        #expect(throws: LoanLeagueError.reputationOutOfRange(league: "X", value: 201)) {
            try LoanLeagueCatalog.decode(json([league(reputation: 201)]))
        }
        #expect(throws: LoanLeagueError.reputationOutOfRange(league: "X", value: -1)) {
            try LoanLeagueCatalog.decode(json([league(reputation: -1)]))
        }
    }

    @Test func aBadFormatNamesTheLeague() throws {
        #expect(throws: LoanLeagueError.badFormat(league: "X")) { try LoanLeagueCatalog.decode(json([league(games: 0)])) }
        #expect(throws: LoanLeagueError.badFormat(league: "X")) { try LoanLeagueCatalog.decode(json([league(months: 13)])) }
        // Games with no months, or months with no games, is no season.
        let half = LoanLeague(name: "X", nation: "England", reputation: 100, gamesPerSeason: 46, monthsPerSeason: nil,
                              evidence: .derived, source: "test")
        #expect(throws: LoanLeagueError.badFormat(league: "X")) { try LoanLeagueCatalog(leagues: [half]) }
        // Neither is a league with no season known: a band.
        let none = LoanLeague(name: "X", nation: "Abroad", reputation: 100, gamesPerSeason: nil, monthsPerSeason: nil,
                              evidence: .derived, source: "test")
        #expect(try LoanLeagueCatalog(leagues: [none]).leagues == [none])
    }

    @Test func aNameUsedTwiceIsRefused() {
        #expect(throws: LoanLeagueError.duplicateName("X")) { try LoanLeagueCatalog.decode(json([league(), league()])) }
    }

    @Test func aFileThatIsNotTheTableIsUnreadable() {
        #expect(throws: LoanLeagueError.self) { try LoanLeagueCatalog.decode(Data("not json".utf8)) }
    }

    @Test func anUnknownNameFindsNothingAndANameIsTrimmed() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        #expect(catalog.league(named: "Vanarama North") == nil)
        #expect(catalog.league(named: "  Sky Bet League Two ")?.level == 8)
    }

    @Test func theErrorsHaveSentences() {
        let errors: [LoanLeagueError] = [.unreadable("bad"), .reputationOutOfRange(league: "Liga X", value: 250),
                                         .badFormat(league: "Liga X"), .duplicateName("Liga X"),
                                         .reputationNotSettable(league: "Liga X"), .tierLeagueMissing("Liga X"),
                                         .reputationNotAbove(league: "Liga X", value: 1, next: "Liga Y", nextValue: 2)]
        for error in errors {
            let text = ErrorDescriptions.describe(error as Error)
            #expect(!text.hasPrefix("Unexpected error"))
            #expect(!text.contains("("))
        }
        #expect(ErrorDescriptions.describe(LoanLeagueError.reputationOutOfRange(league: "Liga X", value: 250))
            .contains("Liga X"))
        #expect(ErrorDescriptions.describe(LoanLeagueError.badFormat(league: "Liga X")).contains("Liga X"))
        #expect(ErrorDescriptions.describe(LoanLeagueError.duplicateName("Liga X")).contains("Liga X"))
    }
}
