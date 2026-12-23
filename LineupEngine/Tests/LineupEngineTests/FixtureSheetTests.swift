import Foundation
import Testing
@testable import LineupEngine

@Suite struct FixtureSheetTests {
    private let heading = "Date,Opposition,Venue,Competition"

    private func day(_ iso: String) -> Day { Day(iso: iso)! }

    private func refusal(_ text: String) -> FixtureSheetError? {
        do {
            _ = try FixtureSheet.read(text)
            return nil
        } catch {
            return error as? FixtureSheetError
        }
    }

    @Test func readsTheGamesRows() throws {
        let sheet = try FixtureSheet.read("""
        \(heading)
        Sat 20 Aug 2033,Southampton,Away,Premier League
        Mon 8 Aug 2033,Spurs,Neutral,English Community Shield
        Sat 27 Aug 2033,Newcastle,Home,Premier League
        """)
        #expect(sheet.rows == [
            .init(date: day("2033-08-08"), opponent: "Spurs", venue: nil, competitionName: "English Community Shield"),
            .init(date: day("2033-08-20"), opponent: "Southampton", venue: .away, competitionName: "Premier League"),
            .init(date: day("2033-08-27"), opponent: "Newcastle", venue: .home, competitionName: "Premier League"),
        ])
        #expect(sheet.seasonStart == day("2033-06-01"))
        #expect(sheet.seasonEnd == day("2034-06-01"))
    }

    @Test func aSeasonRunsFromJuneToMay() throws {
        let sheet = try FixtureSheet.read("\(heading)\nWed 1 Jun 2033,A,Home,Friendly\nWed 31 May 2034,B,Home,Friendly")
        #expect(sheet.seasonStart == day("2033-06-01"))
        #expect(refusal("\(heading)\nTue 31 May 2033,A,Home,Friendly\nWed 1 Jun 2033,B,Home,Friendly") == .twoSeasons)
    }

    @Test func aSeasonShownInItsSecondHalfStartsTheYearBefore() throws {
        let sheet = try FixtureSheet.read("\(heading)\nSun 1 Jan 2034,A,Home,Friendly")
        #expect(sheet.seasonStart == day("2033-06-01"))
    }

    @Test func aQuotedNameWithACommaReads() throws {
        let sheet = try FixtureSheet.read("\(heading)\nSat 20 Aug 2033,\"Club, \"\"The\"\"\",Home,Friendly\n")
        #expect(sheet.rows.map(\.opponent) == ["Club, \"The\""])
    }

    @Test func windowsLineEndingsAndABlankLastLineRead() throws {
        let sheet = try FixtureSheet.read("\(heading)\r\nSat 20 Aug 2033,A,Home,Friendly\r\n\r\n")
        #expect(sheet.rows.count == 1)
    }

    @Test func refusals() {
        #expect(refusal("") == .empty)
        #expect(refusal(heading) == .empty)
        #expect(refusal("Name\tClub\tAge\nA\tB\t20") == .wrongHeading)
        #expect(refusal("\(heading)\nSat 31 Feb 2033,A,Home,Friendly") == .badDate(row: 2, text: "Sat 31 Feb 2033"))
        #expect(refusal("\(heading)\n8/20/2033,A,Home,Friendly") == .badDate(row: 2, text: "8/20/2033"))
        #expect(refusal("\(heading)\nSat 20 Aug 2033,A,X,Friendly") == .badVenue(row: 2, text: "X"))
        #expect(refusal("\(heading)\nSat 20 Aug 2033,,Home,Friendly") == .blank(row: 2, column: "Opposition"))
        #expect(refusal("\(heading)\nSat 20 Aug 2033,A,Home") == .blank(row: 2, column: "Competition"))
        #expect(refusal("\(heading)\nSat 20 Aug 2033,A,Home,Friendly\nSat 20 Aug 2033,B,Home,Friendly")
            == .twoMatches(on: day("2033-08-20")))
    }

    @Test(arguments: [
        ("Premier League", Competition.league),
        ("UEFA Champions League League Phase", .championsLeague),
        ("UEFA Champions League Final", .championsLeague),
        ("UEFA Europa League League Phase", .europaLeague),
        ("UEFA Conference League League Phase", .conferenceLeague),
        ("Carabao Cup Quarter Final", .carabaoCup),
        ("English FA Cup Third Round", .faCup),
        ("English FA Cup Final", .faCup),
        ("English Community Shield", .cup),
        ("Friendly", .friendly),
    ]) func namesTheCompetition(name: String, expected: Competition) {
        #expect(FixtureSheet.competition(named: name, league: "Premier League") == expected)
    }

    @Test func aNameNotKnownIsNoCompetition() {
        #expect(FixtureSheet.competition(named: "UEFA Super Cup", league: "Premier League") == nil)
        #expect(FixtureSheet.competition(named: "Premier League", league: nil) == nil)
        #expect(FixtureSheet.competition(named: "Premier League", league: "Sky Bet Championship") == nil)
    }

    @Test func everyRefusalHasASentence() {
        let errors: [(FixtureSheetError, String)] = [
            (.empty, "no matches"), (.wrongHeading, "Copy as CSV"), (.badDate(row: 4, text: "x"), "Row 4"),
            (.badVenue(row: 5, text: "x"), "Row 5"), (.blank(row: 6, column: "Venue"), "Row 6"),
            (.twoSeasons, "one season"), (.twoMatches(on: day("2033-08-20")), "20 Aug 2033"),
        ]
        for (error, words) in errors {
            let sentence = ErrorDescriptions.describe(error as Error)
            #expect(sentence.contains(words), "\(sentence)")
            #expect(sentence.hasSuffix("Nothing was changed."), "\(sentence)")
        }
    }
}
