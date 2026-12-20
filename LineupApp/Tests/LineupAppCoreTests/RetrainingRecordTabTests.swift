import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Training area's Record tab: how long retraining has taken in the save, read from the kept imports
/// (13 December 2026).
@MainActor @Suite struct RetrainingRecordTabTests {
    private let today = TestModel.today

    /// The captured U21s imported and the club named; the first player by name who is the club's own accepted to learn
    /// the position he knows least, and read again 30, 60 and 90 days on at one, three and four points more, both by
    /// the retraining's own readings and in three kept imports of those days.
    private func withARetraining() throws -> (t: TestModel, choice: RetrainingChoice, from: Int) {
        let t = try TestModel()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        let players = t.model.squad.book.current[.u21] ?? []
        let learner = try #require(players.filter { $0.loanedTo == nil && $0.club == "Oxford City" }.min { $0.name < $1.name })
        let position = try #require(Position.allCases.min { (learner.familiarity[$0] ?? 0) < (learner.familiarity[$1] ?? 0) })
        let from = try #require(learner.familiarity[position])
        let choice = RetrainingChoice(player: learner.id, position: position)
        t.model.accept(choice)
        let archive = SnapshotArchive(directory: t.snapshotsFolder)
        for (index, gained) in [1, 3, 4].enumerated() {
            let day = today.adding(days: 30 * (index + 1))
            t.model.changeTraining(replanning: false) { $0.record(from + gained, for: choice, on: day) }
            let later = players.map { player -> Player in
                var player = player
                if player.id == learner.id { player.familiarity[position] = from + gained }
                return player
            }
            _ = try archive.keep(squad: .u21, day: day, includes: [], players: later,
                                 takenAt: Date(timeIntervalSince1970: 1_790_000_000 + Double(index)))
        }
        t.input.uptime += AppModel.trainingActionInterval * 2
        return (t, choice, from)
    }

