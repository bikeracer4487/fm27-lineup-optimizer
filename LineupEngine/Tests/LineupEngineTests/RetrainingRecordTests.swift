import Foundation
import Testing
@testable import LineupEngine

/// The record of how long retraining has taken, read from the kept imports (13 December 2026).
@Suite struct RetrainingRecordTests {
    let rules = EngineParameters.fm27.retrainingRecordRules.value
    let start = Day(iso: "2030-01-01")!
    let lb = Position.defenderLeft

    private func day(_ offset: Int) -> Day { start.adding(days: offset) }

    /// A player called `name` rated `rating` at left back.
    private func player(_ name: String = "Alice", _ rating: Int, age: Int = 19, versatility: Int = 10,
                        loanedTo: String? = nil, club: String? = "Oxford City") -> Player {
        Player.fixture(name: name, age: age, attributes: [.versatility: versatility], familiarity: [lb: rating],
                       club: club, loanedTo: loanedTo)
    }

    private func snapshot(_ offset: Int, _ players: [Player], squad: Squad = .firstTeam, order: Int = 1) -> SquadSnapshot {
        SquadSnapshot(squad: squad, day: day(offset), order: order, takenAt: Date(timeIntervalSince1970: Double(offset * 86_400 + order)),
                      includes: [], players: players)
    }

    /// Alice at left back on each (day, rating).
    private func series(_ points: [(Int, Int)], name: String = "Alice", age: Int = 19) -> [RetrainingReading] {
        RetrainingRecord.readings(from: points.map { snapshot($0.0, [player(name, $0.1, age: age)]) }, ownClub: "Oxford City")
    }

    private func report(_ readings: [RetrainingReading], retrainings: [PastRetraining] = [],
                        confirmed: [ConfirmedLineup] = [], players: [Player] = [],
                        names: [PlayerID: String] = [:]) throws -> RetrainingRecordReport {
        try RetrainingRecord.report(readings: readings, imports: 0, retrainings: retrainings, confirmed: confirmed,
                                    players: players, names: names, parameters: .fm27)
    }

    private func spells(_ points: [(Int, Int)]) throws -> [RetrainingSpell] {
        try report(series(points)).spells.filter { $0.position == lb }
    }

    // MARK: Readings

    @Test func aPlayerIsReadOnceADayFromTheDaysLastImportAndNotWhileOnLoan() {
        let readings = RetrainingRecord.readings(from: [
            snapshot(0, [player("Alice", 1)], order: 1), snapshot(0, [player("Alice", 2)], order: 2),
            snapshot(7, [player("Alice", 3), player("Bob", 5, loanedTo: "Barnet"), player("Carl", 5, loanedTo: "Oxford City", club: "Leeds")]),
        ], ownClub: "Oxford City")
        #expect(readings.map(\.name) == ["Alice", "Alice"])
        #expect(readings.map { $0.familiarity[.defenderLeft] } == [2, 3])
        #expect(readings[0].age == 19 && readings[0].versatility == 10 && readings[0].day == day(0))
    }

    @Test func aPlayerWithNoVersatilityIsStillRead() {
        var blank = player("Alice", 4)
        blank.attributes[.versatility] = nil
        let readings = RetrainingRecord.readings(from: [snapshot(0, [blank])], ownClub: "Oxford City")
        #expect(readings.count == 1 && readings[0].versatility == nil)
    }

    // MARK: Spells

    @Test func aSpellRunsFromTheReadingBeforeTheFirstRiseToTheLastRise() throws {
        let found = try spells([(0, 1), (7, 1), (14, 2), (21, 3), (28, 4), (35, 4)])
        #expect(found.count == 1)
        let spell = try #require(found.first)
        #expect(spell.from == 1 && spell.to == 4 && spell.start == day(7) && spell.end == day(28))
        #expect(spell.age == 19 && spell.versatility == 10 && spell.name == "Alice")
        #expect(abs(spell.pointsPerWeek - 1.0) < 1e-12)
        #expect(!spell.wasRetraining && spell.starts == 0)
    }

    @Test func aGapOfMoreThanEightWeeksWithNoRiseEndsTheSpell() throws {
        // 56 days with no rise keeps it one spell; 57 splits it, and each half is then under three points.
        let one = try spells([(0, 1), (7, 3), (63, 5)])
        #expect(one.map { [$0.from, $0.to] } == [[1, 5]])
        let two = try spells([(0, 1), (7, 3), (64, 3), (71, 5)])
        #expect(two.isEmpty)
        let both = try spells([(0, 1), (14, 4), (80, 4), (94, 7)])
        #expect(both.map { [$0.from, $0.to] } == [[4, 7], [1, 4]])   // the newest first
    }

