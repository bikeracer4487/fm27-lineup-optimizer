import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Loan record's sheet: its tables with a count beside every figure, the club leagues' menus, the players' months,
/// and the player panel's line.
@MainActor @Suite struct LoanRecordPresentationTests {
    private let barnet = ClubSeason(club: "Barnet", season: Season(startYear: 2030))
    private let dover = ClubSeason(club: "Dover", season: Season(startYear: 2031))

    private func line(_ year: Int, _ month: Int, at clubSeason: ClubSeason?, league: String? = nil, ability: Int = 1,
                      baseline: Double? = nil) -> LoanRecordMonthLine {
        LoanRecordMonthLine(
            month: LoanRecordMonth(player: PlayerID(key: "ade bola"), name: "Ade Bola", year: year, month: month,
                                   situation: clubSeason.map { .onLoan($0) } ?? .home(.u21), age: 19, room: 30,
                                   abilityChange: ability, attributeChange: 3, potentialChanged: false, starts: 4,
                                   minutes: nil, reachPerMonth: 0.8),
            league: league, abilityBaseline: baseline, attributeBaseline: baseline.map { $0 * 2 })
    }

    private var report: LoanRecordReport {
        let leagueOne = LoanRecordRow(
            key: .league("Sky Bet League One"),
            ability: LoanRecordFigure(months: 1_048, players: 6, change: 0.94, baseline: 0.42, monthsWithBaseline: 40,
                                      difference: 0.5),
            attributes: LoanRecordFigure(months: 1_048, players: 6, change: 2.3, baseline: 1.1, monthsWithBaseline: 40,
                                         difference: 1.2))
        let notSet = LoanRecordRow(
            key: .leagueNotSet,
            ability: LoanRecordFigure(months: 12, players: 2, change: -0.25, baseline: nil, monthsWithBaseline: 0,
                                      difference: nil),
            attributes: LoanRecordFigure(months: 12, players: 2, change: 0, baseline: nil, monthsWithBaseline: 0,
                                         difference: nil))
        let regular = LoanRecordRow(key: .playingTime(.regular), ability: leagueOne.ability,
                                    attributes: leagueOne.attributes)
        let some = LoanRecordRow(key: .playingTime(.some), ability: notSet.ability, attributes: notSet.attributes)
        return LoanRecordReport(
            imports: 381, firstDay: Day(year: 2030, month: 1, day: 26), lastDay: Day(year: 2031, month: 7, day: 2),
            loanMonths: 1_060, homeMonths: 1_108, byLeague: [leagueOne, notSet], byPlayingTime: [regular, some],
            clubSeasons: [
                ClubSeasonLine(clubSeason: barnet, league: "Sky Bet League One", firstDay: Day(year: 2030, month: 9, day: 1)!,
                               lastDay: Day(year: 2031, month: 5, day: 2)!, players: 2),
                ClubSeasonLine(clubSeason: dover, league: nil, firstDay: Day(year: 2031, month: 8, day: 1)!,
                               lastDay: Day(year: 2031, month: 9, day: 1)!, players: 1),
            ],
            players: [LoanRecordPlayer(player: PlayerID(key: "ade bola"), name: "Ade Bola", months: [
                line(2030, 8, at: nil),
                line(2030, 9, at: barnet, league: "Sky Bet League One", ability: 2, baseline: 0.5),
            ])])
    }

    private func sheet(_ measure: LoanRecordMeasure = .ability,
                       parameters: EngineParameters = .fm27) throws -> LoanRecordSheet {
        LoanRecordPresentation.sheet(report, measure: measure, leagues: try LoanLeagueCatalog.bundled(),
                                     parameters: parameters)
    }