    private func report(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) throws -> RetrainingRecordReport {
        guard case .ready(let report) = model.retrainingRecordState else {
            Issue.record("expected the record, got \(model.retrainingRecordState)", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return report
    }

    // MARK: Reading

    @Test func theRecordIsReadFromTheKeptImportsOnceAndItsPacesAreSaved() async throws {
        let (t, choice, from) = try withARetraining()
        #expect(t.model.retrainingRecordState == .notRead && t.model.retrainingRecordIsUnread)
        await t.model.readRetrainingRecord()
        let report = try report(t.model)
        #expect(report.imports == 4)
        #expect(report.runs.map(\.player) == [choice.player])
        #expect(report.runs.first?.from == from && report.runs.first?.to == from + 4 && report.runs.first?.isUnderWay == true)
        #expect(report.spells.map(\.player) == [choice.player] && report.spells.first?.wasRetraining == true)
        #expect(report.spells.first?.position == choice.position)
        // The paces are kept with the retrainings, for the Retraining tab.
        #expect(t.model.training.paces == report.paces && report.paces.bands.map(\.count).reduce(0, +) == 1)
        #expect(t.reopened().training.paces == report.paces)
        #expect(t.model.timesRetrainingRecordRead == 1)
        await t.model.readRetrainingRecord()
        #expect(t.model.timesRetrainingRecordRead == 1)
    }

    @Test func aReadSaysHowManyImportsItIsReading() async throws {
        let (t, _, _) = try withARetraining()
        let reading = Task { await t.model.readRetrainingRecord() }
        await Task.yield()
        #expect(t.model.retrainingRecordState == .reading(imports: 4))
        await t.model.readRetrainingRecord()
        await reading.value
        #expect(t.model.timesRetrainingRecordRead == 1)
        _ = try report(t.model)
    }

    @Test func anImportForgetsTheRecordAndADroppedReadIsNotKept() async throws {
        let (t, _, _) = try withARetraining()
        await t.model.readRetrainingRecord()
        _ = try report(t.model)
        try t.importU21()
        #expect(t.model.retrainingRecordState == .notRead)
        let reading = Task { await t.model.readRetrainingRecord() }
        await Task.yield()
        try t.importU21()
        await reading.value
        #expect(t.model.retrainingRecordState == .notRead)
    }

    @Test func stoppingARetrainingShowsInTheRecordWithoutAnotherRead() async throws {
        let (t, choice, _) = try withARetraining()
        await t.model.retrainingRecordShown()
        #expect(try report(t.model).runs.first?.isUnderWay == true)
        t.model.stopRetraining(choice)
        #expect(t.model.training.past.count == 1)
        await t.model.retrainingRecordShown()
        #expect(try report(t.model).runs.first?.isUnderWay == false)
        #expect(t.model.timesRetrainingRecordRead == 1)
    }

    @Test func theRecordWaitsForTheClub() async throws {
        let t = try TestModel()
        await t.model.readRetrainingRecord()
        #expect(t.model.retrainingRecordState == .failed(AdvisorText.retrainingRecordClubNotKnown))
        #expect(t.model.timesRetrainingRecordRead == 0)
    }

    @Test func newPacesChangeTheRetrainingTabsWeeksWithoutAReplan() async throws {
        let (t, _, _) = try withARetraining()
        t.model.addTactic(named: "4-2-3-1")
        _ = t.model.retrainingReview
        let planned = t.model.timesPlanned, worked = t.model.timesRetrainingReviewWorkedOut
        await t.model.readRetrainingRecord()
        #expect(t.model.timesPlanned == planned)
        // The review is worked out again with the new paces when next read.
        _ = t.model.retrainingReview
        #expect(t.model.timesRetrainingReviewWorkedOut == worked + 1)
        // A read that finds the same paces leaves it alone.
        t.model.forgetRetrainingRecord()
        await t.model.readRetrainingRecord()
        _ = t.model.retrainingReview
        #expect(t.model.timesRetrainingReviewWorkedOut == worked + 1)
    }

    // MARK: The sheet

    @Test func theSheetHoldsTheEnginesFiguresAsText() {
        let parameters = EngineParameters.fm27
        let rules = parameters.retrainingRecordRules.value
        let id = PlayerID(key: "a")
        let run = RetrainingRun(player: id, name: "Alice", position: .striker, from: 3, to: 6,
                                start: Day(iso: "2030-09-01")!, end: Day(iso: "2031-03-03")!, age: 19, versatility: 12,
                                starts: 4, isUnderWay: true, pointsPerWeek: 0.1148, estimatedPointsPerWeek: 0.5)
        let unknown = RetrainingRun(player: PlayerID(key: "b"), name: "b", position: .defenderLeft, from: 5, to: 5,
                                    start: Day(iso: "2030-09-01")!, end: Day(iso: "2030-10-20")!, age: nil, versatility: nil,
                                    starts: 0, isUnderWay: false, pointsPerWeek: 0, estimatedPointsPerWeek: nil)
        let spell = RetrainingSpell(player: id, name: "Alice", position: .striker, from: 3, to: 9,
                                    start: Day(iso: "2030-09-01")!, end: Day(iso: "2030-10-13")!, age: 19, versatility: nil,
                                    starts: 5, wasRetraining: false, pointsPerWeek: 1.0)
        let bands = RetrainingRecord.bands(rules)
        let runBands = [BandPace(band: bands[0], count: 5, pointsPerWeek: 0.2, estimatedPointsPerWeek: 0.5)]
            + bands.dropFirst().map { BandPace(band: $0, count: 0, pointsPerWeek: 0, estimatedPointsPerWeek: nil) }
        let spellBands = [BandPace(band: bands[0], count: 1, pointsPerWeek: 1, estimatedPointsPerWeek: nil)]
            + bands.dropFirst().map { BandPace(band: $0, count: 0, pointsPerWeek: 0, estimatedPointsPerWeek: nil) }
        let report = RetrainingRecordReport(runs: [run, unknown], runBands: runBands, spells: [spell], spellBands: spellBands,
                                            paces: RetrainingPaces(bands: runBands), imports: 9)
        let sheet = RetrainingRecordPresentation.sheet(report, parameters: parameters)
        #expect(sheet.intro == AdvisorText.retrainingRecordIntro(rules))

        #expect(sheet.runBands.heading == "Your retrainings, by age")
        #expect(sheet.runBands.columns.map(\.label) == ["Retrainings", "Points a week", "Estimate's points a week"])
        #expect(sheet.runBands.rows.map(\.name) == ["20 or under", "21 to 24", "25 to 29", "30 or over"])
        #expect(sheet.runBands.rows[0].cells == ["5", "0.20", "0.50"])
        #expect(sheet.runBands.rows[0].note == AdvisorText.bandStanding(runBands[0], rules: rules))
        #expect(sheet.runBands.rows[1].cells == ["0", "\u{2014}", "\u{2014}"])
        #expect(sheet.runBands.emptyText == nil)

        #expect(sheet.runs.heading == "Your retrainings")
        #expect(sheet.runs.columns.map(\.label)
            == ["Age", "Versatility", "Rating there", "Weeks", "Starts there", "Points a week", "Estimate's points a week"])
        #expect(sheet.runs.columns.map(\.isSmall) == [true, false, false, true, true, false, false])
        #expect(sheet.runs.rows.map(\.name) == ["Alice", "b"])
        #expect(sheet.runs.rows[0].cells == ["19", "12", "3 to 6", "26", "4", "0.11", "0.50"])
        #expect(sheet.runs.rows[0].note == AdvisorText.retrainingRunNote(run))
        #expect(sheet.runs.rows[1].cells == ["\u{2014}", "\u{2014}", "5 to 5", "7", "0", "0.00", "\u{2014}"])
        #expect(Set(sheet.runs.rows.map(\.id)).count == 2)
        #expect(sheet.runs.rows[0].spokenText
            == "Alice, Striker, under way since 1 Sep 2030, Age 19, Versatility 12, Rating there 3 to 6, Weeks 26, "
            + "Starts there 4, Points a week 0.11, Estimate's points a week 0.50")

        #expect(sheet.spellBands.heading == "Learnt by playing, by age")
        #expect(sheet.spellBands.columns.map(\.label) == ["Spells", "Points a week"])
        #expect(sheet.spellBands.rows[0].cells == ["1", "1.00"] && sheet.spellBands.rows[0].note == nil)
        #expect(sheet.spells.heading == "Learnt by playing")
        #expect(sheet.spells.columns.map(\.label) == ["Age", "Versatility", "Rating there", "Weeks", "Starts there", "Points a week"])
        #expect(sheet.spells.rows[0].cells == ["19", "\u{2014}", "3 to 9", "6", "5", "1.00"])
        #expect(sheet.spells.rows[0].note == AdvisorText.retrainingSpellNote(spell))

        // With nothing to list, the engine's sentence stands in for the rows.
        let empty = RetrainingRecordPresentation.sheet(
            RetrainingRecordReport(runs: [], runBands: runBands, spells: [], spellBands: spellBands, paces: .none, imports: 0),
            parameters: parameters)
        #expect(empty.runs.rows.isEmpty && empty.runs.emptyText == AdvisorText.noRetrainingRuns(rules))
        #expect(empty.spells.emptyText == AdvisorText.noRetrainingSpells)
    }

    // MARK: The tab

    @Test func theRecordTabSitsBetweenRetrainingAndIndividual() {
        #expect(Area.training.tabs == [.retraining, .squadPlan, .record, .individual])
        #expect(AreaTab.record.title == "Record" && AreaTab.record.area == .training && AreaTab.record.screen == .training)
        #expect(TrainingView.allCases == [.retraining, .squadPlan, .record, .individual])
        #expect(AreaTab.shown(screen: .training, elevensView: .first, trainingView: .record) == .record)
        let navigation = Navigation()
        navigation.show(AreaTab.record)
        #expect(navigation.screen == .training && navigation.trainingView == .record)
    }
}
