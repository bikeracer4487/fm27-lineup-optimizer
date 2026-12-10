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
        #expect(sheet.verdict.count == 2)
        #expect(sheet.verdict.first?.hasPrefix("Likely ") == true)
        #expect(sheet.verdict.last == AdvisorText.loanFitNoLeague)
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
        #expect(sheet.verdict.last?.hasPrefix("The Loans tab asks about ") == true)
        #expect(sheet.verdict.last?.hasSuffix(" a month of him in Sky Bet League Two.") == true)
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

    /// The asked line for `player` in League One, as the engine's pieces give it.
    private func expectedAsked(_ t: TestModel, _ player: Player, growth: Double?) throws -> String {
        let parameters = t.model.planParameters
        let rules = parameters.loanOutRules.value
        let league = try #require(t.model.loanLeagues.league(named: "Sky Bet League One"))
        let judged = try growth ?? LoanOut.nextSeasonGrowth(for: player, outlook: nil, parameters: parameters,
                                                            growth: t.model.growthContext)
        let judgement = LoanOut.judgement(growth: judged, rules: rules)
        let needed = LoanOut.startsAsked(in: league, established: nil, judgement: judgement, rules: rules)
        return AdvisorText.loanFitAsked(LoanAsked(needed: needed, judgement: judgement), league: league.name)
    }

    @Test func aPlayerOverTheConsideredAgeIsAskedOnPlayingTime() throws {
        let t = try ready()
        let him = try #require(t.model.players.first { $0.name == "Fernando Forestieri" })
        #expect(him.age > t.model.planParameters.loanOutRules.value.considerToAge.value)
        t.model.choosePlayerForLoanFit(him.id)
        t.model.setClubLeague("Sky Bet League One", for: ClubSeason(club: "Banbury United", season: t.model.currentSeason))
        try pasteClub(t)
        let rules = t.model.planParameters.loanOutRules.value
        let league = try #require(t.model.loanLeagues.league(named: "Sky Bet League One"))
        let regular = MatchPoints.expectedStarts(league: league, rules: rules)
        let line = try #require(LoanFitPresentation.sheet(model: t.model).verdict.last)
        #expect(line == AdvisorText.loanFitAsked(LoanAsked(needed: regular, judgement: .playingTime(growth: 0)),
                                                 league: "Sky Bet League One"))
        #expect(line == (try expectedAsked(t, him, growth: 0)))
    }

    @Test func aYoungPlayersAskedLineIsTheLoansTabs() throws {
        let t = try ready()
        try ScoutingSetup.importU21WithRoomToGrow(t)
        let young = try #require(t.model.players.filter { $0.squad == .u21 }.min { $0.age < $1.age })
        #expect(young.age <= t.model.planParameters.loanOutRules.value.considerToAge.value)
        t.model.choosePlayerForLoanFit(young.id)
        t.model.setClubLeague("Sky Bet League One", for: ClubSeason(club: "Banbury United", season: t.model.currentSeason))
        try pasteClub(t)
        let sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(sheet.problem == nil, "\(sheet.problem ?? "")")
        #expect(sheet.verdict.last == (try expectedAsked(t, young, growth: nil)))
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

    @Test func aPasteWithNoPlayerChosenAsksForOneAndClearIsOfferedOnlyWithSomethingToLetGo() throws {
        let t = try ready()
        #expect(!LoanFitPresentation.sheet(model: t.model).canClear)
        try pasteClub(t)
        var sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(t.model.loanFitPaste != nil)
        #expect(sheet.hint == AdvisorText.loanFitChoosePlayer)
        #expect(sheet.verdict.isEmpty && sheet.charts.isEmpty && sheet.eleven.isEmpty)
        #expect(sheet.canClear)
        #expect(sheet.clubField == "Banbury United")
        // The grid has no club column, so the empty field's prompt is the plain one.
        #expect(sheet.clubPrompt == LoanFitPresentation.clubPromptWhenNone)
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(sheet.hint == nil)
        t.model.clearLoanFitSquad()
        #expect(!LoanFitPresentation.sheet(model: t.model).canClear)
        // A refusal alone can be cleared.
        t.model.setLoanFitClubName("")
        try pasteClub(t, named: nil)
        #expect(LoanFitPresentation.sheet(model: t.model).canClear)
    }

    @Test func theTokensCarryTheirLinesAndWordsAndAPositionIsSetByItsToken() throws {
        let t = try ready()
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        try pasteClub(t)
        var sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(sheet.tokenLines.first == .goalkeeper)
        #expect(sheet.tokenLines.last == .attack)
        #expect(sheet.tokenNames.first == "goalkeeper")
        #expect(sheet.tokenNames[1] == "left back")
        t.model.setLoanFitPosition(token: "AM C", at: 9)
        sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(sheet.tokens[9] == "AM C")
        #expect(sheet.tokenNames[9] == "central attacking midfield")
        #expect(sheet.formationMenu.selected == "4-4-1-1")
        // A token that names no position changes nothing.
        t.model.setLoanFitPosition(token: "Left back", at: 9)
        #expect(LoanFitPresentation.sheet(model: t.model).tokens[9] == "AM C")
    }

    @Test func chartAndElevenRowsKeepTheirPartsApart() throws {
        let t = try ready()
        t.model.choosePlayerForLoanFit(try hisID(t.model))
        try pasteClub(t)
        let sheet = LoanFitPresentation.sheet(model: t.model)
        let him = try #require(sheet.charts.flatMap(\.rows).first { $0.isHim })
        #expect(him.name == "Fernando Forestieri")
        #expect(him.ability.hasPrefix("CA "))
        #expect(Int(him.place) != nil)
        #expect(him.text.hasPrefix("\(him.place)  Fernando Forestieri  CA "))
        for row in sheet.eleven {
            #expect(row.ability?.hasPrefix("CA ") ?? (row.name == LoanFitPresentation.nobody))
            #expect(row.text.hasPrefix("\(row.token)  \(row.name)"))
        }
        #expect(sheet.eleven.first?.token == "GK")
        #expect(sheet.eleven.first?.line == .goalkeeper)
    }
}
