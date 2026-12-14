import Foundation
import Testing
@testable import LineupEngine

@Suite struct ClubLeagueSheetTests {
    private let leagues = try! LoanLeagueCatalog.bundled()
    private let header = "season,club,first seen,last seen,players,league"
    private let s3031 = Season(label: "2030/31")!

    @Test func readsTheOwnersColumns() throws {
        let text = """
        \(header)
        2030/31,Barnet,2030-08-17,2031-06-29,2,Sky Bet League One
        2030/31,"King's Lynn",2030-08-17,2031-06-29,3,Enterprise North
        """
        let result = try ClubLeagueSheet.read(text, leagues: leagues)
        #expect(result == [
            ClubSeason(club: "Barnet", season: s3031): "Sky Bet League One",
            ClubSeason(club: "King's Lynn", season: s3031): "Enterprise North",
        ])
    }

    @Test func anEmptyLeagueIsSkipped() throws {
        let text = "\(header)\n2030/31,Barnet,a,b,2,\n2030/31,Luton,a,b,2,Sky Bet League One\n"
        let result = try ClubLeagueSheet.read(text, leagues: leagues)
        #expect(result == [ClubSeason(club: "Luton", season: s3031): "Sky Bet League One"])
    }

    @Test func windowsLineEndingsAndABlankLastLineRead() throws {
        let text = "\(header)\r\n2030/31,Barnet,a,b,2,Sky Bet League One\r\n\n\n"
        let result = try ClubLeagueSheet.read(text, leagues: leagues)
        #expect(result.count == 1)
    }

    @Test func aQuotedFieldWithACommaReads() throws {
        let text = "\(header)\n2030/31,\"Club, The\",a,b,2,Sky Bet League One\n"
        let result = try ClubLeagueSheet.read(text, leagues: leagues)
        #expect(result[ClubSeason(club: "Club, The", season: s3031)] == "Sky Bet League One")
    }

    @Test func anEscapedQuoteAndMixedCaseHeadersRead() throws {
        let text = " Season ,CLUB,x,y,z, League \n2030/31,\"The \"\"Quote\"\" FC\",a,b,2,Sky Bet League One\n"
        let result = try ClubLeagueSheet.read(text, leagues: leagues)
        #expect(result[ClubSeason(club: "The \"Quote\" FC", season: s3031)] == "Sky Bet League One")
    }

    @Test func anOldLeagueNameReadsAsTheGamesName() throws {
        let text = "\(header)\n2030/31,Tondela,a,b,1,Liga Portugal 2\n2030/31,Barnet,a,b,2, Enterprise National League \n"
        let result = try ClubLeagueSheet.read(text, leagues: leagues)
        #expect(result == [
            ClubSeason(club: "Tondela", season: s3031): "Abroad: Fairly Good (100 to 119)",
            ClubSeason(club: "Barnet", season: s3031): "Enterprise National",
        ])
    }

    @Test func anUnknownLeagueNamesTheRow() {
        let text = "\(header)\n2030/31,Barnet,a,b,2,Sky Bet League One\n2030/31,Luton,a,b,2,Vanarama North\n"
        #expect(throws: ClubLeagueSheetError.unknownLeague(row: 3, name: "Vanarama North")) {
            try ClubLeagueSheet.read(text, leagues: leagues)
        }
    }

    @Test func aBadSeasonNamesTheRow() {
        let text = "\(header)\n2030/31,Barnet,a,b,2,Sky Bet League One\n2030/31,X,a,b,2,Sky Bet League One\n2030-31,Luton,a,b,2,Sky Bet League One\n"
        #expect(throws: ClubLeagueSheetError.badSeason(row: 4, text: "2030-31")) {
            try ClubLeagueSheet.read(text, leagues: leagues)
        }
    }

    @Test func aMissingColumnIsNamed() {
        #expect(throws: ClubLeagueSheetError.missingColumn("league")) {
            try ClubLeagueSheet.read("season,club\n2030/31,Barnet\n", leagues: leagues)
        }
        #expect(throws: ClubLeagueSheetError.missingColumn("season")) {
            try ClubLeagueSheet.read("club,league\nBarnet,Sky Bet League One\n", leagues: leagues)
        }
    }

    @Test func aSheetWithNoRowsIsEmpty() {
        #expect(throws: ClubLeagueSheetError.empty) {
            try ClubLeagueSheet.read("\(header)\n\n", leagues: leagues)
        }
        #expect(throws: ClubLeagueSheetError.empty) {
            try ClubLeagueSheet.read("", leagues: leagues)
        }
    }
}
