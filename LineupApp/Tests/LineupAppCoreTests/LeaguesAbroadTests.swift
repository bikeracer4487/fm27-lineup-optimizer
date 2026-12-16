import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// Leagues abroad as reputation bands in the app: the menus, what was saved under a foreign league's name, the English
/// reputations in Settings, and Loan fit's games and months for a band
/// (docs/superpowers/specs/2026-12-14-fm27-reputation-bands-abroad-design.md).
@MainActor @Suite struct LeaguesAbroadTests {
    private func ready() throws -> TestModel { try ScoutingSetup.ready() }

    private let english = ["Premier League", "Sky Bet Championship", "Sky Bet League One", "Sky Bet League Two",
                           "Enterprise National", "Enterprise North", "Enterprise South", "Below Enterprise North/South"]
    private let bands = ["Abroad: Superb (180 to 200)", "Abroad: Excellent (160 to 179)", "Abroad: Impressive (140 to 159)",
                         "Abroad: Good (120 to 139)", "Abroad: Fairly Good (100 to 119)", "Abroad: Decent (80 to 99)",
                         "Abroad: Average (60 to 79)", "Abroad: Below Average (40 to 59)", "Abroad: Poor (20 to 39)",
                         "Abroad: No Rating (under 20)"]

    // MARK: The menus

    @Test func theMenusListTheEnglishLeaguesThenTheBands() throws {
        let t = try ready()
        let names = LoansPresentation.leagueNames(t.model.loanLeagues)
        #expect(names == english + bands)
        #expect(LoanFitPresentation.sheet(model: t.model).leagueMenu.choices == [LoansPresentation.notSet] + english + bands)
    }

    // MARK: The English reputations

    @Test func theSettingsRowsStartAtTheBundledFigures() throws {
        let t = try ready()
        let rows = SettingsPresentation.englishReputationRows(t.model)
        #expect(rows.map(\.league) == english)
        #expect(rows.map(\.text) == ["190", "136", "110", "89", "79", "63", "63", "49"])
        #expect(t.model.settings.englishLeagueReputations == nil)
    }

    @Test func aTypedReputationIsKeptUsedAndSaved() throws {
        let t = try ready()
        _ = t.model.adviceState
        let advised = t.model.timesAdvised
        t.model.setEnglishReputation(" 121 ", for: "Sky Bet League One")
        #expect(t.model.settings.englishLeagueReputations == ["Sky Bet League One": 121])
        #expect(t.model.loanLeagues.league(named: "Sky Bet League One")?.reputation == 121)
        #expect(t.model.loanInputs.leagues.league(named: "Sky Bet League One")?.level == 12)
        #expect(SettingsPresentation.englishReputationRows(t.model)[2].text == "121")
        // The advice is worked out again: League One has moved from Tier 5 to Tier 4.
        _ = t.model.adviceState
        #expect(t.model.timesAdvised == advised + 1)
        #expect(t.model.notices.isEmpty)
        // The others and the bands are as they were.
        #expect(t.model.loanLeagues.league(named: "Sky Bet League Two")?.reputation == 89)
        #expect(t.model.loanLeagues.leagues.map(\.name) == english + bands)
        // Saved with the settings, and read at the next start.
        let reopened = t.reopened()
        #expect(reopened.settings.englishLeagueReputations == ["Sky Bet League One": 121])
        #expect(reopened.loanLeagues.league(named: "Sky Bet League One")?.reputation == 121)
        // Typing the same again changes nothing.
        t.model.setEnglishReputation("121", for: "Sky Bet League One")
        _ = t.model.adviceState
        #expect(t.model.timesAdvised == advised + 1)
    }

    @Test func anEmptyFieldOrTheBundledFigureGoesBackToTheBundledFigure() throws {
        let t = try ready()
        t.model.setEnglishReputation("121", for: "Sky Bet League One")
        t.model.setEnglishReputation("95", for: "Sky Bet League Two")
        t.model.setEnglishReputation("", for: "Sky Bet League One")
        #expect(t.model.settings.englishLeagueReputations == ["Sky Bet League Two": 95])
        #expect(t.model.loanLeagues.league(named: "Sky Bet League One")?.reputation == 110)
        t.model.setEnglishReputation("89", for: "Sky Bet League Two")
        #expect(t.model.settings.englishLeagueReputations == nil)
        #expect(t.model.loanLeagues.league(named: "Sky Bet League Two")?.reputation == 89)
    }

