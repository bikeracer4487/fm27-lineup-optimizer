import Foundation
import Testing
@testable import LineupEngine
@testable import LineupAppCore

/// Readings saved before loans were recorded are filled in from the kept imports of their day (16 December 2026: the
/// owner's Alan Locke, back from a loan, was offered another because the matches of his loan counted against him).
@MainActor @Suite struct ReadingLoansTests {
    /// The first team imported, and every reading of it made to read as one saved before loans were recorded.
    private func withOldReadings() throws -> (TestModel, PlayerID) {
        let t = try TestModel()
        try t.importFirstTeam()
        var state = t.model.fitness
        for (id, list) in state.readings {
            state.readings[id] = list.map { r in
                FitnessReading(day: r.day, jadedness: r.jadedness, condition: r.condition, sharpness: r.sharpness,
                               isInjured: r.isInjured, includes: r.includes, currentAbility: r.currentAbility,
                               potentialAbility: r.potentialAbility)
            }
        }
        t.model.fitness = state
        let id = try #require(t.model.fitness.readings.keys.sorted { $0.key < $1.key }.first)
        return (t, id)
    }

    @Test func oldReadingsAreFilledFromTheImportsOfTheirDayAndThePlanIsMadeAgain() async throws {
        let (t, id) = try withOldReadings()
        try #require(t.model.fitness.readings[id]?.allSatisfy { !$0.loanKnown } == true)
        // The kept import of the day shows him on loan at Barnet.
        var players = t.model.squad.book.current[.firstTeam] ?? []
        let index = try #require(players.firstIndex { $0.id == id })
        players[index].loanedTo = "Barnet"
        _ = try t.model.snapshotArchive.keep(squad: .firstTeam, day: TestModel.today, includes: [], players: players,
                                             takenAt: Date(timeIntervalSince1970: 1_900_000_000))
        let planned = t.model.timesPlanned
        await t.model.fillReadingLoans()
        let reading = try #require(t.model.fitness.readings[id]?.last)
        #expect(reading.loanKnown && reading.loanedTo == "Barnet")
        let other = try #require(t.model.fitness.readings.first { $0.key != id }?.value.last)
        #expect(other.loanKnown && other.loanedTo == nil)
        #expect(t.model.timesPlanned == planned + 1)
        #expect(t.reopened().fitness == t.model.fitness)
    }

    @Test func withNothingToFillNothingIsReadOrPlanned() async throws {
        let t = try TestModel()
        try t.importFirstTeam()
        try #require(t.model.fitness.readings.values.allSatisfy { $0.allSatisfy(\.loanKnown) })
        let planned = t.model.timesPlanned
        await t.model.fillReadingLoans()
        #expect(t.model.timesPlanned == planned)
    }

    /// A reading of a day no import was kept for stays as it is.
    @Test func aReadingWithNoImportOfItsDayStaysUnknown() async throws {
        let (t, id) = try withOldReadings()
        try FileManager.default.removeItem(at: t.directory.appendingPathComponent("snapshots"))
        await t.model.fillReadingLoans()
        #expect(t.model.fitness.readings[id]?.allSatisfy { !$0.loanKnown } == true)
    }
}
