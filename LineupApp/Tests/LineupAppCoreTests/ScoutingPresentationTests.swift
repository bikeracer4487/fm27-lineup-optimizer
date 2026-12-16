import Foundation
import Testing
@testable import LineupEngine
@testable import LineupAppCore

/// What the Scouting screen's tabs show, from the engine's values for the captured first team and the U21s pasted
/// as another club's players.
@MainActor @Suite struct ScoutingPresentationTests {
    /// The U21s at another club read through the importer, as the model reads a paste.
    private func pasted(_ paste: String? = nil) throws -> ImportResult {
        try Importer.importPlayers(clipboard: try paste ?? Captures.u21AtAnotherClub, fmrteConfig: try Captures.u21Grids,
                                   squad: .firstTeam)
    }

    /// The engine's judgement of `players` against the model's needs for the primary tactic. `optionLineAtTen` judges
    /// them with an outfield player an option only from a position rating of 10 (`withTheOptionLineAtTen`).
    private func judged(_ players: [Player], in model: AppModel, optionLineAtTen: Bool = false) throws -> CandidatesReport {
        let needs = try ScoutingSetup.needs(model)
        let tactic = try #require(model.primaryTactic).tactic
        return try Scouting.candidates(pasted: players, held: model.squad.book.allPlayers, ownClub: model.ownClub,
                                       tactic: tactic, needs: needs, catalog: model.catalog, profile: model.profile,
                                       parameters: optionLineAtTen ? model.planParameters.withTheOptionLineAtTen : model.planParameters)
    }

    /// `report` with the candidate `id` judged at no slot. Every outfield player is judged at every outfield slot since
    /// 16 December 2026, so only a tactic with no slot for him leaves him there; built by hand for the screen's sake.
    private func withNoSlot(_ report: CandidatesReport, _ id: PlayerID) -> CandidatesReport {
        CandidatesReport(
            candidates: report.candidates.map { c in
                c.id != id ? c : Candidate(player: c.player, slots: [], listedAt: [:], outlook: nil, isAgeNamed: c.isAgeNamed,
                                           cautions: c.cautions, basis: c.basis)
            },
            leftOut: report.leftOut, hidden: report.hidden, basis: report.basis, betterPlayerSlots: report.betterPlayerSlots,
            moreDepthSlots: report.moreDepthSlots, tacticSlots: report.tacticSlots)
    }

    /// One row for each candidate: his row on the first tab he is on.
    private func rows(_ sheets: ScoutingSheets) -> [ScoutingCandidateRow] { sheets.rows }

    // MARK: Needs

    @Test func aNeedRowHoldsTheEnginesLines() throws {
        let t = try ScoutingSetup.ready()
        let needs = try ScoutingSetup.needs(t.model)
        let parameters = t.model.planParameters
        let sheet = ScoutingPresentation.needsSheet(needs, parameters: parameters)
        #expect(!needs.betterPlayers.isEmpty)
        #expect(!needs.moreDepth.isEmpty)
        #expect(sheet.betterPlayers.map(\.slot) == needs.betterPlayers.map(\.slot))
        for (row, need) in zip(sheet.betterPlayers, needs.betterPlayers) {
            #expect(row.lines == AdvisorText.betterPlayerLines(need))
            #expect(row.slotText == need.slot.displayName)
            #expect(row.isEased == (need.easedBy != nil))
        }
        #expect(sheet.moreDepth.map(\.slot) == needs.moreDepth.map(\.depth.slot))
        for (row, need) in zip(sheet.moreDepth, needs.moreDepth) {
            #expect(row.lines == AdvisorText.depthNeedLines(need, parameters: parameters))
            #expect(row.slotText == need.depth.slot.displayName)
            #expect(!row.isEased)
        }
        #expect(sheet.fine == needs.fine)
        let leftBack = try #require((sheet.betterPlayers + sheet.moreDepth).first { $0.slot == .D_L })
        #expect(leftBack.slotText == "D L")
        #expect(t.model.needsSheet(needs) == sheet)
    }

    @Test func aSlotWithBothNeedsHasARowInEachList() throws {
        let t = try ScoutingSetup.ready()
        let needs = try ScoutingSetup.needs(t.model)
        let sheet = ScoutingPresentation.needsSheet(needs, parameters: t.model.planParameters)
        let both = Set(needs.betterPlayers.map(\.slot)).intersection(needs.moreDepth.map(\.depth.slot))
        #expect(!both.isEmpty)
        for slot in both {
            #expect(sheet.betterPlayers.filter { $0.slot == slot }.count == 1)
            #expect(sheet.moreDepth.filter { $0.slot == slot }.count == 1)
        }
        #expect(Set(sheet.fine).isDisjoint(with: both))
    }