    @Test func theSheetShowsCountsBesideEveryFigure() throws {
        let sheet = try sheet()
        #expect(sheet.heading == AdvisorText.loanRecordHeading(report))
        #expect(sheet.columns == ["Months", "Players", "Ability a month", "At home, same group", "Compared", "Difference"])
        #expect(sheet.byLeague.heading == "By league")
        #expect(sheet.byLeague.rows == [
            LoanRecordTableRow(id: "Sky Bet League One", name: "Sky Bet League One", months: "1,048", players: "6",
                               change: "+0.9", baseline: "+0.4", compared: "40", difference: "+0.5", isCounted: true,
                               notes: []),
            // Its months are out of the league figures: "(not counted)" in place of them, and no note on a baseline.
            LoanRecordTableRow(id: "League not set", name: "League not set", months: "12", players: "2",
                               change: "(not counted)", baseline: "", compared: "", difference: "",
                               isCounted: false, notes: ["Set these clubs' leagues for their seasons below to count these months."]),
        ])
        #expect(sheet.byPlayingTime.heading == "By playing time on loan")
        #expect(sheet.byPlayingTime.rows.map(\.name) == ["Regular (3 or more starts a month)", "Some (1 to 2)"])
        #expect(sheet.byPlayingTime.rows.map(\.compared) == ["40", "0"])
        // A row with no baseline: "—" for the baseline and the difference, and the note for several players.
        #expect(sheet.byPlayingTime.rows.last.map { [$0.change, $0.baseline, $0.difference] }
            == ["\u{2212}0.3", "\u{2014}", "\u{2014}"])
        #expect(sheet.byPlayingTime.rows.last?.notes
            == ["No home months of these players' age and room to compare with yet."])
    }

    /// A row holding stalled months carries the engine's line without them, under its own notes, for the measure shown.
    @Test func aRowWithStalledMonthsCarriesItsFigureWithoutThem() throws {
        func figure(_ months: Int, _ change: Double, _ difference: Double?) -> LoanRecordFigure {
            LoanRecordFigure(months: months, players: 3, change: change, baseline: difference.map { change - $0 },
                             monthsWithBaseline: difference == nil ? 0 : months, difference: difference)
        }
        let national = LoanRecordRow(key: .league("Enterprise National"), ability: figure(69, 0.36, -0.57),
                                     attributes: figure(69, 0.8, -0.28), abilityWithoutStalled: figure(30, 0.7, -0.4),
                                     attributesWithoutStalled: figure(30, 1.5, 0.07), stalledMonths: 39)
        let stuck = LoanRecordRow(key: .playingTime(.none), ability: figure(13, 0, nil), attributes: figure(13, 0, nil),
                                  stalledMonths: 13)
        let moving = LoanRecordRow(key: .playingTime(.regular), ability: figure(20, 1, 0.2), attributes: figure(20, 2, 0.4))
        let report = LoanRecordReport(imports: 3, firstDay: nil, lastDay: nil, loanMonths: 69, homeMonths: 0,
                                      byLeague: [national], byPlayingTime: [moving, stuck], clubSeasons: [], players: [])
        let leagues = try LoanLeagueCatalog.bundled()
        let ability = LoanRecordPresentation.sheet(report, measure: .ability, leagues: leagues, parameters: .fm27)
        #expect(ability.byLeague.rows[0].notes == [try #require(AdvisorText.loanRecordWithoutStalled(national, .ability))])
        #expect(ability.byLeague.rows[0].notes == ["Without 39 stalled months: 30 months, +0.7 ability a month, \u{2212}0.4 against home."])
        let attributes = LoanRecordPresentation.sheet(report, measure: .attributes, leagues: leagues, parameters: .fm27)
        #expect(attributes.byLeague.rows[0].notes == ["Without 39 stalled months: 30 months, +1.5 attributes a month, +0.1 against home."])
        // A row with no stalled month has no such line; one of stalled months only says so after its own note.
        #expect(ability.byPlayingTime.rows[0].notes.isEmpty)
        #expect(ability.byPlayingTime.rows[1].notes == [AdvisorText.loanRecordRowNoBaseline, "All 13 of its months are stalled."])
    }

    @Test func theMeasureChoosesTheFigures() throws {
        let sheet = try sheet(.attributes)
        #expect(sheet.columns[2] == "Attributes a month")
        #expect(sheet.byLeague.rows.first.map { [$0.change, $0.baseline, $0.compared, $0.difference] }
            == ["+2.3", "+1.1", "40", "+1.2"])
        #expect(LoanRecordPresentation.measures.map(LoanRecordPresentation.measureLabel) == ["Ability", "Attributes"])
    }

    @Test func theBandsAreNamedFromTheAppsRules() throws {
        var parameters = EngineParameters.fm27
        var rules = parameters.loanOutRules.value
        var record = rules.record.value
        record.regularStartsFrom = 4
        rules.record = Parameter(record, .derived, source: "a test")
        parameters.loanOutRules = Parameter(rules, .derived, source: "a test")
        #expect(try sheet(parameters: parameters).byPlayingTime.rows.map(\.name) == ["Regular (4 or more starts a month)", "Some (1 to 3)"])
    }

    @Test func eachClubSeasonHasALeagueMenu() throws {
        let sheet = try sheet()
        let names = LoansPresentation.leagueNames(try LoanLeagueCatalog.bundled(), parameters: .fm27)
        #expect(sheet.clubSeasons.map(\.title) == ["2030/31 \u{00B7} Barnet", "2031/32 \u{00B7} Dover"])
        #expect(sheet.clubSeasons.map(\.clubSeason) == [barnet, dover])
        #expect(sheet.clubSeasons.map(\.league) == [
            LoansMenu(selected: "Sky Bet League One", choices: [LoansPresentation.notSet] + names),
            LoansMenu(selected: LoansPresentation.notSet, choices: [LoansPresentation.notSet] + names),
        ])
    }

    /// A choice from a club-season's menu sets its league; "Not set" clears it.
    @Test func aClubSeasonsMenuSetsItsLeague() throws {
        let t = try TestModel()
        let club = ClubSeason(club: "Barnet", season: Season(startYear: 2030))
        t.model.chooseClubLeague("Sky Bet League One", for: club)
        #expect(t.model.loans.clubLeagues == [club: "Sky Bet League One"])
        t.model.chooseClubLeague(LoansPresentation.notSet, for: club)
        #expect(t.model.loans.clubLeagues.isEmpty)
    }

    @Test func eachPlayerShowsHisMonths() throws {
        let player = try #require(try sheet().players.first)
        #expect(player.name == "Ade Bola")
        #expect(player.summary == "On loan: 1 month, +1.5 ability a month against home (1 compared).")
        #expect(player.months == report.players[0].months.map(AdvisorText.loanRecordMonthLine))
        #expect(player.months.count == 2)
    }

    @Test func theModelsSheetUsesItsOwnTables() async throws {
        let t = try TestModel.withLoanMonths()
        t.model.setClubLeague("Sky Bet League Two", for: ClubSeason(club: "Wallingford", season: Season(startYear: 2026)))
        await t.model.readLoanRecord()
        guard case .ready(let report) = t.model.loanRecordState else {
            Issue.record("expected the record, got \(t.model.loanRecordState)")
            return
        }
        let sheet = t.model.loanRecordSheet(report, measure: .ability)
        #expect(sheet == LoanRecordPresentation.sheet(report, measure: .ability, leagues: t.model.loanLeagues,
                                                      parameters: t.model.planParameters))
        #expect(sheet.byLeague.rows.map { [$0.name, $0.months, $0.change, $0.baseline, $0.compared, $0.difference] }
            == [["Sky Bet League Two", "3", "+2.0", "+1.0", "3", "+1.0"]])
    }

    @Test func thePanelShowsALoaneesLine() async throws {
        let t = try TestModel.withLoanMonths()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        let other = try #require(t.model.players.first { $0.name == "Tyrae Njogu" }).id
        func block(_ player: PlayerID) -> PanelBlock? {
            t.model.playerPanel(for: player)?.sections.first { $0.kind == .development }?
                .blocks.first { $0.id == "loanRecord" }
        }
        // Until the record is read there is nothing to say.
        #expect(block(treml) == nil)
        await t.model.readLoanRecord()
        let shown = try #require(block(treml))
        #expect(shown.title == PlayerPanelPresentation.loanRecordTitle)
        #expect(shown.lines == ["On loan: 3 months, +1.0 ability a month against home (3 compared)."])
        #expect(shown.link?.tab == .loanRecord && shown.link?.buttonTitle == "Loan record \u{203A}")
        // A player with no loan month has no line.
        #expect(block(other) == nil)
    }

    /// The panel's link shows the Loan record with his months open and scrolled to.
    @Test func thePanelsLinkOpensHisMonths() async throws {
        let t = try TestModel.withLoanMonths()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        await t.model.readLoanRecord()
        let link = try #require(t.model.playerPanel(for: treml)?.sections.flatMap(\.blocks)
            .first { $0.id == "loanRecord" }?.link)
        let navigation = Navigation()
        navigation.select(treml)
        navigation.follow(link, rows: [])
        #expect(navigation.tab == .loanRecord && navigation.area == .transfers)
        #expect(navigation.loanRecordOpen == [treml])
        #expect(navigation.loanRecordFocus == treml)
        navigation.toggleLoanRecordRow(treml)
        #expect(navigation.loanRecordOpen.isEmpty)
        navigation.toggleLoanRecordRow(treml)
        #expect(navigation.loanRecordOpen == [treml])
    }
}
