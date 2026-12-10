import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanSharedPlaceTests {
    func loanee(_ name: String, at club: String, _ familiarity: [Position: Int]) -> Player {
        Player.fixture(name: name, squad: .u21, familiarity: familiarity, loanedTo: club)
    }

    @Test func twoForwardsAtOneClubShareTheStrikerPlace() throws {
        let howes = loanee("Martin Howes", at: "Crawley", [.striker: 20])
        let agholor = loanee("Felix Agholor", at: "crawley", [.striker: 15])
        let other = loanee("Tom Other", at: "Barnet", [.striker: 20])
        let shared = try LoanOut.sharedPlaces(for: agholor, among: [howes, agholor, other], parameters: .fm27)
        #expect(shared == [SharedLoanPlace(name: "Martin Howes", positions: [.striker])])
        #expect(AdvisorText.loanSharedPlace(shared[0], club: "Crawley")
            == "Martin Howes is also on loan at Crawley and plays striker too: one of them may lose the place.")
    }

    @Test func aSharedClubWithoutASharedPositionGivesNoLine() throws {
        let back = loanee("Dan Back", at: "Crawley", [.defenderCentral: 20])
        let forward = loanee("Fred Forward", at: "Crawley", [.striker: 20])
        #expect(try LoanOut.sharedPlaces(for: forward, among: [back, forward], parameters: .fm27) == [])
    }

    @Test func aPositionUnder10DoesNotCount() throws {
        let a = loanee("Ann Alpha", at: "Crawley", [.striker: 20])
        let nine = loanee("Ben Nine", at: "Crawley", [.striker: 9])
        let ten = loanee("Cal Ten", at: "Crawley", [.striker: 10])
        #expect(try LoanOut.sharedPlaces(for: a, among: [a, nine], parameters: .fm27) == [])
        #expect(try LoanOut.sharedPlaces(for: a, among: [a, ten], parameters: .fm27)
            == [SharedLoanPlace(name: "Cal Ten", positions: [.striker])])
    }

    @Test func anotherClubGivesNoLine() throws {
        let a = loanee("Ann Alpha", at: "Crawley", [.striker: 20])
        let b = loanee("Ben Beta", at: "Crawley Town", [.striker: 20])
        #expect(try LoanOut.sharedPlaces(for: a, among: [a, b], parameters: .fm27) == [])
    }

    @Test func severalPlayersAreOrderedByNameAndSeveralPositionsAreListed() throws {
        let a = loanee("Ann Alpha", at: "Crawley", [.striker: 20, .attackingMidCentral: 20, .midfielderCentral: 20])
        let z = loanee("Zed Zulu", at: "Crawley", [.striker: 20])
        let b = loanee("Ben Beta", at: "Crawley", [.striker: 12, .attackingMidCentral: 12, .midfielderCentral: 12])
        let shared = try LoanOut.sharedPlaces(for: a, among: [z, a, b], parameters: .fm27)
        #expect(shared.map(\.name) == ["Ben Beta", "Zed Zulu"])
        #expect(shared[0].positions == [.midfielderCentral, .attackingMidCentral, .striker])
        let two = SharedLoanPlace(name: "B", positions: [.attackingMidCentral, .striker])
        #expect(AdvisorText.loanSharedPlace(two, club: "Crawley").contains("plays \(PositionText.plain(.attackingMidCentral)) and \(PositionText.plain(.striker)) too"))
        let three = SharedLoanPlace(name: "B", positions: [.midfielderCentral, .attackingMidCentral, .striker])
        #expect(AdvisorText.loanSharedPlace(three, club: "Crawley").contains(
            "plays \(PositionText.plain(.midfielderCentral)), \(PositionText.plain(.attackingMidCentral)) and \(PositionText.plain(.striker)) too"))
    }

    @Test func aMissingFamiliarityThrows() {
        var a = loanee("Ann Alpha", at: "Crawley", [.striker: 20])
        a.familiarity[.striker] = nil
        let b = loanee("Ben Beta", at: "Crawley", [.striker: 20])
        #expect(throws: RatingError.self) { try LoanOut.sharedPlaces(for: a, among: [a, b], parameters: .fm27) }
    }

    @Test func theLineFollowsTheCheckLine() {
        let check = LoanCheck(player: PlayerID(key: "a"), name: "A", age: 19, club: "Crawley", league: nil, leagueUnlisted: nil,
                              leagueAssumed: false, belowEstablished: false, starts: 12, needed: 4,
                              judgement: .matchPoints(growth: 10), began: Day(year: 2030, month: 9, day: 1)!,
                              beganAssumed: false, seasonMonths: 3, state: .onCourse, recall: nil,
                              sharedWith: [SharedLoanPlace(name: "Martin Howes", positions: [.striker])])
        let lines = AdvisorText.loanCheckLines(check, rules: .fm27)
        #expect(lines[1] == "Martin Howes is also on loan at Crawley and plays striker too: one of them may lose the place.")
    }

    @Test func runningLoansInTheRemovalReportCarryTheirSharedPlaces() throws {
        let support = RemovalTests()
        func away(_ name: String, to club: String) -> Player {
            support.target(name) { p in
                p.loanedTo = club
                p.familiarity[.striker] = 20
            }
        }
        let report = try support.report([away("Ann Alpha", to: "Crawley"), away("Ben Beta", to: "crawley"),
                                         away("Cal Gamma", to: "Barnet")])
        let checks = report.loanOut.outOnLoan
        func shared(_ name: String) throws -> [SharedLoanPlace] { try #require(checks.first { $0.name == name }).sharedWith }
        #expect(try shared("Ann Alpha") == [SharedLoanPlace(name: "Ben Beta", positions: [.striker])])
        #expect(try shared("Ben Beta") == [SharedLoanPlace(name: "Ann Alpha", positions: [.striker])])
        #expect(try shared("Cal Gamma") == [])
    }
}