    /// Figures typed out of order mid-season: the advice uses the bundled table, but each field keeps what was typed,
    /// so the figure the notice names is the one in sight (the final review of 15 December 2026).
    @Test func aFigureTypedOutOfOrderStaysInItsField() throws {
        let t = try ready()
        t.model.setEnglishReputation("192", for: "Premier League")
        t.model.setEnglishReputation("78", for: "Sky Bet League Two")
        #expect(t.model.settings.englishLeagueReputations == ["Premier League": 192, "Sky Bet League Two": 78])
        #expect(t.model.loanLeagues.league(named: "Sky Bet League Two")?.reputation == 89)
        let rows = SettingsPresentation.englishReputationRows(t.model)
        #expect(rows.map(\.text) == ["192", "136", "110", "78", "79", "63", "63", "49"])
        #expect(rows[3].prompt == "89")
    }

    @Test func whatIsNotAReputationIsRefusedAndTheEarlierFigureKept() throws {
        let t = try ready()
        t.model.setEnglishReputation("121", for: "Sky Bet League One")
        for typed in ["201", "-1", "good", "12.5"] {
            t.model.setEnglishReputation(typed, for: "Sky Bet League One")
            #expect(t.model.settings.englishLeagueReputations == ["Sky Bet League One": 121], "\(typed)")
            #expect(t.model.notices.last?.text == AdvisorText.leagueReputationRefused(typed))
        }
        #expect(t.model.notices.last?.text == "A league's reputation must be a whole number from 0 to 200, not 12.5.")
        // The edges are accepted; a league that is not one of the English ones is not.
        t.model.setEnglishReputation("0", for: "Sky Bet League One")
        t.model.setEnglishReputation("200", for: "Premier League")
        #expect(t.model.settings.englishLeagueReputations == ["Sky Bet League One": 0, "Premier League": 200])
        let notices = t.model.notices.count
        t.model.setEnglishReputation("125", for: "Abroad: Good (120 to 139)")
        #expect(t.model.settings.englishLeagueReputations == ["Sky Bet League One": 0, "Premier League": 200])
        #expect(t.model.notices.count == notices + 1)
    }

    // MARK: Loan fit and a band

    private func paste(_ t: TestModel, club: String = "Banbury United") throws {
        let rows = try Captures.firstTeamWithID.split(whereSeparator: \.isNewline).map(String.init).map { line in
            var fields = line.components(separatedBy: "\t")
            guard fields.count > 3 else { return line }
            fields[2] = "\"" + fields[2].replacingOccurrences(of: "\"", with: "") + " Other\""
            fields[fields.count - 1] = "\"9" + fields[fields.count - 1].replacingOccurrences(of: "\"", with: "") + "\""
            return fields.joined(separator: "\t")
        }.joined(separator: "\n")
        t.model.setLoanFitClubName(club)
        t.input.clipboard = rows
        t.input.config = .data(try Captures.firstTeamWithIDGrids)
        t.model.pasteLoanFitSquad()
    }

