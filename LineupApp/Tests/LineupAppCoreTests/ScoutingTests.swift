import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The model both scouting suites start from: the first team keyed by FMRTE's id, the club named, and the sample
/// 4-2-3-1 as the primary tactic. The U21s are not imported: they are pasted as another club's players, and once held
/// they would be taken for the owner's own by name, age and potential ability.
/// The four list tabs' sheets for one report, read together: what the tests of a row, a wage or a paste look through
/// when it does not matter which tab a player is on.
@MainActor struct ScoutingSheets {
    /// In the tabs' order.
    let all: [CandidatesSheet]

    init(_ report: CandidatesReport, pasted: Int, money: MoneyStyle, wages: CandidateWageBasis? = nil) {
        all = CandidateList.allCases.map {
            ScoutingPresentation.candidatesSheet(report, list: $0, pasted: pasted, money: money, wages: wages)
        }
    }

    /// The model's own sheets; nil while it holds no players.
    init?(model: AppModel, _ report: CandidatesReport, for chosen: UUID? = nil) {
        let sheets = CandidateList.allCases.compactMap { model.candidatesSheet(report, list: $0, for: chosen) }
        guard sheets.count == CandidateList.allCases.count else { return nil }
        all = sheets
    }

    func on(_ list: CandidateList) -> CandidatesSheet { all.first { $0.list == list }! }

    /// One row for each player: his row on the first tab he is on.
    var rows: [ScoutingCandidateRow] {
        var seen: Set<PlayerID> = []
        return all.flatMap { $0.groups.flatMap(\.rows) }.filter { seen.insert($0.id).inserted }
    }
    /// Every row of every tab: a player on two tabs has two.
    var everyRow: [ScoutingCandidateRow] { all.flatMap { $0.groups.flatMap(\.rows) } }
    var rowIDs: Set<PlayerID> { all.reduce(into: []) { $0.formUnion($1.rowIDs) } }
}

@MainActor enum ScoutingSetup {
    static func ready() throws -> TestModel {
        let t = try TestModel()
        try t.importFirstTeamWithID()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        let url = Captures.repositoryRoot.appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json")
        let tactic = try JSONDecoder().decode(Tactic.self, from: Data(contentsOf: url))
        let id = t.model.addTactic(named: tactic.name)
        t.model.update(StoredTactic(id: id, tactic: tactic))
        return t
    }

    /// Imports the U21s with each one's potential raised to 200, so that a young player's ceiling (about 87% of it) is
    /// high enough for his reach to cover a slot, as it did before his reach stopped below his potential: with the first
    /// team alone every slot has a need.
    static func importU21WithRoomToGrow(_ t: TestModel) throws {
        try t.importU21()
        let players = (t.model.squad.book.current[.u21] ?? []).map { player -> Player in
            var player = player
            player.potentialAbility = 200
            return player
        }
        _ = t.model.squad.book.apply(ImportResult(grid: "test", players: players, warnings: [],
                                                  money: t.model.squad.book.money ?? .weeklyPounds), to: .u21)
        t.model.save(.squad)
        t.model.replan()
    }

    /// Puts `paste` (the U21s at another club unless given) and its grid layouts where the model reads them.
    static func putCandidates(_ t: TestModel, paste: String? = nil, grids: Data? = nil) throws {
        t.input.clipboard = try paste ?? Captures.u21AtAnotherClub
        t.input.config = .data(try grids ?? Captures.u21Grids)
    }

    /// The candidates pasted, through the model.
    static func paste(_ t: TestModel, paste: String? = nil, grids: Data? = nil) throws {
        try putCandidates(t, paste: paste, grids: grids)
        t.model.pasteCandidates()
    }

    static func needs(_ model: AppModel, _ tactic: UUID? = nil,
                      sourceLocation: SourceLocation = #_sourceLocation) throws -> ScoutingNeeds {
        guard case .ready(let needs) = model.scoutingNeeds(for: tactic) else {
            Issue.record("expected needs, got \(model.scoutingNeeds(for: tactic))", sourceLocation: sourceLocation)
            throw Unready()
        }
        return needs
    }

