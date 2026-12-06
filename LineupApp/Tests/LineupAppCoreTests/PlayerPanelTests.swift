import Foundation
import Testing
@testable import LineupEngine
@testable import LineupAppCore

/// The panel beside the squad table: one player's advice, taken from the rows each screen builds, so it says what
/// those screens say.
@MainActor @Suite struct PlayerPanelTests {
    private func sample(_ make: @MainActor (URL) throws -> AppModel = SampleData.model) throws -> AppModel {
        try make(Captures.repositoryRoot)
    }

    private func id(_ name: String, in model: AppModel) throws -> PlayerID {
        try #require(model.players.first { $0.name == name }).id
    }

    private func report(_ model: AppModel) throws -> AdvisorsReport {
        try #require(AdvicePresentation.report(model.adviceState))
    }

    private func panel(_ model: AppModel, _ player: PlayerID) throws -> PlayerPanel {
        try #require(model.playerPanel(for: player))
    }

    private func blocks(_ panel: PlayerPanel, _ kind: PanelSectionKind) -> [PanelBlock] {
        panel.sections.first { $0.kind == kind }?.blocks ?? []
    }

    @Test func nilForAPlayerNotHeld() throws {
        let model = try sample()
        #expect(model.playerPanel(for: PlayerID(key: "nobody")) == nil)
    }

    @Test func theHeadIsHisSquadRow() throws {
        let model = try sample()
        for row in model.squadRows(in: nil, matching: "") {
            let head = try panel(model, row.id).head
            #expect(head.name == row.name)
            #expect(head.detailLine == "\(row.age) · \(row.squadName) · \(row.positions)")
            #expect(head.abilityText == String(row.currentAbility) && head.potentialText == String(row.potentialAbility))
            #expect(head.conditionText == row.conditionText && head.sharpnessText == row.sharpnessText)
            #expect(head.jadednessText == row.jadednessText && head.stamps == row.stamps)
        }
    }

    @Test func developmentComesFirstAndTheSectionsKeepTheirOrder() throws {
        let model = try sample()
        let order = PanelSectionKind.allCases
        for player in model.players {
            let kinds = try panel(model, player.id).sections.map(\.kind)
            #expect(kinds.first == .development)
            #expect(kinds == kinds.sorted { order.firstIndex(of: $0)! < order.firstIndex(of: $1)! })
            #expect(Set(kinds).count == kinds.count)
        }
    }

    @Test func aYoungPlayerShowsHisReach() throws {
        let model = try sample(SampleData.modelWithYoungPlayers)
        let sheet = model.removalSheet(try report(model))
        let young = try #require(sheet.young.first { $0.id == (try? id(SampleData.youngToDevelopName, in: model)) })
        let development = blocks(try panel(model, young.id), .development)
        #expect(development.count == 2)
        #expect(development[1].title == (young.actionText == young.stamp.text ? nil : young.actionText))
        #expect(development[1].stamp == young.stamp && development[1].lines == young.lines)
        #expect(development[1].link?.tab == .removal)
        let older = try #require(model.players.first { $0.age >= 24 })
        #expect(blocks(try panel(model, older.id), .development).count == 1)
    }

    @Test func theRecordLineIsTheEnginesSentence() throws {
        let model = try sample(SampleData.modelWithContracts)
        let growing = try id(SampleData.contractsGrowingName, in: model)
        let first = try #require(blocks(try panel(model, growing), .development).first)
        #expect(first.lines.count == 1)
        #expect(first.lines[0].hasPrefix("His ability has risen 4 since "))
        #expect(first.note == nil)
    }

    @Test func aStalledPlayerShowsTheStallLine() throws {
        let model = try sample(SampleData.modelWithContracts)
        let stalled = try id(SampleData.contractsStalledName, in: model)
        guard case .stalled(let stall)? = model.growthContext.trends[stalled] else {
            Issue.record("the sample's stalled player is not stalled"); return
        }
        // He is 21, so Player Removal's young block carries the stall line, and it is not repeated above it.
        let development = blocks(try panel(model, stalled), .development)
        #expect(development.count == 1 && development[0].link?.tab == .removal)
        #expect(development[0].lines.joined().contains(AdvisorText.stallLine(stall)))
    }

