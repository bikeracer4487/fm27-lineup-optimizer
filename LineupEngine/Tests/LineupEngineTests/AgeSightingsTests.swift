import Foundation
import Testing
@testable import LineupEngine

/// A player's birthday, which FMRTE does not give, read from the days the imports showed him at each age (the
/// owner's choice of 1 January 2027).
@Suite struct AgeSightingsTests {
    func d(_ y: Int, _ m: Int, _ day: Int) -> Day { Day(year: y, month: m, day: day)! }

    func seen(_ sightings: [(Int, Day)]) -> AgeSightings {
        var ages = AgeSightings()
        for (age, day) in sightings { ages.see(age: age, on: day) }
        return ages
    }

    @Test func theFirstAndLastDayAtEachAgeAreKeptInAnyOrder() {
        let days = [(16, d(2034, 9, 1)), (16, d(2035, 2, 3)), (17, d(2035, 2, 4)), (17, d(2035, 7, 18)), (16, d(2034, 8, 2))]
        let ages = seen(days)
        #expect(ages.seen[16] == AgeSightings.Span(first: d(2034, 8, 2), last: d(2035, 2, 3)))
        #expect(ages.seen[17] == AgeSightings.Span(first: d(2035, 2, 4), last: d(2035, 7, 18)))
        #expect(seen(days.reversed()) == ages)
    }

    @Test func theBirthdayIsBetweenTheLastDayYoungerAndTheFirstAtHisAge() {
        // Seen at 16 on 3 February and at 17 the next day: his birthday is 4 February.
        #expect(seen([(16, d(2035, 2, 3)), (17, d(2035, 2, 4))]).lastBirthday(at: 17, gapDaysAtMost: 62) == d(2035, 2, 4))
        // Seen at 16 on 1 February and next at 17 on 15 February: one of the 14 days from the 2nd, taken as the 8th.
        #expect(seen([(16, d(2035, 2, 1)), (17, d(2035, 2, 15))]).lastBirthday(at: 17, gapDaysAtMost: 62) == d(2035, 2, 8))
        // Later sightings at 17 and earlier ones at 16 change nothing.
        #expect(seen([(16, d(2034, 8, 1)), (16, d(2035, 2, 3)), (17, d(2035, 2, 4)), (17, d(2035, 7, 18))])
            .lastBirthday(at: 17, gapDaysAtMost: 62) == d(2035, 2, 4))
    }

    @Test func aBirthdayTheImportsDoNotShowIsNotKnown() {
        // Never seen a year younger: he joined at this age.
        #expect(seen([(17, d(2035, 2, 4))]).lastBirthday(at: 17, gapDaysAtMost: 62) == nil)
        // The imports are too far apart to say: 63 days, against 62 at the most.
        let apart = seen([(16, d(2035, 1, 1)), (17, d(2035, 3, 5))])
        #expect(apart.lastBirthday(at: 17, gapDaysAtMost: 62) == nil)
        #expect(apart.lastBirthday(at: 17, gapDaysAtMost: 63) == d(2035, 2, 2))
        // Seen younger on or after the first day at his age: the record is not one player's, and says nothing.
        #expect(seen([(16, d(2035, 2, 10)), (17, d(2035, 2, 4))]).lastBirthday(at: 17, gapDaysAtMost: 62) == nil)
        // Asked of an age he has not been seen at.
        #expect(seen([(16, d(2035, 2, 3)), (17, d(2035, 2, 4))]).lastBirthday(at: 18, gapDaysAtMost: 62) == nil)
    }

    /// With no birthday shown, the first day he was seen at his age still bounds the next: he had turned it by then,
    /// so he turns a year older within a year of it.
    @Test func theFirstSightingBoundsTheNextBirthday() {
        #expect(seen([(17, d(2035, 2, 1)), (17, d(2035, 7, 18))]).nextBirthdayAtTheLatest(at: 17) == d(2036, 2, 1))
        #expect(seen([(17, d(2035, 2, 1))]).nextBirthdayAtTheLatest(at: 18) == nil)
        // A leap day's year on is the last of February.
        #expect(seen([(17, d(2036, 2, 29))]).nextBirthdayAtTheLatest(at: 17) == d(2037, 2, 28))
    }

    @Test func twoRecordsOfOnePlayerAreMerged() {
        var held = seen([(17, d(2035, 2, 10)), (17, d(2035, 7, 18))])
        let older = seen([(16, d(2034, 8, 2)), (16, d(2035, 2, 3)), (17, d(2035, 2, 4))])
        let changed = held.merge(older)
        #expect(changed && held == seen([(16, d(2034, 8, 2)), (16, d(2035, 2, 3)), (17, d(2035, 2, 4)), (17, d(2035, 7, 18))]))
        // Merging what it already holds changes nothing, and says so.
        let again = held.merge(older)
        #expect(!again)
    }

    @Test func theKeptImportsAreReadForEveryPlayer() {
        func kid(_ age: Int) -> Player { Player.fixture(name: "Kid", age: age, currentAbility: 100, potentialAbility: 150) }
        let other = Player.fixture(name: "Other", age: 25, currentAbility: 100, potentialAbility: 100)
        func kept(_ day: Day, _ players: [Player]) -> SquadSnapshot {
            SquadSnapshot(squad: .u21, day: day, order: 0, takenAt: Date(timeIntervalSince1970: 0), includes: [], players: players)
        }
        let found = AgeSightings.read(from: [kept(d(2035, 2, 4), [kid(17)]), kept(d(2035, 2, 3), [kid(16), other]),
                                             kept(d(2035, 7, 18), [kid(17), other])])
        #expect(found[kid(17).id] == seen([(16, d(2035, 2, 3)), (17, d(2035, 2, 4)), (17, d(2035, 7, 18))]))
        #expect(found[other.id] == seen([(25, d(2035, 2, 3)), (25, d(2035, 7, 18))]))
        #expect(found.count == 2 && AgeSightings.read(from: []).isEmpty)
    }

    @Test func itIsSavedAndReadBack() throws {
        let ages = seen([(16, d(2035, 2, 3)), (17, d(2035, 2, 4))])
        #expect(try JSONDecoder().decode(AgeSightings.self, from: JSONEncoder().encode(ages)) == ages)
    }
}