    static func report(_ model: AppModel, _ tactic: UUID? = nil,
                       sourceLocation: SourceLocation = #_sourceLocation) throws -> CandidatesReport {
        guard case .ready(let report) = model.candidates(for: tactic) else {
            Issue.record("expected candidates, got \(model.candidates(for: tactic))", sourceLocation: sourceLocation)
            throw Unready()
        }
        return report
    }

    struct Unready: Error {}

    /// Every file in the store's directory, with its bytes: those in a folder of it (the snapshots of each import) by
    /// their path from the directory.
    static func storeFiles(_ t: TestModel) throws -> [String: Data] {
        let names = try FileManager.default.subpathsOfDirectory(atPath: t.directory.path)
        var files: [String: Data] = [:]
        for name in names {
            let url = t.directory.appendingPathComponent(name)
            var isFolder: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder), !isFolder.boolValue else { continue }
            files[name] = try Data(contentsOf: url)
        }
        return files
    }
}

@MainActor @Suite struct ScoutingTests {
    // MARK: The needs

    @Test func theNeedsAreReadyOnceTheAdviceIs() throws {
        let t = try ScoutingSetup.ready()
        guard case .ready(let advice) = t.model.adviceState else {
            Issue.record("expected advice, got \(t.model.adviceState)")
            return
        }
        let needs = try ScoutingSetup.needs(t.model)
        let players = t.model.squad.book.allPlayers
        #expect(!advice.removal.advisedToLeave.isEmpty, "the captured first team has players advised to leave")
        #expect(Set(needs.going.map(\.player)).isSuperset(of: advice.removal.advisedToLeave))
        let going = Scouting.going(players: players, ownClub: t.model.ownClub, marks: t.model.marks,
                                   advisedToLeave: advice.removal.advisedToLeave,
                                   notBeingRenewed: t.model.notBeingRenewed)
        #expect(!t.model.notBeingRenewed.isEmpty, "the captured first team has players not recommended for renewal")
        #expect(needs.going == going)
        let primary = try #require(t.model.primaryTactic)
        let expected = try Scouting.needs(tactic: primary.tactic, players: players, ownClub: t.model.ownClub, going: going,
                                          retraining: t.model.retrainingForPlan, catalog: t.model.catalog,
                                          profile: t.model.profile, parameters: t.model.planParameters)
        #expect(needs == expected)
    }

