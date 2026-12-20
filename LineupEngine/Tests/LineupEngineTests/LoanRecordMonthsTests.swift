import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanRecordMonthsTests {
    let parameters = EngineParameters.fm27
    let ownClub = "Oxford City"

    func day(_ year: Int, _ month: Int, _ date: Int) -> Day { Day(year: year, month: month, day: date)! }

    /// A snapshot of `players` taken at `takenAt` seconds after a fixed moment (by default, later days later).
    func snapshot(day: Day, squad: Squad = .firstTeam, order: Int = 1, takenAt: Double? = nil,
                  players: [Player]) -> SquadSnapshot {
        let seconds = takenAt ?? Double(day.iso.replacingOccurrences(of: "-", with: ""))! * 100 + Double(order)
        return SquadSnapshot(squad: squad, day: day, order: order, takenAt: Date(timeIntervalSince1970: seconds),
                             includes: [], players: players)
    }

    func player(ability: Int = 100, potential: Int = 140, all: Int = 10, squad: Squad = .firstTeam,
                loanedTo: String? = nil, starts: String? = nil, minutes: String? = nil, name: String = "Ade Bola")
        -> Player {
        var player = Player.fixture(name: name, squad: squad, age: 19, all: all, currentAbility: ability,
                                    potentialAbility: potential, loanedTo: loanedTo)
        if let starts { player.extras["StatsContainer.OverallClub.Starts"] = starts }
        if let minutes { player.extras["StatsContainer.OverallClub.Minutes"] = minutes }
        return player
    }

    /// Every month counted, so a stall's days are the calendar's; `StallCloseSeasonTests` has the close season left out.
    func growth(stallDays: Int = 183) -> GrowthRules {
        var rules = EngineParameters.fm27.growthRules.value
        rules.stallOffMonths = []
        rules.stallDays = stallDays
        return rules
    }

    func months(_ snapshots: [SquadSnapshot], stallDays: Int = 183) throws -> [LoanRecordMonth] {
        LoanRecord.months(from: try LoanRecord.readings(from: snapshots, ownClub: ownClub, parameters: parameters),
                          growth: growth(stallDays: stallDays))
    }

    /// A reading on the 28th of each month from January 2030, with these abilities in turn.
    func monthly(_ abilities: [Int], potential: Int = 140) -> [SquadSnapshot] {
        abilities.enumerated().map { index, ability in
            snapshot(day: day(2030, index + 1, 28), players: [player(ability: ability, potential: potential)])
        }
    }

    @Test func theRecordsRulesAreDerivedAndListed() {
        let rules = LoanOutRules.fm27
        let record = rules.record.value
        #expect(record.someStartsFrom == 1 && record.regularStartsFrom == 3)
        #expect(record.ageBandsUpTo == [18, 20, 23, 25] && record.roomBandsFrom == [0, 10, 30])
        #expect(record.offSeasonMonths == [6, 7] && record.minimumHomeMonths == 10)
        #expect(rules.record.evidence == .derived)
        #expect(rules.all.contains { $0.name == "record" })
        #expect(rules.record.source.contains("2026-12-09-fm27-loan-record-design.md"))
    }

    @Test func aReadingCarriesWhatTheMonthsNeed() throws {
        let readings = try LoanRecord.readings(
            from: [snapshot(day: day(2030, 9, 3), players: [player(all: 12, starts: "4,041", minutes: " 1,250 ")])],
            ownClub: ownClub, parameters: parameters)
        #expect(readings.count == 1)
        let reading = try #require(readings.first)
        #expect(reading.player == PlayerID(key: PlayerID.normalise("Ade Bola")) && reading.name == "Ade Bola")
        #expect(reading.day == day(2030, 9, 3) && reading.squad == .firstTeam && reading.loanedTo == nil)
        #expect(reading.age == 19 && reading.ability == 100 && reading.potential == 140)
        #expect(reading.attributeSum == 12 * Attribute.allCases.count)
        #expect(reading.starts == 4041 && reading.minutes == 1250)
        let reach = try Reach.estimate(for: player(all: 12), parameters: parameters)
        #expect(reading.reachSeasonGrowth == reach.seasonGrowth)
    }

    @Test func blankOrMissingStatisticsReadAsNone() throws {
        let readings = try LoanRecord.readings(
            from: [snapshot(day: day(2030, 9, 3), players: [player(starts: " ")])],
            ownClub: ownClub, parameters: parameters)
        #expect(readings.first?.starts == nil && readings.first?.minutes == nil)
    }

    @Test func aPlayerWithoutProfessionalismIsNamed() {
        var missing = player()
        missing.attributes[.professionalism] = nil
        #expect(throws: RatingError.missingAttribute(player: "Ade Bola", attribute: .professionalism)) {
            try LoanRecord.readings(from: [snapshot(day: day(2030, 9, 3), players: [missing])],
                                    ownClub: ownClub, parameters: parameters)
        }
    }

    @Test func aMonthRunsFromLastReadingToLastReading() throws {
        let found = try months([snapshot(day: day(2030, 9, 3), players: [player(ability: 100)]),
                                snapshot(day: day(2030, 9, 28), players: [player(ability: 101)]),
                                snapshot(day: day(2030, 10, 30), players: [player(ability: 103)])])
        #expect(found.count == 1)
        let month = try #require(found.first)
        #expect(month.year == 2030 && month.month == 10)
        #expect(month.abilityChange == 2)
        #expect(month.situation == .home(.firstTeam))
        #expect(month.age == 19 && month.room == 39)
    }

    @Test func aMonthNeedsAReadingAtEachEnd() throws {
        // September and November, with nothing in October: no month.
        #expect(try months([snapshot(day: day(2030, 9, 28), players: [player(ability: 100)]),
                            snapshot(day: day(2030, 11, 30), players: [player(ability: 104)])]).isEmpty)
        // December to January runs across the year.
        let found = try months([snapshot(day: day(2030, 12, 28), players: [player(ability: 100)]),
                                snapshot(day: day(2031, 1, 30), players: [player(ability: 101)])])
        #expect(found.map { [$0.year, $0.month] } == [[2031, 1]])
    }

    @Test func theChangesAreTheEndLessTheStart() throws {
        let found = try months([snapshot(day: day(2030, 9, 28), players: [player(ability: 100, potential: 140, all: 10)]),
                                snapshot(day: day(2030, 10, 30), players: [player(ability: 104, potential: 140, all: 11)])])
        let month = try #require(found.first)
        #expect(month.abilityChange == 4)
        #expect(month.attributeChange == Attribute.allCases.count)
        #expect(month.potentialChanged == false)
        let reach = try Reach.estimate(for: player(ability: 100, all: 10), parameters: parameters)
        #expect(month.reachPerMonth == reach.seasonGrowth / 12)
    }

    @Test func aMonthThatChangesSituationIsNotCounted() throws {
        #expect(try months([snapshot(day: day(2030, 9, 30), players: [player()]),
                            snapshot(day: day(2030, 10, 31), players: [player(loanedTo: "Barnet")])]).isEmpty)
        let onLoan = try months([snapshot(day: day(2030, 9, 30), players: [player(loanedTo: "Barnet")]),
                                 snapshot(day: day(2030, 10, 31), players: [player(loanedTo: "Barnet")])])
        #expect(onLoan.map(\.situation) == [.onLoan(ClubSeason(club: "Barnet", season: Season(startYear: 2030)))])
    }

    @Test func aChangeOfSituationBetweenTheEndsIsNotCounted() throws {
        // Home at both ends, but at Barnet in between: not one situation.
        #expect(try months([snapshot(day: day(2030, 9, 30), players: [player()]),
                            snapshot(day: day(2030, 10, 10), players: [player(loanedTo: "Barnet")]),
                            snapshot(day: day(2030, 10, 31), players: [player()])]).isEmpty)
        // A move from the U21 to the first team is a change of situation too.
        #expect(try months([snapshot(day: day(2030, 9, 30), squad: .u21, players: [player(squad: .u21)]),
                            snapshot(day: day(2030, 10, 31), players: [player()])]).isEmpty)
    }

    @Test func aSeasonTotalThatFallsGivesNoStarts() throws {
        let fell = try months([snapshot(day: day(2030, 7, 28), players: [player(starts: "30", minutes: "2,700")]),
                               snapshot(day: day(2030, 8, 30), players: [player(starts: "2", minutes: "180")])])
        #expect(fell.count == 1)
        #expect(fell.first?.starts == nil && fell.first?.minutes == nil)
        let rose = try months([snapshot(day: day(2030, 9, 28), players: [player(starts: "10", minutes: "900")]),
                               snapshot(day: day(2030, 10, 30), players: [player(starts: "14", minutes: "1,260")])])
        #expect(rose.first?.starts == 4 && rose.first?.minutes == 360)
    }

    @Test func aFallBetweenTheEndsGivesNoStarts() throws {
        let found = try months([snapshot(day: day(2030, 9, 28), players: [player(starts: "10")]),
                                snapshot(day: day(2030, 10, 10), players: [player(starts: "1")]),
                                snapshot(day: day(2030, 10, 30), players: [player(starts: "14")])])
        #expect(found.count == 1 && found.first?.starts == nil)
    }

    @Test func startsNeedBothEndsAndOneSeason() throws {
        let missing = try months([snapshot(day: day(2030, 9, 28), players: [player()]),
                                  snapshot(day: day(2030, 10, 30), players: [player(starts: "14")])])
        #expect(missing.count == 1 && missing.first?.starts == nil)
        // June to July crosses into the next season (July belongs to it), even when the total rises.
        let across = try months([snapshot(day: day(2031, 6, 28), players: [player(starts: "10")]),
                                 snapshot(day: day(2031, 7, 30), players: [player(starts: "12")])])
        #expect(across.count == 1 && across.first?.starts == nil)
    }

    @Test func theDaysLastImportIsItsReading() throws {
        let readings = try LoanRecord.readings(
            from: [snapshot(day: day(2030, 9, 28), order: 2, players: [player(ability: 102)]),
                   snapshot(day: day(2030, 9, 28), order: 1, players: [player(ability: 101)])],
            ownClub: ownClub, parameters: parameters)
        #expect(readings.map(\.ability) == [102])
    }

    @Test func aPlayerInTwoSquadsOnOneDayIsReadOnce() throws {
        let readings = try LoanRecord.readings(
            from: [snapshot(day: day(2030, 9, 28), squad: .u21, takenAt: 2_000,
                            players: [player(ability: 103, squad: .u21)]),
                   snapshot(day: day(2030, 9, 28), squad: .firstTeam, takenAt: 1_000, players: [player(ability: 101)])],
            ownClub: ownClub, parameters: parameters)
        #expect(readings.map(\.ability) == [103])
        #expect(readings.map(\.squad) == [.u21])
    }

    @Test func aLoanedInPlayerIsLeftOut() throws {
        let readings = try LoanRecord.readings(
            from: [snapshot(day: day(2030, 9, 28),
                            players: [player(loanedTo: "OXFORD  city"), player(name: "Cal Dee")])],
            ownClub: ownClub, parameters: parameters)
        #expect(readings.map(\.name) == ["Cal Dee"])
    }

    @Test func aPlayerOfAnotherClubIsLeftOut() throws {
        // No `loanedTo`, but his club is not the own club: loaned in, as `LoanStatus.of` reads him.
        var other = player()
        other.club = "Barnet"
        let readings = try LoanRecord.readings(
            from: [snapshot(day: day(2030, 9, 28), players: [other, player(name: "Cal Dee")])],
            ownClub: ownClub, parameters: parameters)
        #expect(readings.map(\.name) == ["Cal Dee"])
    }

    @Test func readingsAndMonthsAreInPlayerThenTimeOrder() throws {
        let snapshots = [snapshot(day: day(2030, 10, 30), players: [player(name: "Zed Ay"), player(name: "Ade Bola")]),
                         snapshot(day: day(2030, 9, 28), players: [player(name: "Zed Ay"), player(name: "Ade Bola")]),
                         snapshot(day: day(2030, 11, 30), players: [player(name: "Ade Bola"), player(name: "Zed Ay")])]
        let readings = try LoanRecord.readings(from: snapshots, ownClub: ownClub, parameters: parameters)
        #expect(readings.map(\.name) == ["Ade Bola", "Ade Bola", "Ade Bola", "Zed Ay", "Zed Ay", "Zed Ay"])
        #expect(readings.map(\.day.month) == [9, 10, 11, 9, 10, 11])
        let found = LoanRecord.months(from: readings.reversed(), growth: growth())
        #expect(found.map(\.name) == ["Ade Bola", "Ade Bola", "Zed Ay", "Zed Ay"])
        #expect(found.map(\.month) == [10, 11, 10, 11])
    }

    @Test func aChangedPotentialIsFlagged() throws {
        let changed = try months([snapshot(day: day(2030, 9, 28), players: [player(ability: 100, potential: 140)]),
                                  snapshot(day: day(2030, 10, 30), players: [player(ability: 101, potential: 145)])])
        #expect(changed.first?.potentialChanged == true)
        #expect(changed.first?.room == 40)
        let same = try months([snapshot(day: day(2030, 9, 28), players: [player(ability: 100, potential: 140)]),
                               snapshot(day: day(2030, 10, 30), players: [player(ability: 101, potential: 140)])])
        #expect(same.first?.potentialChanged == false)
    }

    // MARK: Stalled months (14 December 2026)

    /// At a month's start he is below his potential and has not risen for the stall's days, by his readings up to then.
    @Test func aMonthIsStalledWhenHeHasNotRisenForTheStallsDays() throws {
        // Flat at 100 from 28 January: the month from 28 July begins 181 days on, the one from 28 August 212.
        let found = try months(monthly(Array(repeating: 100, count: 10)))
        #expect(found.map(\.month) == [2, 3, 4, 5, 6, 7, 8, 9, 10])
        #expect(found.map(\.isStalled) == [false, false, false, false, false, false, false, true, true])
        // The days are the rule's: at 181 the month from 28 July is stalled too, at 182 it is not.
        #expect(try months(monthly(Array(repeating: 100, count: 10)), stallDays: 181).map(\.isStalled)
                == [false, false, false, false, false, false, true, true, true])
        #expect(try months(monthly(Array(repeating: 100, count: 10)), stallDays: 182).map(\.isStalled)
                == [false, false, false, false, false, false, false, true, true])
    }

    /// The month he rises in is still stalled, read as it was at its start; the next is not.
    @Test func aRiseEndsTheStallForTheMonthsAfter() throws {
        let found = try months(monthly([100, 100, 100, 100, 100, 100, 100, 100, 101, 101, 101]))
        #expect(found.map(\.month) == [2, 3, 4, 5, 6, 7, 8, 9, 10, 11])
        #expect(found.map(\.isStalled) == [false, false, false, false, false, false, false, true, false, false])
        #expect(found[7].abilityChange == 1)
    }

    /// A rise is dated from the first reading that shows it, not the last before it: with months between the two, a
    /// stall is never called early.
    @Test func aRiseIsDatedFromTheFirstReadingThatShowsIt() throws {
        // 100 on 28 January, then nothing until 101 on 28 May, and flat from there to December.
        let snapshots = [snapshot(day: day(2030, 1, 28), players: [player(ability: 100)])]
            + (5...12).map { snapshot(day: day(2030, $0, 28), players: [player(ability: 101)]) }
        let found = try months(snapshots)
        #expect(found.map(\.month) == [6, 7, 8, 9, 10, 11, 12])
        // The month from 28 November begins 184 days after 28 May; the one from 28 October, 153.
        #expect(found.map(\.isStalled) == [false, false, false, false, false, false, true])
    }

    /// A fall is not a rise: a player who dropped a point and then stayed flat has not risen since his first reading,
    /// and one who rose and fell back has not risen above where he stands since before the rise.
    @Test func aFallInAbilityIsNotARise() throws {
        let fallen = try months(monthly([101] + Array(repeating: 100, count: 9)))
        #expect(fallen.map(\.isStalled) == [false, false, false, false, false, false, false, true, true])
        // 100, up to 101 in March, back to 100 in April and flat: at 100 he was last lower never, so the months from
        // 28 August on are stalled as if the rise had not been.
        let back = try months(monthly([100, 100, 101, 100, 100, 100, 100, 100, 100, 100]))
        #expect(back.map(\.isStalled) == [false, false, false, false, false, false, false, true, true])
        // While he stands at 101 the rise counts: the month from 28 March began the day it first showed.
        #expect(back[2].abilityChange == -1 && !back[2].isStalled)
    }

    @Test func aPlayerAtHisPotentialIsNeverStalled() throws {
        #expect(try months(monthly(Array(repeating: 100, count: 10), potential: 100)).allSatisfy { !$0.isStalled })
        #expect(try months(monthly(Array(repeating: 100, count: 10), potential: 101)).contains { $0.isStalled })
    }
}
