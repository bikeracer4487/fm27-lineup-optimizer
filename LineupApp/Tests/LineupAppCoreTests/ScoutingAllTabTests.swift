import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The All tab: every pasted player in one list in the engine's order, the figure beside each name, and the switch
/// that hides the players who would make neither eleven.
@MainActor @Suite struct ScoutingAllTabTests {
    /// The model holding the owner's captured search of 109 players.
    private func withTheSearch() throws -> TestModel {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t, paste: Captures.scoutingSearch, grids: Captures.scoutingSearchGrids)
        return t
    }

    private func sheet(_ t: TestModel, _ order: CandidateOrder, hiding: Bool = false) throws -> AllCandidatesSheet {
        try #require(t.model.allCandidatesSheet(try ScoutingSetup.report(t.model), order: order, hidingOutsiders: hiding))
    }

    @Test func theListHoldsEveryoneOnceInTheEnginesOrderUnderEachOrder() throws {
        let t = try withTheSearch()
        let report = try ScoutingSetup.report(t.model)
        var orders: [[PlayerID]] = []
        for order in CandidateOrder.allCases {
            let sheet = try sheet(t, order)
            let listed = report.everyone(orderedBy: order, hidingOutsiders: false)
            #expect(sheet.rows.map(\.id) == listed.map(\.id), "\(order)")
            #expect(sheet.rows.count == 109 && Set(sheet.rows.map(\.id)).count == 109)
            #expect(sheet.outsidersLine == nil && sheet.emptyLine == nil)
            #expect(sheet.readLine == AdvisorText.playersRead(109))
            // A list to read down: a closed row is brief, and every row with more than a line opens to the rest.
            #expect(sheet.isBrief)
            #expect(sheet.rows.contains { $0.opens(isBrief: sheet.isBrief) && $0.linesShown(isBrief: true, isOpen: false).today.count == 1 })
            orders.append(sheet.rows.map(\.id))
        }
        #expect(orders[0] != orders[1], "the two orders differ on the captured search")
    }

    @Test func aRowShowsTheSlotItIsOrderedAtWithTheFigureBesideTheName() throws {
        let t = try withTheSearch()
        let report = try ScoutingSetup.report(t.model)
        let points = try sheet(t, .leaguePoints)
        var measured = 0
        for (row, listed) in zip(points.rows, report.everyone(orderedBy: .leaguePoints, hidingOutsiders: false)) {
            let best = listed.candidate.bestLeaguePoints
            #expect(row.figureText == AdvisorText.leaguePointsFigure(best?.points))
            if let best {
                // Shown at the slot of his greatest figure, whose sentence is among his lines for today.
                #expect(listed.slot?.slot == best.slot.slot)
                #expect(row.todayLines == AdvisorText.todayLines(best.slot, of: listed.candidate))
                #expect(row.todayLines.contains(AdvisorText.resultsLine(try #require(best.slot.results))))
                #expect(!row.otherSlots.contains { $0.slot == best.slot.slot })
                measured += 1
            }
            #expect(row.laterLines == AdvisorText.laterLines(listed.candidate, at: listed.slot))
        }
        #expect(measured > 0 && measured < points.rows.count, "the search has players with a figure and without")
        // The figures fall down the list among those who have one.
        let figures = report.everyone(orderedBy: .leaguePoints, hidingOutsiders: false).compactMap { $0.candidate.bestLeaguePoints?.points }
        #expect(figures == figures.sorted(by: >))

        let reach = try sheet(t, .reach)
        for (row, listed) in zip(reach.rows, report.everyone(orderedBy: .reach, hidingOutsiders: false)) {
            #expect(row.figureText == AdvisorText.reachFigure(listed.candidate))
        }
        let abilities = report.everyone(orderedBy: .reach, hidingOutsiders: false).map(\.candidate.reachAbility)
        #expect(abilities == abilities.sorted(by: >))
        #expect(reach.rows.contains { $0.figureText?.hasPrefix("could reach about ") == true })
        #expect(reach.rows.contains { $0.figureText?.hasPrefix("ability ") == true })
    }

    @Test func noRowOfTheFourTabsCarriesAFigure() throws {
        let t = try withTheSearch()
        let sheets = try #require(ScoutingSheets(model: t.model, try ScoutingSetup.report(t.model)))
        #expect(sheets.everyRow.allSatisfy { $0.figureText == nil })
    }

    @Test func theSwitchHidesThoseWhoMakeNeitherElevenAndSaysHowMany() throws {
        // The sample: two of the six judged players are cover or below it and too old or too limited to grow in.
        let model = try SampleData.modelWithCandidates(repositoryRoot: Captures.repositoryRoot)
        defer { try? FileManager.default.removeItem(at: model.store.directory) }
        let report = try ScoutingSetup.report(model)
        let outsiders = report.outsiderCount
        #expect(outsiders > 0 && outsiders < report.candidates.count)
        for order in CandidateOrder.allCases {
            let everyone = try #require(model.allCandidatesSheet(report, order: order, hidingOutsiders: false))
            let kept = try #require(model.allCandidatesSheet(report, order: order, hidingOutsiders: true))
            #expect(everyone.rows.count == report.candidates.count && everyone.outsidersLine == nil)
            #expect(kept.rows.count == report.candidates.count - outsiders)
            #expect(kept.outsidersLine == AdvisorText.outsidersHidden(outsiders))
            #expect(kept.rows.map(\.id) == everyone.rows.map(\.id).filter { id in kept.rows.contains { $0.id == id } })
            #expect(kept.emptyLine == nil)
            // What is read, left out and hidden by the owner is the same either way.
            #expect(kept.readLine == everyone.readLine && kept.leftOutLine == everyone.leftOutLine && kept.hidden == everyone.hidden)
        }
    }

    @Test func aRowTheSwitchHidesNeverReadsAsASecondElevenPlayer() throws {
        let model = try SampleData.modelWithCandidates(repositoryRoot: Captures.repositoryRoot)
        defer { try? FileManager.default.removeItem(at: model.store.directory) }
        let report = try ScoutingSetup.report(model)
        let sheet = try #require(model.allCandidatesSheet(report, order: .leaguePoints, hidingOutsiders: false))
        var seen = 0
        for listed in report.everyone(orderedBy: .leaguePoints, hidingOutsiders: false) where !listed.candidate.makesAnEleven {
            let row = try #require(sheet.rows.first { $0.id == listed.id })
            let slot = try #require(listed.slot)
            #expect(row.todayLines == AdvisorText.todayLines(slot, of: listed.candidate))
            if slot.level == .wouldMakeSecond {
                // His first line, all a closed row shows, says why he is not on Second XI.
                #expect(row.todayLines.first?.hasSuffix(AdvisorText.notOnSecondEleven(slot)) == true, "\(row.name)")
                seen += 1
            }
        }
        #expect(seen > 0, "the sample has a player who holds an open second-eleven place under the cover share")
    }

    @Test func withEveryoneHiddenByTheSwitchTheTabSaysSo() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let report = try ScoutingSetup.report(t.model)
        // Only the players who make neither eleven are judged.
        let outside = report.candidates.filter { !$0.makesAnEleven }.map(\.player)
        try #require(!outside.isEmpty)
        let paste = try #require(t.model.scoutingPaste)
        t.model.hold(ScoutingPaste(players: outside, money: paste.money))
        let only = try ScoutingSetup.report(t.model)
        let shown = try #require(t.model.allCandidatesSheet(only, order: .leaguePoints, hidingOutsiders: false))
        #expect(shown.rows.count == outside.count && shown.emptyLine == nil)
        let hiding = try #require(t.model.allCandidatesSheet(only, order: .leaguePoints, hidingOutsiders: true))
        #expect(hiding.rows.isEmpty && hiding.emptyLine == AdvisorText.nobodyMakesAnEleven)
        #expect(hiding.outsidersLine == nil, "the sentence already says everyone is hidden")
        #expect(hiding.evidenceNote == nil && hiding.readLine == AdvisorText.playersRead(outside.count))
    }

    @Test func withNobodyLeftToJudgeTheTabSaysThatWhateverTheSwitch() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        try t.importU21()
        let report = try ScoutingSetup.report(t.model)
        #expect(report.candidates.isEmpty)
        for hiding in [false, true] {
            let sheet = try #require(t.model.allCandidatesSheet(report, order: .reach, hidingOutsiders: hiding))
            #expect(sheet.rows.isEmpty && sheet.emptyLine == AdvisorText.nobodyToJudge && sheet.outsidersLine == nil)
            #expect(sheet.leftOutLine != nil)
        }
        t.model.clearCandidates()
        #expect(t.model.allCandidatesSheet(report, order: .reach, hidingOutsiders: false) == nil)
    }

    @Test func theOwnersHiddenPlayersAreApartOnTheAllTabToo() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        t.input.tick = 0
        t.input.uptime = 1_000
        let first = try #require(try ScoutingSetup.report(t.model).candidates.first)
        t.model.hideCandidate(first.id, for: nil)
        let sheet = try sheet(t, .leaguePoints)
        #expect(sheet.hidden.map(\.id) == [first.id] && sheet.hiddenLine == "1 hidden player")
        #expect(!sheet.rows.contains { $0.id == first.id } && sheet.rows.count == 5)
    }

    @Test func theOrderAndTheSwitchStartAtLeaguePointsAndEveryone() {
        let navigation = Navigation()
        #expect(navigation.scoutingOrder == .leaguePoints && !navigation.scoutingHidesOutsiders)
        #expect(ScoutingPresentation.orderChoices.map(\.order) == [.leaguePoints, .reach])
        #expect(ScoutingPresentation.orderChoices.map(\.title) == ["League points", "Reach"])
        #expect(ScoutingPresentation.orderLabel == "Order by")
        #expect(ScoutingPresentation.hideOutsidersLabel == "Hide players who would make neither eleven")
    }
}
