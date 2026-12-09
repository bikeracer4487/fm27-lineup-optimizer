import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The sample's Loan record: the dated imports the sample keeps make every part of the screen show.
@MainActor @Suite struct SampleLoanRecordTests {
    @Test func theSampleShowsEverySection() async throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        await model.readLoanRecord()
        guard case .ready(let report) = model.loanRecordState else {
            Issue.record("expected the record, got \(model.loanRecordState)")
            return
        }
        let leagues = report.byLeague.compactMap { row -> String? in
            if case .league(let name) = row.key { name } else { nil }
        }
        #expect(leagues.count >= 2, "two leagues with loan months: \(leagues)")
        #expect(leagues.contains("Sky Bet League Two"), "Wallingford's league for 2026/27")
        #expect(report.byLeague.contains { $0.key == .leagueNotSet })
        #expect(report.byLeague.contains { $0.ability.baseline != nil }, "a loan month with a home baseline")
        #expect(report.byPlayingTime.count >= 2, "more than one playing-time band")
        #expect(report.clubSeasons.count >= 3)
        #expect(report.clubSeasons.contains { $0.league == nil })
        #expect(report.players.contains { $0.name == "Max Treml" && $0.months.count >= 3 })
        #expect(report.homeMonths >= 10)
        // Every month line and the panel's line for a loanee are drawn from it.
        let sheet = model.loanRecordSheet(report, measure: .ability)
        #expect(sheet.players.allSatisfy { !$0.months.isEmpty && $0.summary != nil })
        #expect(model.notices.isEmpty)
    }
}