/// Staying counts a youth squad's worth to a player of 17 only until he turns 18.
extension LoanGrowthTests {
    /// 17, ability 110 of 160, Professionalism 15.
    func kid(_ squad: Squad = .u21, age: Int = 17) -> Player {
        var player = Player.fixture(name: "Kid", age: age, attributes: [.professionalism: 15], currentAbility: 110,
                                    potentialAbility: 160)
        player.squad = squad
        player.extras["StatsContainer.OverallClub.Starts"] = "0"
        return player
    }

    var kidBid: LoanBid { LoanBid(player: 1, playerName: "Kid", club: 5, length: "End of season", canPlayInCups: true) }

    func born(_ last: Day) -> AgeSightings {
        var ages = AgeSightings()
        ages.see(age: 16, on: last.adding(days: -1))
        ages.see(age: 17, on: last)
        return ages
    }

    /// In July staying runs the 304 days from 1 August 2035 to 31 May 2036.
    func stay(_ player: Player, ages: AgeSightings?) throws -> LoanStaying {
        try LoanCandidates.staying(player, bid: kidBid, asOf: d(2035, 7, 18), rules: rules, history: lastSeason(player, started: []),
                                   ages: ages)
    }

    @Test func theU21sWorthToASeventeenYearOldStopsAtHisBirthday() throws {
        let p = kid()
        // Born 4 February: 18 on 4 February 2036, 187 days into the 304.
        let found = try stay(p, ages: born(d(2035, 2, 4)))
        let young = grown(age: 17, room: 50, professionalism: 15, added: r.atHomeU21Young, starts: 0, months: 187 / 30.4375)
        let older = grown(age: 17, room: 50 - young, professionalism: 15, added: r.atHomeU21, starts: 0, months: 117 / 30.4375)
        #expect(abs(found.ability - (young + older)) < 1e-9)
        #expect(found.young == .until(d(2036, 2, 4), age: 18))
        // It is less than the whole season at the young rate, which is what is counted when the birthday is not known.
        let all = try stay(p, ages: nil)
        #expect(abs(all.ability - grown(age: 17, room: 50, professionalism: 15, added: r.atHomeU21Young, starts: 0, months: 304 / 30.4375)) < 1e-9)
        #expect(all.young == .birthdayNotKnown(age: 17) && found.ability < all.ability - 1)
        #expect(try stay(p, ages: AgeSightings()).young == .birthdayNotKnown(age: 17))
    }

