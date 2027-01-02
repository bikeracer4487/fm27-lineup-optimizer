import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanRecordReportTests {
    let rules = LoanOutRules.fm27.record.value
    let leagues: LoanLeagueCatalog
    let season = Season(startYear: 2030)

    init() throws { leagues = try LoanLeagueCatalog.bundled() }

    func day(_ year: Int, _ month: Int, _ date: Int = 15) -> Day { Day(year: year, month: month, day: date)! }

    func reading(_ name: String, on day: Day, ability: Int, room: Int = 40, age: Int = 19,
                 attributeSum: Int = 600, loanedTo: String? = nil, squad: Squad = .firstTeam, starts: Int? = nil,
                 growth: Double = 6) -> LoanRecordReading {
        LoanRecordReading(player: PlayerID(key: PlayerID.normalise(name)), name: name, day: day, squad: squad,
                          loanedTo: loanedTo, age: age, ability: ability, potential: ability + room,
                          attributeSum: attributeSum, starts: starts, minutes: nil, reachSeasonGrowth: growth)
    }

    /// One counted month of `name` ending on the 15th of `month`: a reading a month before and one on the day, with
    /// `change` ability and `attributes` on the sum of attributes; starts read as `starts` more than at its start.
    func month(_ name: String, _ year: Int, _ month: Int, change: Int, attributes: Int = 0, age: Int = 19,
               room: Int = 40, loanedTo: String? = nil, starts: Int? = nil) -> [LoanRecordReading] {
        let start = month == 1 ? day(year - 1, 12) : day(year, month - 1)
        return [reading(name, on: start, ability: 100, room: room, age: age, loanedTo: loanedTo,
                        starts: starts.map { _ in 5 }),
                reading(name, on: day(year, month), ability: 100 + change, room: room - change, age: age,
                        attributeSum: 600 + attributes, loanedTo: loanedTo, starts: starts.map { 5 + $0 })]
    }

    /// `count` home months of different players ending in October 2030, each of `change` ability.
    func homeMonths(_ count: Int, change: Int = 1, attributes: Int = 0, age: Int = 19, room: Int = 40,
                    ending: Int = 10, prefix: String = "Home") -> [LoanRecordReading] {
        (0..<count).flatMap {
            month("\(prefix) \(age) \(room) \(ending) \($0)", 2030, ending, change: change, attributes: attributes,
                  age: age, room: room)
        }
    }

    func report(_ readings: [LoanRecordReading], imports: Int = 5,
                clubLeagues: [ClubSeason: String]? = nil) -> LoanRecordReport {
        LoanRecord.report(readings: readings, imports: imports,
                          clubLeagues: clubLeagues ?? [ClubSeason(club: "Barnet", season: season): "Sky Bet League One"],
                          leagues: leagues, rules: rules, growth: EngineParameters.fm27.growthRules.value)
    }

    @Test func aGroupUnderTheMinimumGivesNoBaseline() throws {
        let loan = month("Ade Bola", 2030, 10, change: 2, loanedTo: "Barnet")
        let nine = try #require(report(homeMonths(9) + loan).byLeague.first)
        #expect(nine.ability.months == 1 && nine.ability.change == 2)
        #expect(nine.ability.baseline == nil && nine.ability.difference == nil && nine.ability.monthsWithBaseline == 0)
        let ten = try #require(report(homeMonths(10) + loan).byLeague.first)
        #expect(ten.ability.baseline == 1 && ten.ability.difference == 1 && ten.ability.monthsWithBaseline == 1)
    }

    @Test func theDifferenceIsAgainstTheSameGroup() throws {
        let home = homeMonths(10, change: 1, attributes: 4)
            + homeMonths(1, change: 1, age: 24) + homeMonths(9, change: 0, age: 24, prefix: "Other")
        let loan = month("Ade Bola", 2030, 10, change: 2, attributes: 3, loanedTo: "Barnet")
        let row = try #require(report(home + loan).byLeague.first)
        #expect(row.ability.baseline == 1.0 && row.ability.difference == 1.0)
        #expect(row.attributes.change == 3 && row.attributes.baseline == 4 && row.attributes.difference == -1)
        let older = try #require(report(home + month("Ade Bola", 2030, 10, change: 2, age: 24, loanedTo: "Barnet"))
            .byLeague.first)
        #expect(abs(try #require(older.ability.baseline) - 0.1) < 1e-12)
        #expect(abs(try #require(older.ability.difference) - 1.9) < 1e-12)
        // A room of 10 to 29 is another group: no baseline from the 30-and-over months.
        let narrow = try #require(report(home + month("Ade Bola", 2030, 10, change: 2, room: 20, loanedTo: "Barnet"))
            .byLeague.first)
        #expect(narrow.ability.baseline == nil)
    }

    @Test func theOffSeasonIsItsOwnGroup() throws {
        let july = homeMonths(10, change: 3, ending: 7)
        let october = month("Ade Bola", 2030, 10, change: 2, loanedTo: "Barnet")
        #expect(report(july + october).byLeague.first?.ability.baseline == nil)
        // A loan month ending in June: one ending in July would span two seasons, and so two club seasons.
        let inJune = month("Ade Bola", 2030, 6, change: 2, loanedTo: "Barnet")
        #expect(report(july + inJune).byLeague.first?.ability.baseline == 3)
        // June and July are one group.
        let summer = homeMonths(5, change: 1, ending: 6) + homeMonths(5, change: 3, ending: 7)
        #expect(report(summer + inJune).byLeague.first?.ability.baseline == 2)
    }

    @Test func theOldestAndThoseAboveTheirPotentialHaveGroups() throws {
        let old = homeMonths(10, change: -1, age: 27)
        let thirty = month("Ade Bola", 2030, 10, change: 0, age: 30, loanedTo: "Barnet")
        #expect(report(old + thirty).byLeague.first?.ability.baseline == -1)
        let above = homeMonths(10, change: 0, room: -5)
        let some = month("Ade Bola", 2030, 10, change: 1, room: 5, loanedTo: "Barnet")
        #expect(report(above + some).byLeague.first?.ability.baseline == 0)
        // 18 and 19 are two groups.
        #expect(report(homeMonths(10, age: 18) + month("Ade Bola", 2030, 10, change: 1, loanedTo: "Barnet"))
            .byLeague.first?.ability.baseline == nil)
    }

    @Test func aLoanAtAClubWithNoLeagueIsNotSet() {
        let readings = month("Ade Bola", 2030, 10, change: 1, loanedTo: "Barnet")
            + month("Cal Dent", 2030, 10, change: 3, loanedTo: "Kelty Hearts")
        let built = report(readings)
        #expect(built.byLeague.map(\.key) == [.league("Sky Bet League One"), .leagueNotSet])
        #expect(built.byLeague.first?.ability.months == 1 && built.byLeague.first?.ability.change == 1)
        #expect(built.byLeague.last?.ability.months == 1 && built.byLeague.last?.ability.change == 3)
        // Both count by playing time.
        #expect(built.byPlayingTime.map(\.key) == [.startsNotKnown])
        #expect(built.byPlayingTime.first?.ability.months == 2)
        #expect(report(month("Ade Bola", 2030, 10, change: 1, loanedTo: "Barnet")).byLeague.map(\.key)
            == [.league("Sky Bet League One")])
    }

    @Test func leaguesAreOrderedByLevel() {
        let readings = month("A", 2030, 10, change: 1, loanedTo: "Kelty Hearts")
            + month("B", 2030, 10, change: 1, loanedTo: "Barnet")
            + month("C", 2030, 10, change: 1, loanedTo: "Crewe")
            + month("D", 2030, 10, change: 1, loanedTo: "Vizela")
        let built = report(readings, clubLeagues: [
            ClubSeason(club: "Barnet", season: season): "Sky Bet League One",
            ClubSeason(club: "Crewe", season: season): "Sky Bet League Two",
            ClubSeason(club: "Vizela", season: season): "Abroad: Fairly Good (100 to 119)"])
        // The Fairly Good band, placed at 110, and League One, 110, are both level 11, so by name.
        #expect(built.byLeague.map(\.key) == [.league("Abroad: Fairly Good (100 to 119)"), .league("Sky Bet League One"),
                                              .league("Sky Bet League Two"), .leagueNotSet])
    }

    @Test func playingTimeBandsSplitAtOneAndThree() {
        let readings = month("A", 2030, 10, change: 1, loanedTo: "Barnet", starts: 0)
            + month("B", 2030, 10, change: 1, loanedTo: "Barnet", starts: 1)
            + month("C", 2030, 10, change: 1, loanedTo: "Barnet", starts: 2)
            + month("D", 2030, 10, change: 1, loanedTo: "Barnet", starts: 3)
            + month("E", 2030, 10, change: 1, loanedTo: "Barnet", starts: 5)
            + month("F", 2030, 10, change: 1, loanedTo: "Barnet")
            + homeMonths(10, change: 1)
        let rows = report(readings).byPlayingTime
        #expect(rows.map(\.key) == [.playingTime(.regular), .playingTime(.some), .playingTime(.none), .startsNotKnown])
        #expect(rows.map(\.ability.months) == [2, 2, 1, 1])
        // Home months are not banded.
        #expect(rows.map(\.ability.months).reduce(0, +) == 6)
    }

    @Test func eachFigureCountsItsMonthsAndPlayers() throws {
        let ade = [reading("Ade Bola", on: day(2030, 8), ability: 100, loanedTo: "Barnet"),
                   reading("Ade Bola", on: day(2030, 9), ability: 102, room: 38, attributeSum: 604, loanedTo: "Barnet"),
                   reading("Ade Bola", on: day(2030, 10), ability: 103, room: 37, attributeSum: 606, loanedTo: "Barnet")]
        let cal = month("Cal Dent", 2030, 10, change: 4, attributes: 8, age: 24, loanedTo: "Barnet")
        let built = report(ade + cal + homeMonths(10, change: 1, attributes: 2), imports: 7)
        #expect(built.imports == 7 && built.loanMonths == 3 && built.homeMonths == 10)
        #expect(built.firstDay == day(2030, 8) && built.lastDay == day(2030, 10))
        let row = try #require(built.byLeague.first)
        #expect(row.ability == LoanRecordFigure(months: 3, players: 2, change: 7.0 / 3, baseline: 1,
                                                monthsWithBaseline: 2, difference: 0.5))
        #expect(row.attributes == LoanRecordFigure(months: 3, players: 2, change: 14.0 / 3, baseline: 2,
                                                   monthsWithBaseline: 2, difference: 1))
        #expect(row.figure(.ability) == row.ability && row.figure(.attributes) == row.attributes)
        // Only players with a loan month, by name, with all their months.
        #expect(built.players.map(\.name) == ["Ade Bola", "Cal Dent"])
        let first = try #require(built.players.first)
        #expect(first.months.map(\.month.month) == [9, 10])
        #expect(first.months.map(\.league) == ["Sky Bet League One", "Sky Bet League One"])
        #expect(first.months.map(\.abilityBaseline) == [1, 1] && first.months.map(\.attributeBaseline) == [2, 2])
        #expect(built.players.last?.months.first?.abilityBaseline == nil)
    }

    @Test func aPlayersHomeMonthsAreListedWithoutABaseline() throws {
        let readings = [reading("Ade Bola", on: day(2030, 8), ability: 100),
                        reading("Ade Bola", on: day(2030, 9), ability: 101, room: 39),
                        reading("Ade Bola", on: day(2030, 10), ability: 102, room: 38, loanedTo: "Barnet"),
                        reading("Ade Bola", on: day(2030, 11), ability: 103, room: 37, loanedTo: "Barnet")]
            + homeMonths(10)
        let built = report(readings)
        let ade = try #require(built.players.first)
        #expect(built.players.count == 1)
        #expect(ade.months.map(\.month.month) == [9, 11])
        #expect(ade.months.first?.league == nil && ade.months.first?.abilityBaseline == nil)
        #expect(ade.months.last?.league == "Sky Bet League One" && ade.months.last?.abilityBaseline != nil)
        // His home month counts towards the baseline.
        #expect(built.homeMonths == 11)
    }

    @Test func theClubSeasonsCarryTheirLeague() {
        let readings = [reading("A", on: day(2030, 7, 20), ability: 100, loanedTo: "Barnet"),
                        reading("A", on: day(2031, 5, 2), ability: 100, loanedTo: "Barnet"),
                        reading("B", on: day(2030, 9, 1), ability: 100, loanedTo: "Barnet"),
                        reading("A", on: day(2031, 8, 3), ability: 100, loanedTo: "Barnet"),
                        reading("B", on: day(2030, 10, 4), ability: 100, loanedTo: "Kelty Hearts"),
                        reading("C", on: day(2030, 10, 4), ability: 100)]
        let built = report(readings)
        #expect(built.clubSeasons == [
            ClubSeasonLine(clubSeason: ClubSeason(club: "Barnet", season: season), league: "Sky Bet League One",
                           firstDay: day(2030, 7, 20), lastDay: day(2031, 5, 2), players: 2),
            ClubSeasonLine(clubSeason: ClubSeason(club: "Kelty Hearts", season: season), league: nil,
                           firstDay: day(2030, 10, 4), lastDay: day(2030, 10, 4), players: 1),
            ClubSeasonLine(clubSeason: ClubSeason(club: "Barnet", season: Season(startYear: 2031)), league: nil,
                           firstDay: day(2031, 8, 3), lastDay: day(2031, 8, 3), players: 1)])
    }

    @Test func anEmptyRecordHasNoRows() {
        let built = report([], imports: 0)
        #expect(built.imports == 0 && built.firstDay == nil && built.lastDay == nil)
        #expect(built.loanMonths == 0 && built.homeMonths == 0)
        #expect(built.byLeague.isEmpty && built.byPlayingTime.isEmpty && built.clubSeasons.isEmpty
            && built.players.isEmpty)
    }

    @Test func theSameReadingsInAnotherOrderGiveTheSameReport() {
        let readings = month("A", 2030, 10, change: 1, loanedTo: "Barnet", starts: 2)
            + month("B", 2030, 10, change: 2, attributes: 5, loanedTo: "Kelty Hearts")
            + homeMonths(12, change: 1, attributes: 3)
        #expect(report(readings) == report(readings.reversed()))
    }

    // MARK: Stalled months (14 December 2026)

    /// A row keeps its figure over every month and carries a second without the stalled ones.
    @Test func aRowCarriesItsFigureWithoutTheStalledMonths() throws {
        // On loan at Barnet and flat at 100 on the 15th of each month, August 2030 to June 2031: ten months, and
        // those from 15 February on (184 days after 15 August) are stalled: the four ending March to June.
        let days = [(2030, 8), (2030, 9), (2030, 10), (2030, 11), (2030, 12), (2031, 1), (2031, 2), (2031, 3), (2031, 4),
                    (2031, 5), (2031, 6)]
        let stuck = days.map { reading("Stuck Lad", on: day($0.0, $0.1), ability: 100, loanedTo: "Barnet", starts: 0) }
        let growing = month("Ade Bola", 2030, 10, change: 2, loanedTo: "Barnet", starts: 4)
        let found = report(homeMonths(10) + stuck + growing)
        let row = try #require(found.byLeague.first)
        #expect(row.ability.months == 11 && row.stalledMonths == 4)
        let without = try #require(row.abilityWithoutStalled)
        #expect(without.months == 7 && without.players == 2)
        #expect(abs(without.change - 2.0 / 7) < 1e-12)
        #expect(try #require(row.attributesWithoutStalled).months == 7)
        // His own months say which.
        let lad = try #require(found.players.first { $0.name == "Stuck Lad" })
        #expect(lad.months.map(\.month.isStalled) == [false, false, false, false, false, false, true, true, true, true])
        // The playing-time row he is in carries it too; a row with no stalled month has no second figure.
        let none = try #require(found.byPlayingTime.first { $0.key == .playingTime(.none) })
        #expect(none.stalledMonths == 4 && none.abilityWithoutStalled?.months == 6)
        let regular = try #require(found.byPlayingTime.first { $0.key == .playingTime(.regular) })
        #expect(regular.stalledMonths == 0 && regular.abilityWithoutStalled == nil && regular.attributesWithoutStalled == nil)
    }

    /// A row whose every month is stalled says how many and has no figure without them.
    @Test func aRowOfStalledMonthsOnlyHasNoSecondFigure() throws {
        let days = [(2030, 8), (2030, 9), (2030, 10), (2030, 11), (2030, 12), (2031, 1), (2031, 2), (2031, 3), (2031, 4)]
        // At Barnet to February, then at Woking: Woking's only months are stalled ones.
        let stuck = days.map { reading("Stuck Lad", on: day($0.0, $0.1), ability: 100,
                                       loanedTo: $0 >= (2031, 3) ? "Woking" : "Barnet", starts: 0) }
        let found = report(stuck, clubLeagues: [ClubSeason(club: "Barnet", season: season): "Sky Bet League One",
                                                ClubSeason(club: "Woking", season: season): "Sky Bet League Two"])
        let woking = try #require(found.byLeague.first { $0.key == .league("Sky Bet League Two") })
        #expect(woking.ability.months == 1 && woking.stalledMonths == 1)
        #expect(woking.abilityWithoutStalled == nil && woking.attributesWithoutStalled == nil)
    }
    // MARK: What was expected of a loan (P62)

    func expected(abilityAtStart: Int? = 112) -> [PlayerID: [ClubSeason: LoanExpectation]] {
        [PlayerID(key: PlayerID.normalise("Lad")): [ClubSeason(club: "Barnet", season: Season(startYear: 2035)):
            LoanExpectation(club: "Barnet", startsAMonth: 3.4, growth: 9, staying: 4, months: 9, day: day(2035, 7, 1),
                            abilityAtStart: abilityAtStart)]]
    }

    func loanReadings() -> [LoanRecordReading] {
        [reading("Lad", on: day(2035, 7, 15), ability: 112, loanedTo: "Barnet"),
         reading("Lad", on: day(2035, 9, 30), ability: 115, loanedTo: "Barnet", starts: 6),
         reading("Lad", on: day(2035, 12, 31), ability: 119, loanedTo: "Barnet", starts: 19)]
    }

    func report(_ readings: [LoanRecordReading], expecting: [PlayerID: [ClubSeason: LoanExpectation]]) -> LoanRecordReport {
        LoanRecord.report(readings: readings, imports: 3, clubLeagues: [:], leagues: leagues, rules: rules,
                          growth: EngineParameters.fm27.growthRules.value, expectations: expecting)
    }

    @Test func aLoansExpectationIsSetAgainstWhatHeGot() throws {
        // No two of his readings are a month apart, so he has no counted month: he is listed for his expectation.
        let lad = try #require(report(loanReadings(), expecting: expected()).players.first)
        let line = try #require(lad.expectations.first)
        #expect(lad.expectations.count == 1 && line.clubSeason == ClubSeason(club: "Barnet", season: Season(startYear: 2035)))
        #expect(line.growth == 7)
        // 19 starts over the four whole months from 1 August to 31 December.
        #expect(line.startsAMonth == 19.0 / 4)
        #expect(line.isRunning)
        #expect(line.expected.growth == 9)
    }

    /// Another squad imported alone on a later day does not end his loan: it is running while his last reading there
    /// is the last of any player of his own squad (until 1 January 2027 the record's last day decided, and the line
    /// said "He had").
    @Test func anotherSquadImportedLaterDoesNotEndHisLoan() throws {
        let other = reading("Senior", on: day(2036, 1, 4), ability: 150, squad: .u21)
        let line = try #require(report(loanReadings() + [other], expecting: expected()).players
            .first { $0.name == "Lad" }?.expectations.first)
        #expect(line.isRunning)
        // One of his own squad read later without him: he has gone, and the loan is over.
        let mate = reading("Mate", on: day(2036, 1, 4), ability: 150)
        let ended = try #require(report(loanReadings() + [mate], expecting: expected()).players
            .first { $0.name == "Lad" }?.expectations.first)
        #expect(!ended.isRunning)
    }

    /// Back from his loan and moved to another squad, which alone is imported afterwards: a later reading of him at
    /// home ends the loan, whichever squad it is in (the review's finding of 1 January 2027).
    @Test func aLaterReadingOfHimAtHomeInAnotherSquadEndsHisLoan() throws {
        let away = [reading("Lad", on: day(2035, 7, 15), ability: 112, loanedTo: "Barnet", squad: .u21),
                    reading("Lad", on: day(2035, 12, 31), ability: 119, loanedTo: "Barnet", squad: .u21, starts: 19)]
        let running = try #require(report(away, expecting: expected()).players.first?.expectations.first)
        #expect(running.isRunning)
        let home = reading("Lad", on: day(2036, 1, 4), ability: 119, squad: .firstTeam)
        let ended = try #require(report(away + [home], expecting: expected()).players.first?.expectations.first)
        #expect(!ended.isRunning)
    }

    @Test func aLoanThatHasEndedIsNoLongerRunning() throws {
        let home = reading("Lad", on: day(2036, 6, 15), ability: 121)
        let line = try #require(report(loanReadings() + [home], expecting: expected()).players.first?.expectations.first)
        #expect(!line.isRunning && line.growth == 7)
    }

    @Test func withNoAbilityKeptHisFirstReadingThereIsTheStart() throws {
        var readings = loanReadings()
        readings[0] = reading("Lad", on: day(2035, 7, 15), ability: 110, loanedTo: "Barnet")
        #expect(report(readings, expecting: expected(abilityAtStart: nil)).players.first?.expectations.first?.growth == 9)
        #expect(report(readings, expecting: expected(abilityAtStart: 112)).players.first?.expectations.first?.growth == 7)
    }

    @Test func noExpectationNoLineAndStartsNeedAMonth() throws {
        #expect(report(loanReadings(), expecting: [:]).players.isEmpty)
        // Under a month from 1 August, or no starts shown: the growth alone.
        let early = Array(loanReadings().prefix(1)) + [reading("Lad", on: day(2035, 8, 20), ability: 113, loanedTo: "Barnet", starts: 3)]
        #expect(report(early, expecting: expected()).players.first?.expectations.first?.startsAMonth == nil)
        // An expectation for a club he has no reading at gives no line.
        let elsewhere = loanReadings().map { reading("Lad", on: $0.day, ability: $0.ability, loanedTo: "Crewe", starts: $0.starts) }
        #expect(report(elsewhere, expecting: expected()).players.allSatisfy { $0.expectations.isEmpty })
    }
}