    @Test func aPlayerWithOneReadingIsTooShortToSay() throws {
        let model = try sample()
        let player = try #require(model.players.first)
        let first = try #require(blocks(try panel(model, player.id), .development).first)
        #expect(first.lines.first?.hasSuffix("too short to say whether he is still improving.") == true
                || first.lines.first?.hasPrefix("He is at his potential ability") == true)
    }

    @Test func sellingShowsHisRemovalRow() throws {
        let model = try sample()
        let sheet = model.removalSheet(try report(model))
        #expect(!sheet.rows.isEmpty)
        for row in sheet.rows {
            let block = try #require(blocks(try panel(model, row.id), .selling).first)
            #expect(block.title == (row.actionText == row.stamp.text ? nil : row.actionText) && block.stamp == row.stamp)
            #expect(block.lines.contains(row.whyText) && block.lines.contains(row.costsText))
            #expect(row.reasons.allSatisfy { block.lines.contains($0.spokenText) })
            #expect(block.note == row.noteText)
            #expect(block.link?.tab == .removal && block.link?.opensRemovalRow == true)
        }
    }

    @Test func aLoaneeShowsHisLoanReview() throws {
        let model = try sample(SampleData.modelWithLoanee)
        let loanee = try id(SampleData.loaneeName, in: model)
        let review = try #require(model.removalSheet(try report(model)).loans.first { $0.id == loanee })
        let block = try #require(blocks(try panel(model, loanee), .selling).first)
        #expect(block.stamp == review.stamp)
        #expect(review.reasons.allSatisfy { block.lines.contains($0.spokenText) })
    }

    @Test func loansShowHisRowOrHisReason() throws {
        let model = try sample(SampleData.modelWithYoungPlayers)
        let report = try report(model)
        let sheet = model.loansSheet(report)
        for section in sheet.sections {
            for row in section.rows {
                guard let player = row.player else { continue }
                let block = blocks(try panel(model, player), .selling).first { $0.link?.tab == .loans }
                #expect(block?.title == section.heading && block?.lines == row.lines)
            }
        }
        for skipped in report.removal.loanOut.notConsidered {
            let block = blocks(try panel(model, skipped.player), .selling).first { $0.link?.tab == .loans }
            #expect(block?.title == LoansPresentation.notConsideredHeading)
            #expect(block?.lines == [NotConsideredGroup(skipped.reason).label])
        }
    }

    @Test func aMarkedPlayerShowsHisOffers() throws {
        let model = try sample(SampleData.modelWithOffers)
        let seller = try id(SampleData.offerSellerName, in: model)
        let offers = model.offersSheet(clubs: [:])
        let block = try #require((offers.toSell + offers.toLoanOut).first { $0.id == seller })
        let shown = try #require(blocks(try panel(model, seller), .selling).first { $0.link?.tab == .offers })
        #expect(shown.lines == (block.needsValue.map { [$0] } ?? block.general?.lines ?? []) + block.deals.map(\.heading))
    }

    @Test func contractsShowHisRow() throws {
        let model = try sample(SampleData.modelWithContracts)
        guard case .ready(let sheet) = model.contractsSheet else { Issue.record("contracts not ready"); return }
        for row in sheet.rows {
            let block = try #require(blocks(try panel(model, row.id), .contract).first)
            #expect(block.title == nil && block.lines.first == row.standingLine && row.verdictLines.allSatisfy(block.lines.contains))
            #expect(block.link?.tab == .contracts)
        }
        let dismissed = try id(SampleData.contractsDismissedName, in: model)
        #expect(blocks(try panel(model, dismissed), .contract).first?.title == ContractsPresentation.notRenewingHeading)
    }

    @Test func aPlayerNotUpForAContractHasNoContractSection() throws {
        let model = try sample(SampleData.modelWithContracts)
        guard case .ready(let sheet) = model.contractsSheet else { Issue.record("contracts not ready"); return }
        let listed = Set((sheet.rows + sheet.notRecommended + sheet.dismissed).map(\.id))
        let other = try #require(model.players.first { !listed.contains($0.id) })
        #expect(blocks(try panel(model, other.id), .contract).isEmpty)
    }

    @Test func aRetrainingUnderWayShowsItsProgress() throws {
        let model = try sample(SampleData.modelWithRetrainingUnderWay)
        var checked = 0
        defer { #expect(checked > 0) }
        for part in model.trainingParts {
            guard case .underWay(let rows) = part else { continue }
            // A departed player keeps his row on the Training screen but has no panel: he is in no squad held.
            for row in rows where model.players.contains(where: { $0.id == row.choice.player }) {
                let block = try #require(blocks(try panel(model, row.choice.player), .training).first)
                #expect(block.title == part.heading && block.lines.contains(row.acceptedText))
                #expect(block.link?.tab == .retraining)
                checked += 1
            }
        }
    }

    @Test func everyPlayerTableShowsHisFigures() throws {
        let model = try sample()
        for part in model.trainingParts {
            guard case .everyPlayer(let table) = part else { continue }
            for row in table.groups.flatMap(\.rows) {
                let block = try #require(blocks(try panel(model, row.id), .training).first { $0.title == part.heading })
                #expect(block.lines.count == row.cells.compactMap { $0 }.count)
            }
        }
    }

    @Test func individualTrainingShowsHisSettings() throws {
        let model = try sample()
        guard case .ready(let report) = model.individualTraining else { Issue.record("not ready"); return }
        let list = IndividualTrainingPresentation.list(report, set: model.training.individualSet)
        for row in list.groups.flatMap(\.rows) {
            let block = try #require(blocks(try panel(model, row.id), .training).first { $0.link?.tab == .individual })
            #expect(block.lines.contains("\(IndividualTrainingPresentation.focusLabel) \(row.focus)"))
            #expect(block.lines.contains("\(IndividualTrainingPresentation.ipLabel) \(row.ipRole)"))
        }
    }

    @Test func mentoringShowsHisGroup() throws {
        let model = try sample(SampleData.modelWithMentoringGroup)
        let sheet = model.mentoringSheet(for: .firstTeam)
        let card = try #require(sheet.yours.first)
        for member in card.members {
            let section = blocks(try panel(model, member.id), .mentoring)
            #expect(section.contains { $0.title == card.titleText })
            #expect(section.allSatisfy { $0.link?.tab == .mentoring && $0.link?.squad == .firstTeam })
        }
    }

    @Test func matchDayShowsHisPlaceInTheElevens() throws {
        let model = try sample()
        guard case .ready(let elevens, let depth) = model.elevens(for: nil) else { Issue.record("not ready"); return }
        let primary = try #require(model.primaryTactic).tactic.name
        for (eleven, title) in [(Eleven.first, ElevensView.first.title), (.second, ElevensView.second.title)] {
            for row in model.elevenSheet(eleven, report: elevens, depth: depth).rows {
                guard let player = row.player else { continue }
                let shown = try panel(model, player)
                #expect(shown.sections.first { $0.kind == .matchDay }?.heading == "Match day · \(primary)")
                let block = blocks(shown, .matchDay).first { $0.title == title }
                #expect(block?.lines.first == row.placeLine)
                #expect(block?.link?.tab == .elevens && block?.link?.eleven == (eleven == .first ? .first : .second))
            }
        }
    }

    @Test func depthNamesHisFirstSlot() throws {
        let model = try sample()
        guard case .ready(_, let depth) = model.elevens(for: nil) else { Issue.record("not ready"); return }
        let slot = try #require(depth.slots.first)
        let option = try #require(model.depthDetail(for: slot.slot, in: depth)?.options.first)
        let block = blocks(try panel(model, option.player), .matchDay).first { $0.link?.tab == .depth }
        #expect(block?.link?.slot != nil)
        #expect(block?.lines.isEmpty == false)
    }

    @Test func restShowsHisBlock() throws {
        let model = try sample(SampleData.modelWithJadedPlayers)
        let rows = model.restRows(try report(model))
        #expect(!rows.isEmpty)
        for row in rows {
            let block = try #require(blocks(try panel(model, row.id), .matchDay).first { $0.link?.tab == .rest })
            #expect(block.stamp == row.stamp && block.lines.contains(row.jadednessText))
        }
    }

    @Test func theHolidayLineIsHis() throws {
        let model = try sample(SampleData.modelWithAHoliday)
        let note = try #require(model.holidayNote)
        #expect(note.lines.sorted() == model.holidayLines.values.sorted())
        for (player, line) in model.holidayLines {
            #expect(blocks(try panel(model, player), .matchDay).contains { $0.lines == [line] })
        }
    }

    @Test func withNoTacticTheAdviceSaysWhyOnce() throws {
        let model = try sample(SampleData.modelWithTacticProblem)
        let message = try #require(AdvicePresentation.notReady(model.adviceState)).message
        let player = try #require(model.players.first)
        let shown = try panel(model, player.id)
        #expect(shown.sections.first?.kind == .development)
        #expect(blocks(shown, .selling).first?.lines.first == message)
        #expect(!shown.sections.contains { [.contract, .training, .matchDay].contains($0.kind) })
    }

    @Test func aTitleNeverRepeatsItsStamp() throws {
        for model in [try sample(), try sample(SampleData.modelWithYoungPlayers)] {
            for player in model.players {
                for block in try panel(model, player.id).sections.flatMap(\.blocks) where block.stamp != nil {
                    #expect(block.title != block.stamp?.text, "\(player.name): \(block.title ?? "")")
                }
            }
        }
    }

    @Test func theFactsLineLeavesOutTheAbilitiesTheHeadShows() throws {
        let model = try sample()
        let report = try report(model)
        let row = try #require(model.removalSheet(report).rows.first { $0.facts?.salaryText != nil })
        let facts = try #require(row.facts)
        #expect(try panel(model, row.id).head.factsLine == facts.moneyLine)
        #expect(facts.moneyLine?.contains("CA ") == false)
        #expect(facts.line.hasSuffix(try #require(facts.moneyLine)))
    }

    @Test func theAdvicesSentenceLinksToWhereItIsPutRight() throws {
        let model = try sample(SampleData.modelWithTacticProblem)
        let player = try #require(model.players.first)
        #expect(blocks(try panel(model, player.id), .selling).first?.link?.tab == .tactics)
    }

    @Test func depthRanksAmongTheOptionsAsTheScreenDoes() throws {
        let model = try sample(SampleData.modelWithContracts)
        guard case .ready(_, let depth) = model.elevens(for: nil) else { Issue.record("not ready"); return }
        let details = depth.slots.compactMap { model.depthDetail(for: $0.slot, in: depth) }
        let withLoans = try #require(details.first { !$0.onLoan.isEmpty && !$0.options.isEmpty })
        let loanee = try #require(withLoans.onLoan.first)
        let loaneeLines = blocks(try panel(model, loanee.player), .matchDay).first { $0.link?.tab == .depth }?.lines ?? []
        #expect(loaneeLines.contains { $0.hasPrefix("\(withLoans.title): \(ElevensPresentation.onLoanHeading)") })
        let option = try #require(withLoans.options.first)
        let optionLines = blocks(try panel(model, option.player), .matchDay).first { $0.link?.tab == .depth }?.lines ?? []
        #expect(optionLines.contains { $0.hasPrefix("\(withLoans.title): 1 of \(withLoans.options.count),") })
    }

    @Test func restKeepsBothItsNotes() throws {
        let model = try sample(SampleData.modelWithFallingTrends)
        let rows = model.restRows(try report(model)).filter { $0.trendNoteText != nil }
        #expect(!rows.isEmpty)
        for row in rows {
            let block = try #require(blocks(try panel(model, row.id), .matchDay).first { $0.link?.tab == .rest })
            #expect(block.lines.last == row.trendNoteText)
            #expect(block.note == row.noteText)
        }
    }

    @Test func aStalledYoungPlayersStallLineIsSaidOnce() throws {
        let model = try sample(SampleData.modelWithYoungPlayers)
        let stalled = try id(SampleData.youngStalledName, in: model)
        guard case .stalled(let stall)? = model.growthContext.trends[stalled] else {
            Issue.record("the sample's stalled player is not stalled"); return
        }
        let text = blocks(try panel(model, stalled), .development).flatMap(\.lines).joined(separator: "\n")
        #expect(text.components(separatedBy: AdvisorText.stallLine(stall)).count == 2)
    }
}