    /// His birthday is not shown, but he was first seen at 17 on 1 February 2035: he is 18 by 1 February 2036 at the
    /// latest, 184 days into the 304, and the younger worth is counted no further (the review's finding of
    /// 1 January 2027: it was counted to the end of May).
    @Test func withNoBirthdayShownTheFirstSightingAtHisAgeEndsTheYoungerWorth() throws {
        let p = kid()
        var ages = AgeSightings()
        ages.see(age: 17, on: d(2035, 2, 1))
        let found = try stay(p, ages: ages)
        let young = grown(age: 17, room: 50, professionalism: 15, added: r.atHomeU21Young, starts: 0, months: 184 / 30.4375)
        let older = grown(age: 17, room: 50 - young, professionalism: 15, added: r.atHomeU21, starts: 0, months: 120 / 30.4375)
        #expect(abs(found.ability - (young + older)) < 1e-9)
        #expect(found.young == .byAtTheLatest(d(2036, 2, 1), age: 18))
        // First seen at 17 on 10 June 2035: the bound is past the end of May, and nothing is known to say.
        var late = AgeSightings()
        late.see(age: 17, on: d(2035, 6, 10))
        #expect(try stay(p, ages: late).young == .birthdayNotKnown(age: 17))
    }

    @Test func theU18sWorthStopsThereToo() throws {
        let p = kid(.u18)
        let found = try stay(p, ages: born(d(2035, 2, 4)))
        let young = grown(age: 17, room: 50, professionalism: 15, added: r.atHomeU18, starts: 0, months: 187 / 30.4375)
        let older = grown(age: 17, room: 50 - young, professionalism: 15, added: r.atHomeU21, starts: 0, months: 117 / 30.4375)
        #expect(abs(found.ability - (young + older)) < 1e-9 && found.young == .until(d(2036, 2, 4), age: 18))
    }

    @Test func aBirthdayOutsideTheMonthsChangesNothing() throws {
        let p = kid()
        let whole = grown(age: 17, room: 50, professionalism: 15, added: r.atHomeU21Young, starts: 0, months: 304 / 30.4375)
        // Born 10 June: 17 all season, and nothing to say.
        let late = try stay(p, ages: born(d(2035, 6, 10)))
        #expect(abs(late.ability - whole) < 1e-9 && late.young == nil)
        // Born 20 July 2034 by the imports, so 18 before the season starts: the older worth throughout.
        let early = try stay(p, ages: born(d(2034, 7, 20)))
        #expect(abs(early.ability - grown(age: 17, room: 50, professionalism: 15, added: r.atHomeU21, starts: 0, months: 304 / 30.4375)) < 1e-9)
        #expect(early.young == .until(d(2035, 7, 20), age: 18))
    }

    @Test func otherAgesAndTheFirstTeamSquadAreNotTouched() throws {
        // At 16 he is 17 or under all season whatever his birthday; at 18 the worth is the older one already.
        for age in [16, 18] {
            let p = kid(age: age)
            var ages = AgeSightings()
            ages.see(age: age - 1, on: d(2035, 2, 3)); ages.see(age: age, on: d(2035, 2, 4))
            let found = try stay(p, ages: ages), plain = try stay(p, ages: nil)
            #expect(found.young == nil && found.ability == plain.ability)
        }
        // The first-team squad's worth does not turn on his age.
        let first = kid(.firstTeam)
        let dated = try stay(first, ages: born(d(2035, 2, 4))), plain = try stay(first, ages: nil)
        #expect(dated == plain && plain.young == nil)
    }

    @Test func theWordsForHisBirthday() {
        // No tense: the day may have passed by the time it is read, when an import still shows him at 17.
        #expect(AdvisorText.loanYoungAtHome(.until(d(2036, 2, 4), age: 18), squad: .u21)
            == "His 18th birthday is about 4 Feb 2036, going by your imports: the U21s are counted as worth less to him from then.")
        #expect(AdvisorText.loanYoungAtHome(.until(d(2036, 2, 4), age: 18), squad: .u18)
            == "His 18th birthday is about 4 Feb 2036, going by your imports: the U18s are counted as worth less to him from then.")
        #expect(AdvisorText.loanYoungAtHome(.byAtTheLatest(d(2036, 2, 1), age: 18), squad: .u21)
            == "His 18th birthday is by 1 Feb 2036 at the latest, going by your imports: the U21s are counted as worth less to him from then.")
        #expect(AdvisorText.loanYoungAtHome(.birthdayNotKnown(age: 17), squad: .u21)
            == "Your imports do not show his birthday, so the U21s are counted at their worth to a 17-year-old throughout.")
    }
}
