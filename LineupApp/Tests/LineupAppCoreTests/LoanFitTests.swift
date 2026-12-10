import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Loan fit tab's state: the player chosen, the loan club's pasted squad, and each club's formation and league.
@MainActor @Suite struct LoanFitTests {
    private func ready() throws -> TestModel {
        let t = try ScoutingSetup.ready()
        return t
    }

    private func hisID(_ model: AppModel) throws -> PlayerID {
        try #require(model.players.first { $0.name == "Fernando Forestieri" }).id
    }

    /// The first team's rows as another club's squad: every name and id changed so that none is taken for the owner's.
    /// The grid has no club column, so the club is the name typed.
    private func anotherClub() throws -> String {
        try Captures.firstTeamWithID.split(whereSeparator: \.isNewline).map(String.init).map { line in
            var fields = line.components(separatedBy: "\t")
            guard fields.count > 3 else { return line }
            fields[2] = "\"" + fields[2].replacingOccurrences(of: "\"", with: "") + " Other\""
            fields[fields.count - 1] = "\"9" + fields[fields.count - 1].replacingOccurrences(of: "\"", with: "") + "\""
            return fields.joined(separator: "\t")
        }.joined(separator: "\n")
    }

    /// Types `named` as the club's name (when given), then pastes.
    private func pasteClub(_ t: TestModel, named: String? = "Banbury United") throws {
        if let named { t.model.setLoanFitClubName(named) }
        t.input.clipboard = try anotherClub()
        t.input.config = .data(try Captures.firstTeamWithIDGrids)
        t.model.pasteLoanFitSquad()
    }

