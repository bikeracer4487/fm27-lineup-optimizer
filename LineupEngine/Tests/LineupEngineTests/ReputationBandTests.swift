import Foundation
import Testing
@testable import LineupEngine

/// Leagues outside England as the game's ten reputation bands (the design of 14 December 2026,
/// docs/superpowers/specs/2026-12-14-fm27-reputation-bands-abroad-design.md).
@Suite struct ReputationBandTests {
    let rules = LoanOutRules.fm27

    @Test func theTenBandsAreTheGames() {
        let expected: [(ReputationBand, String, ClosedRange<Int>, Int, String)] = [
            (.superb, "Superb", 180...200, 190, "Abroad: Superb (180 to 200)"),
            (.excellent, "Excellent", 160...179, 170, "Abroad: Excellent (160 to 179)"),
            (.impressive, "Impressive", 140...159, 150, "Abroad: Impressive (140 to 159)"),
            (.good, "Good", 120...139, 130, "Abroad: Good (120 to 139)"),
            (.fairlyGood, "Fairly Good", 100...119, 110, "Abroad: Fairly Good (100 to 119)"),
            (.decent, "Decent", 80...99, 90, "Abroad: Decent (80 to 99)"),
            (.average, "Average", 60...79, 70, "Abroad: Average (60 to 79)"),
            (.belowAverage, "Below Average", 40...59, 50, "Abroad: Below Average (40 to 59)"),
            (.poor, "Poor", 20...39, 30, "Abroad: Poor (20 to 39)"),
            (.noRating, "No Rating", 0...19, 10, "Abroad: No Rating (under 20)"),
        ]
        #expect(ReputationBand.allCases.count == 10)
        for (band, word, range, middle, name) in expected {
            #expect(band.word == word)
            #expect(band.range == range)
            #expect(band.middle == middle)
            #expect(band.leagueName == name)
            let league = band.league
            #expect(league.name == name && league.nation == "Abroad" && league.reputation == middle)
            #expect(league.gamesPerSeason == nil && league.monthsPerSeason == nil)
            #expect(league.isBand)
            #expect(!league.source.isEmpty)
        }
        #expect(ReputationBand.superb.rawValue == 10 && ReputationBand.noRating.rawValue == 1)
    }

