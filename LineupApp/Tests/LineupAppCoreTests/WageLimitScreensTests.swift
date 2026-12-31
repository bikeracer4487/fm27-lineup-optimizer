import Foundation
import Testing
@testable import LineupEngine
@testable import LineupAppCore

/// The wage limit on the player panel, Contracts and Player Removal
/// (docs/superpowers/specs/2026-12-30-fm27-wage-limit-design.md).
@MainActor @Suite struct WageLimitScreensTests {
    private func limited() throws -> AppModel { try SampleData.modelWithWageLimits(repositoryRoot: Captures.repositoryRoot) }

    private func sheet(_ model: AppModel) throws -> ContractsSheet {
        guard case .ready(let sheet) = model.contractsSheet else {
            throw SampleDataError(description: "no contracts sheet: \(model.contractsSheet)")
        }
        return sheet
    }

    private func id(_ name: String, _ model: AppModel) throws -> PlayerID {
        try #require(model.players.first { $0.name == name }).id
    }

    private func block(_ name: String, _ model: AppModel) throws -> PanelBlock? {
        try #require(model.playerPanel(for: try id(name, model))).sections.first { $0.kind == .contract }?
            .blocks.first { $0.id == "wage-limit" }
    }

    @Test func contractsListsThoseAboveTheirLimitLastTheFurthestFirst() throws {
        let model = try limited()
        let part = try #require(try sheet(model).aboveLimit)
        #expect(part.intro == AdvisorText.aboveLimitIntro)
        #expect(part.rows.map(\.name) == [SampleData.wageLimitDoubleName, SampleData.wageLimitAboveName])
        #expect(part.rows[0].limitLines.count == 1 && part.rows[0].limitLines[0].hasSuffix("2.6 times it."))
        // 31: a second line for the ability expected of him.
        #expect(part.rows[1].limitLines.count == 2 && part.rows[1].limitLines[0].hasSuffix("above it."))
        #expect(part.rows.allSatisfy { $0.markChoices.map(\.mark) == [nil, .toSell, .toLoanOut] && $0.mark == nil })
        #expect(try sheet(model).evidenceNote.last == AdvisorText.wageLimitEvidence(model.planParameters.wageLimitRules.value))
    }

    @Test func aMarkSetThereShowsThereAndOnPlayerRemoval() throws {
        let model = try limited()
        let above = try id(SampleData.wageLimitAboveName, model)
        model.setMark(.toLoanOut, for: above)
        #expect(try sheet(model).aboveLimit?.rows.last?.mark == .toLoanOut)
        model.setMark(.toSell, for: above)
        #expect(try sheet(model).aboveLimit?.rows.last?.mark == .toSell)
        guard case .ready(let advice) = model.adviceState else { Issue.record("no advice"); return }
        #expect(model.removalSheet(advice).rows.first { $0.id == above }?.mark == .toSell)
    }

    @Test func playerRemovalSellsOnlyTheOnePaidTwiceHisLimit() throws {
        let model = try limited()
        guard case .ready(let advice) = model.adviceState else { Issue.record("no advice"); return }
        func his(_ name: String) throws -> RemovalAdvice {
            let id = try id(name, model)
            return try #require(advice.removal.advice.first { $0.player == id })
        }
        let double = try his(SampleData.wageLimitDoubleName)
        #expect(double.action == .sell && double.reasons.contains { $0.text.contains("2.6 times his wage limit") })
        #expect(advice.removal.advisedToLeave.contains(double.player))
        #expect(!(try his(SampleData.wageLimitAboveName)).reasons.contains { $0.text.contains("wage limit") })
    }

