import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Loans tab's sections and rows, laid out from the engine's advice on the captured squads.
@MainActor @Suite struct LoansPresentationTests {
    private func listing(leagueTab: String? = "Sky Bet League One") throws -> TestModel {
        let t = try TestModel()
        try t.importFirstTeam()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        settings.fmrteLeagueTab = leagueTab
        t.model.update(settings)
        let url = Captures.repositoryRoot
            .appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json")
        let tactic = try JSONDecoder().decode(Tactic.self, from: Data(contentsOf: url))
        let id = t.model.addTactic(named: tactic.name)
        t.model.update(StoredTactic(id: id, tactic: tactic))
        // Cover at defensive midfield, so the list has players to loan: Scott Pollock, 10 there in the capture, is given
        // 15. Solid cover starts at 12 since 13 December 2026 (15 for a day before), and without him both defensive midfield slots are
        // thin and the captures' two candidates are held there as cover (the engine's EndToEndTests pin that).
        t.model.changePlayers(of: .firstTeam) { players in
            for index in players.indices where players[index].name == "Scott Pollock" {
                players[index].familiarity[.defensiveMidfielder] = 15
            }
        }
        return t
    }

    private func report(_ model: AppModel) throws -> AdvisorsReport {
        guard case .ready(let report) = model.adviceState else {
            Issue.record("expected advice, got \(model.adviceState)")
            throw CancellationError()
        }
        return report
    }

    @Test func theSectionsAreInOrderAndEmptyOnesLeftOut() throws {
        let t = try listing()
        let sheet = t.model.loansSheet(try report(t.model))
        #expect(sheet.sections.map(\.title) == ["Loan him out (2)", "Out on loan (1)", "Not considered (21)"])
        // Tyrae Njogu, 19, with a reach no better than cover, grows 5 or more a season: grown to sell, and loaned out
        // under his own heading (15 December 2026).
        let njogu = try #require(sheet.sections[0].rows.first { $0.title.hasPrefix("Tyrae Njogu") })
        #expect(njogu.lines.first?.hasPrefix("Loan him out to grow him for a sale: ") == true)
        #expect(sheet.clubLeagueLine == nil)
        #expect(sheet.establishedLine == AdvisorText.loanEstablishedRule(rules: EngineParameters.fm27.loanOutRules.value))
        #expect(sheet.noteLines == [sheet.establishedLine])
    }