    @Test func aReputationFallsInOneBand() {
        let at: [(Int, ReputationBand)] = [(0, .noRating), (19, .noRating), (20, .poor), (59, .belowAverage), (60, .average),
                                           (76, .average), (112, .fairlyGood), (139, .good), (140, .impressive),
                                           (159, .impressive), (179, .excellent), (180, .superb), (200, .superb)]
        for (reputation, band) in at { #expect(ReputationBand.containing(reputation) == band, "\(reputation)") }
    }

    @Test func theBundledTableIsTheEnglishLeaguesThenTheBands() throws {
        let table = try LoanLeagueCatalog.bundled()
        #expect(table.leagues.count == 18)
        #expect(table.english.map(\.name) == ["Premier League", "Sky Bet Championship", "Sky Bet League One",
                                              "Sky Bet League Two", "Enterprise National", "Enterprise North",
                                              "Enterprise South", "Below Enterprise North/South"])
        #expect(table.english.allSatisfy { $0.nation == "England" && !$0.isBand && $0.gamesPerSeason != nil })
        #expect(Array(table.leagues.dropFirst(8)) == ReputationBand.allCases.reversed().map(\.league))
        #expect(table.league(named: "Serie A") == nil && table.league(named: "William Hill League 1") == nil)
        #expect(table.league(named: "Abroad: Good (120 to 139)")?.level == 13)
    }

    /// A band is placed by its middle: one tier at most from where the league's own figure would put it.
    @Test func aBandIsInTheTierOfItsMiddle() {
        let tiers = rules.tiers.value
        let expected: [ReputationBand: Int] = [.superb: 1, .excellent: 1, .impressive: 2, .good: 3, .fairlyGood: 5, .decent: 5,
                                               .average: 6, .belowAverage: 7, .poor: 7, .noRating: 7]
        for band in ReputationBand.allCases {
            #expect(LoanTiers.tier(ofLevel: band.league.level, rules: tiers) == expected[band], "\(band)")
        }
    }

    /// A suggestion names a band under every tier its reputations reach into, since a league of the band could be in
    /// either (the owner's choice of 14 December 2026, when no band's middle fell in Tier 4): Good, 120 to 139, is in
    /// Tier 3 (130 to 149) and Tier 4 (120 to 129).
    @Test func aBandIsOfferedInEveryTierItsRangeReachesInto() throws {
        let tiers = rules.tiers.value
        #expect(LoanTiers.reputations(ofTier: 1, rules: tiers) == 170...200)
        #expect(LoanTiers.reputations(ofTier: 2, rules: tiers) == 150...169)
        #expect(LoanTiers.reputations(ofTier: 4, rules: tiers) == 120...129)
        #expect(LoanTiers.reputations(ofTier: 7, rules: tiers) == 0...69)
        let expected: [ReputationBand: [Int]] = [.superb: [1], .excellent: [1, 2], .impressive: [2, 3], .good: [3, 4],
                                                 .fairlyGood: [5], .decent: [5, 6], .average: [6, 7], .belowAverage: [7],
                                                 .poor: [7], .noRating: [7]]
        for band in ReputationBand.allCases {
            #expect(LoanTiers.tiersOffered(band.league, rules: tiers) == expected[band], "\(band)")
        }
        // An English league is offered in the one tier of its own figure.
        let table = try LoanLeagueCatalog.bundled()
        #expect(LoanTiers.tiersOffered(try #require(table.league(named: "Sky Bet League One")), rules: tiers) == [5])
        #expect(LoanTiers.tiersOffered(try #require(table.league(named: "Sky Bet Championship")), rules: tiers) == [3])
        #expect(ReputationBand.good.league.band == .good)
        #expect(try #require(table.league(named: "Sky Bet League One")).band == nil)
    }

    @Test func aBandHasNoStartsUntilItsSeasonIsGiven() throws {
        let band = ReputationBand.good.league
        #expect(LoanTiers.expectedStarts(league: band, rules: rules) == nil)
        let played = band.playing(games: 46, months: 10)
        #expect(played.name == band.name && played.reputation == band.reputation && played.isBand)
        let starts = try #require(LoanTiers.expectedStarts(league: played, rules: rules))
        #expect(abs(starts - 3.68) < 1e-9)
        // The least games over the season's ten months that give a regular starter the bar: 3 ÷ 0.8 × 10 = 37.5.
        #expect(LoanTiers.gamesForTheBar(rules: rules) == 38)
        var higher = rules
        higher.startsAMonth = Parameter(3.2, .derived, source: "test")
        #expect(LoanTiers.gamesForTheBar(rules: higher) == 40)
    }

    // MARK: The English reputations

    @Test func anEnglishReputationCanBeSetAndMovesItsTier() throws {
        let table = try LoanLeagueCatalog.bundled()
        let tiers = rules.tiers.value
        #expect(LoanTiers.tier(ofLevel: try #require(table.league(named: "Sky Bet League One")).level, rules: tiers) == 5)
        let set = try table.settingReputations(["Sky Bet League One": 121, "Premier League": 200])
        let one = try #require(set.league(named: "Sky Bet League One"))
        #expect(one.reputation == 121 && one.gamesPerSeason == 46)
        #expect(LoanTiers.tier(ofLevel: one.level, rules: tiers) == 4)
        #expect(set.league(named: "Premier League")?.reputation == 200)
        // The others, the bands and the order are as they were.
        #expect(set.leagues.map(\.name) == table.leagues.map(\.name))
        #expect(set.league(named: "Sky Bet League Two") == table.league(named: "Sky Bet League Two"))
        #expect(try table.settingReputations([:]) == table)
    }

    @Test func aReputationThatCannotBeSetIsRefused() throws {
        let table = try LoanLeagueCatalog.bundled()
        #expect(throws: LoanLeagueError.reputationOutOfRange(league: "Sky Bet League One", value: 201)) {
            try table.settingReputations(["Sky Bet League One": 201])
        }
        #expect(throws: LoanLeagueError.reputationOutOfRange(league: "Sky Bet League One", value: -1)) {
            try table.settingReputations(["Sky Bet League One": -1])
        }
        #expect(throws: LoanLeagueError.reputationNotSettable(league: "Abroad: Good (120 to 139)")) {
            try table.settingReputations(["Abroad: Good (120 to 139)": 125])
        }
        #expect(throws: LoanLeagueError.reputationNotSettable(league: "Serie A")) {
            try table.settingReputations(["Serie A": 181])
        }
        let text = ErrorDescriptions.describe(LoanLeagueError.reputationNotSettable(league: "Serie A") as Error)
        #expect(text == "Serie A's reputation cannot be set: it is not one of the English leagues in the list.")
    }

    // MARK: What was saved under a foreign league's name

    @Test func everyForeignLeagueReadsAsItsBand() throws {
        let table = try LoanLeagueCatalog.bundled()
        let expected: [String: ReputationBand] = [
            "First Division (Spain)": .superb, "Serie A": .superb, "Bundesliga": .excellent, "Ligue 1 McDonald's": .excellent,
            "Premier League (Portugal)": .excellent, "Eredivisie": .excellent, "Jupiler Pro League": .excellent,
            "Super League (Türkiye)": .impressive, "William Hill Premiership": .impressive, "PKO BP Ekstraklasa": .impressive,
            "Premier Division (Austria)": .impressive, "Super League (Switzerland)": .impressive,
            "Premier Division (Norway)": .impressive, "3F Superliga": .impressive, "Second Division (Spain)": .good,
            "Premier Division (Sweden)": .good, "First League (Croatia)": .good, "Ligue 2 BKT": .good,
            "Second League (Portugal)": .fairlyGood, "William Hill Championship": .fairlyGood, "3. Liga": .decent,
            "Division 3": .decent, "Spanish Federation 1": .decent, "William Hill League 1": .average, "National": .average,
            "William Hill League 2": .belowAverage,
        ]
        #expect(LeagueNames.abroad == expected)
        for (name, band) in expected {
            #expect(LeagueNames.current(name) == band.leagueName, "\(name)")
            #expect(table.league(named: LeagueNames.current(name)) != nil)
        }
        // A name from before the game's names goes on to its band; a band's own name and an English one stay.
        #expect(LeagueNames.current("LaLiga") == "Abroad: Superb (180 to 200)")
        #expect(LeagueNames.current(" Liga Portugal 2 ") == "Abroad: Fairly Good (100 to 119)")
        #expect(LeagueNames.current("Abroad: Good (120 to 139)") == "Abroad: Good (120 to 139)")
        #expect(LeagueNames.current("Sky Bet League One") == "Sky Bet League One")
    }

    @Test func aSheetNamingAForeignLeagueOrABandReads() throws {
        let table = try LoanLeagueCatalog.bundled()
        let text = "season,club,league\n2030/31,Tondela,Liga Portugal 2\n2031/32,Bristol City,Super League (Türkiye)\n"
            + "2031/32,Kelty Hearts,Abroad: Average (60 to 79)\n"
        let read = try ClubLeagueSheet.read(text, leagues: table)
        #expect(read[ClubSeason(club: "Tondela", season: Season(startYear: 2030))] == "Abroad: Fairly Good (100 to 119)")
        #expect(read[ClubSeason(club: "Bristol City", season: Season(startYear: 2031))] == "Abroad: Impressive (140 to 159)")
        #expect(read[ClubSeason(club: "Kelty Hearts", season: Season(startYear: 2031))] == "Abroad: Average (60 to 79)")
    }

    // MARK: In sentences

    @Test func aBandIsSaidInWords() throws {
        let table = try LoanLeagueCatalog.bundled()
        #expect(AdvisorText.inSentence(ReputationBand.good.league) == "a league abroad of Good reputation")
        #expect(AdvisorText.inSentence(ReputationBand.noRating.league) == "a league abroad of No Rating reputation")
        #expect(AdvisorText.inSentence(try #require(table.league(named: "Sky Bet League One"))) == "Sky Bet League One")
        #expect(AdvisorText.loanStartsAbroad(startsNeeded: nil, games: 38, months: 10)
            == "Abroad, a regular starter gets that in a league of 38 games or more over 10 months.")
        #expect(AdvisorText.loanStartsAbroad(startsNeeded: 3, games: 38, months: 10)
            == "He needs about 3 starts a month; abroad, a regular starter gets that in a league of 38 games or more over 10 months.")
        #expect(AdvisorText.loanFitGamesNeeded == "Type the league's games in a season to see his starts a month.")
        #expect(AdvisorText.loanFitAsked(LoanAsked(needed: 3), league: ReputationBand.good.league)
            == "The Loans tab asks about 3 a month of him in a league abroad of Good reputation.")
        #expect(AdvisorText.loanStayReason(.belowEstablished, established: ReputationBand.good.league, rules: rules)
            == "Every league where he would start is below a league abroad of Good reputation, where he is established.")
    }

    @Test func whatIsTypedWrongIsRefusedInWords() {
        #expect(AdvisorText.leagueReputationRefused("12.5")
            == "A league's reputation must be a whole number from 0 to 200, not 12.5.")
        #expect(AdvisorText.loanFitGamesRefused("many", most: 99)
            == "A league's games in a season must be a whole number from 1 to 99, not many.")
        #expect(AdvisorText.loanFitMonthsRefused("13") == "A season's months must be a whole number from 1 to 12, not 13.")
        #expect(AdvisorText.leagueReputationsHelp.contains("from 0 to 200"))
        #expect(AdvisorText.leagueReputationsHelp.contains("An empty field goes back to the figure this tool came with."))
    }
}