    @Test func aListedRowSaysTheLimitAndWhatTheAgentsFigureIsAgainstIt() throws {
        let model = try limited()
        let who = try id(SampleData.contractsFigureName, model)
        func row() throws -> ContractRow { try #require(try sheet(model).rows.first { $0.id == who }) }
        #expect(try row().limitLines.count == 1)
        #expect(try row().limitVerdict?.isCaution == true)
        #expect(try row().limitVerdict?.text == "The agent's figure is 2.5 times his wage limit: sell him rather than pay it.")
        model.setAgentFigure(text: "7000000", for: who)
        #expect(try row().limitVerdict?.isCaution == false && row().limitVerdict?.text.hasSuffix("negotiate.") == true)
        model.setAgentFigure(text: "", for: who)
        #expect(try row().limitVerdict == nil)
    }

    @Test func thePanelTakesAFigureForAPlayerNotInHisLastYear() throws {
        let model = try limited()
        SampleData.edit(model) { player in
            guard player.name == SampleData.wageLimitAboveName else { return }
            player.monthsLeft = 40; player.contractEnds = Day(year: 2031, month: 10, day: 30)
        }
        let who = try id(SampleData.wageLimitAboveName, model)
        let blank = try #require(try block(SampleData.wageLimitAboveName, model))
        #expect(blank.title == "Wage limit" && blank.lines.count == 2)
        #expect(blank.figure?.text == "" && blank.figure?.verdict == nil && blank.figure?.enteredText == nil)
        model.setAgentFigure(text: "20000000", for: who)
        let typed = try #require(try block(SampleData.wageLimitAboveName, model)?.figure)
        #expect(typed.text == "20,000,000" && typed.verdict?.isCaution == true && typed.enteredText != nil)

        // Kept at an import while his contract ends on the same day, and dropped once it does not.
        model.dropSpentContractEntries(imported: .firstTeam)
        #expect(model.contracts.figures[who] != nil)
        SampleData.edit(model) { player in
            if player.name == SampleData.wageLimitAboveName { player.contractEnds = Day(year: 2033, month: 6, day: 30) }
        }
        model.dropSpentContractEntries(imported: .firstTeam)
        #expect(model.contracts.figures[who] == nil)
    }

    @Test func outsideThePremierLeagueThereIsNoLimitAnywhere() throws {
        let model = try limited()
        let double = try id(SampleData.wageLimitDoubleName, model)
        var settings = model.settings
        settings.fmrteLeagueTab = "Sky Bet Championship"
        model.update(settings)
        #expect(try sheet(model).aboveLimit == nil)
        #expect(try sheet(model).rows.allSatisfy { $0.limitLines.isEmpty && $0.limitVerdict == nil })
        #expect(try block(SampleData.wageLimitDoubleName, model) == nil)
        guard case .ready(let advice) = model.adviceState else { Issue.record("no advice"); return }
        #expect(advice.removal.advice.first { $0.player == double }?.reasons.contains { $0.text.contains("wage limit") } == false)
    }

    @Test func withNobodyAboveThePartSaysSo() throws {
        let model = try limited()
        SampleData.edit(model) { $0.wagePerWeek = 100 }
        #expect(try sheet(model).aboveLimit == AboveLimitPart(intro: AdvisorText.nobodyAboveLimit, rows: []))
    }

    @Test func oneStillDevelopingIsListedButNotSoldForHisWage() throws {
        let model = try limited()
        let double = try id(SampleData.wageLimitDoubleName, model)
        SampleData.edit(model) { player in
            guard player.id == double else { return }
            (player.age, player.currentAbility, player.potentialAbility) = (17, 110, 190)
            player.wagePerWeek = 40_000
            player.monthsLeft = 40; player.contractEnds = Day(year: 2031, month: 10, day: 30)
        }
        guard case .ready(let advice) = model.adviceState else { Issue.record("no advice"); return }
        #expect(advice.removal.stillDeveloping.contains(double) && !advice.removal.advisedToLeave.contains(double))
        let row = try #require(try sheet(model).aboveLimit?.rows.first { $0.id == double })
        #expect(row.limitLines.last == AdvisorText.stillDevelopingLine)
        model.setAgentFigure(text: "9000000", for: double)
        let block = try #require(try block(SampleData.wageLimitDoubleName, model))
        #expect(block.lines.last == AdvisorText.stillDevelopingLine)
        #expect(block.figure?.verdict?.isCaution == false && block.figure?.verdict?.text.hasSuffix("still developing: negotiate.") == true)
    }
}