    @Test func aLoanOutRowIsTheEnginesLines() throws {
        let t = try listing()
        let report = try report(t.model)
        let sheet = t.model.loansSheet(report)
        let parameters = t.model.planParameters
        for (row, advice) in zip(sheet.sections[0].rows, report.removal.loanOut.loanOut) {
            #expect(row.player == advice.player)
            #expect(row.lines == AdvisorText.loanLines(advice, rules: parameters.loanOutRules.value,
                                                       monthsOrFewer: parameters.loanForMatchesMonthsAbove.value))
            #expect(row.title.hasPrefix("\(advice.name) · \(advice.age)"))
            #expect(row.title.hasSuffix("CA \(advice.ability)"))
            #expect(row.hasControls)
            #expect(row.established?.selected == "Youth only")
            #expect(row.loanLeague == nil)
        }
    }

    @Test func theLeagueMenusListEnglandFirst() throws {
        let t = try listing()
        let sheet = t.model.loansSheet(try report(t.model))
        let menu = try #require(sheet.sections[0].rows.first?.established)
        #expect(Array(menu.choices.prefix(6)) == ["Youth only", "Premier League", "Sky Bet Championship",
                                                  "Sky Bet League One", "Sky Bet League Two",
                                                  "Enterprise National"])
        // The eight English leagues, then the ten reputation bands for every league elsewhere, highest first.
        #expect(menu.choices.count == 19)
        #expect(Array(menu.choices.dropFirst(9).prefix(2)) == ["Abroad: Superb (180 to 200)", "Abroad: Excellent (160 to 179)"])
        #expect(menu.choices.last == "Abroad: No Rating (under 20)")
        let loan = try #require(sheet.sections[1].rows.first?.loanLeague)
        #expect(loan.selected == "Not set")
        #expect(loan.choices.first == "Not set")
        #expect(Array(loan.choices.dropFirst()) == Array(menu.choices.dropFirst()))
        #expect(loan.choices.count == 19)
    }

    /// The U21 capture with Caleb Moir on loan at Wallingford too.
    private func u21WithMoirOnLoan() throws -> String {
        try Captures.u21.components(separatedBy: "\r\n").map { line in
            guard line.contains("\"Caleb Moir\"") else { return line }
            var fields = line.components(separatedBy: "\t")
            fields[96] = "Wallingford"
            return fields.joined(separator: "\t")
        }.joined(separator: "\r\n")
    }

    @Test func aNewLoanAtAKnownClubShowsItsLeague() throws {
        let t = try listing()
        t.model.setClubLeague("Sky Bet League Two",
                              for: ClubSeason(club: "Wallingford", season: Season(startYear: 2026)))
        t.importSquad(.u21, paste: try u21WithMoirOnLoan(), grids: try Captures.u21Grids)
        let moir = try #require(t.model.players.first { $0.name == "Caleb Moir" }).id
        #expect(t.model.loans.entries[moir]?.loanClub == "Wallingford")
        let rows = try #require(t.model.loansSheet(try report(t.model)).sections.first { $0.heading == "Out on loan" }).rows
        let row = try #require(rows.first { $0.player == moir })
        #expect(row.loanLeague?.selected == "Sky Bet League Two")
        #expect(rows.allSatisfy { $0.loanLeague?.selected == "Sky Bet League Two" })
    }

    @Test func aRunningLoanIsItsCheck() throws {
        let t = try listing()
        let report = try report(t.model)
        let row = try #require(t.model.loansSheet(report).sections[1].rows.first)
        let check = try #require(report.removal.loanOut.outOnLoan.first)
        #expect(row.title == "Max Treml · 18 · at Wallingford")
        #expect(row.lines == AdvisorText.loanCheckLines(check, rules: t.model.planParameters.loanOutRules.value))
        #expect(row.established == nil)
    }

    @Test func notConsideredIsOneRowAReason() throws {
        let t = try listing()
        let rows = t.model.loansSheet(try report(t.model)).sections[2].rows
        // Nobody in the sample is not worth developing and growing under 5, so that group is left out: Tyrae Njogu,
        // there from 13 to 15 December 2026, is grown to sell and loaned out.
        #expect(rows.map(\.title) == ["24 or over (12)", "First choice at a slot (3)", "Needed as cover (1)",
                                      "Next in line where cover is thin (1)", "Getting his matches here (2)",
                                      "Player Removal advises moving him on (2)"])
        #expect(rows[5].lines == ["Aydin Ulas, Scott Pollock"])
        #expect(rows.first?.lines.first?.hasPrefix("Alfie Potter, Canice Carroll") == true)
        // Second choice at left back, where only the first choice is cover.
        #expect(rows[3].lines == ["Brayden Daniel"])
    }

    /// The groups of reasons, in the engine's order, with their plain labels.
    @Test func eachReasonHasItsGroup() {
        // The ages are the engine's: the label follows the reason, whatever the limit is set to.
        #expect(NotConsideredGroup.label(for: .tooOld(consideredToAge: 23)) == "24 or over")
        #expect(NotConsideredGroup.label(for: .tooOld(consideredToAge: 25)) == "26 or over")
        #expect(NotConsideredGroup.label(for: .youthContract(loanFromAge: 17)) == "On a youth contract, under 17")
        #expect(NotConsideredGroup.label(for: .youthContract(loanFromAge: 18)) == "On a youth contract, under 18")
        #expect(NotConsideredGroup.label(for: .nextWhereThin(.M_L)) == "Next in line where cover is thin")
        #expect(NotConsideredGroup.label(for: .atPotential) == "At his potential ability")
        #expect(NotConsideredGroup.label(for: .notWorthDeveloping) == "Not worth developing here")
        let order = NotConsideredGroup.allCases
        #expect(order.firstIndex(of: .gettingMatches)! < order.firstIndex(of: .atPotential)!)
        #expect(order.firstIndex(of: .atPotential)! < order.firstIndex(of: .notWorthDeveloping)!)
        #expect(order.firstIndex(of: .notWorthDeveloping)! < order.firstIndex(of: .advisedToLeave)!)
    }

    @Test func withNoLeagueTabTheSheetSaysSo() throws {
        let t = try listing(leagueTab: nil)
        let sheet = t.model.loansSheet(try report(t.model))
        #expect(sheet.clubLeagueLine == AdvisorText.loanClubLeagueNotFound(nil))
        // The two lines the tab opens with are one block, the club's league first.
        #expect(sheet.noteLines == [AdvisorText.loanClubLeagueNotFound(nil), sheet.establishedLine])
    }

    @Test func choosingFromAMenuSetsOrClears() throws {
        let t = try listing()
        let id = try #require(t.model.players.first { $0.name == "Brayden Daniel" }).id
        t.model.chooseEstablished("Sky Bet Championship", for: id)
        #expect(t.model.loans.entries[id]?.establishedLeague == "Sky Bet Championship")
        t.model.chooseEstablished("Youth only", for: id)
        #expect(t.model.loans.entries[id]?.establishedLeague == nil)
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        let wallingford = ClubSeason(club: "Wallingford", season: Season(startYear: 2026))
        t.model.chooseLoanLeague("Sky Bet League Two", for: treml)
        #expect(t.model.loans.clubLeagues[wallingford] == "Sky Bet League Two")
        #expect(t.model.loansSheet(try report(t.model)).sections[1].rows.first?.loanLeague?.selected
            == "Sky Bet League Two")
        t.model.chooseLoanLeague("Not set", for: treml)
        #expect(t.model.loans.clubLeagues[wallingford] == nil)
    }

    /// A running loan whose entry does not name his club (a loans file read fresh, or squads held from before the Loans
    /// tab): the menu still sets and shows the league of the club the row names.
    @Test func aRunningLoanWithNoClubInItsEntryUsesTheSquadsClub() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        let wallingford = ClubSeason(club: "Wallingford", season: Season(startYear: 2026))
        t.model.loans.entries[treml] = nil
        t.model.chooseLoanLeague("Sky Bet League Two", for: treml)
        #expect(t.model.loans.clubLeagues[wallingford] == "Sky Bet League Two")
        let report = try report(t.model)
        #expect(report.removal.loanOut.outOnLoan.first { $0.player == treml }?.league?.name == "Sky Bet League Two")
        let row = try #require(t.model.loansSheet(report).sections[1].rows.first { $0.player == treml })
        #expect(row.title.hasSuffix("at Wallingford"))
        #expect(row.loanLeague?.selected == "Sky Bet League Two")
    }

    @Test func theTabSitsBetweenPlayerRemovalAndContracts() {
        let navigation = Navigation()
        navigation.show(AreaTab.loans)
        #expect(navigation.screen == .loans && navigation.area == .transfers)
        #expect(AreaTab.loans.title == "Loans")
    }
}
