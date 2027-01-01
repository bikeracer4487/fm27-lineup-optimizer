import Foundation
import Testing
@testable import LineupEngine

/// The clubs' numbers in the game, which Fixture Copy adds to its sheet since 0.2.0 (1 January 2027): each opponent's,
/// and the owner's club's, so the app can open a club in FMRTE by it.
@Suite struct FixtureSheetIDsTests {
    private let six = "Date,Opposition,Venue,Competition,Opposition id,Club id"

    private func refusal(_ text: String) -> FixtureSheetError? {
        do {
            _ = try FixtureSheet.read(text)
            return nil
        } catch {
            return error as? FixtureSheetError
        }
    }

    @Test func theNumbersAreReadWhenTheSheetHasThem() throws {
        let sheet = try FixtureSheet.read(#"""
        \#(six)
        Sat 20 Aug 2033,Southampton,Away,Premier League,7359,2000123456
        Sat 27 Aug 2033,Newcastle,Home,Premier League,,2000123456
        Sat 3 Sep 2033,"Club, ""The""",Home,Friendly,12,
        """#)
        #expect(sheet.rows.map(\.opponentID) == [7359, nil, 12])
        #expect(sheet.rows.map(\.opponent) == ["Southampton", "Newcastle", "Club, \"The\""])
        #expect(sheet.clubID == 2000123456)
    }

    @Test func aSheetWithoutThemReadsAsBefore() throws {
        let sheet = try FixtureSheet.read("Date,Opposition,Venue,Competition\nSat 20 Aug 2033,Southampton,Away,Premier League")
        #expect(sheet.rows.map(\.opponentID) == [nil] && sheet.clubID == nil)
        // The six columns with nothing under the last two read the same.
        let blank = try FixtureSheet.read("\(six)\nSat 20 Aug 2033,Southampton,Away,Premier League,,")
        #expect(blank.rows == sheet.rows && blank.clubID == nil)
        // A row cut short of them is read too, as a spreadsheet may save it.
        let short = try FixtureSheet.read("\(six)\nSat 20 Aug 2033,Southampton,Away,Premier League")
        #expect(short.rows == sheet.rows)
    }

    @Test func aNumberThatIsNotOneIsRefused() {
        #expect(refusal("\(six)\nSat 20 Aug 2033,Southampton,Away,Premier League,seven,1")
                == .badID(row: 2, column: "Opposition id", text: "seven"))
        #expect(refusal("\(six)\nSat 20 Aug 2033,Southampton,Away,Premier League,7,-1")
                == .badID(row: 2, column: "Club id", text: "-1"))
        #expect(refusal("\(six)\nSat 20 Aug 2033,Southampton,Away,Premier League,0,1")
                == .badID(row: 2, column: "Opposition id", text: "0"))
        #expect(ErrorDescriptions.describe(FixtureSheetError.badID(row: 2, column: "Opposition id", text: "seven"))
                == "Row 2 of the fixture list has \"seven\" under Opposition id, which is not a club's number. Nothing was changed.")
    }

    @Test func twoClubsOfYourOwnAreRefused() {
        let text = "\(six)\nSat 20 Aug 2033,Southampton,Away,Premier League,7,1\nSat 27 Aug 2033,Newcastle,Home,Premier League,8,2"
        #expect(refusal(text) == .twoClubs(1, 2))
        #expect(ErrorDescriptions.describe(FixtureSheetError.twoClubs(1, 2))
                == "The fixture list gives two numbers for your own club, 1 and 2. Nothing was changed.")
    }

    @Test func anotherHeadingIsStillRefused() {
        #expect(refusal("Date,Opposition,Venue,Competition,Opposition id\nSat 20 Aug 2033,Southampton,Away,Premier League,7") == .wrongHeading)
        #expect(refusal("Date,Opposition,Venue,Competition,Club id,Opposition id\nSat 20 Aug 2033,Southampton,Away,Premier League,7,1") == .wrongHeading)
    }

    /// The review's finding of 1 January 2027: under the four columns alone, anything after them is no number of ours.
    @Test func theNumbersAreReadOnlyUnderTheirColumns() throws {
        let sheet = try FixtureSheet.read("Date,Opposition,Venue,Competition\nSat 20 Aug 2033,Southampton,Away,Premier League,seven,9")
        #expect(sheet.rows.map(\.opponentID) == [nil] && sheet.clubID == nil)
    }
}