    @Test func aMarkPutsAPlayerAmongThoseGoing() throws {
        let t = try ScoutingSetup.ready()
        let before = try ScoutingSetup.needs(t.model)
        let player = try #require(t.model.squad.book.allPlayers.sorted { $0.id.key < $1.id.key }.first { player in
            !before.going.contains { $0.player == player.id } && !Removal.isOnYouthContract(player)
        })
        t.model.setMark(.toSell, for: player.id)
        let marked = try ScoutingSetup.needs(t.model)
        #expect(marked.going.contains(Going(player: player.id, name: player.name, reason: .markedToSell)))
        t.model.setMark(nil, for: player.id)
        let unmarked = try ScoutingSetup.needs(t.model)
        #expect(!unmarked.going.contains { $0.player == player.id })
        #expect(unmarked == before)
    }

    @Test func withNoSquadTheNeedsAreNotReady() throws {
        let t = try TestModel()
        #expect(t.model.scoutingNeeds(for: nil) == .notReady(.needsSquad))
        #expect(t.model.candidates(for: nil) == .notReady(.needsSquad))
        try ScoutingSetup.paste(t)
        #expect(t.model.candidates(for: nil) == .notReady(.needsSquad), "held players wait for the squad")
    }

    // MARK: Not being renewed

    /// The contracts sample: its squad has end days, so a player moves into his last year as the date moves.
    private func contractsSample() throws -> AppModel {
        try SampleData.modelWithContractsNoFigures(repositoryRoot: Captures.repositoryRoot)
    }

    private func going(_ name: String, in needs: ScoutingNeeds) -> GoingReason? {
        needs.going.first { $0.name == name }?.reason
    }

    @Test func aPlayerNotBeingRenewedIsCountedAsGoingOnTheNeedsTab() throws {
        let model = try contractsSample()
        let needs = try ScoutingSetup.needs(model)
        guard case .ready(let advice) = model.adviceState else {
            Issue.record("expected advice, got \(model.adviceState)")
            return
        }
        // Not recommended and not chosen, under the standard in his last year: Player Removal sells him before his contract
        // runs out (16 December 2026), an earlier reason. Set aside by the owner: not being renewed.
        #expect(going("Ciaran O'Connor", in: needs) == .advisedToLeave)
        #expect(going(SampleData.contractsDismissedName, in: needs) == .notBeingRenewed)
        // Renewed anyway: staying.
        #expect(going(SampleData.contractsWantedName, in: needs) == nil)
        // An earlier reason wins: advised to leave by Player Removal, though not being renewed too.
        #expect(going("Rafiq Khaleel", in: needs) == .advisedToLeave)
        #expect(model.notBeingRenewed.contains(try #require(model.players.first { $0.name == "Rafiq Khaleel" }).id))
        let expected = Scouting.going(players: model.squad.book.allPlayers, ownClub: model.ownClub, marks: model.marks,
                                      advisedToLeave: advice.removal.advisedToLeave,
                                      notBeingRenewed: model.notBeingRenewed)
        #expect(needs.going == expected)
        #expect(AdvisorText.countedAsGoing(needs.going)?.contains("Ciaran O'Connor (advised to leave)") == true)
        // The squad is judged without him: he is first choice today and is first choice nowhere among those staying.
        let oConnor = try #require(model.players.first { $0.name == "Ciaran O'Connor" }).id
        #expect(advice.elevens.first.contains { $0.player == oConnor })
        #expect(!needs.elevens.first.contains { $0.player == oConnor })
    }

    @Test func dismissingAndShowingAgainWorkTheNeedsOutAgain() throws {
        let model = try contractsSample()
        let lewis = try #require(model.players.first { $0.name == "Josh Lewis" }).id
        let oConnor = try #require(model.players.first { $0.name == "Ciaran O'Connor" }).id
        #expect(going("Josh Lewis", in: try ScoutingSetup.needs(model)) == nil)
        model.dismissContract(lewis)
        #expect(going("Josh Lewis", in: try ScoutingSetup.needs(model)) == .notBeingRenewed)
        model.showContractAgain(lewis)
        #expect(going("Josh Lewis", in: try ScoutingSetup.needs(model)) == nil)
        model.renewAnyway(oConnor)
        #expect(going("Ciaran O'Connor", in: try ScoutingSetup.needs(model)) == nil)
        model.followAdvice(oConnor)
        #expect(going("Ciaran O'Connor", in: try ScoutingSetup.needs(model)) == .advisedToLeave)
    }

    @Test func theCandidatesAreJudgedAgainAfterAChangeOnContracts() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        _ = try ScoutingSetup.report(t.model)
        let judged = t.model.timesCandidatesJudged
        _ = try ScoutingSetup.report(t.model)
        #expect(t.model.timesCandidatesJudged == judged, "kept until something changes")
        let taylor = try #require(t.model.players.first { $0.name == "Matty Taylor" }).id
        let needs = try ScoutingSetup.needs(t.model)
        // Not recommended and under the standard in his last year: sold before his contract runs out (16 December 2026).
        #expect(needs.going.first { $0.player == taylor }?.reason == .advisedToLeave)
        t.model.renewAnyway(taylor)
        #expect(try ScoutingSetup.needs(t.model).going.first { $0.player == taylor } == nil)
        _ = try ScoutingSetup.report(t.model)
        #expect(t.model.timesCandidatesJudged == judged + 1)
    }

    /// A new reading of the owner's retraining paces changes a candidate's weeks: the candidates are judged again.
    @Test func aNewReadingOfTheRetrainingPacesJudgesTheCandidatesAgain() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        _ = try ScoutingSetup.report(t.model)
        let judged = t.model.timesCandidatesJudged
        let paces = RetrainingPaces(bands: [20, 24, 29, nil].map {
            BandPace(band: AgeBand(upToAge: $0), count: 6, pointsPerWeek: 1, estimatedPointsPerWeek: nil)
        })
        t.model.changeTraining(replanning: false) { $0.paces = paces }
        let report = try ScoutingSetup.report(t.model)
        #expect(t.model.timesCandidatesJudged == judged + 1)
        let steps = report.candidates.flatMap(\.slots).compactMap(\.retraining).flatMap(\.steps)
        #expect(!steps.isEmpty)
        for step in steps {
            guard case .measured? = step.basis else { Issue.record("\(step.position) not at the measured pace"); continue }
        }
    }

    @Test func movingTheDateWorksTheNeedsOutAgain() throws {
        let model = try contractsSample()
        // His contract a year longer than pasted: not in his last year today, so not on Contracts and staying.
        var players = try #require(model.squad.book.current[.firstTeam])
        let index = try #require(players.firstIndex { $0.name == "Ciaran O'Connor" })
        players[index].contractEnds = Day(iso: "2030-06-30")
        _ = model.squad.book.apply(ImportResult(grid: "test", players: players, warnings: [],
                                                money: model.squad.book.money ?? .weeklyPounds), to: .firstTeam)
        model.replan()
        #expect(going("Ciaran O'Connor", in: try ScoutingSetup.needs(model)) == nil)
        let imported = model.squad.importedOn
        model.moveToday(by: 365)
        // In his last year now, not recommended, and so going, with no import.
        #expect(going("Ciaran O'Connor", in: try ScoutingSetup.needs(model)) == .notBeingRenewed)
        #expect(model.squad.importedOn == imported)
    }

    @Test func movingTheDateJudgesTheCandidatesAgain() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        _ = try ScoutingSetup.report(t.model)
        let judged = t.model.timesCandidatesJudged
        _ = try ScoutingSetup.report(t.model)
        #expect(t.model.timesCandidatesJudged == judged, "kept until something changes")
        t.model.moveToday(by: 1)
        _ = try ScoutingSetup.report(t.model)
        #expect(t.model.timesCandidatesJudged == judged + 1)
    }

    // MARK: The paste

    @Test func beforeAnyPasteNothingIsPasted() throws {
        let t = try ScoutingSetup.ready()
        #expect(t.model.candidates(for: nil) == .nothingPasted)
        #expect(t.model.scoutingPaste == nil)
        #expect(t.model.scoutingPasteProblem == nil)
    }

    /// The paste that was refused on 19 November 2026 for the blank contract cells of its players with no club.
    @Test func theOwnersRealSearchResultIsReadAndJudged() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t, paste: Captures.scoutingSearch, grids: Captures.scoutingSearchGrids)
        #expect(t.model.scoutingPasteProblem == nil)
        #expect(t.model.scoutingPaste?.players.count == 109)
        #expect(t.model.scoutingPaste?.money == MoneyStyle(symbol: "$", period: .monthly))
        let report = try ScoutingSetup.report(t.model)
        #expect(report.candidates.count == 109 && report.leftOut.isEmpty)
        let rows = try #require(ScoutingSheets(model: t.model, report)).rows
        #expect(rows.count == 109)
        #expect(rows.filter { $0.club == "Free agent" }.count == 15)
        #expect(rows.first { $0.name == "Brad Walker" }?.club == "Darlington, out of contract")
        #expect(rows.first { $0.name == "George Wilson" }?.wage == "$24,480 a year")                 // pasted as $2,040 a month
    }

    @Test func aPasteHoldsThePlayersAndSavesNothing() throws {
        let t = try ScoutingSetup.ready()
        _ = t.model.adviceState
        let files = try ScoutingSetup.storeFiles(t)
        let squad = t.model.squad, marks = t.model.marks, plan = t.model.planState
        let training = t.model.training
        try ScoutingSetup.paste(t)
        #expect(t.model.scoutingPaste?.players.count == 6)
        #expect(t.model.scoutingPaste?.money == .weeklyPounds)
        #expect(t.model.scoutingPasteProblem == nil)
        let report = try ScoutingSetup.report(t.model)
        #expect(report.candidates.count == 6)
        #expect(report.leftOut.isEmpty)
        #expect(try ScoutingSetup.storeFiles(t) == files)
        #expect(t.model.squad == squad)
        #expect(t.model.marks == marks)
        #expect(t.model.planState == plan)
        #expect(t.model.training == training)
    }

    @Test func aPasteOfMyOwnPlayersIsRefusedAndKeepsWhatWasHeld() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let held = try #require(t.model.scoutingPaste)
        try ScoutingSetup.paste(t, paste: try Captures.u21)
        #expect(t.model.scoutingPasteProblem == AdvisorText.everyPastedPlayerIsYours)
        #expect(t.model.scoutingPaste == held)
        #expect(try ScoutingSetup.report(t.model).candidates.count == 6)
    }

    @Test func anEmptyClipboardIsRefused() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t, paste: "  \n")
        let problem = try #require(t.model.scoutingPasteProblem)
        #expect(t.model.scoutingPaste == nil)
        t.model.importSquad(.u18)
        #expect(t.model.lastImport == .failed(.u18, reason: problem), "the Squad screen's sentence")
    }

    @Test func rowsTheImporterRefusesAreRefused() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let held = try #require(t.model.scoutingPaste)
        try ScoutingSetup.paste(t, paste: "Oxford City 2 Banbury United 1")
        let problem = try #require(t.model.scoutingPasteProblem)
        #expect(t.model.scoutingPaste == held)
        t.model.importSquad(.u18)
        #expect(t.model.lastImport == .failed(.u18, reason: problem), "the Squad screen's sentence")
    }

    @Test func aSettingsFileThatCannotBeReadIsRefused() throws {
        let t = try ScoutingSetup.ready()
        t.input.clipboard = try Captures.u21AtAnotherClub
        t.input.config = .failure(CocoaError(.fileReadNoSuchFile))
        t.model.pasteCandidates()
        let problem = try #require(t.model.scoutingPasteProblem)
        #expect(t.model.scoutingPaste == nil)
        t.model.importSquad(.u18)
        #expect(t.model.lastImport == .failed(.u18, reason: problem))
    }

    /// FMRTE's youth candidates, from the team grid with nobody under contract: no wage and no asking price says what the
    /// currency is, so the squads' own is used (found on the owner's intake of 7 December 2026, refused until then).
    static func youthCandidates() throws -> String {
        let grids = try JSONSerialization.jsonObject(with: Captures.u21TeamGridGrids) as? [String: Any]
        let items = try #require((grids?["ColumnsSettings"] as? [String: Any])?["Items"] as? [[String: Any]])
        let team = try #require(items.first { $0["SettingsKey"] as? String == "TeamPlayersColumns" })
        let paths = try #require(team["Columns"] as? [[String: Any]]).compactMap { $0["Path"] as? String }
        let cells = try ["Contract.ContractType", "Contract.MonthsLeft", "Contract.WagePerWeek"].map { path in
            try #require(paths.firstIndex(of: path))
        }
        return try Captures.u21TeamGrid.components(separatedBy: "\r\n").map { line in
            guard !line.isEmpty else { return line }
            var row = line.components(separatedBy: "\t")
            for cell in cells { row[cell] = "\"\"" }
            return row.joined(separator: "\t")
        }.joined(separator: "\r\n")
    }

    @Test func youthCandidatesWithNoContractAreReadInTheSquadsCurrency() throws {
        let t = try ScoutingSetup.ready()
        let money = try #require(t.model.squad.book.money)
        try ScoutingSetup.paste(t, paste: try Self.youthCandidates(), grids: try Captures.u21TeamGridGrids)
        #expect(t.model.scoutingPasteProblem == nil)
        let paste = try #require(t.model.scoutingPaste)
        #expect(paste.money.symbol == money.symbol)
        #expect(paste.players.count == 6 && paste.players.allSatisfy { $0.contractType == .outOfContract })
    }

    @Test func youthCandidatesBeforeAnySquadIsImportedAreRefused() throws {
        let t = try TestModel()
        try ScoutingSetup.paste(t, paste: try Self.youthCandidates(), grids: try Captures.u21TeamGridGrids)
        #expect(t.model.scoutingPaste == nil)
        #expect(t.model.scoutingPasteProblem == ErrorDescriptions.describe(
            ImportError.invalidValue(player: "Max Treml", column: "Contract.WagePerWeek", value: "")))
    }

    @Test func aGoodPasteClearsTheProblem() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t, paste: "")
        #expect(t.model.scoutingPasteProblem != nil)
        try ScoutingSetup.paste(t)
        #expect(t.model.scoutingPasteProblem == nil)
        #expect(t.model.scoutingPaste?.players.count == 6)
    }

    @Test func clearRemovesThePlayers() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        _ = try ScoutingSetup.report(t.model)
        t.model.clearCandidates()
        #expect(t.model.scoutingPaste == nil)
        #expect(t.model.candidates(for: nil) == .nothingPasted)
    }

    @Test func clearAlsoTakesAwayARefusal() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        try ScoutingSetup.paste(t, paste: try Captures.u21)
        #expect(t.model.scoutingPasteProblem != nil)
        t.model.clearCandidates()
        #expect(t.model.scoutingPasteProblem == nil)
    }

    @Test func aNewPasteReplacesTheOld() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let renamed = try Captures.u21AtAnotherClub.replacingOccurrences(of: "Brayden Daniel", with: "Kofi Mensah")
        try ScoutingSetup.paste(t, paste: renamed)
        let report = try ScoutingSetup.report(t.model)
        #expect(report.candidates.contains { $0.player.name == "Kofi Mensah" })
        #expect(!report.candidates.contains { $0.player.name == "Brayden Daniel" })
        #expect(report.candidates.count == 6)
    }

    @Test func candidatesAreJudgedOnceUntilSomethingChanges() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let start = t.model.timesCandidatesJudged
        for _ in 0..<5 { _ = t.model.candidates(for: nil) }
        #expect(t.model.timesCandidatesJudged == start + 1)

        try ScoutingSetup.paste(t)
        _ = t.model.candidates(for: nil)
        _ = t.model.candidates(for: nil)
        #expect(t.model.timesCandidatesJudged == start + 2)

        let needs = try ScoutingSetup.needs(t.model)
        let player = try #require(t.model.squad.book.allPlayers.sorted { $0.id.key < $1.id.key }.first { player in
            !needs.going.contains { $0.player == player.id } && !Removal.isOnYouthContract(player)
        })
        t.model.setMark(.toSell, for: player.id)
        _ = t.model.candidates(for: nil)
        _ = t.model.candidates(for: nil)
        #expect(t.model.timesCandidatesJudged == start + 3)

        try t.importFirstTeamWithID()
        _ = t.model.candidates(for: nil)
        _ = t.model.candidates(for: nil)
        #expect(t.model.timesCandidatesJudged == start + 4)
    }

    @Test func candidatesSignedAndImportedDropOut() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let pasted = try ScoutingSetup.report(t.model).candidates.map(\.player.name)
        try t.importU21()
        let report = try ScoutingSetup.report(t.model)
        #expect(report.candidates.isEmpty)
        #expect(report.leftOut == pasted)
        #expect(report.leftOut.count == 6)
        #expect(t.model.scoutingPaste?.players.count == 6)
    }

    @Test func aDeletedTacticFallsBackToThePrimary() throws {
        let t = try ScoutingSetup.ready()
        let primary = try #require(t.model.primaryTactic).id
        let second = t.model.addTactic(named: t.model.unusedTacticName("Wide"))
        try ScoutingSetup.paste(t)
        #expect(t.model.scoutingTacticShown(nil) == primary)
        #expect(t.model.scoutingTacticShown(second) == second)
        guard case .ready = t.model.scoutingNeeds(for: second) else {
            Issue.record("expected needs for the second tactic, got \(t.model.scoutingNeeds(for: second))")
            return
        }
        guard case .ready = t.model.candidates(for: second) else {
            Issue.record("expected candidates for the second tactic, got \(t.model.candidates(for: second))")
            return
        }
        t.model.deleteTactic(second)
        #expect(t.model.scoutingTacticShown(second) == primary)
        #expect(t.model.candidates(for: second) == t.model.candidates(for: nil))
        #expect(t.model.scoutingNeeds(for: second) == t.model.scoutingNeeds(for: nil))
    }

    @Test func anotherTacticsNeedsAreTheEnginesForIt() throws {
        let t = try ScoutingSetup.ready()
        let second = t.model.addTactic(named: t.model.unusedTacticName("Wide"))
        let needs = try ScoutingSetup.needs(t.model, second)
        let primaryNeeds = try ScoutingSetup.needs(t.model)
        let stored = try #require(t.model.tactics.first { $0.id == second })
        let expected = try Scouting.needs(tactic: stored.tactic, players: t.model.squad.book.allPlayers,
                                          ownClub: t.model.ownClub, going: primaryNeeds.going,
                                          retraining: t.model.retrainingForPlan, catalog: t.model.catalog,
                                          profile: t.model.profile, parameters: t.model.planParameters)
        #expect(needs == expected)
    }

    @Test func aTacticTheEngineRefusesGivesItsSentences() throws {
        let t = try ScoutingSetup.ready()
        // The in-possession striker taken out, so the engine refuses it.
        let id = t.model.addTactic(named: t.model.unusedTacticName("Broken"))
        var stored = try #require(t.model.tactics.first { $0.id == id })
        var draft = TacticDraft(stored.tactic)
        draft.toggle(.ST_C, in: .inPossession, catalog: t.model.catalog)
        stored.tactic = draft.tactic
        t.model.update(stored)
        let problems = t.model.problems(of: stored.tactic)
        #expect(!problems.isEmpty)
        #expect(t.model.scoutingNeeds(for: id) == .failed(problems))
        try ScoutingSetup.paste(t)
        #expect(t.model.candidates(for: id) == .failed(problems))
    }

    @Test func aPasteDoesNotPlan() throws {
        let t = try ScoutingSetup.ready()
        let planned = t.model.timesPlanned, advised = t.model.timesAdvised
        try ScoutingSetup.paste(t)
        t.model.clearCandidates()
        #expect(t.model.timesPlanned == planned)
        #expect(t.model.timesAdvised == advised)
    }

    @Test func savedStateFromBeforeScoutingOpensWithNoNotice() throws {
        let t = try ScoutingSetup.ready()
        let reopened = t.reopened()
        #expect(reopened.notices.isEmpty)
        #expect(reopened.candidates(for: nil) == .nothingPasted)
        #expect(reopened.scoutingPaste == nil)
        guard case .ready = reopened.scoutingNeeds(for: nil) else {
            Issue.record("expected needs, got \(reopened.scoutingNeeds(for: nil))")
            return
        }
    }

    @Test func aPasteIsNotKeptAcrossAReopening() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        #expect(t.model.scoutingPaste != nil)
        #expect(t.reopened().scoutingPaste == nil)
    }

    // MARK: The sample

    @Test func theSampleCandidatesAnswerANeedTodayAndOneHasACaution() throws {
        let model = try SampleData.modelWithCandidates(repositoryRoot: Captures.repositoryRoot)
        defer { try? FileManager.default.removeItem(at: model.store.directory) }
        let report = try ScoutingSetup.report(model)
        // One of the sample's own U21s is pasted as he is, so the row saying who was left out shows.
        #expect(report.leftOut == [SampleData.candidateAlreadyHeldName])
        #expect(report.candidates.count == (model.scoutingPaste?.players.count ?? 0) - 1)
        // The two starters are one position group on First XI, the older first: he rates higher today.
        let first = report.groups(for: .firstEleven).map { $0.candidates.map(\.candidate.player.name) }
        #expect(first.contains([SampleData.candidateOlderStarterName, SampleData.candidateWhoStartsName]))
        let starter = try #require(report.candidates.first { $0.player.name == SampleData.candidateWhoStartsName })
        #expect(starter.isOn(.firstEleven) && !starter.isOn(.secondEleven) && !starter.isOn(.futureStarter))
        // The sample has someone on First XI, Second XI and Others, at a position with a need and at one without,
        // and nobody on Future Starter, so a picture shows a tab with nobody.
        #expect(CandidateList.allCases.map(report.count(on:)) == [3, 1, 0, 2])
        let needs = report.groups(for: .firstEleven).map(\.needsBetterPlayer)
        #expect(needs.contains(true) && needs.contains(false))
        // Every pasted player is on a tab.
        #expect(Set(CandidateList.allCases.flatMap { report.groups(for: $0) }.flatMap(\.candidates).map(\.id))
                == Set(report.candidates.map(\.id)))
        let cautioned = try #require(report.candidates.first { $0.player.name == SampleData.candidateWithCautionsName })
        #expect(!cautioned.cautions.isEmpty)
        for candidate in report.candidates {
            #expect(AdvisorText.club(of: candidate.player) != SampleData.clubName)
        }
    }

    @Test func theSampleRefusalKeepsTheCandidates() throws {
        let model = try SampleData.modelWithRefusedCandidates(repositoryRoot: Captures.repositoryRoot)
        defer { try? FileManager.default.removeItem(at: model.store.directory) }
        #expect(model.scoutingPasteProblem == AdvisorText.everyPastedPlayerIsYours)
        #expect(try ScoutingSetup.report(model).candidates.isEmpty == false)
    }
}