    @Test func aRiseMoreThanEightWeeksAfterTheLastStartsANewSpell() throws {
        // Flat at day 40, then a rise at day 70: 63 days after the last rise. The first spell (two points) is not
        // listed; the second runs from the flat reading before its rise.
        let found = try spells([(0, 1), (7, 3), (40, 3), (70, 6)])
        #expect(found.map { [$0.from, $0.to] } == [[3, 6]])
        #expect(found.first?.start == day(40) && found.first?.end == day(70))
        // 56 days after the last rise is still the same spell.
        #expect(try spells([(0, 1), (7, 3), (40, 3), (63, 6)]).map { [$0.from, $0.to] } == [[1, 6]])
    }

    @Test func aRiseBetweenReadingsMoreThanEightWeeksApartIsInNoSpell() throws {
        // A player back from a loan: nothing read of him for 120 days. When in them he gained is not known.
        #expect(try spells([(0, 1), (14, 4), (134, 8)]).map { [$0.from, $0.to] } == [[1, 4]])
        #expect(try spells([(0, 1), (120, 5)]).isEmpty)
        // A spell can start again after it.
        #expect(try spells([(0, 1), (120, 5), (134, 8)]).map { [$0.from, $0.to] } == [[5, 8]])
    }

    @Test func aPlayerInTwoSquadsImportsOnOneDayIsReadFromTheLater() {
        let readings = RetrainingRecord.readings(from: [
            SquadSnapshot(squad: .u21, day: day(0), order: 1, takenAt: Date(timeIntervalSince1970: 100), includes: [],
                          players: [player("Alice", 2)]),
            SquadSnapshot(squad: .firstTeam, day: day(0), order: 1, takenAt: Date(timeIntervalSince1970: 200), includes: [],
                          players: [player("Alice", 5)]),
        ], ownClub: "Oxford City")
        #expect(readings.map { $0.familiarity[.defenderLeft] } == [5])
    }

    @Test func aFallInsideASpellDoesNotEndItAndTheGainIsTheLastLessTheFirst() throws {
        let found = try spells([(0, 2), (7, 4), (14, 3), (21, 6)])
        #expect(found.map { [$0.from, $0.to] } == [[2, 6]])
    }

    @Test func aSpellIsListedFromThreePointsOverTwoWeeks() throws {
        #expect(try spells([(0, 1), (14, 3)]).isEmpty)                       // two points
        #expect(try spells([(0, 1), (13, 4)]).isEmpty)                       // thirteen days
        #expect(try spells([(0, 1), (14, 4)]).count == 1)
    }

    @Test func startsAreTheConfirmedLineUpsAtThePositionInsideTheSpell() throws {
        let readings = series([(0, 1), (14, 2), (28, 4)])
        let id = try #require(readings.first).player
        func lineup(_ offset: Int, _ slot: SlotID) -> ConfirmedLineup {
            ConfirmedLineup(fixture: FixtureID("f\(offset)"), date: day(offset), starters: [slot: id])
        }
        let confirmed = [lineup(0, .D_L), lineup(7, .D_L), lineup(21, .D_L), lineup(28, .D_R), lineup(35, .D_L)]
        let spell = try #require(try report(readings, confirmed: confirmed).spells.first)
        // After the start day up to the end day, at left back: day 7 and day 21.
        #expect(spell.starts == 2)
    }

    @Test func aSpellThatOverlapsOneOfTheOwnersRetrainingsIsMarked() throws {
        let readings = series([(0, 1), (14, 2), (28, 4)])
        let id = try #require(readings.first).player
        func past(_ from: Int, _ to: Int?, _ position: Position = .defenderLeft) -> PastRetraining {
            PastRetraining(player: id, position: position, acceptedOn: day(from), endedOn: to.map(day), observations: [])
        }
        #expect(try report(readings, retrainings: [past(20, nil)]).spells.first?.wasRetraining == true)
        #expect(try report(readings, retrainings: [past(-30, -1)]).spells.first?.wasRetraining == false)
        #expect(try report(readings, retrainings: [past(29, nil)]).spells.first?.wasRetraining == false)
        #expect(try report(readings, retrainings: [past(0, nil, .defenderRight)]).spells.first?.wasRetraining == false)
    }

    // MARK: The owner's retrainings

