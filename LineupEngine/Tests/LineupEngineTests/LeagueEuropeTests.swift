import Foundation
import Testing
@testable import LineupEngine

/// A top division's lines: the title, the Champions League, Europa League and Conference League places, and what a
/// European match is worth (the owner's choices of 13 December 2026).
@Suite struct LeagueEuropeTests {
    private let premier = LeagueFormat(promoted: 0, playOffs: 0, relegated: 3, championsLeague: 4, europaLeague: 2,
                                       conferenceLeague: 1)

    /// Twenty sides in place order with `points`, each having played `played` of 38; the club is the one in `place`.
    private func table(_ points: [Int], played: Int = 33, me place: Int) -> LeagueTable {
        LeagueTable(teams: points.enumerated().map { index, points in
            let won = points / 3, drawn = points % 3
            return LeagueTeam(name: index + 1 == place ? "Me" : "T\(index + 1)", played: played, won: won, drawn: drawn,
                              lost: played - won - drawn, goalsFor: 0, goalsAgainst: 0, points: points)
        }, orderWorkedOut: false, warnings: [])
    }

    private func read(_ points: [Int], played: Int = 33, me place: Int, _ format: LeagueFormat? = nil) throws -> LeagueReading {
        try League.read(table: table(points, played: played, me: place), format: format ?? premier, club: "Me",
                        parameters: .fm27)
    }

    /// Fifth, two points off fourth, with five matches left; the title, the Europa League line and the drop are far.
    private let fifth = [80, 75, 72, 70, 68, 60, 58, 50, 48, 46, 44, 42, 40, 38, 36, 34, 32, 20, 18, 16]
    /// Eighth, two points off seventh; sixth is fourteen away.
    private let eighth = [80, 75, 72, 70, 66, 64, 52, 50, 40, 39, 38, 37, 36, 35, 34, 33, 32, 20, 18, 16]

    // MARK: The format

