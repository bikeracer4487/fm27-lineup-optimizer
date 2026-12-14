import Foundation
import Testing
@testable import LineupEngine

/// The old league names, from before the table took the game's names (the design of 9 December 2026), and the names
/// they became.
@Suite struct LeagueNamesTests {
    @Test func everyOldNameMapsToALeagueInTheTable() throws {
        let table = try LoanLeagueCatalog.bundled()
        #expect(LeagueNames.renamed.count == 24)
        for (old, new) in LeagueNames.renamed.sorted(by: { $0.key < $1.key }) {
            // An English league's old name reads as the game's; a foreign one's goes on to its band (14 December 2026).
            let now = LeagueNames.abroad[new]?.leagueName ?? new
            #expect(table.league(named: now) != nil, "\(old) → \(now)")
            #expect(table.league(named: old) == nil, "\(old) is still in the table")
            #expect(LeagueNames.current(old) == now)
        }
    }

    @Test func theMapIsOneToOne() {
        #expect(Set(LeagueNames.renamed.values).count == LeagueNames.renamed.count)
    }

    @Test func anUnknownOrCurrentNameStays() throws {
        #expect(LeagueNames.current("Sky Bet League One") == "Sky Bet League One")
        #expect(LeagueNames.current("Vanarama North") == "Vanarama North")
        #expect(LeagueNames.current("Enterprise National League North") == "Enterprise North")
        #expect(LeagueNames.current("Liga Portugal 2") == "Abroad: Fairly Good (100 to 119)")
        #expect(LeagueNames.current("below the National League North and South") == "Below Enterprise North/South")
        // A name moved once stays: no new name is itself an old one.
        for name in try LoanLeagueCatalog.bundled().leagues.map(\.name) {
            #expect(LeagueNames.current(name) == name)
        }
    }

    @Test func anOldNameIsReadAsTheTableReadsIt() {
        // The table trims spaces before comparing; so does the map.
        #expect(LeagueNames.current("  LaLiga ") == "Abroad: Superb (180 to 200)")
        #expect(LeagueNames.current(" Enterprise National League ") == "Enterprise National")
        #expect(LeagueNames.current("") == "")
    }
}
