import Testing
@testable import LineupEngine

/// The loan and staying estimate since 1 January 2027 (P57; docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md,
/// section 6). The figures here were worked out apart from the engine, with the design's numbers.
@Suite struct LoanGrowthTests {
    let rules = EngineParameters.fm27.loanOutRules.value
    var r: LoanGrowthRules { rules.growth.value }

    func near(_ got: Double, _ want: Double) -> Bool { abs(got - want) <= 0.02 }

    func grown(age: Int = 18, room: Double = 45, professionalism: Int = 13, added: Double = 0, perStart: Double = 0.19,
               starts: Double = 3.2, months: Double = 9) -> Double {
        LoanCandidates.grown(age: age, room: room, professionalism: professionalism, added: added, perStart: perStart,
                             startsAMonth: starts, months: months, rules: r)
    }

    @Test func theNumbersAreTheDesigns() {
        #expect(r == LoanGrowthRules(perStart: 0.19, perStartALevel: 0.067, mostStarts: 4, youngToAge: 18,
                                     youngBase: -0.39, olderBase: -0.64, perRoom: 0.036, roomCounted: 40,
                                     perProfessionalism: 0.056, professionalismFrom: 13,
                                     atHomeFirstTeam: 0.18, atHomeU21: 0.02, atHomeU21Young: 0.63, atHomeU18: 1.01,
                                     measuredToMonth: 4, measuredToDay: 30, seasonReadFromMatches: 6,
                                     levelWithin: 1, birthdayGapDaysAtMost: 62))
        #expect(rules.growth.evidence == .fm27Measured)
    }

    @Test func onLoanByTheLeague() {
        // 18, room 45, Professionalism 13, nine months.
        #expect(near(grown(), 14.07))
        #expect(near(grown(perStart: 0.257, starts: 3.1), 15.56))   // a league above
        #expect(near(grown(perStart: 0.056, starts: 4.4), 11.01))   // two below, its starts stopped at 4
    }

    @Test func professionalismMovesIt() {
        #expect(near(grown(professionalism: 9), 12.29))
        #expect(near(grown(professionalism: 17), 15.84))
        #expect(grown(professionalism: 13) > grown(professionalism: 12))
    }

    @Test func roomPastFortyAddsNothing() {
        #expect(grown(room: 80) == grown(room: 100))
        #expect(near(grown(room: 80), 14.92))
        // Under 40 every point counts.
        #expect(grown(room: 30) < grown(room: 35))
    }

    @Test func theSeasonIsWorkedAMonthAtATime() {
        // 21, room 5, four starts: 0.30 in the first month and less in each after, as his room shrinks. Nine flat
        // months would give 2.70.
        #expect(near(grown(age: 21, room: 5, starts: 4), 2.34))
        // A part month counts in proportion.
        #expect(near(grown(months: 4.5), 7.43))
        #expect(grown(months: 0) == 0)
    }

    @Test func neverBelowNothingNorAboveHisRoom() {
        #expect(grown(age: 22, room: 2, starts: 0) == 0)
        #expect(grown(room: -3, starts: 4) == 0)
        #expect(grown(room: 0, starts: 4) == 0)
        #expect(grown(age: 17, room: 1, starts: 4, months: 10) == 1)
        #expect(grown(room: 45, starts: 4, months: 0.5).isFinite)
    }

    @Test func atHomeBySquadAndAge() {
        #expect(near(grown(added: r.atHomeU21, starts: 0), 9.36))
        #expect(near(grown(age: 17, room: 50, added: r.atHomeU21Young, starts: 0), 14.93))
        #expect(near(grown(age: 17, room: 50, added: r.atHomeU18, starts: 0), 18.07))
        #expect(near(grown(age: 19, room: 35, added: r.atHomeFirstTeam, starts: 2), 9.21))
    }

    @Test func growthReadsTheLeagueAndProfessionalism() {
        func growth(_ ability: Int, tier: Int, professionalism: Int = 13) -> LoanGrowth {
            LoanCandidates.growth(age: 18, ability: ability, potential: ability + 45, professionalism: professionalism,
                                  tier: tier, startsAMonth: 3.2, months: 9, rules: rules)
        }
        // 115 is League One's, tier 3.
        #expect(near(growth(115, tier: 3).ability, 14.07) && growth(115, tier: 3).perStart == 0.19)
        #expect(abs(growth(115, tier: 2).perStart - 0.257) < 1e-9)
        #expect(abs(growth(115, tier: 4).perStart - 0.123) < 1e-9)
        #expect(abs(growth(115, tier: 5).perStart - 0.056) < 1e-9)
        #expect(near(growth(115, tier: 3, professionalism: 17).ability, 15.84))
        // Under 84 the league makes no difference.
        #expect(growth(70, tier: 7).perStart == 0.19 && growth(70, tier: 5).perStart == 0.19)
    }
    // MARK: His starts here, and staying in July (1 January 2027)

    func d(_ y: Int, _ m: Int, _ day: Int) -> Day { Day(year: y, month: m, day: day)! }

    func homePlayer(starts: String? = "0", joined: String? = nil, loanedTo: String? = nil) -> Player {
        var player = Player.fixture(name: "Rotated", age: 20, attributes: [.professionalism: 17], currentAbility: 161,
                                    potentialAbility: 187, loanedTo: loanedTo)
        player.extras["StatsContainer.OverallClub.Starts"] = starts
        player.extras["JoinedClubDate"] = joined
        return player
    }

    /// 60 competitive lineups of 2034/35, every five days from 3 August 2034 to 25 May 2035; he started those numbered in `started`.
    func lastSeason(_ player: Player, started: Set<Int>, extra: [ConfirmedLineup] = []) -> StartHistory {
        StartHistory((0..<60).map { n in
            ConfirmedLineup(fixture: FixtureID("s\(n)"), date: d(2034, 8, 3).adding(days: n * 5),
                            starters: [.D_L: started.contains(n) ? player.id : PlayerID(key: "other")])
        } + extra)
    }

    func reading(_ day: Day, injured: Bool = false, loanedTo: String? = nil) -> FitnessReading {
        FitnessReading(day: day, jadedness: 0, condition: 100, sharpness: 100, isInjured: injured, includes: [],
                       loanedTo: loanedTo, loanKnown: true)
    }

    /// His starts as a share of the confirmed matches he could play in, times the club's confirmed matches a month:
    /// the 60 lineups fall in ten months, six a month.
    @Test func inJulyHisStartsHereAreLastSeasons() {
        let p = homePlayer()
        let history = lastSeason(p, started: Set(0..<34))
        let july = LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: history, friendlies: [], rules: r)
        #expect(abs(july.aMonth - 34.0 / 60 * 6) < 1e-9 && july.fromLastSeason)
        // A friendly he started in July is no start of last season's, nor one left out of it.
        let friendly = ConfirmedLineup(fixture: FixtureID("f"), date: d(2034, 8, 1), starters: [.D_L: p.id])
        let with = lastSeason(p, started: Set(0..<34), extra: [friendly])
        #expect(LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: with, friendlies: [FixtureID("f")], rules: r) == july)
        #expect(LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: with, friendlies: [], rules: r).aMonth > july.aMonth)
    }

    @Test func oneWhoJoinedInJanuaryIsCountedFromThen() {
        let p = homePlayer(joined: "1/1/2035")
        // Lineups 31 to 59 are dated from 5 January: he started 15 of those 29.
        let found = LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: lastSeason(p, started: Set(31..<46)), friendlies: [], rules: r)
        #expect(abs(found.aMonth - 15.0 / 29 * 6) < 1e-9 && found.fromLastSeason)
        // One who joined this summer had no season here.
        let new = homePlayer(joined: "7/1/2035")
        #expect(LoanCandidates.homeStarts(new, asOf: d(2035, 7, 18), history: lastSeason(new, started: []), friendlies: [], rules: r)
            == HomeStarts(aMonth: 0, fromLastSeason: true))
    }

    /// The owner's choice of 1 January 2027: a player back from half a season on loan is not judged on the matches
    /// played while he was away. Before it 15 starts read 1.5 a month, over the calendar months from 1 August.
    @Test func matchesHeWasAwayOrInjuredForAreLeftOut() {
        let p = homePlayer()
        let history = lastSeason(p, started: Set(31..<46))
        // On loan at Luton from the first import to the end of December, back on 1 January.
        let away = [reading(d(2034, 8, 1), loanedTo: "Luton"), reading(d(2035, 1, 1))]
        let back = LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: history, friendlies: [], readings: away,
                                             ownClub: "Oxford City", rules: r)
        #expect(abs(back.aMonth - 15.0 / 29 * 6) < 1e-9 && back.fromLastSeason)
        // With no reading he is taken to have been here all season: 15 of 60.
        #expect(abs(LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: history, friendlies: [], rules: r).aMonth - 1.5) < 1e-9)
        // Injured from 1 January to 19 February: lineups 31 to 39 are left out, and he started 34 of the other 51.
        let hurt = [reading(d(2034, 8, 1)), reading(d(2035, 1, 1), injured: true), reading(d(2035, 2, 19))]
        let fit = lastSeason(p, started: Set(0..<31).union(40..<43))
        #expect(abs(LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: fit, friendlies: [], readings: hurt,
                                              ownClub: "Oxford City", rules: r).aMonth - 34.0 / 51 * 6) < 1e-9)
    }

    /// A handful of matches says little: fewer than six he could play in count as six.
    @Test func aFewMatchesAreNotAFullShare() {
        let p = homePlayer(joined: "5/12/2035")
        // Lineups 57 to 59 are dated from 15 May: he started all three.
        let found = LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: lastSeason(p, started: [57, 58, 59]), friendlies: [], rules: r)
        #expect(abs(found.aMonth - 3.0 / 6 * 6) < 1e-9)
    }

    /// Months with no lineup confirmed, as on a holiday run, do not lower the rate.
    @Test func monthsWithNothingConfirmedDoNotCount() {
        let p = homePlayer()
        // Only the 30 lineups from 3 August to 26 December are confirmed: five months, six a month.
        let half = StartHistory((0..<30).map { n in
            ConfirmedLineup(fixture: FixtureID("s\(n)"), date: d(2034, 8, 3).adding(days: n * 5),
                            starters: [.D_L: n < 17 ? p.id : PlayerID(key: "other")])
        })
        let found = LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: half, friendlies: [], rules: r)
        #expect(abs(found.aMonth - 17.0 / 30 * 6) < 1e-9)
    }

    /// One who was out on loan last season started nothing here, and one on loan now has no starts here to count.
    @Test func aPlayerWhoWasAwayHasNoStartsHereAndNoError() {
        let back = homePlayer()
        let none = LoanCandidates.homeStarts(back, asOf: d(2035, 7, 18), history: lastSeason(back, started: []), friendlies: [], rules: r)
        #expect(none == HomeStarts(aMonth: 0, fromLastSeason: true))
        let away = homePlayer(loanedTo: "Luton")
        #expect(LoanCandidates.homeStarts(away, asOf: d(2035, 7, 18), history: lastSeason(away, started: Set(0..<34)), friendlies: [], rules: r).aMonth == 0)
    }

    /// With no lineup of last season confirmed his starts are not known, which is not the same as none.
    @Test func withNothingOfLastSeasonConfirmedHisStartsAreNotKnown() throws {
        let p = homePlayer()
        let found = LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: StartHistory([]), friendlies: [], rules: r)
        #expect(found == HomeStarts(aMonth: 0, basis: .noRecord) && !found.fromLastSeason)
        let bid = LoanBid(player: 1, playerName: "Rotated", club: 5, length: "End of season", canPlayInCups: true)
        let staying = try LoanCandidates.staying(p, bid: bid, asOf: d(2035, 7, 18), rules: rules)
        #expect(staying.startsAMonth == 0 && staying.startsNotOnRecord && !staying.startsFromLastSeason)
        #expect(AdvisorText.loanStaying(staying).hasSuffix("months, with no match of last season confirmed to count his starts from."))
        // With last season on record and no start in it, it is none.
        let none = try LoanCandidates.staying(p, bid: bid, asOf: d(2035, 7, 18), rules: rules,
                                              history: lastSeason(p, started: []))
        #expect(!none.startsNotOnRecord && AdvisorText.loanStaying(none).hasSuffix("with no starts for you last season."))
    }

    @Test func inTheSeasonAndInJuneFMRTEsStartsAreReadAsBefore() {
        let history = lastSeason(homePlayer(), started: Set(0..<34))
        // 10 starts from 1 August to 3 January, 155 days.
        let january = LoanCandidates.homeStarts(homePlayer(starts: "10"), asOf: d(2035, 1, 3), history: history, friendlies: [], rules: r)
        #expect(abs(january.aMonth - 10 / (155 / 30.4375)) < 1e-9 && !january.fromLastSeason)
        // In June FMRTE still holds last season's total: 34 over the 303 days to 31 May.
        let june = LoanCandidates.homeStarts(homePlayer(starts: "34"), asOf: d(2035, 6, 10), history: StartHistory([]), friendlies: [], rules: r)
        #expect(abs(june.aMonth - 34 / (303 / 30.4375)) < 1e-9 && !june.fromLastSeason)
    }

    /// Early in a new season FMRTE's starts say little: last season's are still read until six competitive matches
    /// of the new one are confirmed, as the matches test reads last season until then (the review's finding of
    /// 1 January 2027: without it the advice flipped on 2 August, in the loan window).
    @Test func earlyInTheNewSeasonLastSeasonsStartsStillCount() {
        let p = homePlayer(starts: "1")
        func history(thisSeason count: Int) -> StartHistory {
            lastSeason(p, started: Set(0..<34), extra: (0..<count).map { n in
                ConfirmedLineup(fixture: FixtureID("n\(n)"), date: d(2035, 8, 5).adding(days: n * 5), starters: [.D_L: p.id])
            })
        }
        let rate = 34.0 / 60 * 6
        // 10 August 2035, two matches in: last season's rate.
        let early = LoanCandidates.homeStarts(p, asOf: d(2035, 8, 10), history: history(thisSeason: 2), friendlies: [], rules: r)
        #expect(abs(early.aMonth - rate) < 1e-9 && early.fromLastSeason)
        // 5 September, six matches in: FMRTE's starts for this season, over a month at the least.
        let later = LoanCandidates.homeStarts(homePlayer(starts: "5"), asOf: d(2035, 9, 5), history: history(thisSeason: 6),
                                              friendlies: [], rules: r)
        #expect(abs(later.aMonth - 5 / (35 / 30.4375)) < 1e-9 && !later.fromLastSeason)
        // With no lineup of last season at all (a first season), FMRTE's are all there is.
        let first = LoanCandidates.homeStarts(p, asOf: d(2035, 8, 10), history: StartHistory([]), friendlies: [], rules: r)
        #expect(abs(first.aMonth - 1) < 1e-9 && !first.fromLastSeason)
        #expect(r.seasonReadFromMatches == 6)
        // The day loans are measured to is a day of every year: a month and day that made none would compare nothing.
        #expect(Day(year: 2001, month: r.measuredToMonth, day: r.measuredToDay) == Day(year: 2001, month: 4, day: 30))
    }

    @Test func stayingInJulyCountsThoseStarts() throws {
        let p = homePlayer()
        let history = lastSeason(p, started: Set(0..<34))
        let bid = LoanBid(player: 1, playerName: "Rotated", club: 5, length: "End of season", canPlayInCups: true)
        let with = try LoanCandidates.staying(p, bid: bid, asOf: d(2035, 7, 18), rules: rules, history: history)
        // His starts are 34 of last season's 60, at six matches a month; staying runs the 304 days from 1 August 2035 to 31 May 2036.
        let rate = 34.0 / 60 * 6, months = 304 / 30.4375
        #expect(abs(with.startsAMonth - rate) < 1e-9 && with.startsFromLastSeason)
        #expect(abs(with.ability - grown(age: 20, room: 26, professionalism: 17, added: r.atHomeFirstTeam, starts: rate, months: months)) < 1e-9)
        // Without the lineups there are no starts to go by, and it says so.
        let without = try LoanCandidates.staying(p, bid: bid, asOf: d(2035, 7, 18), rules: rules)
        #expect(without.startsAMonth == 0 && without.ability < with.ability)
        #expect(AdvisorText.loanStaying(with) == "Staying with you: about +11.5 ability over 10.0 months, at 3.4 starts a month for you last season.")
        #expect(AdvisorText.loanStaying(without) == "Staying with you: about +6.0 ability over 10.0 months, with no match of last season confirmed to count his starts from.")
    }
}
