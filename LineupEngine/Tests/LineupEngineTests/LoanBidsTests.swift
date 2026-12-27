import Foundation
import Testing
@testable import LineupEngine

/// The file the Loan Scout plugin writes, on an invented one.
@Suite struct LoanBidsTests {
    typealias Object = [String: Any]

    func file() throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "invented", withExtension: "json", subdirectory: "Fixtures/loan-bids"))
        return try Data(contentsOf: url)
    }

    /// The invented file with one change made to it.
    func changed(_ change: (inout Object) -> Void) throws -> Data {
        var object = try #require(JSONSerialization.jsonObject(with: file()) as? Object)
        change(&object)
        return try JSONSerialization.data(withJSONObject: object)
    }

    func changingLuton(_ change: (inout Object) -> Void) throws -> Data {
        try changed { root in
            var clubs = root["clubs"] as! [Object]
            change(&clubs[0])
            root["clubs"] = clubs
        }
    }

    @Test func readsEveryField() throws {
        let bids = try LoanBids.decode(file())
        #expect(bids.gameDate == Day(iso: "2034-01-03"))
        #expect(bids.ownClub == "Oxford City")
        #expect(bids.bids.count == 5)
        #expect(bids.bids[0] == LoanBid(player: 2002100001, playerName: "A. Smith", club: 677, length: "End of season",
                                        ends: Day(iso: "2034-06-30"), status: "Star Player", canPlayInCups: true,
                                        fee: "$5.25K p/m", wageShare: 90))
        #expect(bids.players[0] == LoanBidPlayer(id: 2002100001, playedIn: [419431064]))
        let luton = bids.clubs[0]
        #expect(luton.league == LoanBidLeague(id: 419430409, name: "Sky Bet League One", nation: "England",
                                              reputation: 110, scheduled: true, ends: Day(iso: "2034-05-21")))
        #expect(luton.leagueGamesPlayed == 27)
        #expect(luton.inPossession[0].positions.count == 11)
        #expect(luton.inPossession[0].positions.first == .goalkeeper)
        #expect(luton.outOfPossession[0].share == 76)
        #expect(luton.fixtures.map(\.kind) == [.cup, .league])
        #expect(luton.lastSeason == [Day(iso: "2032-08-13")])
        #expect(luton.starts == [LoanBidStarter(id: 900001, name: "Tom Invented", league: 13)])
    }

    @Test func aClubsNationIsReadAndAnOlderFileHasNone() throws {
        #expect(try LoanBids.decode(file()).clubs[0].nation == nil)
        #expect(try LoanBids.decode(changingLuton { $0["nation"] = "England" }).clubs[0].nation == "England")
    }

    @Test func theGamesStartedInAFormationAreReadAndAnOlderFileHasNone() throws {
        #expect(try LoanBids.decode(file()).clubs[0].inPossession[0].started == nil)
        func started(_ games: Int) throws -> Data {
            try changingLuton { luton in
                var forms = luton["inPossession"] as! [Object]
                forms[0]["started"] = games
                luton["inPossession"] = forms
            }
        }
        #expect(try LoanBids.decode(started(20)).clubs[0].inPossession[0].started == 20)
        #expect(throws: LoanBidsError.badValue(club: "Luton", field: "started")) { try LoanBids.decode(started(-1)) }
    }

    @Test func absentStaysAbsent() throws {
        let bids = try LoanBids.decode(file())
        #expect(bids.bids[3].canPlayInCups == nil)
        #expect(bids.bids[3].wageShare == nil)
        #expect(bids.players[1].playedIn == nil)
        #expect(bids.players[2].playedIn == [])
        #expect(bids.clubs[3].league == nil)
        #expect(bids.clubs[4].league?.reputation == nil)
        #expect(bids.clubs[4].leagueGamesPlayed == nil)
    }

    @Test func twoClubsOfOneNameStayApart() throws {
        let bids = try LoanBids.decode(file())
        #expect(bids.club(10)?.league?.nation == "Wales")
        #expect(bids.club(11)?.league?.nation == "Malta")
        #expect(bids.club(99) == nil)
    }

    @Test func survivesBeingSavedAndReadBack() throws {
        let bids = try LoanBids.decode(file())
        #expect(try JSONDecoder().decode(LoanBids.self, from: JSONEncoder().encode(bids)) == bids)
    }

    @Test func refusesANewerVersion() throws {
        let data = try changed { $0["version"] = 2 }
        #expect(throws: LoanBidsError.newerVersion(2)) { try LoanBids.decode(data) }
    }

    @Test func refusesAFormationNotOfElevenKnownPositions() throws {
        let bad = LoanBidsError.badValue(club: "Luton", field: "positions")
        let ten = try changingLuton { luton in
            var forms = luton["inPossession"] as! [Object]
            forms[0]["positions"] = Array((forms[0]["positions"] as! [String]).dropLast())
            luton["inPossession"] = forms
        }
        #expect(throws: bad) { try LoanBids.decode(ten) }
        let unknown = try changingLuton { luton in
            var forms = luton["outOfPossession"] as! [Object]
            var positions = forms[0]["positions"] as! [String]
            positions[3] = "SW"
            forms[0]["positions"] = positions
            luton["outOfPossession"] = forms
        }
        #expect(throws: bad) { try LoanBids.decode(unknown) }
    }

    @Test func refusesValuesOutOfRange() throws {
        let reputation = try changingLuton { luton in
            var league = luton["league"] as! Object
            league["reputation"] = 201
            luton["league"] = league
        }
        #expect(throws: LoanBidsError.badValue(club: "Luton", field: "reputation")) { try LoanBids.decode(reputation) }
        let share = try changingLuton { luton in
            var forms = luton["inPossession"] as! [Object]
            forms[0]["share"] = 101
            luton["inPossession"] = forms
        }
        #expect(throws: LoanBidsError.badValue(club: "Luton", field: "share")) { try LoanBids.decode(share) }
        let games = try changingLuton { $0["leagueGamesPlayed"] = -1 }
        #expect(throws: LoanBidsError.badValue(club: "Luton", field: "leagueGamesPlayed")) { try LoanBids.decode(games) }
    }

    @Test func refusesABidFromAClubNotInTheFile() throws {
        let data = try changed { root in
            var bids = root["bids"] as! [Object]
            bids[0]["club"] = 99
            root["bids"] = bids
        }
        #expect(throws: LoanBidsError.clubMissing(99)) { try LoanBids.decode(data) }
    }

    @Test func refusesAClubGivenTwice() throws {
        let data = try changed { root in
            let clubs = root["clubs"] as! [Object]
            root["clubs"] = clubs + [clubs[0]]
        }
        #expect(throws: LoanBidsError.duplicateClub(677)) { try LoanBids.decode(data) }
    }

    @Test func refusesTextThatIsNotAFile() {
        #expect { try LoanBids.decode(Data("nonsense".utf8)) } throws: { error in
            if case LoanBidsError.unreadable = error { true } else { false }
        }
    }

    @Test func everyErrorHasASentence() {
        #expect(ErrorDescriptions.describe(LoanBidsError.newerVersion(2) as any Error)
            == "The bids file was written by a newer Loan Scout than this app knows. Update the app.")
        #expect(ErrorDescriptions.describe(LoanBidsError.badValue(club: "Luton", field: "reputation"))
            == "The bids file has a value for Luton that cannot be right (reputation). Nothing was read; gather the bids again.")
        #expect(ErrorDescriptions.describe(LoanBidsError.unreadable("x"))
            == "The bids file could not be read. Gather the bids again. (x)")
        #expect(ErrorDescriptions.describe(LoanBidsError.clubMissing(99))
            == "The bids file has a bid from a club it does not describe (99). Nothing was read; gather the bids again.")
        #expect(ErrorDescriptions.describe(LoanBidsError.duplicateClub(677))
            == "The bids file describes one club twice (677). Nothing was read; gather the bids again.")
    }
}