    private func chosen(_ t: TestModel) throws {
        t.model.choosePlayerForLoanFit(try #require(t.model.players.first { $0.name == "Fernando Forestieri" }).id)
        try paste(t)
    }

    @Test func aBandAsksForItsGamesAndAnEnglishLeagueDoesNot() throws {
        let t = try ready()
        try chosen(t)
        t.model.chooseLoanFitLeague("Sky Bet League Two")
        #expect(LoanFitPresentation.sheet(model: t.model).seasonFields == nil)
        t.model.chooseLoanFitLeague(LoansPresentation.notSet)
        #expect(LoanFitPresentation.sheet(model: t.model).seasonFields == nil)
        t.model.chooseLoanFitLeague("Abroad: Decent (80 to 99)")
        let sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(sheet.seasonFields == LoanFitSeasonFields(games: "", months: "10"))
        #expect(sheet.problem == nil, "\(sheet.problem ?? "")")
        #expect(sheet.verdict.contains(AdvisorText.loanFitGamesNeeded))
        #expect(!sheet.verdict.contains { $0.hasPrefix("About ") })
        #expect(sheet.verdict.last == "The Loans tab asks about 3 a month of him in a league abroad of Decent reputation.")
    }

    @Test func withTheGamesTypedABandEstimatesHisStartsAndTheyAreSaved() throws {
        let t = try ready()
        try chosen(t)
        t.model.chooseLoanFitLeague("Sky Bet League Two")
        let english = LoanFitPresentation.sheet(model: t.model).verdict
        t.model.chooseLoanFitLeague("Abroad: Decent (80 to 99)")
        t.model.setLoanFitGames(" 46 ")
        let sheet = LoanFitPresentation.sheet(model: t.model)
        #expect(sheet.seasonFields == LoanFitSeasonFields(games: "46", months: "10"))
        // Forty-six games in ten months, as League Two plays: the same estimate.
        #expect(sheet.verdict.dropLast() == english.dropLast())
        #expect(!sheet.verdict.contains(AdvisorText.loanFitGamesNeeded))
        // Fewer months, more starts a month.
        t.model.setLoanFitMonths("8")
        let shorter = LoanFitPresentation.sheet(model: t.model)
        #expect(shorter.seasonFields == LoanFitSeasonFields(games: "46", months: "8"))
        #expect(shorter.verdict != sheet.verdict)
        let key = PlayerID.normalise("Banbury United")
        #expect(t.model.loanFit.clubs[key]?.games == 46 && t.model.loanFit.clubs[key]?.months == 8)
        #expect(t.reopened().loanFit.clubs[key] == t.model.loanFit.clubs[key])
        // Emptied, the games are asked for again and the months go back to ten.
        t.model.setLoanFitGames("")
        t.model.setLoanFitMonths("")
        #expect(LoanFitPresentation.sheet(model: t.model).seasonFields == LoanFitSeasonFields(games: "", months: "10"))
        #expect(t.model.notices.isEmpty)
    }

    @Test func gamesAndMonthsThatCannotBeASeasonAreRefused() throws {
        let t = try ready()
        try chosen(t)
        t.model.chooseLoanFitLeague("Abroad: Decent (80 to 99)")
        t.model.setLoanFitGames("38")
        // More games than a season has is refused too, and the sentence says the most.
        for typed in ["0", "many", "30.5", "-4", "120"] {
            t.model.setLoanFitGames(typed)
            #expect(t.model.notices.last?.text == AdvisorText.loanFitGamesRefused(typed, most: 99))
        }
        #expect(t.model.notices.last?.text == "A league's games in a season must be a whole number from 1 to 99, not 120.")
        for typed in ["0", "13", "ten"] {
            t.model.setLoanFitMonths(typed)
            #expect(t.model.notices.last?.text == AdvisorText.loanFitMonthsRefused(typed))
        }
        #expect(t.model.notices.last?.text == "A season's months must be a whole number from 1 to 12, not ten.")
        #expect(LoanFitPresentation.sheet(model: t.model).seasonFields == LoanFitSeasonFields(games: "38", months: "10"))
    }

    @Test func aLeagueChosenUnderAForeignNameReadsAsItsBand() throws {
        let t = try ready()
        try chosen(t)
        // As a file from before the bands holds it.
        t.model.chooseLoanFitLeague("Serie A")
        #expect(LoanFitPresentation.sheet(model: t.model).leagueMenu.selected == "Abroad: Superb (180 to 200)")
        #expect(LoanFitPresentation.sheet(model: t.model).seasonFields != nil)
        // And one the Loans tab holds for the club, when Loan fit follows it.
        let other = try ready()
        other.model.choosePlayerForLoanFit(try #require(other.model.players.first { $0.name == "Fernando Forestieri" }).id)
        other.model.setClubLeague("Abroad: Good (120 to 139)", for: ClubSeason(club: "Banbury United", season: other.model.currentSeason))
        try paste(other)
        #expect(LoanFitPresentation.sheet(model: other.model).leagueMenu.selected == "Abroad: Good (120 to 139)")
    }

    /// A file from before the fields reads, with no games or months.
    @Test func aLoanFitFileFromBeforeTheSeasonFieldsReads() throws {
        let old = Data(#"{"formation":"4-4-2","positions":["GK"],"league":"Sky Bet League Two"}"#.utf8)
        let club = try JSONDecoder().decode(LoanFitClub.self, from: old)
        #expect(club.games == nil && club.months == nil && club.league == .chosen("Sky Bet League Two"))
        var with = club
        with.games = 30
        with.months = 8
        let again = try JSONDecoder().decode(LoanFitClub.self, from: try JSONEncoder().encode(with))
        #expect(again == with)
        // Nothing is written for a club with neither.
        #expect(!String(decoding: try JSONEncoder().encode(club), as: UTF8.self).contains("games"))
    }
}
