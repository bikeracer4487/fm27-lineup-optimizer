import Testing
@testable import LineupAppCore

@Suite struct ScreenTests {
    @Test func theFifteenScreensComeInOrderWithContractsAfterPlayerRemovalAndScoutingAfterContracts() {
        #expect(Screen.allCases == [.squad, .tactics, .fixtures, .league, .matchSelection, .elevens, .rest, .training, .removal,
                                    .contracts, .scouting, .loans, .loanRecord, .loanCandidates, .settings])
    }

    @Test func eachScreenHasItsTitle() {
        #expect(Screen.allCases.map(\.title) == ["Squad", "Tactics", "Fixtures", "League", "Match Selection", "Elevens", "Rest",
                                                 "Training", "Player Removal", "Contracts", "Scouting", "Loans",
                                                 "Loan record", "Loan candidates", "Settings"])
    }

    @Test func loansStandAfterScoutingThenTheLoanRecordBeforeSettingsAndTheLoanRecordBeforeSettings() throws {
        let index = try #require(Screen.allCases.firstIndex(of: .loans))
        #expect(Screen.allCases[index - 1] == .scouting)
        #expect(Screen.allCases[index + 1] == .loanRecord)
        #expect(Screen.allCases[index + 2] == .loanCandidates)
        #expect(Screen.allCases[index + 3] == .settings)
        #expect(Screen.loanRecord.title == "Loan record")
        #expect(Screen.loanCandidates.title == "Loan candidates")
    }

    @Test func theLeagueScreenComesStraightAfterFixtures() throws {
        let index = try #require(Screen.allCases.firstIndex(of: .fixtures))
        #expect(Screen.allCases[index + 1] == .league)
        #expect(Screen.league.title == "League")
    }

    @Test func aScreenIsIdentifiedByItsRawValue() {
        #expect(Screen.matchSelection.id == "matchSelection")
        #expect(Screen.removal.id == "removal")
        #expect(Screen.scouting.id == "scouting")
        #expect(Screen.contracts.id == "contracts")
        #expect(Set(Screen.allCases.map(\.id)).count == Screen.allCases.count)
    }
}
