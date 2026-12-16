import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// What the four list tabs show beside their position groups: the hidden players apart, each player's two abilities on
/// his line of details, what a tab says with nobody left to judge, and which groups stay closed across a paste.
@MainActor @Suite struct ScoutingHiddenListTests {
    private func withTheSample() throws -> TestModel {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        t.input.tick = 0
        t.input.uptime = 1_000
        return t
    }

    private func sheets(_ t: TestModel) throws -> ScoutingSheets {
        try #require(ScoutingSheets(model: t.model, try ScoutingSetup.report(t.model)))
    }

    private func hide(_ id: PlayerID, in t: TestModel) {
        t.model.hideCandidate(id, for: nil)
        t.input.uptime += AppModel.scoutingActionInterval + 1
    }

    // MARK: The hidden list

    @Test func theHiddenListNamesEachHiddenPlayerWithHisDetailsOnEveryTab() throws {
        let t = try withTheSample()
        let paste = try #require(t.model.scoutingPaste)
        for sheet in try sheets(t).all { #expect(sheet.hidden.isEmpty && sheet.hiddenLine == nil) }

        // Hidden in the other order than pasted: the list is in paste order.
        let second = paste.players[1], first = paste.players[0]
        hide(second.id, in: t)
        for one in try sheets(t).all {
            #expect(one.hidden.map(\.id) == [second.id])
            #expect(one.hiddenLine == "1 hidden player")
        }
        hide(first.id, in: t)
        let two = try sheets(t)
        for sheet in two.all {
            #expect(sheet.hidden.map(\.id) == [first.id, second.id], "\(sheet.list)")
            #expect(sheet.hidden.map(\.name) == [first.name, second.name])
            #expect(sheet.hiddenLine == "2 hidden players")
            #expect(sheet.hidden.map(\.detailsText) == [first, second].map { ScoutingPresentation.details(of: $0, money: paste.money.byYear) })
            #expect(sheet.readLine == AdvisorText.playersRead(6))                          // still six read
        }
        #expect(!two.rowIDs.contains(first.id) && !two.rowIDs.contains(second.id))
        #expect(two.rowIDs.count == 4)
        #expect(ScoutingPresentation.hiddenLine(1) == "1 hidden player" && ScoutingPresentation.hiddenLine(3) == "3 hidden players")
    }

    @Test func aPasteWithEveryPlayerHiddenSaysNobodyIsLeftToJudgeOnEveryTab() throws {
        let t = try withTheSample()
        let all = try ScoutingSetup.report(t.model).candidates.map(\.id)
        for id in all { hide(id, in: t) }
        guard case .ready(let report) = t.model.candidates(for: nil) else {
            Issue.record("expected candidates, got \(t.model.candidates(for: nil))")
            return
        }
        for sheet in try #require(ScoutingSheets(model: t.model, report)).all {
            #expect(sheet.groups.isEmpty, "\(sheet.list)")
            // Not "is on another tab": nobody is on any.
            #expect(sheet.emptyLine == AdvisorText.nobodyToJudge, "\(sheet.list)")
            #expect(sheet.hidden.count == all.count && sheet.hiddenLine == "6 hidden players")
            #expect(sheet.readLine == AdvisorText.playersRead(6))
            #expect(sheet.evidenceNote == nil)
        }
        #expect(t.model.scoutingPasteProblem == nil)
        // The tabs count nobody.
        #expect(CandidateList.allCases.map { t.model.scoutingTabTitle(ScoutingView($0), for: nil) }
                == ["First XI 0", "Second XI 0", "Future Starter 0", "Others 0"])
    }

    @Test func aTabWithNobodyWhileOthersHavePlayersSaysWhoIsMissingFromIt() throws {
        let t = try withTheSample()
        let report = try ScoutingSetup.report(t.model)
        #expect(report.candidates.count > 1)
        // Every slot a candidate could train for is judged since 16 December 2026, and the sample now fills every tab:
        // all but one are hidden, which leaves at least one tab with nobody (Others takes only who is on no other).
        for candidate in report.candidates.dropFirst() { hide(candidate.id, in: t) }
        let sheets = try sheets(t)
        var empty = 0
        for sheet in sheets.all where sheet.groups.isEmpty {
            #expect(sheet.emptyLine == AdvisorText.nobody(on: sheet.list), "\(sheet.list)")
            empty += 1
        }
        #expect(empty > 0, "one candidate is on no more than three tabs")
        for sheet in sheets.all where !sheet.groups.isEmpty { #expect(sheet.emptyLine == nil) }
    }

    // MARK: The two abilities

    @Test func theDetailsLineCarriesTheTwoAbilitiesAfterThePositions() throws {
        let t = try withTheSample()
        let paste = try #require(t.model.scoutingPaste)
        let rows = try sheets(t).everyRow
        #expect(rows.count >= 6)
        for row in rows {
            let player = try #require(paste.players.first { $0.id == row.id })
            let ability = "CA \(player.currentAbility) · PA \(player.potentialAbility)"
            #expect(row.detailsText.hasPrefix("Age \(player.age) · \(player.positionsText) · \(ability) · "))
            #expect(row.detailsText == ScoutingPresentation.details(of: player, money: paste.money.byYear))
        }
        #expect(ScoutingPresentation.abilityText(current: 78, potential: 82) == "CA 78 · PA 82")
    }

    // MARK: The sample the pictures are drawn from, and what VoiceOver says

    @Test func theHiddenSampleHasTwoPlayersHiddenAndTheOthersShown() throws {
        let model = try SampleData.modelWithHiddenCandidates(repositoryRoot: Captures.repositoryRoot)
        defer { try? FileManager.default.removeItem(at: model.store.directory) }
        let report = try ScoutingSetup.report(model)
        let sheets = try #require(ScoutingSheets(model: model, report))
        for sheet in sheets.all { #expect(sheet.hidden.count == 2 && sheet.hiddenLine == "2 hidden players") }
        #expect(sheets.rowIDs.count == 4)
        #expect(report.leftOut == [SampleData.candidateAlreadyHeldName])                 // still left out as the club's own
        // The two starters, whose group First XI's pictures show, are not among the hidden.
        #expect(!sheets.on(.firstEleven).hidden.contains {
            [SampleData.candidateWhoStartsName, SampleData.candidateOlderStarterName].contains($0.name)
        })
    }

    @Test func voiceOverNamesThePlayerAButtonActsOn() {
        #expect(ScoutingPresentation.hideLabel("Brad Walker") == "Hide Brad Walker")
        #expect(ScoutingPresentation.showAgainLabel("Brad Walker") == "Show Brad Walker again")
        #expect(ScoutingPresentation.hideButton == "Hide" && ScoutingPresentation.showAgainButton == "Show again")
        #expect(ScoutingPresentation.hiddenHeading == "Hidden")
    }

    // MARK: Closed groups across a paste

    @Test func aClosedPositionStaysClosedWhenTheSamePlayersArePastedAgainAndAfterAClear() throws {
        let t = try withTheSample()
        let navigation = Navigation()
        let before = t.model.candidateGroupIDs(on: .firstEleven, for: nil)
        let closed = try #require(before.first)
        navigation.toggleScoutingGroup(closed, on: .firstEleven)
        #expect(navigation.canExpandScoutingGroups(before, on: .firstEleven))
        // Collapse all still has work only while another position is open.
        #expect(navigation.canCollapseScoutingGroups(before, on: .firstEleven) == (before.count > 1))

        // The same players pasted again: the same positions, the closed one still closed.
        try ScoutingSetup.paste(t)
        let after = t.model.candidateGroupIDs(on: .firstEleven, for: nil)
        #expect(after == before)
        #expect(!navigation.isScoutingGroupOpen(closed, on: .firstEleven))
        #expect(after.dropFirst().allSatisfy { navigation.isScoutingGroupOpen($0, on: .firstEleven) })

        // Cleared: no groups, so neither button has anything to do, and what was closed is kept for the next paste.
        t.model.clearCandidates()
        #expect(t.model.candidateGroupIDs(on: .firstEleven, for: nil).isEmpty)
        #expect(!navigation.canExpandScoutingGroups([], on: .firstEleven) && !navigation.canCollapseScoutingGroups([], on: .firstEleven))
        #expect(!navigation.isScoutingGroupOpen(closed, on: .firstEleven))
    }
}