    @Test func theGoingLineAndTheEvidenceNoteAreTheEngines() throws {
        let t = try ScoutingSetup.ready()
        let needs = try ScoutingSetup.needs(t.model)
        let sheet = ScoutingPresentation.needsSheet(needs, parameters: t.model.planParameters)
        #expect(sheet.goingLine != nil)
        #expect(sheet.goingLine == AdvisorText.countedAsGoing(needs.going))
        #expect(sheet.evidenceNote == AdvisorText.note(for: needs.basis))
        #expect(sheet.evidenceNote != nil, "the weak line is the tool's own estimate")
    }

    // MARK: Candidates

    @Test func aCandidateRowShowsTheSlotHeIsListedUnderAndListsTheOthers() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let report = try ScoutingSetup.report(t.model)
        let money = try #require(t.model.scoutingPaste).money
        let sheets = ScoutingSheets(report, pasted: 6, money: money)
        // One whose row leaves out a slot he can neither play nor make an eleven at.
        let candidate = try #require(report.candidates.first { c in
            guard let listed = CandidateList.allCases.lazy.compactMap({ c.slot(on: $0) }).first else { return false }
            let shown = c.otherSlotsShown(besides: listed.slot)
            return !shown.isEmpty && shown.count < c.slots.count - 1
        })
        let order = try #require(t.model.primaryTactic).tactic.assignments(catalog: t.model.catalog).map(\.slot)
        var seen = 0
        for list in CandidateList.allCases where candidate.isOn(list) {
            let row = try #require(sheets.on(list).groups.flatMap(\.rows).first { $0.id == candidate.id })
            let listed = try #require(candidate.slot(on: list))
            #expect(row.name == candidate.player.name)
            #expect(row.age == candidate.player.age)
            #expect(row.positions == candidate.player.positionsText)
            #expect(row.wage == Display.wage(perWeek: candidate.player.wagePerWeek, money))
            #expect(row.isInjured == candidate.player.isInjured)
            #expect(row.todayLines == AdvisorText.todayLines(listed, on: list))
            #expect(row.laterLines == AdvisorText.laterLines(candidate, at: listed))
            #expect(row.cautions == candidate.cautions.map(AdvisorText.caution))
            // The engine's choice of his other slots (16 December 2026: every slot he could train for is judged, and
            // the row shows those he can play and any other where he makes an eleven), each with its lines together.
            let others = candidate.otherSlotsShown(besides: listed.slot)
            #expect(row.otherSlots == others.map { ScoutingOtherSlot(slot: $0.slot, lines: AdvisorText.otherSlotLines($0)) })
            #expect(row.otherSlots.count < candidate.slots.count)
            #expect(row.otherSlots.allSatisfy { !$0.lines.isEmpty })
            // The tactic's order.
            let indices = others.map { order.firstIndex(of: $0.slot) ?? -1 }
            #expect(indices == indices.sorted())
            seen += 1
        }
        #expect(seen > 0)
        // He has a row on the tabs he is on and on no other.
        for list in CandidateList.allCases where !candidate.isOn(list) {
            #expect(!sheets.on(list).rowIDs.contains(candidate.id), "\(list)")
        }
    }

    /// The league-points line comes from the engine's today lines and is the row's last (30 November 2026).
    @Test func aCandidateRowHoldsTheLeaguePointsLineAtItsOwnAndOtherSlots() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let report = try ScoutingSetup.report(t.model)
        let money = try #require(t.model.scoutingPaste).money
        let sheet = ScoutingSheets(report, pasted: 6, money: money)
        var seen = 0
        for candidate in report.candidates {
            for list in CandidateList.allCases where candidate.isOn(list) {
                let row = try #require(sheet.on(list).groups.flatMap(\.rows).first { $0.id == candidate.id })
                let listed = candidate.slot(on: list)
                if let results = listed?.results {
                    #expect(row.todayLines.last == AdvisorText.resultsLine(results))
                    seen += 1
                }
                for other in candidate.slots where other.slot != listed?.slot {
                    guard let results = other.results else { continue }
                    let lines = try #require(row.otherSlots.first { $0.slot == other.slot }).lines
                    #expect(lines.contains(AdvisorText.resultsLine(results)))
                }
            }
        }
        #expect(seen > 0)
        // The sample has candidates at a slot the test measured and at one it did not.
        let figures = report.candidates.flatMap(\.slots).compactMap(\.results).map(\.figure)
        #expect(figures.contains(.notMeasured) && figures.contains { $0 != .notMeasured })
    }

    /// In the paste's own currency, and by the year whatever period FMRTE pasted it in (27 November 2026).
    @Test func moneyIsShownInThePastesOwnCurrencyByTheYear() throws {
        let t = try ScoutingSetup.ready()
        #expect(t.model.squad.book.money == .weeklyPounds)
        try ScoutingSetup.paste(t, paste: Captures.inDollars(try Captures.u21AtAnotherClub),
                                grids: try Captures.grids(try Captures.u21Grids, wages: "Monthly"))
        let paste = try #require(t.model.scoutingPaste)
        #expect(paste.money == MoneyStyle(symbol: "$", period: .monthly))
        let report = try ScoutingSetup.report(t.model)
        let sheet = try #require(ScoutingSheets(model: t.model, report))
        let all = rows(sheet)
        #expect(all.count == 6)
        for row in all {
            #expect(row.wage.hasPrefix("$"))
            #expect(row.wage.hasSuffix(" a year"))
            if let price = row.askingPrice { #expect(price.hasPrefix("Asking $")) }
        }
        #expect(all.contains { $0.askingPrice != nil })
    }

    @Test func aRowWithoutAClubOrAPriceShowsNeither() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t, paste: try Captures.u21TeamGrid, grids: try Captures.u21TeamGridGrids)
        let report = try ScoutingSetup.report(t.model)
        let sheet = try #require(ScoutingSheets(model: t.model, report))
        let byID = Dictionary(report.candidates.map { ($0.id, $0.player) }, uniquingKeysWith: { first, _ in first })
        let all = rows(sheet)
        #expect(!all.isEmpty)
        #expect(all.allSatisfy { $0.askingPrice == nil })
        let underContract = all.filter { byID[$0.id]?.contractType != .outOfContract }
        #expect(!underContract.isEmpty)
        #expect(underContract.allSatisfy { $0.club == nil })
    }

    @Test func aFreeAgentAndALoanAreNamed() throws {
        let t = try ScoutingSetup.ready()
        var players = try pasted().players
        // A free agent has no club; the sample's player out of contract is still at one, so his club is taken away.
        let freeIndex = try #require(players.firstIndex { $0.contractType == .outOfContract })
        players[freeIndex].club = nil
        let free = players[freeIndex]
        let loanIndex = try #require(players.firstIndex { $0.contractType != .outOfContract && $0.loanedTo == nil })
        players[loanIndex].loanedTo = "Barnet"
        let loaned = players[loanIndex]
        let report = try judged(players, in: t.model)
        let sheet = ScoutingSheets(report, pasted: players.count, money: .weeklyPounds)
        let freeRow = try #require(rows(sheet).first { $0.id == free.id })
        #expect(freeRow.club == "Free agent")
        let loanRow = try #require(rows(sheet).first { $0.id == loaned.id })
        #expect(loanRow.onLoan == "On loan at Barnet")
        #expect(loanRow.club == "Banbury United")
        let unloaned = try #require(rows(sheet).first { row in players.first { $0.id == row.id }?.loanedTo == nil })
        #expect(unloaned.onLoan == nil)
    }

    @Test func aSheetHoldsTheEnginesGroupsForItsList() throws {
        let t = try ScoutingSetup.ready()
        // Each pasted twice under another name, so a position holds more than one player.
        let renamed = try Captures.u21AtAnotherClub.replacingOccurrences(of: "\"Brayden Daniel\"", with: "\"Kofi Mensah\"")
        var players = try pasted().players + (try pasted(renamed).players)
        // One more slot answered: the first candidate made solid everywhere he can already cover.
        if let index = players.indices.first {
            for (position, value) in players[index].familiarity where value >= 10 { players[index].familiarity[position] = 20 }
        }
        let report = try judged(players, in: t.model)
        let sheets = ScoutingSheets(report, pasted: players.count, money: .weeklyPounds)
        #expect(sheets.all.map(\.list) == CandidateList.allCases)
        var groupsSeen = 0
        for sheet in sheets.all {
            let groups = report.groups(for: sheet.list)
            #expect(sheet.groups.count == groups.count)
            for (row, group) in zip(sheet.groups, groups) {
                #expect(row.id == group.id)
                #expect(row.heading == AdvisorText.heading(group))
                #expect(row.countText == "\(group.candidates.count)")
                #expect(row.rows.map(\.id) == group.candidates.map(\.id), "an open group shows everyone, in the engine's order")
                #expect(row.spokenHeading == "\(row.heading), \(ScoutingPresentation.players(group.candidates.count))")
            }
            #expect(Set(sheet.groups.map(\.id)).count == sheet.groups.count)
            #expect((sheet.emptyLine == nil) == !groups.isEmpty)
            if groups.isEmpty { #expect(sheet.emptyLine == AdvisorText.nobody(on: sheet.list)) }
            #expect(sheet.isBrief == (sheet.list == .others))
            #expect(sheet.groupIDs == groups.map(\.id))
            groupsSeen += groups.count
        }
        #expect(groupsSeen > 1)
        #expect(sheets.rowIDs == Set(report.candidates.map(\.id)), "every pasted player is on a tab")
        #expect(sheets.all.flatMap(\.groups).contains { $0.rows.count > 1 })
    }

    /// A group at a slot with no need is headed by the position alone.
    @Test func aGroupThatAnswersNoNeedIsHeadedByItsPositionAlone() throws {
        // With the first team alone every slot has a need: its one goalkeeper is advised to leave, and the right back
        // who would stand in goal is then cover nowhere. With the U21s held one of them stands in goal.
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.importU21WithRoomToGrow(t)
        let assignments = try #require(t.model.primaryTactic).tactic.assignments(catalog: t.model.catalog)
        // A slot with no need whose positions no other slot shares, so a player made to play it plays nowhere else.
        let assignment = try #require(try ScoutingSetup.needs(t.model).fine.lazy.compactMap { slot in
            assignments.first { $0.slot == slot }
        }.first { mine in
            !assignments.contains { other in
                other.slot != mine.slot && !Set([other.ipPosition, other.oopPosition]).isDisjoint(with: [mine.ipPosition, mine.oopPosition])
            }
        })
        var player = try #require(try pasted().players.first)
        // Not one of the U21s now held: a held player is known again by name, age and potential ability.
        player.name = "Made Up Player"
        player.familiarity = player.familiarity.mapValues { _ in 1 }
        player.familiarity[assignment.ipPosition] = 20
        player.familiarity[assignment.oopPosition] = 20
        player.attributes = player.attributes.mapValues { _ in 20 }
        let report = try judged([player], in: t.model, optionLineAtTen: true)
        // Every slot he could train for is judged (16 December 2026), so at 20 in every attribute he may be listed at
        // another slot than the one made his: the group he is in is the one to read.
        let sheet = ScoutingSheets(report, pasted: 1, money: .weeklyPounds).on(.firstEleven)
        let group = try #require(report.groups(for: .firstEleven).first)
        let listed = try #require(report.candidates.first?.listedAt[.firstEleven])
        #expect(group.slots.contains(listed))
        #expect(!group.needsBetterPlayer && !group.needsMoreDepth)
        #expect(sheet.groups.map(\.heading) == [AdvisorText.heading(group)])
        #expect(sheet.groups.first?.heading.contains("·") == false)
    }

    @Test func namesakesGetARowEach() throws {
        let t = try ScoutingSetup.ready()
        let paste = try Captures.u21AtAnotherClub.replacingOccurrences(of: "\"Caleb Moir\"", with: "\"Brayden Daniel\"")
        try ScoutingSetup.paste(t, paste: paste)
        let report = try ScoutingSetup.report(t.model)
        let sheet = try #require(ScoutingSheets(model: t.model, report))
        let namesakes = rows(sheet).filter { $0.name == "Brayden Daniel" }
        #expect(namesakes.count == 2)
        #expect(Set(namesakes.map(\.id)).count == 2)
    }

    @Test func aPlayerWhoPlaysNoSlotSaysSo() throws {
        let t = try ScoutingSetup.ready()
        let players = try pasted().players
        let report = withNoSlot(try judged(players, in: t.model, optionLineAtTen: true), players[0].id)
        let sheet = ScoutingSheets(report, pasted: players.count, money: .weeklyPounds)
        let row = try #require(rows(sheet).first { $0.id == players[0].id })
        #expect(row.todayLines == [AdvisorText.playsNoSlot])
        #expect(row.laterLines.isEmpty)
        #expect(row.otherSlots.isEmpty)
    }

    @Test func theReadLineCountsThePastedRows() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let report = try ScoutingSetup.report(t.model)
        let paste = try #require(t.model.scoutingPaste)
        let sheets = ScoutingSheets(report, pasted: 6, money: paste.money)
        let basis = try #require(report.basis)
        for sheet in sheets.all {
            #expect(sheet.readLine == AdvisorText.playersRead(6))
            #expect(sheet.leftOutLine == nil)
            // The evidence note for the candidates shown, as the Needs tab has its own; none on a tab with nobody.
            #expect(sheet.evidenceNote == (sheet.groups.isEmpty ? nil : AdvisorText.note(for: basis)), "\(sheet.list)")
        }
        #expect(sheets.all.contains { $0.evidenceNote != nil }, "a reach is this tool's estimate")
        // The model's sheets also set each wage beside what the squad's elevens are paid.
        #expect(try #require(ScoutingSheets(model: t.model, report)).all
                == ScoutingSheets(report, pasted: 6, money: paste.money.byYear,
                                  wages: t.model.candidateWageBasis(for: nil)).all)

        try t.importU21()
        let after = try ScoutingSetup.report(t.model)
        for left in try #require(ScoutingSheets(model: t.model, after)).all {
            #expect(left.readLine == AdvisorText.playersRead(6))
            #expect(left.leftOutLine == AdvisorText.leftOutAlreadyYours(after.leftOut))
            #expect(left.leftOutLine != nil)
            // Nobody is left to judge, and every tab says that, not that its players are on another tab.
            #expect(left.groups.isEmpty && left.emptyLine == AdvisorText.nobodyToJudge)
            #expect(left.evidenceNote == nil, "no candidates, no note")
        }
    }

    @Test func withNothingPastedThereIsNoSheet() throws {
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.paste(t)
        let report = try ScoutingSetup.report(t.model)
        t.model.clearCandidates()
        for list in CandidateList.allCases { #expect(t.model.candidatesSheet(report, list: list) == nil) }
    }

    @Test func aNeedRowAndAFineSlotCarryTheirSlotsLine() throws {
        // The U21s are held so that a slot is fine: with the first team alone every slot has a need.
        let t = try ScoutingSetup.ready()
        try ScoutingSetup.importU21WithRoomToGrow(t)
        let needs = try ScoutingSetup.needs(t.model)
        let sheet = ScoutingPresentation.needsSheet(needs, parameters: t.model.planParameters)
        for row in sheet.betterPlayers + sheet.moreDepth { #expect(row.line == PitchLine(row.slot)) }
        #expect(!sheet.fine.isEmpty)
        #expect(sheet.fineTokens.map(\.slot) == sheet.fine)
        for token in sheet.fineTokens {
            #expect(token.slotText == token.slot.displayName)
            #expect(token.line == PitchLine(token.slot))
        }
        #expect(ScoutingSlotToken(.GK).line == .goalkeeper)
        #expect(ScoutingSlotToken(.D_L).slotText == "D L")
    }

    @Test func aPlayerWhoPlaysNoSlotIsInTheLastGroupOfOthers() throws {
        let t = try ScoutingSetup.ready()
        let players = try pasted().players
        // He can play no slot, so he is on Others, in the group for those with no position.
        let report = withNoSlot(try judged(players, in: t.model, optionLineAtTen: true), players[0].id)
        let sheets = ScoutingSheets(report, pasted: players.count, money: .weeklyPounds)
        let last = try #require(sheets.on(.others).groups.last)
        #expect(last.rows.map(\.id) == [players[0].id])
        #expect(last.heading == "No position in this tactic" && last.countText == "1")
        for list in [CandidateList.firstEleven, .secondEleven, .futureStarter] {
            #expect(!sheets.on(list).rowIDs.contains(players[0].id), "\(list)")
        }
        #expect(ScoutingPresentation.players(1) == "1 player")
        #expect(ScoutingPresentation.players(12) == "12 players")
    }

    @Test func aRowsDetailsLeaveOutWhatThePasteDidNotCarry() throws {
        let t = try ScoutingSetup.ready()
        var players = try pasted().players
        let index = try #require(players.firstIndex { $0.contractType != .outOfContract && $0.askingPrice != nil })
        players[index].loanedTo = "Barnet"
        let report = try judged(players, in: t.model)
        let sheet = ScoutingSheets(report, pasted: players.count, money: .weeklyPounds)
        let full = try #require(rows(sheet).first { $0.id == players[index].id })
        let price = try #require(full.askingPrice)
        let ability = "CA \(players[index].currentAbility) · PA \(players[index].potentialAbility)"
        #expect(full.detailsText == ["Age \(full.age)", full.positions, ability, "Banbury United", "On loan at Barnet", price,
                                     full.wage].joined(separator: " · "))

        try ScoutingSetup.paste(t, paste: try Captures.u21TeamGrid, grids: try Captures.u21TeamGridGrids)
        let bare = try #require(ScoutingSheets(model: t.model, try ScoutingSetup.report(t.model)))
        let plain = try #require(rows(bare).first { $0.club == nil && $0.onLoan == nil })
        let bareAbility = try #require(t.model.scoutingPaste?.players.first { $0.id == plain.id }.map {
            ScoutingPresentation.abilityText(current: $0.currentAbility, potential: $0.potentialAbility)
        })
        #expect(plain.detailsText == "Age \(plain.age) · \(plain.positions) · \(bareAbility) · \(plain.wage)")
    }

    @Test func anInjuredCandidateIsStampedAndNoOtherIs() throws {
        let t = try ScoutingSetup.ready()
        var players = try pasted().players
        for index in players.indices { players[index].isInjured = index == 0 }
        let report = try judged(players, in: t.model)
        let sheet = ScoutingSheets(report, pasted: players.count, money: .weeklyPounds)
        let injured = try #require(rows(sheet).first { $0.id == players[0].id })
        #expect(injured.stamps == [ElevensPresentation.injuredStamp])
        #expect(rows(sheet).filter { $0.id != players[0].id }.allSatisfy { $0.stamps.isEmpty })
    }

    @Test func aRowOpensOnlyWhenThereIsMoreToShow() throws {
        let t = try ScoutingSetup.ready()
        let players = try pasted().players
        let report = withNoSlot(try judged(players, in: t.model, optionLineAtTen: true), players[0].id)
        let sheet = ScoutingSheets(report, pasted: players.count, money: .weeklyPounds)
        // He plays no slot: one line today and a caution, which a closed row on Others shows, so there is nothing
        // to open.
        let nowhere = try #require(rows(sheet).first { $0.id == players[0].id })
        #expect(nowhere.todayLines.count == 1)
        #expect(!nowhere.cautions.isEmpty)
        #expect(!nowhere.opens(isBrief: false))
        #expect(!nowhere.opens(isBrief: true))
        // Other slots open a row anywhere.
        let others = try #require(rows(sheet).first { !$0.otherSlots.isEmpty })
        #expect(others.opens(isBrief: false))
        #expect(others.opens(isBrief: true))
        // On a brief list, a second line today or a line for later opens a row with no other slots.
        let alone = ScoutingCandidateRow(id: nowhere.id, name: nowhere.name, age: 20, positions: "D L", club: nil, onLoan: nil,
                                         askingPrice: nil, wage: "£500 a week", detailsText: "", isInjured: false,
                                         todayLines: ["Below cover."], laterLines: [], cautions: [], otherSlots: [])
        #expect(!alone.opens(isBrief: true))
        for more in [ScoutingCandidateRow(id: alone.id, name: alone.name, age: 20, positions: "D L", club: nil, onLoan: nil,
                                          askingPrice: nil, wage: alone.wage, detailsText: "", isInjured: false,
                                          todayLines: ["Below cover.", "Not yet solid there."], laterLines: [],
                                          cautions: [], otherSlots: []),
                     ScoutingCandidateRow(id: alone.id, name: alone.name, age: 20, positions: "D L", club: nil, onLoan: nil,
                                          askingPrice: nil, wage: alone.wage, detailsText: "", isInjured: false,
                                          todayLines: ["Below cover."], laterLines: ["Judged as he is today."],
                                          cautions: [], otherSlots: [])] {
            #expect(!more.opens(isBrief: false))
            #expect(more.opens(isBrief: true))
        }
    }

    @Test func aClosedRowOnABriefListShowsOnlyItsFirstLineTodayAndOtherSlotsShowWhenOpen() {
        let row = ScoutingCandidateRow(id: PlayerID(key: "fmrte:1"), name: "Kofi Mensah", age: 20, positions: "D L",
                                       club: nil, onLoan: nil, askingPrice: nil, wage: "£500 a week", detailsText: "", isInjured: false,
                                       todayLines: ["Would start.", "Not yet solid there."],
                                       laterLines: ["Could pass the first choice."], cautions: ["Controversy 18"],
                                       otherSlots: [ScoutingOtherSlot(slot: .D_R, lines: ["Below cover.",
                                                                                          "Later: could become cover."])])
        let all = ScoutingRowLines(today: row.todayLines, later: row.laterLines, otherSlots: [])
        #expect(row.linesShown(isBrief: false, isOpen: false) == all)
        #expect(row.linesShown(isBrief: true, isOpen: false) == ScoutingRowLines(today: ["Would start."], later: [],
                                                                                otherSlots: []))
        let open = ScoutingRowLines(today: row.todayLines, later: row.laterLines, otherSlots: row.otherSlots)
        #expect(row.linesShown(isBrief: false, isOpen: true) == open)
        #expect(row.linesShown(isBrief: true, isOpen: true) == open)
    }

    @Test func everyRowCanBeOpenedAtOnce() throws {
        let t = try ScoutingSetup.ready()
        #expect(t.model.allCandidateRowIDs(for: nil).isEmpty, "nothing pasted")
        try ScoutingSetup.paste(t)
        let report = try ScoutingSetup.report(t.model)
        let sheet = try #require(ScoutingSheets(model: t.model, report))
        #expect(sheet.rowIDs == Set(report.candidates.map(\.id)))
        #expect(sheet.rowIDs.count == 6)
        for list in CandidateList.allCases {
            #expect(t.model.candidateGroupIDs(on: list, for: nil) == sheet.on(list).groupIDs)
        }
        #expect(t.model.allCandidateRowIDs(for: nil) == sheet.rowIDs)
        t.model.clearCandidates()
        #expect(t.model.allCandidateRowIDs(for: nil).isEmpty)
    }

    @Test func clearIsOfferedWhilePlayersAreHeldOrARefusalIsShown() throws {
        let t = try ScoutingSetup.ready()
        #expect(!t.model.canClearCandidates)
        // A refusal shown with nothing held can be dismissed.
        t.input.clipboard = ""
        t.model.pasteCandidates()
        #expect(t.model.scoutingPasteProblem != nil && t.model.scoutingPaste == nil)
        #expect(t.model.canClearCandidates, "a refusal alone can be cleared")
        t.model.clearCandidates()
        #expect(t.model.scoutingPasteProblem == nil && !t.model.canClearCandidates)
        try ScoutingSetup.paste(t)
        #expect(t.model.canClearCandidates)
        t.model.clearCandidates()
        #expect(!t.model.canClearCandidates)
    }

    // MARK: Labels

    @Test func theTabsAndLabelsArePlainWords() {
        #expect(ScoutingView.allCases == [.needs, .all, .firstEleven, .secondEleven, .futureStarter, .others])
        #expect(ScoutingView.allCases.map(\.title) == ["Needs", "All", "First XI", "Second XI", "Future Starter", "Others"])
        #expect(ScoutingView.allCases.map(\.list) == [nil, nil, .firstEleven, .secondEleven, .futureStarter, .others])
        #expect(CandidateList.allCases.map { ScoutingView($0).list } == CandidateList.allCases)
        #expect(ScoutingPresentation.collapseAllButton == "Collapse all" && ScoutingPresentation.expandAllButton == "Expand all")
        #expect(ScoutingPresentation.pasteButton == "Paste players")
        #expect(ScoutingPresentation.clearButton == "Clear")
        #expect(ScoutingPresentation.nothingPasted == "Copy the rows of a search or a shortlist in FMRTE, then paste them here.")
        #expect(ScoutingPresentation.fineHeading == "Fine")
        #expect(ScoutingPresentation.betterPlayersHeading == AdvisorText.betterPlayersHeading)
        #expect(ScoutingPresentation.moreDepthHeading == AdvisorText.moreDepthHeading)
        #expect(ScoutingPresentation.todayLabel == "Today")
        #expect(ScoutingPresentation.laterLabel == "Later")
        #expect(ScoutingPresentation.otherSlotsLabel == "Other slots")
        #expect(ScoutingPresentation.ageText(19) == "Age 19")
        #expect(ScoutingPresentation.groupHelp(false) != ScoutingPresentation.groupHelp(true))
        #expect(ScoutingPresentation.rowHelp(false) != ScoutingPresentation.rowHelp(true))
    }

    @Test func theNavigationStartsOnTheNeedsForThePrimaryWithEveryGroupOpen() {
        let navigation = Navigation()
        #expect(navigation.scoutingView == .needs)
        #expect(navigation.scoutingTacticID == nil)
        #expect(navigation.scoutingOpen.isEmpty)
        #expect(navigation.scoutingClosed.isEmpty)
        for list in CandidateList.allCases { #expect(navigation.isScoutingGroupOpen("any", on: list)) }
    }

    // MARK: The tabs' counts, and closing the groups

    @Test func aTabCarriesItsCountWhilePlayersAreHeld() throws {
        let t = try ScoutingSetup.ready()
        #expect(ScoutingView.allCases.map { t.model.scoutingTabTitle($0, for: nil) }
                == ["Needs", "All", "First XI", "Second XI", "Future Starter", "Others"], "nothing pasted")
        try ScoutingSetup.paste(t)
        let report = try ScoutingSetup.report(t.model)
        #expect(t.model.scoutingTabTitle(.needs, for: nil) == "Needs")
        #expect(t.model.scoutingTabTitle(.all, for: nil) == "All \(report.candidates.count)" && report.candidates.count == 6)
        for list in CandidateList.allCases {
            #expect(t.model.scoutingTabTitle(ScoutingView(list), for: nil)
                    == "\(AdvisorText.name(list)) \(report.count(on: list))")
        }
        #expect(CandidateList.allCases.map(report.count(on:)).reduce(0, +) >= report.candidates.count)
        #expect(ScoutingPresentation.tabTitle(.firstEleven, report: nil) == "First XI")
        t.model.clearCandidates()
        #expect(t.model.scoutingTabTitle(.firstEleven, for: nil) == "First XI")
    }

    @Test func aGroupClosesAndOpensOnItsOwnListOnly() {
        let navigation = Navigation()
        navigation.toggleScoutingGroup("a", on: .firstEleven)
        #expect(!navigation.isScoutingGroupOpen("a", on: .firstEleven))
        #expect(navigation.isScoutingGroupOpen("b", on: .firstEleven))
        #expect(navigation.isScoutingGroupOpen("a", on: .secondEleven), "the same position on another tab is as it was")
        navigation.toggleScoutingGroup("a", on: .firstEleven)
        #expect(navigation.isScoutingGroupOpen("a", on: .firstEleven))
    }

    @Test func collapseAllAndExpandAllActOnTheTabShownAndKnowWhenThereIsNothingToDo() {
        let navigation = Navigation()
        let shown = ["a", "b"]
        #expect(navigation.canCollapseScoutingGroups(shown, on: .firstEleven))
        #expect(!navigation.canExpandScoutingGroups(shown, on: .firstEleven), "every group is open at first")
        navigation.toggleScoutingGroup("a", on: .firstEleven)
        #expect(navigation.canCollapseScoutingGroups(shown, on: .firstEleven) && navigation.canExpandScoutingGroups(shown, on: .firstEleven))
        navigation.collapseScoutingGroups(shown, on: .firstEleven)
        #expect(shown.allSatisfy { !navigation.isScoutingGroupOpen($0, on: .firstEleven) })
        #expect(!navigation.canCollapseScoutingGroups(shown, on: .firstEleven))
        #expect(navigation.canExpandScoutingGroups(shown, on: .firstEleven))
        #expect(shown.allSatisfy { navigation.isScoutingGroupOpen($0, on: .others) }, "another tab's groups stay open")
        navigation.expandScoutingGroups(on: .firstEleven)
        #expect(shown.allSatisfy { navigation.isScoutingGroupOpen($0, on: .firstEleven) })
        // With no groups there is nothing for either button to do.
        #expect(!navigation.canCollapseScoutingGroups([], on: .firstEleven) && !navigation.canExpandScoutingGroups([], on: .firstEleven))
    }

    @Test func whatIsClosedOutlivesAPasteAndAGroupNoLongerListedIsIgnored() {
        let navigation = Navigation()
        navigation.collapseScoutingGroups(["a", "gone"], on: .secondEleven)
        // A new paste lists "a" and "c": "a" is still closed, "c" is open, and the closed "gone" does not count.
        #expect(!navigation.isScoutingGroupOpen("a", on: .secondEleven) && navigation.isScoutingGroupOpen("c", on: .secondEleven))
        #expect(navigation.canExpandScoutingGroups(["a", "c"], on: .secondEleven))
        #expect(!navigation.canExpandScoutingGroups(["c"], on: .secondEleven), "only a group that is listed counts")
        #expect(navigation.canCollapseScoutingGroups(["a", "c"], on: .secondEleven))
    }

    @Test func aRowOnSecondElevenComparesHimWithTheSecondChoice() throws {
        let model = try SampleData.modelWithSearchedCandidates(repositoryRoot: Captures.repositoryRoot)
        defer { try? FileManager.default.removeItem(at: model.store.directory) }
        let report = try ScoutingSetup.report(model)
        let sheets = try #require(ScoutingSheets(model: model, report))
        let listed = try #require(report.groups(for: .secondEleven).first?.candidates.first)
        let slot = try #require(listed.slot)
        let row = try #require(sheets.on(.secondEleven).groups.first?.rows.first)
        #expect(row.id == listed.id && row.todayLines.count >= 2)
        #expect(row.todayLines[1] == AdvisorText.againstSecondChoice(slot))
        // On another tab his lines carry no such sentence.
        let second = report.candidates.flatMap(\.slots).map(AdvisorText.againstSecondChoice)
        for list in [CandidateList.firstEleven, .futureStarter, .others] {
            #expect(sheets.on(list).groups.flatMap(\.rows).allSatisfy { row in row.todayLines.allSatisfy { !second.contains($0) } })
        }
    }

    @Test func aPlayerOnTwoListsHasARowOnEachUnderItsOwnSlot() throws {
        let model = try SampleData.modelWithSearchedCandidates(repositoryRoot: Captures.repositoryRoot)
        defer { try? FileManager.default.removeItem(at: model.store.directory) }
        let report = try ScoutingSetup.report(model)
        let sheets = try #require(ScoutingSheets(model: model, report))
        let both = report.candidates.filter { $0.isOn(.secondEleven) && $0.isOn(.futureStarter) }
        #expect(!both.isEmpty, "the captured search has a young player who makes the second eleven")
        for candidate in both {
            for list in [CandidateList.secondEleven, .futureStarter] {
                let group = try #require(report.groups(for: list).first { $0.candidates.contains { $0.id == candidate.id } })
                let rows = try #require(sheets.on(list).groups.first { $0.id == group.id }).rows
                #expect(rows.contains { $0.id == candidate.id }, "\(candidate.player.name) on \(list)")
                #expect(group.slots.contains(try #require(candidate.listedAt[list])))
            }
        }
        // First XI, Second XI and Future Starter have players under two positions or more; on the sample squad
        // nobody of the search is on Others. Every pasted player is on a tab.
        for list in [CandidateList.firstEleven, .secondEleven, .futureStarter] { #expect(sheets.on(list).groups.count >= 2) }
        #expect(sheets.on(.others).emptyLine == AdvisorText.nobody(on: .others))
        #expect(sheets.rowIDs == Set(report.candidates.map(\.id)))
        #expect(sheets.on(.firstEleven).groups.contains { $0.rows.count > 5 }, "no five-row limit")
    }

    @Test func aRowIsOpenedAndClosedByItsKey() {
        let navigation = Navigation()
        let id = PlayerID(key: "fmrte:1")
        navigation.toggleScoutingRow(id)
        #expect(navigation.scoutingOpen == [id])
        navigation.toggleScoutingRow(PlayerID(key: "fmrte:2"))
        navigation.toggleScoutingRow(id)
        #expect(navigation.scoutingOpen == [PlayerID(key: "fmrte:2")])
    }
}