    private func run(_ observations: [(Int, Int)], ended: Int? = nil, age: Int = 19, name: String = "Alice",
                     position: Position? = nil) -> (PastRetraining, Player) {
        let p = player(name, observations.last?.1 ?? 1, age: age)
        let seen = observations.map { FamiliarityObservation(day: day($0.0), familiarity: $0.1) }
        return (PastRetraining(player: p.id, position: position ?? lb, acceptedOn: day(observations.first?.0 ?? 0),
                               endedOn: ended.map(day), observations: seen), p)
    }

    @Test func aRetrainingCountsForAPaceFromSixWeeks() throws {
        let short = run([(0, 1), (41, 2)]), long = run([(0, 1), (42, 4)])
        #expect(try report([], retrainings: [short.0], players: [short.1]).runs.isEmpty)
        let found = try #require(try report([], retrainings: [long.0], players: [long.1]).runs.first)
        #expect(found.from == 1 && found.to == 4 && found.start == day(0) && found.end == day(42))
        #expect(abs(found.pointsPerWeek - 0.5) < 1e-12)
        #expect(found.isUnderWay && found.name == "Alice" && found.age == 19 && found.versatility == 10)
    }

    @Test func oneThatNeverMovedOrFellBackCountsAsNothingAWeekAndOneReadingGivesNone() throws {
        let still = run([(0, 3), (70, 3)], ended: 70), fell = run([(0, 3), (70, 2)]), once = run([(0, 3)])
        let found = try report([], retrainings: [still.0, fell.0, once.0], players: [still.1]).runs
        #expect(found.map(\.pointsPerWeek) == [0, 0])
        #expect(found.contains { !$0.isUnderWay })
    }

    @Test func theEstimatesPaceIsThePointsToSolidOverItsWeeks() throws {
        let (retraining, alice) = run([(0, 1), (70, 6)])
        let found = try #require(try report([], retrainings: [retraining], players: [alice]).runs.first)
        let weeks = try #require(try Training.estimatedWeeks(for: alice, learning: lb, from: 1, parameters: .fm27))
        let solid = EngineParameters.fm27.depthSolidFamiliarity.value
        #expect(abs(try #require(found.estimatedPointsPerWeek) - Double(solid - 1) / Double(weeks)) < 1e-12)
        // A player no longer held, or one who started at solid, has no estimate to set beside his pace.
        #expect(try report([], retrainings: [retraining], players: []).runs.first?.estimatedPointsPerWeek == nil)
        let atSolid = run([(0, solid), (70, solid + 2)])
        #expect(try report([], retrainings: [atSolid.0], players: [atSolid.1]).runs.first?.estimatedPointsPerWeek == nil)
    }

    @Test func aPlayerNoLongerHeldIsNamedFromTheNamesHandedInAndHisAgeFromHisReadings() throws {
        let (retraining, alice) = run([(0, 1), (70, 6)])
        let readings = RetrainingRecord.readings(from: [snapshot(0, [player("Alice", 1, age: 23)])], ownClub: "Oxford City")
        let found = try #require(try report(readings, retrainings: [retraining], names: [alice.id: "Alice Kept"]).runs.first)
        #expect(found.name == "Alice Kept" && found.age == 23)
        let unknown = try #require(try report([], retrainings: [retraining]).runs.first)
        #expect(unknown.age == nil && unknown.name == alice.id.key)
    }

    // MARK: Age bands

