import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The club's three wage figures, typed over Scouting's candidates and kept in the scouting file since the Contracts
/// screen was removed (13 December 2026).
@MainActor @Suite struct WageLimitsTests {
    /// The first team imported, the clock stopped.
    private func ready() throws -> TestModel {
        let t = try TestModel()
        try t.importFirstTeam()
        t.input.tick = 0
        t.input.uptime = 1_000
        return t
    }

    /// The first team pasted in dollars by the month, the clock stopped.
    private func monthly() throws -> TestModel {
        let t = try TestModel()
        try t.importFirstTeamInDollarsMonthly()
        t.input.tick = 0
        t.input.uptime = 1_000
        return t
    }

    private func write(_ json: String, to name: String, in t: TestModel) throws {
        try Data(json.utf8).write(to: t.directory.appendingPathComponent(name))
    }

    /// The directory as the version before the Contracts screen was removed left it: a scouting file with hidden
    /// players only, and the contracts file `kept`.
    private func leftByTheEarlierVersion(_ t: TestModel, contracts kept: String) throws {
        try write(#"{"version":1,"value":{"hidden":[]}}"#, to: "scouting.json", in: t)
        try write(kept, to: "contracts.json", in: t)
    }

    // MARK: Typing the figures

    /// Typed for a year, as the game shows it (27 November 2026), whatever period FMRTE pasted the squad in.
    @Test func aTypedLimitIsReadAsAYearsAndKeptByTheWeekWithTodaysDay() throws {
        let t = try monthly()
        let model = t.model
        #expect(model.squad.book.money?.period == .monthly)
        model.setWageLimit(.wageBudget, text: "192000")
        #expect(model.scouting.limits.wageBudgetPerWeek == WagePeriod.yearly.perWeek(192_000))
        #expect(model.scouting.limits.wageBudgetPerWeek == WagePeriod.monthly.perWeek(16_000))
        #expect(model.scouting.limitsEntered == model.settings.currentDate)
        #expect(t.reopened().scouting == model.scouting)
    }

    @Test func aLaterChangeOfPeriodLeavesTheKeptFigureAlone() throws {
        let t = try monthly()
        t.model.setWageLimit(.wagesSpent, text: "9000")
        let kept = t.model.scouting.limits.wagesSpentPerWeek
        try t.importFirstTeam()                                                    // back to weekly pounds
        #expect(t.model.squad.book.money?.period == .weekly)
        #expect(t.model.squad.book.moneyStyle.period == .yearly)
        #expect(t.model.scouting.limits.wagesSpentPerWeek == kept)
        // It was typed for a year and is still read as that.
        t.model.setWageLimit(.wagesSpent, text: "9000")
        #expect(t.model.scouting.limits.wagesSpentPerWeek == kept)
    }

    @Test func blankingTheOnlyFigureClearsItAndTheDay() throws {
        let t = try ready()
        t.model.setWageLimit(.highestWage, text: "500")
        #expect(t.model.scouting.limitsEntered != nil)
        t.model.setWageLimit(.highestWage, text: "")
        #expect(t.model.scouting.limits == .none)
        #expect(t.model.scouting.limitsEntered == nil)
    }

    @Test func blankingOneOfTwoKeepsTheDay() throws {
        let t = try ready()
        t.model.setWageLimit(.highestWage, text: "500")
        t.model.setWageLimit(.wageBudget, text: "468000")
        t.model.setWageLimit(.highestWage, text: "")
        #expect(t.model.scouting.limits.wageBudgetPerWeek == 9_000)
        #expect(t.model.scouting.limitsEntered == t.model.settings.currentDate)
    }

    @Test func onlyDigitsAreReadAndZeroIsAValue() throws {
        let t = try ready()
        t.model.setWageLimit(.wageBudget, text: "64abc168")
        #expect(t.model.scouting.limits.wageBudgetPerWeek == 1_234)
        t.model.setWageLimit(.wagesSpent, text: "0")
        #expect(t.model.scouting.limits.wagesSpentPerWeek == 0)
    }

    @Test func typingAFigureLeavesTheHiddenCandidatesAndEveryOtherFileAlone() throws {
        let t = try ready()
        let before = try ScoutingSetup.storeFiles(t).filter { $0.key != "scouting.json" }
        let hidden = t.model.scouting.hidden
        t.model.setWageLimit(.wageBudget, text: "468000")
        #expect(t.model.scouting.hidden == hidden)
        #expect(try ScoutingSetup.storeFiles(t).filter { $0.key != "scouting.json" } == before)
    }

    // MARK: The fields

    /// The owner's rule of 27 November 2026: the game shows these figures "p/a", so they are typed and shown by the
    /// year whatever period FMRTE pasted the squad's wages in, and each field shows its amount once, with commas.
    @Test func theFieldsAreLabelledAndShownByTheYearWhateverPeriodFMRTEPasted() throws {
        let filled = try SampleData.modelWithGrowthReadings(repositoryRoot: Captures.repositoryRoot)
        #expect(filled.squad.book.money?.period == .monthly, "the sample's squad was pasted by the month")
        #expect(filled.wageLimitRows.map(\.field) == WageLimitField.allCases)
        #expect(filled.wageLimitRows.map(\.label) == ["Wage budget, a year", "Wages spent, a year",
                                                      "Highest wage you can offer, a year"])
        #expect(filled.wageLimitRows.map(\.text) == ["1,560,000", "1,416,000", "108,000"])

        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        #expect(model.squad.book.money?.period == .weekly, "the standard sample's squads were pasted by the week")
        #expect(model.wageLimitRows.map(\.text) == ["", "", ""])
        model.setWageLimit(.wageBudget, text: "1040000")
        #expect(model.wageLimitRows.map(\.label) == filled.wageLimitRows.map(\.label))
        #expect(model.scouting.limits.wageBudgetPerWeek == 20_000)
        #expect(model.wageLimitRows.map(\.text) == ["1,040,000", "", ""])
        #expect(WageLimitsPresentation.intro == AdvisorText.wageFiguresIntro)
    }

    // MARK: The figures typed on the Contracts screen

    private static let keptContracts = #"{"version":1,"value":{"limits":{"wageBudgetPerWeek":30000,"wagesSpentPerWeek":27230.5,"highestWagePerWeek":2000},"limitsEntered":"2026-11-27","dismissed":{"fmrte:7":"2026-11-13"},"wanted":{},"figures":{"fmrte:9":{"perWeek":2192,"entered":"2026-11-20"}}}}"#

    @Test func theFiguresTypedOnContractsAreTakenOnceAndThatFileIsLeftAsItIs() throws {
        let t = try TestModel()
        try leftByTheEarlierVersion(t, contracts: Self.keptContracts)
        let model = t.reopened()
        #expect(model.scouting.limits == WageLimits(wageBudgetPerWeek: 30_000, wagesSpentPerWeek: 27_230.5,
                                                    highestWagePerWeek: 2_000))
        #expect(model.scouting.limitsEntered == Day(year: 2026, month: 11, day: 27))
        #expect(model.scouting.limitsCarriedOver)
        #expect(model.notices.isEmpty)
        // The old file is as it was, to the byte, and is not one of the app's files any more.
        let file = t.directory.appendingPathComponent("contracts.json")
        #expect(try Data(contentsOf: file) == Data(Self.keptContracts.utf8))
        #expect(!StoreFile.allCases.contains { $0.rawValue == "contracts" })
        // Saved, so the next start has them without the old file.
        try FileManager.default.removeItem(at: file)
        #expect(t.reopened().scouting == model.scouting)
    }

    @Test func figuresClearedAfterTheyWereTakenAreNotTakenAgain() throws {
        let t = try TestModel()
        try leftByTheEarlierVersion(t, contracts: Self.keptContracts)
        let model = t.reopened()
        #expect(model.scouting.limits != .none)
        for field in WageLimitField.allCases { model.setWageLimit(field, text: "") }
        #expect(model.scouting.limits == .none)
        let next = t.reopened()
        #expect(next.scouting.limits == .none && next.scouting.limitsEntered == nil)
    }

    @Test func withNoContractsFileThereIsNothingToTakeAndItIsNotLookedForAgain() throws {
        let t = try TestModel()
        #expect(t.model.scouting.limits == .none && t.model.scouting.limitsCarriedOver)
        // A contracts file that turns up later (copied back from a backup, say) is not read: the look was the one.
        try write(Self.keptContracts, to: "contracts.json", in: t)
        #expect(t.reopened().scouting.limits == .none)
    }

    @Test func aContractsFileThatCannotBeReadOrHoldsNoFiguresGivesNoneAndNoNotice() throws {
        for kept in ["{\"version\":1,\"value\":\"wrong\"}", "cut sh", "{\"version\":1,\"value\":{\"dismissed\":{}}}",
                     "{\"version\":99,\"value\":{\"limits\":{\"wageBudgetPerWeek\":1}}}"] {
            let t = try TestModel()
            try leftByTheEarlierVersion(t, contracts: kept)
            let model = t.reopened()
            #expect(model.scouting.limits == .none, "\(kept)")
            #expect(model.scouting.limitsCarriedOver && model.notices.isEmpty, "\(kept)")
            #expect(try Data(contentsOf: t.directory.appendingPathComponent("contracts.json")) == Data(kept.utf8))
        }
    }

    @Test func aScoutingFileFromBeforeTheFiguresReadsNoneAndKeepsItsHiddenPlayers() throws {
        let t = try TestModel()
        try write(#"{"version":1,"value":{"hidden":[{"name":"A Player","potentialAbility":120}]}}"#, to: "scouting.json", in: t)
        let model = t.reopened()
        #expect(model.scouting.hidden.count == 1)
        #expect(model.scouting.limits == .none && model.scouting.limitsEntered == nil)
        #expect(model.notices.isEmpty)
    }
}
