import Foundation
import Testing
@testable import LineupEngine
@testable import LineupAppCore

/// The days each player was seen at each age are kept from every import, and read once from the kept imports, so the
/// loans advice can tell when a player of 17 turns 18 (the owner's choice of 1 January 2027; FMRTE gives no birthday).
@MainActor @Suite struct BirthdaysTests {
    @Test func anImportRecordsEachPlayersAgeAndSavesIt() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        let players = t.model.squad.book.current[.firstTeam] ?? []
        try #require(!players.isEmpty)
        for player in players {
            #expect(t.model.loans.ages[player.id]?.seen[player.age]
                == AgeSightings.Span(first: TestModel.today, last: TestModel.today), "\(player.name)")
        }
        #expect(t.reopened().loans.ages == t.model.loans.ages)
        // The loans advice is handed them.
        #expect(t.model.loanInputs.ages == t.model.loans.ages)
    }

    @Test func theKeptImportsAreReadOnceAndThePlanIsMadeAgain() async throws {
        let t = try TestModel()
        try t.importFirstTeam()
        var players = t.model.squad.book.current[.firstTeam] ?? []
        let kid = try #require(players.first)
        // A kept import of the day before shows him a year younger: today is his birthday.
        players[0].age = kid.age - 1
        let yesterday = TestModel.today.adding(days: -1)
        _ = try t.model.snapshotArchive.keep(squad: .firstTeam, day: yesterday, includes: [], players: players,
                                             takenAt: Date(timeIntervalSince1970: 1_900_000_000))
        #expect(!t.model.loans.agesReadFromImports)
        let planned = t.model.timesPlanned
        await t.model.fillAges()
        #expect(t.model.loans.agesReadFromImports)
        let gap = t.model.planParameters.loanOutRules.value.growth.value.birthdayGapDaysAtMost
        #expect(t.model.loans.ages[kid.id]?.lastBirthday(at: kid.age, gapDaysAtMost: gap) == TestModel.today)
        #expect(t.model.timesPlanned == planned + 1)
        #expect(t.reopened().loans == t.model.loans)

        // Once read they are not read again: a file added to the folder afterwards is not looked at.
        players[0].age = kid.age - 2
        _ = try t.model.snapshotArchive.keep(squad: .firstTeam, day: yesterday.adding(days: -400), includes: [], players: players,
                                             takenAt: Date(timeIntervalSince1970: 1_900_000_001))
        await t.model.fillAges()
        await t.reopened().fillAges()
        #expect(t.model.loans.ages[kid.id]?.seen[kid.age - 2] == nil)
        #expect(t.model.timesPlanned == planned + 1)
    }

    @Test func withNoKeptImportsNothingIsPlannedAndItIsNotTriedAgain() async throws {
        let t = try TestModel()
        let planned = t.model.timesPlanned
        await t.model.fillAges()
        #expect(t.model.loans.agesReadFromImports && t.model.loans.ages.isEmpty && t.model.timesPlanned == planned)
        #expect(t.reopened().loans.agesReadFromImports)
    }

    /// A loans file from before the ages were kept reads as having none, and as not yet read from the imports.
    @Test func anOlderLoansFileHasNoAges() throws {
        let old = try JSONDecoder().decode(LoansState.self, from: Data(#"{"entries":{},"clubLeagues":[]}"#.utf8))
        #expect(old.ages.isEmpty && !old.agesReadFromImports)
    }
}
