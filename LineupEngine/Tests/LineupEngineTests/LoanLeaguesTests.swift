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
        #expect(catalog.leagues.count == 34)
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
        #expect(catalog.leagues.count == 34)
        #expect(catalog.league(named: "Second League (Portugal)")?.reputation == 112)
        #expect(catalog.league(named: "Liga Portugal 2") == nil)
        #expect(catalog.league(named: "Below Enterprise North/South")?.reputation == 49)
        #expect(catalog.league(named: "Division 3")?.nation == "France")
        #expect(catalog.leagues.allSatisfy { $0.evidence == .fm27Measured })
        #expect(catalog.leagues.allSatisfy { $0.source.contains("docs/Research/fm27-league-reputations-in-the-save.md") })
        // England first, then by reputation, highest first.
        let abroad = catalog.leagues.dropFirst(8).map(\.reputation)
        #expect(abroad == abroad.sorted(by: >))
    }

    /// The Tier 4/5 line one level up (the owner's choice of 9 December 2026, option B) keeps every English league in
    /// the tier it had.
    @Test func everyEnglishLeagueKeepsItsTier() throws {
        let table = try LoanLeagueCatalog.bundled()
        let rules = LoanOutRules.fm27.tiers.value
        func tier(_ name: String) throws -> Int {
            MatchPoints.tier(ofLevel: try #require(table.league(named: name)).level, rules: rules)
        }
        #expect(try tier("Sky Bet Championship") == 3)
        #expect(try tier("Sky Bet League One") == 5)
        #expect(try tier("Sky Bet League Two") == 6)
        #expect(try tier("Enterprise National") == 6)
        #expect(try tier("Enterprise North") == 7)
        #expect(try tier("Enterprise South") == 7)
        #expect(try tier("Below Enterprise North/South") == 7)
        #expect(try tier("Second League (Portugal)") == 5)
        #expect(try tier("William Hill Premiership") == 2)
    }

    @Test func theNorthAndSouthAreInTierSeven() throws {
        let table = try LoanLeagueCatalog.bundled()
        let north = try #require(table.league(named: "Enterprise North"))
        // 63 → level 6, Tier 7; Below Enterprise North/South 49 → level 4.
        #expect(north.level == 6 && MatchPoints.tier(ofLevel: north.level, rules: LoanOutRules.fm27.tiers.value) == 7)
        #expect(table.league(named: "Below Enterprise North/South")?.level == 4)
        let rules = LoanOutRules.fm27.tiers.value
        let one = try #require(table.league(named: "William Hill League 1"))
        let two = try #require(table.league(named: "William Hill League 2"))
        // Measured at 76, Scotland's third tier is level 7, with Enterprise National in Tier 6; its fourth, 58, level 5.
        #expect(one.nation == "Scotland" && one.level == 7 && MatchPoints.tier(ofLevel: one.level, rules: rules) == 6)
        #expect(two.level == 5 && MatchPoints.tier(ofLevel: two.level, rules: rules) == 7)
        #expect(MatchPoints.tier(ofLevel: 5, rules: rules) == 7)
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

    @Test func aBadFormatNamesTheLeague() {
        #expect(throws: LoanLeagueError.badFormat(league: "X")) { try LoanLeagueCatalog.decode(json([league(games: 0)])) }
        #expect(throws: LoanLeagueError.badFormat(league: "X")) { try LoanLeagueCatalog.decode(json([league(months: 13)])) }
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
                                         .badFormat(league: "Liga X"), .duplicateName("Liga X")]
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