    @Test func theBandsEndAtTwentyTwentyFourAndTwentyNine() {
        let bands = RetrainingRecord.bands(rules)
        #expect(bands.map(\.upToAge) == [20, 24, 29, nil])
        #expect([20, 21, 24, 25, 29, 30, 16, 40].map { RetrainingRecord.band(ofAge: $0, rules: rules).upToAge }
            == [20, 24, 24, 29, 29, nil, 20, nil])
        #expect(bands.enumerated().map { AdvisorText.name($0.element, after: $0.offset == 0 ? nil : bands[$0.offset - 1].upToAge) }
            == ["20 or under", "21 to 24", "25 to 29", "30 or over"])
    }

    @Test func aBandsPaceIsTheMiddleOneAndIsMeasuredFromFive() throws {
        // Paces of 0.1, 0.2, 0.3, 0.4 a week for players of 19: the middle is the mean of the middle two.
        var four: [(PastRetraining, Player)] = []
        for (index, gain) in [1, 2, 3, 4].enumerated() { four.append(run([(0, 1), (70, 1 + gain)], name: "P\(index)")) }
        let r4 = try report([], retrainings: four.map(\.0), players: four.map(\.1))
        let young4 = try #require(r4.runBands.first { $0.band.upToAge == 20 })
        #expect(young4.count == 4 && abs(young4.pointsPerWeek - 0.25) < 1e-12)
        #expect(r4.paces.measured(forAge: 19, rules: rules) == nil)
        // A fifth, at 1.0 a week: the middle is now 0.3, and the band is measured.
        let fifth = run([(0, 1), (70, 11)], name: "P5")
        let r5 = try report([], retrainings: (four + [fifth]).map(\.0), players: (four + [fifth]).map(\.1))
        let measured = try #require(r5.paces.measured(forAge: 19, rules: rules))
        #expect(measured.count == 5 && abs(measured.pointsPerWeek - 0.3) < 1e-12)
        #expect(r5.paces.measured(forAge: 21, rules: rules) == nil)
        // A band nobody is in is still listed, with none.
        #expect(r5.runBands.map(\.count) == [5, 0, 0, 0])
        // The spells' bands are worked out the same way and set no pace.
        #expect(r5.spellBands.map(\.count) == [0, 0, 0, 0])
    }

    @Test func thePacesRoundTripAndNoneHasNoBand() throws {
        let paces = RetrainingPaces(bands: [BandPace(band: AgeBand(upToAge: 20), count: 6, pointsPerWeek: 0.2,
                                                     estimatedPointsPerWeek: 0.4),
                                            BandPace(band: AgeBand(upToAge: nil), count: 1, pointsPerWeek: 0.1,
                                                     estimatedPointsPerWeek: nil)])
        let back = try JSONDecoder().decode(RetrainingPaces.self, from: try JSONEncoder().encode(paces))
        #expect(back == paces)
        #expect(RetrainingPaces.none.bands.isEmpty && RetrainingPaces.none.measured(forAge: 19, rules: rules) == nil)
        #expect(paces.measured(forAge: 35, rules: rules) == nil)             // one is not five
    }

    // MARK: Order and the rules

    @Test func theListsAreNewestFirstThenByName() throws {
        let a = run([(0, 1), (70, 6)], name: "Zed"), b = run([(0, 1), (70, 6)], name: "Amy"), c = run([(0, 1), (84, 6)], name: "Mid")
        let found = try report([], retrainings: [a.0, b.0, c.0], players: [a.1, b.1, c.1]).runs
        #expect(found.map(\.name) == ["Mid", "Amy", "Zed"])
    }

    @Test func theRulesAreListedAndABadOneIsAProblem() {
        let p = EngineParameters.fm27.retrainingRecordRules
        #expect(p.value == RetrainingRecordRules(spellGapDays: 56, spellMinimumPoints: 3, spellMinimumDays: 14,
                                                 retrainingMinimumDays: 42, bandMinimum: 5, bandUpToAges: [20, 24, 29]))
        #expect(p.evidence == .derived && p.source.contains("2026-12-13-fm27-retraining-under-way-record-and-advice-design.md"))
        #expect(EngineParameters.fm27.all.contains { $0.name == "retrainingRecordRules" })
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
        func broken(_ change: (inout RetrainingRecordRules) -> Void) -> [String] {
            var q = EngineParameters.fm27
            var value = q.retrainingRecordRules.value
            change(&value)
            q.retrainingRecordRules = Parameter(value, .derived, source: "test")
            return FitnessModel.problems(in: q).filter { $0.contains("retrainingRecordRules") }
        }
        #expect(broken { $0.spellGapDays = 0 }.count == 1)
        #expect(broken { $0.spellMinimumPoints = 0 }.count == 1)
        #expect(broken { $0.spellMinimumDays = 0 }.count == 1)
        #expect(broken { $0.retrainingMinimumDays = 0 }.count == 1)
        #expect(broken { $0.bandMinimum = 0 }.count == 1)
        #expect(broken { $0.bandUpToAges = [24, 20] }.count == 1)
        #expect(broken { $0.bandUpToAges = [] }.isEmpty)
        #expect(MemoryLayout<EngineParameters>.size <= 1024)
    }

    // MARK: The Record tab's words

    @Test func theRecordsWordsSayWhenAndWhetherABandSetsTheWeeks() {
        let rules = EngineParameters.fm27.retrainingRecordRules.value
        #expect(AdvisorText.recordDay(Day(iso: "2031-03-03")!) == "3 Mar 2031")
        let band = AgeBand(upToAge: 20)
        #expect(AdvisorText.bandStanding(BandPace(band: band, count: 0, pointsPerWeek: 0, estimatedPointsPerWeek: nil), rules: rules)
            == "None yet: the estimate from earlier versions of the game stands")
        #expect(AdvisorText.bandStanding(BandPace(band: band, count: 2, pointsPerWeek: 0.2, estimatedPointsPerWeek: nil), rules: rules)
            == "2 of the 5 needed: the estimate from earlier versions of the game stands")
        #expect(AdvisorText.bandStanding(BandPace(band: band, count: 5, pointsPerWeek: 0.2, estimatedPointsPerWeek: nil), rules: rules)
            == "Sets the weeks for players of this age")
        #expect(AdvisorText.bandStanding(BandPace(band: band, count: 5, pointsPerWeek: 0, estimatedPointsPerWeek: nil), rules: rules)
            == "Half or more of them gained nothing, so no weeks are given for players of this age")
        let intro = AdvisorText.retrainingRecordIntro(rules)
        #expect(intro.count == 3 && intro[1].contains("6 weeks or more") && intro[1].contains("has 5")
            && intro[2].contains("3 points or more"))
        #expect(AdvisorText.noRetrainingRuns(rules) == "None of your retrainings has run 6 weeks yet.")
        #expect(AdvisorText.retrainingRecordUnreadable(["a.json", "b.json"])
            == "2 kept imports could not be read and are left out of the retraining record: a.json, b.json.")
        #expect(AdvisorText.retrainingRecordUnreadable(["a.json"])
            == "1 kept import could not be read and is left out of the retraining record: a.json.")
    }

    @Test func aRunsAndASpellsNotesSayWhereWhenAndWhose() throws {
        let run = RetrainingRun(player: PlayerID(key: "a"), name: "A", position: .striker, from: 3, to: 6,
                                start: Day(iso: "2030-09-01")!, end: Day(iso: "2031-03-03")!, age: 19, versatility: 12,
                                starts: 4, isUnderWay: true, pointsPerWeek: 0.11, estimatedPointsPerWeek: 0.5)
        #expect(AdvisorText.retrainingRunNote(run) == "Striker, under way since 1 Sep 2030")
        let ended = RetrainingRun(player: run.player, name: "A", position: .defenderLeft, from: 3, to: 6, start: run.start,
                                  end: run.end, age: 19, versatility: 12, starts: 4, isUnderWay: false, pointsPerWeek: 0.11,
                                  estimatedPointsPerWeek: nil)
        #expect(AdvisorText.retrainingRunNote(ended) == "Left back, 1 Sep 2030 to 3 Mar 2031")
        func spell(_ own: Bool) -> RetrainingSpell {
            RetrainingSpell(player: run.player, name: "A", position: .striker, from: 3, to: 9, start: run.start, end: run.end,
                            age: 19, versatility: nil, starts: 0, wasRetraining: own, pointsPerWeek: 0.23)
        }
        #expect(AdvisorText.retrainingSpellNote(spell(false)) == "Striker, 1 Sep 2030 to 3 Mar 2031")
        #expect(AdvisorText.retrainingSpellNote(spell(true)) == "Striker, 1 Sep 2030 to 3 Mar 2031, one of your retrainings")
    }

    /// A slot may be chosen for a natural, and kept after he becomes one (19 December 2026): the weeks at 20 are no
    /// pace of learning.
    @Test func weeksAtNaturalDoNotCountInAPace() throws {
        let natural = run([(0, 20), (70, 20)])
        #expect(try report([], retrainings: [natural.0], players: [natural.1]).runs.isEmpty)
        let kept = run([(0, 10), (70, 20), (140, 20), (210, 20)])
        let found = try #require(try report([], retrainings: [kept.0], players: [kept.1]).runs.first)
        #expect(found.from == 10 && found.to == 20 && found.end == day(70) && abs(found.pointsPerWeek - 1) < 1e-12)
    }

    /// The bands' paces give the weeks to solid, so only the way to solid counts in them: a place chosen for a player is
    /// kept after that. The runs themselves are listed as they went.
    @Test func aBandsPaceIsCountedOnlyAsFarAsSolid() throws {
        // 8 to solid (12) in ten weeks, then a long stay at 16: 0.4 points a week to the first reading at solid.
        let kept = run([(0, 8), (70, 12), (140, 16), (350, 16)])
        // Started past solid: listed, and in no band.
        let past = run([(0, 15), (70, 15)], name: "Beth")
        let r = try report([], retrainings: [kept.0, past.0], players: [kept.1, past.1])
        #expect(r.runs.count == 2)
        let young = try #require(r.runBands.first)
        #expect(young.count == 1 && abs(young.pointsPerWeek - 0.4) < 1e-12)
    }
}