    @Test func thePlayerMenuIsAlphabeticalAndLeavesOutALoanedInPlayer() throws {
        let t = try ready()
        let sheet = LoanFitPresentation.sheet(model: t.model)
        let names = sheet.playerMenu.choices.map { $0.label.components(separatedBy: " · ")[0] }
        #expect(!names.isEmpty)
        #expect(names == names.sorted { $0.localizedStandardCompare($1) == .orderedAscending })
        #expect(sheet.playerMenu.selected == nil)
        let loanedIn = t.model.players.filter { if case .loanedIn = LoanStatus.of($0, ownClub: t.model.ownClub) { true } else { false } }
        for player in loanedIn { #expect(!sheet.playerMenu.choices.contains { $0.id == player.id }) }
        let id = try hisID(t.model)
        let label = try #require(sheet.playerMenu.choices.first { $0.id == id }).label
        #expect(label.hasPrefix("Fernando Forestieri · CA "))
        t.model.choosePlayerForLoanFit(id)
        #expect(LoanFitPresentation.sheet(model: t.model).playerMenu.selected == id)
    }

    @Test func aPastedSquadGivesAVerdictChartsAndAnEleven() throws {
        let t = try ready()
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        #expect(LoanFitPresentation.sheet(model: t.model).hint == AdvisorText.loanFitPasteHint)
        try pasteClub(t)
        let sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(t.model.loanFitProblem == nil, "\(t.model.loanFitProblem ?? "")")
        #expect(sheet.problem == nil)
        #expect(sheet.hint == nil)
        #expect(!sheet.verdict.isEmpty)
        #expect(sheet.verdict.last == AdvisorText.loanFitNoLeague || sheet.verdict.count >= 2)
        #expect(sheet.eleven.count == 11)
        #expect(sheet.tokens.count == 11)
        #expect(sheet.tokens.first == "GK")
        #expect(sheet.formationMenu.selected == "4-4-2")
        #expect(sheet.positionChoices.count == 14)
        #expect(sheet.positionChoices.contains("D L") && sheet.positionChoices.contains("ST"))
        #expect(sheet.leagueMenu.selected == LoansPresentation.notSet)
        #expect(LoanFitPresentation.shownClub(t.model) == "Banbury United")
        #expect(sheet.charts.allSatisfy { !$0.rows.isEmpty })
        #expect(sheet.charts.contains { $0.rows.contains { $0.isHim } })
    }

    @Test func aPasteWithNoClubAndNoNameIsRefusedAndKeepsWhatWasHeld() throws {
        let t = try ready()
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        try pasteClub(t)
        let held = try #require(t.model.loanFitPaste)
        t.model.setLoanFitClubName("")
        try pasteClub(t, named: nil)
        #expect(t.model.loanFitProblem == ErrorDescriptions.describe(LoanFitError.noClubName))
        #expect(t.model.loanFitPaste == held)
        t.model.clearLoanFitSquad()
        #expect(t.model.loanFitPaste == nil)
        #expect(t.model.loanFitProblem == nil)
        try pasteClub(t, named: nil)
        #expect(t.model.loanFitProblem == ErrorDescriptions.describe(LoanFitError.noClubName))
        #expect(t.model.loanFitPaste == nil)
        try pasteClub(t, named: "Cheltenham")
        #expect(t.model.loanFitPaste != nil)
        #expect(LoanFitPresentation.shownClub(t.model) == "Cheltenham")
    }

    @Test func formationPositionAndLeagueAreSavedUnderTheClubAndSurviveAReload() throws {
        let t = try ready()
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        try pasteClub(t)
        t.model.chooseLoanFitFormation("4-3-3")
        t.model.setLoanFitPosition(.midfielderLeft, at: 5)
        t.model.setLoanFitPosition(.defenderLeft, at: 0)   // the goalkeeper stays
        t.model.chooseLoanFitLeague("Sky Bet League Two")
        let key = PlayerID.normalise("Banbury United")
        let club = try #require(t.model.loanFit.clubs[key])
        #expect(club.positions[0] == .goalkeeper)
        #expect(club.positions[5] == .midfielderLeft)
        #expect(club.league == "Sky Bet League Two")
        let reopened = t.reopened()
        #expect(reopened.loanFit.clubs[key] == club)
        let sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(sheet.leagueMenu.selected == "Sky Bet League Two")
        #expect(sheet.tokens[5] == "M L")
        #expect(sheet.verdict.contains { $0.hasPrefix("The Loans tab asks") } || sheet.verdict.count >= 1)
        t.model.chooseLoanFitLeague(LoansPresentation.notSet)
        #expect(t.model.loanFit.clubs[key]?.league == nil)
        // Another club starts on 4-4-2.
        t.model.clearLoanFitSquad()
        t.model.setLoanFitClubName("Somewhere Else")
        let other = LoanFitPresentation.sheet(model: t.model)
        #expect(other.formationMenu.selected == "4-4-2")
        #expect(t.model.loanFit.clubs[PlayerID.normalise("Somewhere Else")] == nil)
    }

    @Test func aClubInTheLoansTabsClubLeaguesStartsOnThatLeague() throws {
        let t = try ready()
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        t.model.setClubLeague("Sky Bet League One", for: ClubSeason(club: "Banbury United", season: t.model.currentSeason))
        try pasteClub(t)
        #expect(LoanFitPresentation.sheet(model: t.model).leagueMenu.selected == "Sky Bet League One")
        #expect(LoanFitPresentation.sheet(model: t.model).verdict.contains { $0.contains("starts a month") })
        // Changing the formation keeps that league in what is saved.
        t.model.chooseLoanFitFormation("4-3-3")
        #expect(t.model.loanFit.clubs[PlayerID.normalise("Banbury United")]?.league == "Sky Bet League One")
    }

    @Test func clearingTheSquadLetsThePasteGoAndShowsTheHint() throws {
        let t = try ready()
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        try pasteClub(t)
        t.model.clearLoanFitSquad()
        let sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(t.model.loanFitPaste == nil)
        #expect(sheet.hint == AdvisorText.loanFitPasteHint)
        #expect(sheet.verdict.isEmpty && sheet.charts.isEmpty && sheet.eleven.isEmpty)
    }

    @Test func anUnreadableFileGivesTheStoresNoticeAndAFreshStart() throws {
        let t = try ready()
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        try pasteClub(t)
        t.model.chooseLoanFitFormation("3-5-2")
        try Data("not json".utf8).write(to: t.directory.appendingPathComponent("loanFit.json"))
        let reopened = t.reopened()
        #expect(reopened.loanFit.clubs.isEmpty)
        #expect(reopened.notices.contains { $0.text.lowercased().contains("your loan fit settings") })
        let kept = try FileManager.default.contentsOfDirectory(atPath: t.directory.path)
        #expect(kept.contains { $0.hasPrefix("loanFit.unreadable") })
    }
}
