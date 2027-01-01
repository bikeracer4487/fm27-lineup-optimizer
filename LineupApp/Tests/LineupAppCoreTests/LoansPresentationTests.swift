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
        #expect(sheet.sections.map(\.title)
                == ["Loan him out (1)", "Out on loan (1)", "Better staying (1)", "Not considered (21)"])
        // Tyrae Njogu, 19, with a reach no better than cover, grows 5 or more a season: grown to sell, and loaned out
        // under his own heading (15 December 2026).
        let njogu = try #require(sheet.sections[0].rows.first { $0.title.hasPrefix("Tyrae Njogu") })
        #expect(njogu.lines.first?.hasPrefix("Loan him out to grow him for a sale: ") == true)
        // Ewan Clark, 23, was loaned out until 31 December 2026: the squad plan has him in its first eleven a season
        // on, so he stays to play, with the save's sentence on first-team starts at his age.
        let clark = try #require(sheet.sections[2].rows.first)
        #expect(clark.title.hasPrefix("Ewan Clark"))
        #expect(clark.lines == ["In your first eleven a season on at left attacking midfield (Squad plan): keep him and play him.",
                                AdvisorText.loanFirstTeamStarts])
        #expect(!clark.hasControls)
    }

    /// A player to loan out has his position and role to ask for (26 December 2026); nobody else has.
    @Test func aPlayerToLoanOutSaysWhatToAskFor() throws {
        let t = try listing()
        let sheet = t.model.loansSheet(try report(t.model))
        for row in sheet.sections[0].rows {
            let player = try #require(row.player)
            let ask = try #require(t.model.loanAsks[player])
            let lines = AdvisorText.loanAskLines(ask)
            #expect(row.lines.filter { $0.hasPrefix("Ask for: ") } == [lines[0]] && lines.allSatisfy(row.lines.contains))
        }
        #expect(sheet.sections.dropFirst().flatMap(\.rows).allSatisfy { !$0.lines.contains { $0.hasPrefix("Ask for: ") } })
    }

    /// The established level went on 15 December 2026 (P51): a row has no menu for it, and says where to aim.
    @Test func rowsHaveNoEstablishedMenu() throws {
        let t = try listing()
        let rows = t.model.loansSheet(try report(t.model)).sections[0].rows
        #expect(!rows.isEmpty)
        for row in rows {
            #expect(row.lines.contains { $0.hasPrefix("Aim: ") || $0.hasPrefix("Fallback: ") }, "\(row.title)")
            #expect(!row.lines.contains { $0.contains("stablished") }, "\(row.title)")
            #expect(!row.hasControls)
        }
    }

    @Test func aLoanOutRowIsTheEnginesLines() throws {
        let t = try listing()
        let report = try report(t.model)
        let sheet = t.model.loansSheet(report)
        let parameters = t.model.planParameters
        for (row, advice) in zip(sheet.sections[0].rows, report.removal.loanOut.loanOut) {
            #expect(row.player == advice.player)
            #expect(row.lines == AdvisorText.loanLines(advice, rules: parameters.loanOutRules.value,
                                                       monthsOrFewer: parameters.loanForMatchesMonthsAbove.value,
                                                       ask: t.model.loanAsks[advice.player]))
            #expect(row.title.hasPrefix("\(advice.name) · \(advice.age)"))
            #expect(row.title.hasSuffix("CA \(advice.ability)"))
            #expect(!row.hasControls)
            #expect(row.loanLeague == nil)
        }
    }

    /// The running loan's menu: England's leagues first, then the ten reputation bands for every league elsewhere,
    /// by reputation, highest first.
    @Test func runningLoanKeepsItsLeagueMenuEnglandFirstThenAbroadByReputation() throws {
        let t = try listing()
        let sheet = t.model.loansSheet(try report(t.model))
        let loan = try #require(sheet.sections[1].rows.first?.loanLeague)
        #expect(loan.selected == "Not set")
        #expect(Array(loan.choices.prefix(6)) == ["Not set", "Premier League", "Sky Bet Championship",
                                                  "Sky Bet League One", "Sky Bet League Two", "Enterprise National"])
        #expect(loan.choices.count == 19)
        #expect(Array(loan.choices.dropFirst(9).prefix(2)) == ["Abroad: Superb (180 to 200)", "Abroad: Excellent (160 to 179)"])
        #expect(loan.choices.last == "Abroad: No Rating (under 20)")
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
        #expect(row.hasControls)
    }

    /// A loanee whose readings show no rise for two months of play: his row says so (P59, 1 January 2027). The row has
    /// no styling of its own for it, as a loan behind its starts has none: the engine's lines carry it.
    @Test func aLoanWithNoRiseForTwoMonthsSaysSo() throws {
        let t = try listing()
        let before = try #require(t.model.loansSheet(try report(t.model)).sections[1].rows.first)
        #expect(!before.lines.contains { $0.hasPrefix("No rise in his ability") })
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" })
        let last = try #require(t.model.fitness.readings[treml.id]?.last)
        let earlier = FitnessReading(day: last.day.adding(days: -100), jadedness: last.jadedness, condition: last.condition,
                                     sharpness: last.sharpness, isInjured: false, includes: [],
                                     currentAbility: treml.currentAbility, potentialAbility: treml.potentialAbility)
        t.model.fitness.readings[treml.id] = [earlier, last]
        t.model.replan()
        let report = try report(t.model)
        let check = try #require(report.removal.loanOut.outOnLoan.first { $0.player == treml.id })
        #expect(check.flat?.days == 100)
        let row = try #require(t.model.loansSheet(report).sections[1].rows.first { $0.player == treml.id })
        #expect(row.lines.contains { $0.hasPrefix("No rise in his ability for 100 days of play") })
        #expect(row.lines == AdvisorText.loanCheckLines(check, rules: t.model.planParameters.loanOutRules.value))
    }

    /// The sample the Loans tab's picture is drawn from shows a flat loan.
    @Test func theSharedLoanSampleShowsAFlatLoan() throws {
        let model = try SampleData.modelWithSharedLoan(repositoryRoot: Captures.repositoryRoot)
        guard case .ready(let report) = model.adviceState else { Issue.record("no advice"); return }
        let rows = try #require(model.loansSheet(report).sections.first { $0.heading == "Out on loan" }).rows
        let row = try #require(rows.first { $0.title.hasPrefix(SampleData.flatLoanName) })
        #expect(row.lines.contains { $0.hasPrefix("No rise in his ability for 90 days of play") })
        // He would make the first eleven, so his row already names the recall window: the flat block does not repeat it.
        #expect(row.lines.filter { $0.contains("window") }.count == 1)
        #expect(row.lines.contains { $0.hasPrefix("At that rate he is likely to gain about 1 more") })
        #expect(rows.filter { $0.lines.contains { $0.hasPrefix("No rise in his ability") } }.count == 1)
    }

    @Test func notConsideredIsOneRowAReason() throws {
        let t = try listing()
        let rows = try #require(t.model.loansSheet(try report(t.model)).sections.last).rows
        // Nobody in the sample is not worth developing and growing under 5, so that group is left out: Tyrae Njogu,
        // there from 13 to 15 December 2026, is grown to sell and loaned out.
        // Every sample contract has 10 months left, so those under the standard are advised to sell before it runs out
        // (16 December 2026), except the two young players being developed for the team (20 December 2026).
        #expect(rows.map(\.title) == ["24 or over (8)", "First choice at a slot (3)", "Needed as cover (1)",
                                      "Next in line where cover is thin (1)", "Getting his matches here (1)",
                                      "Player Removal advises moving him on (7)"])
        #expect(rows[5].lines == ["Alfie Potter, Aydin Ulas, Caleb Moir, Jonny Maxted, Josh Ashby, Matty Taylor, "
                                  + "Scott Pollock"])
        #expect(rows[2].lines == ["Keegan Bloom"])
        #expect(rows.first?.lines.first?.hasPrefix("Canice Carroll, Darnell Johnson") == true)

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

    @Test func choosingTheLoanLeagueSetsOrClears() throws {
        let t = try listing()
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