    @Test func aTopDivisionHasTheTitleTheThreeEuropeanLinesAndTheDrop() throws {
        #expect(try premier.lines(teams: 20) == [
            LeagueLine(kind: .title, after: 1), LeagueLine(kind: .championsLeague, after: 4),
            LeagueLine(kind: .europaLeague, after: 6), LeagueLine(kind: .conferenceLeague, after: 7),
            LeagueLine(kind: .relegation, after: 17)])
    }

    @Test func withNoEuropeanPlacesTheLinesAreAsBeforeAndThereIsNoTitleLine() throws {
        let lower = LeagueFormat(promoted: 1, playOffs: 6, relegated: 4)
        #expect(lower.championsLeague == 0 && lower.europaLeague == 0 && lower.conferenceLeague == 0)
        #expect(try lower.lines(teams: 24) == [LeagueLine(kind: .promotion, after: 1), LeagueLine(kind: .bye, after: 3),
                                               LeagueLine(kind: .playOff, after: 7), LeagueLine(kind: .relegation, after: 20)])
        #expect(try LeagueFormat(promoted: 0, playOffs: 0, relegated: 3).lines(teams: 20)
            == [LeagueLine(kind: .relegation, after: 17)])
    }

    @Test func withOneChampionsLeaguePlaceTheTitleLineStandsForIt() throws {
        let one = LeagueFormat(promoted: 0, playOffs: 0, relegated: 2, championsLeague: 1, europaLeague: 1)
        #expect(try one.lines(teams: 12) == [LeagueLine(kind: .title, after: 1), LeagueLine(kind: .europaLeague, after: 2),
                                             LeagueLine(kind: .relegation, after: 10)])
        // Europa League places alone still make it a top division with a title.
        let none = LeagueFormat(promoted: 0, playOffs: 0, relegated: 0, europaLeague: 2)
        #expect(try none.lines(teams: 12) == [LeagueLine(kind: .title, after: 1), LeagueLine(kind: .europaLeague, after: 2)])
    }

    @Test func promotionPlacesAndEuropeanPlacesTogetherAreRefused() throws {
        for format in [LeagueFormat(promoted: 1, playOffs: 0, relegated: 3, championsLeague: 4),
                       LeagueFormat(promoted: 0, playOffs: 4, relegated: 3, conferenceLeague: 1)] {
            #expect(throws: LeagueFormatError.promotionAndEurope(format: format)) { try format.check(teams: nil) }
            #expect(throws: LeagueFormatError.promotionAndEurope(format: format)) { try format.lines(teams: 20) }
        }
        try premier.check(teams: 20)
    }

    @Test func aNegativeEuropeanNumberIsRefusedByItsName() throws {
        #expect(throws: LeagueFormatError.negative(.championsLeague, -1)) {
            try LeagueFormat(promoted: 0, playOffs: 0, relegated: 3, championsLeague: -1).check(teams: nil)
        }
        #expect(throws: LeagueFormatError.negative(.conferenceLeague, -2)) {
            try LeagueFormat(promoted: 0, playOffs: 0, relegated: 3, conferenceLeague: -2).check(teams: nil)
        }
        #expect(LeagueFormatField.allCases == [.promoted, .playOffs, .relegated, .championsLeague, .europaLeague,
                                               .conferenceLeague])
    }

    @Test func theEuropeanPlacesCountTowardsTooMany() throws {
        #expect(throws: LeagueFormatError.tooMany(format: premier, teams: 8)) { try premier.lines(teams: 8) }
        _ = try premier.lines(teams: 10)
    }

    @Test func aFormatSavedBeforeTheEuropeanPlacesReadsThemAsNone() throws {
        let old = try JSONDecoder().decode(LeagueFormat.self, from: Data(#"{"promoted":1,"playOffs":6,"relegated":4}"#.utf8))
        #expect(old == LeagueFormat(promoted: 1, playOffs: 6, relegated: 4))
        let back = try JSONDecoder().decode(LeagueFormat.self, from: try JSONEncoder().encode(premier))
        #expect(back == premier)
    }

    // MARK: The situation

    @Test func aCloseChampionsLeagueLineInTheRunInIsTheTopLevel() throws {
        let r = try read(fifth, me: 5)
        #expect(r.matchesLeft == 5 && r.place == 5)
        #expect(r.situation == .titleRaceOrRelegationFight)
        #expect(r.decidedBy?.line.kind == .championsLeague && r.decidedBy?.gap == 2 && r.decidedBy?.isAbove == false)
    }

    @Test func aCloseTitleInTheRunInIsTheTopLevel() throws {
        let r = try read([80, 78, 60, 58, 56, 54, 52, 50, 48, 46, 44, 42, 40, 38, 36, 34, 32, 20, 18, 16], me: 2)
        #expect(r.situation == .titleRaceOrRelegationFight)
        #expect(r.decidedBy?.line.kind == .title)
    }

    @Test func aCloseConferenceLeagueLineIsContentionAndNeverTheTopLevel() throws {
        let r = try read(eighth, me: 8)
        #expect(r.situation == .inContention)
        #expect(r.decidedBy?.line.kind == .conferenceLeague && r.decidedBy?.state == .close)
        // The same table read with the seventh place as a play-off place is the top level: it is the kind of line.
        let playOff = try read(eighth, me: 8, LeagueFormat(promoted: 4, playOffs: 3, relegated: 3))
        #expect(playOff.situation == .titleRaceOrRelegationFight)
    }

    @Test func aCloseEuropaLeagueLineIsContentionAndNeverTheTopLevel() throws {
        let r = try read([80, 75, 72, 70, 60, 54, 52, 30, 29, 28, 27, 26, 25, 24, 23, 22, 21, 20, 18, 16], me: 7)
        #expect(r.situation == .inContention)
        #expect(r.decidedBy?.line.kind == .europaLeague)
    }

    @Test func farFromEveryLineATopDivisionSideIsMidTable() throws {
        // Eighteen matches left: nothing is settled, and nothing is within a point a match.
        let points = [60, 58, 57, 56, 55, 54, 53, 30, 29, 28, 27, 26, 25, 24, 23, 22, 21, 4, 3, 2]
        let r = try read(points, played: 20, me: 9)
        #expect(r.situation == .midTable)
        // With five left the same gaps are settled: nothing to play for.
        #expect(try read(points, played: 33, me: 9).situation == .nothingToPlayFor)
        #expect(r.lines.map(\.line.kind) == [.title, .championsLeague, .europaLeague, .conferenceLeague, .relegation])
    }

    // MARK: A place held and not yet certain in the last ten matches (the owner's rule, 23 December 2026)

    /// The owner's table of 30 April 2034: third with four left, 9 points off the title and 8 clear of fifth, who can
    /// still pass him. Neither gap is within 6 points or a point a match.
    private let thirdInApril = [75, 72, 66, 64, 58, 56, 55, 52, 51, 49, 47, 45, 43, 39, 37, 35, 33, 30, 25, 20]

    @Test func aChampionsLeaguePlaceHeldAndNotCertainIsContentionInTheRunIn() throws {
        let r = try read(thirdInApril, played: 34, me: 3)
        #expect(r.lines.map(\.state) == [.far, .far, .far, .safe, .safe])
        #expect(r.situation == .inContention)
        #expect(r.decidedBy?.line.kind == .championsLeague && r.decidedBy?.gap == 8)
        #expect(AdvisorText.standingLines(r).contains("League matches read as In contention: your Champions League place is "
            + "8 points clear with 4 matches left, but not certain yet (this tool's estimate)."))
        #expect(AdvisorText.leagueBaseReason(r)
            == "League match, your Champions League place is 8 points clear with 4 matches left, but not certain yet")
    }

    @Test func aTitleHeldAndNotCertainIsContentionInTheRunIn() throws {
        let r = try read([76, 68, 50, 49, 40, 39, 38, 37, 36, 35, 34, 33, 32, 31, 30, 29, 28, 20, 18, 16], played: 34, me: 1)
        #expect(r.situation == .inContention && r.decidedBy?.line.kind == .title && r.decidedBy?.state == .far)
    }

    @Test func aHeldPlaceOnceCertainNoLongerCounts() throws {
        // Fifth can reach 65 only, so the Champions League place is safe; the title, 9 away, is chased and not held.
        var points = thirdInApril
        points[4] = 53; points[5] = 52; points[6] = 52
        let r = try read(points, played: 34, me: 3)
        #expect(r.lines.first { $0.line.kind == .championsLeague }?.state == .safe)
        #expect(r.lines.first { $0.line.kind == .title }?.state == .far)
        #expect(r.situation == .midTable)
    }

    @Test func aEuropaLeaguePlaceHeldFarClearDoesNotCount() throws {
        let r = try read([90, 88, 86, 84, 66, 65, 57, 56, 40, 39, 38, 37, 36, 35, 34, 33, 32, 20, 18, 16], played: 34, me: 5)
        #expect(r.lines.first { $0.line.kind == .europaLeague }.map { $0.isAbove && $0.state == .far } == true)
        #expect(r.situation == .midTable)
    }

    @Test func whichKindsOfHeldPlaceCount() {
        #expect(Set(LeagueLineKind.allCases.filter(\.countsWhenHeldInTheRunIn))
            == [.title, .championsLeague, .promotion, .playOff])
    }

    @Test func whichKindsOfLineMakeTheRunInTheTopLevel() {
        let top = LeagueLineKind.allCases.filter(\.makesTheRunInTheTopLevel)
        #expect(Set(top) == [.title, .championsLeague, .promotion, .playOff, .relegation])
    }

    // MARK: The words

    @Test func theLineKindsHaveNames() {
        #expect(AdvisorText.name(LeagueLineKind.title) == "title")
        #expect(AdvisorText.name(LeagueLineKind.championsLeague) == "Champions League")
        #expect(AdvisorText.name(LeagueLineKind.europaLeague) == "Europa League")
        #expect(AdvisorText.name(LeagueLineKind.conferenceLeague) == "Conference League")
    }

    @Test func theStandingIsSaidLineByLine() throws {
        let lines = AdvisorText.standingLines(try read(fifth, me: 5))
        #expect(lines == [
            "You are 5th on 68 points with 5 matches left.",
            "The title is 12 points away: T1, in 1st, have 80.",
            "A Champions League place is 2 points away: T4, in 4th, have 70.",
            "T7, in 7th, are 10 points behind your Europa League place.",
            "Your Conference League place is safe.",
            "You cannot be relegated.",
            "League matches read as Title race or relegation fight: a Champions League place is within 6 points with 5 matches left (this tool's estimate).",
            "Within 6 points of you: T3 and T4.",
        ])
    }

    @Test func aPlaceHeldIsSaidAsHisAndTheTitleAsFirstPlace() throws {
        let leader = AdvisorText.standingLines(try read([80, 78, 60, 58, 56, 54, 52, 50, 48, 46, 44, 42, 40, 38, 36, 34, 32, 20, 18, 16], me: 1))
        #expect(leader.contains("First place is not safe: T2, in 2nd, are 2 points behind you."))
        #expect(leader.contains("Your Champions League place is safe."))
        #expect(leader.contains("Your Europa League place is safe."))
        #expect(leader.contains("Your Conference League place is safe."))
    }

    @Test func theBaseReasonNamesTheEuropeanLine() throws {
        #expect(AdvisorText.leagueBaseReason(try read(fifth, me: 5)) == "League match, a Champions League place is within 6 points")
        #expect(AdvisorText.leagueBaseReason(try read(eighth, me: 8)) == "League match, a Conference League place is within 6 points")
    }

    @Test func theFormatInUseIsSaidWithItsEuropeanPlaces() {
        #expect(AdvisorText.formatInUseLine(premier) == "The table is still read with 4 in the Champions League, 2 in the "
            + "Europa League, 1 in the Conference League and 3 relegated.")
        #expect(AdvisorText.formatInUseLine(LeagueFormat(promoted: 1, playOffs: 6, relegated: 4))
            == "The table is still read with 1 promoted, 6 in the play-offs and 4 relegated.")
    }

    @Test func theRefusalsAreSaidInPlainWords() {
        #expect(ErrorDescriptions.describe(LeagueFormatError.negative(.championsLeague, -1))
            == "The Champions League places cannot have \u{2212}1 teams.")
        #expect(ErrorDescriptions.describe(LeagueFormatError.negative(.europaLeague, -1))
            == "The Europa League places cannot have \u{2212}1 teams.")
        #expect(ErrorDescriptions.describe(LeagueFormatError.negative(.conferenceLeague, -1))
            == "The Conference League places cannot have \u{2212}1 teams.")
        #expect(ErrorDescriptions.describe(LeagueFormatError.tooMany(format: premier, teams: 8))
            == "4 in the Champions League, 2 in the Europa League, 1 in the Conference League and 3 relegated make 10, "
            + "more than the 8 teams in the table.")
        let both = LeagueFormat(promoted: 1, playOffs: 0, relegated: 3, championsLeague: 4)
        #expect(ErrorDescriptions.describe(LeagueFormatError.promotionAndEurope(format: both))
            == "A division has promotion and play-off places or European places, not both: enter 0 for one or the other.")
    }

    // MARK: European matches

    @Test func theCompetitionsAreListedWithEuropeAfterTheLeague() {
        #expect(Competition.allCases == [.league, .championsLeague, .europaLeague, .conferenceLeague, .faCup, .carabaoCup, .cup,
                                         .minorCup, .friendly])
        #expect(Competition.allCases.map(AdvisorText.name) == ["League", "Champions League", "Europa League",
                                                              "Conference League", "FA Cup", "Carabao Cup", "Cup", "Minor cup", "Friendly"])
        #expect(Competition.championsLeague.rawValue == "championsLeague")
        #expect(Competition(rawValue: "cup") == .cup && Competition(rawValue: "minorCup") == .minorCup)
    }

    @Test func theEuropeanBasesAreNinetySeventyAndFiftyBesideTheLeaguesEightyAndTheCupsSixty() {
        let p = EngineParameters.fm27.importanceRules
        #expect([p.value.championsLeagueBase, p.value.europaLeagueBase, p.value.conferenceLeagueBase] == [90, 70, 50])
        #expect([p.value.leagueBase, p.value.cupBase, p.value.minorCupBase] == [80, 60, 30])
        #expect(p.source.contains("fm27-european-places-and-competition-value.md"))
        #expect(p.source.contains("13 December 2026"))
    }

    @Test func aBadEuropeanBaseIsAParameterProblem() {
        var q = EngineParameters.fm27
        var rules = q.importanceRules.value
        rules.championsLeagueBase = .infinity
        q.importanceRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).contains("importanceRules championsLeagueBase is inf, not a finite number"))
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
    }
}
