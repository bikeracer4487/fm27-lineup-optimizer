import Foundation
import Testing
@testable import LineupEngine

/// How often a player would start for a club bidding for him: his ability against its squad, corrected by who has been
/// starting.
@Suite struct LoanShareTests {
    let parameters = EngineParameters.fm27
    let today = Day(iso: "2034-01-03")!
    let twoStrikers: [Position] = [.goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight,
                                   .midfielderLeft, .midfielderCentral, .midfielderCentral, .midfielderRight,
                                   .striker, .striker]
    /// The same with a player off the striker, so a club with one striker plays it.
    let oneStriker: [Position] = [.goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight,
                                  .midfielderLeft, .midfielderCentral, .midfielderCentral, .midfielderRight,
                                  .attackingMidCentral, .striker]
    /// No striker at all.
    let noStriker: [Position] = [.goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight,
                                 .midfielderLeft, .midfielderCentral, .midfielderCentral, .midfielderRight,
                                 .attackingMidCentral, .attackingMidCentral]

    func man(_ id: Int, _ name: String, _ ability: Int, _ position: Position, joined: String? = "7/1/2030",
             injured: Bool = false, club: String = "Luton") -> Player {
        var player = Player.fixture(name: name, familiarity: [position: 20], currentAbility: ability,
                                    potentialAbility: 140, club: club)
        player.id = .fmrte(id)
        player.isInjured = injured
        if let joined { player.extras["JoinedClubDate"] = joined }
        return player
    }

    var him: Player { man(1, "A. Smith", 90, .striker, club: "Oxford City") }

    /// Ten men, and one striker of `ability`.
    func squad(rival ability: Int, joined: String? = "7/1/2030", injured: Bool = false, id: Int = 50) -> [Player] {
        [man(40, "Gary Keeper", 80, .goalkeeper), man(41, "Lee Left", 80, .defenderLeft),
         man(42, "Dan Centre", 80, .defenderCentral), man(43, "Don Centre", 80, .defenderCentral),
         man(44, "Rob Right", 80, .defenderRight), man(45, "Mal Left", 80, .midfielderLeft),
         man(46, "Mick Centre", 80, .midfielderCentral), man(47, "Max Centre", 80, .midfielderCentral),
         man(48, "Ray Right", 80, .midfielderRight), man(49, "Al Ten", 80, .attackingMidCentral),
         man(id, "Bob Rival", ability, .striker, joined: joined, injured: injured)]
    }

    func form(_ positions: [Position], _ share: Double = 100, _ name: String = "F", started: Int? = nil) -> LoanBidFormation {
        LoanBidFormation(name: name, share: share, positions: positions, started: started)
    }

    func club(rivalStarts: Int?, games: Int? = 27, starterID: Int = 50, starterName: String = "Bob Rival",
              inPossession: [LoanBidFormation]? = nil, outOfPossession: [LoanBidFormation] = []) -> LoanBidClub {
        LoanBidClub(id: 677, name: "Luton", leagueGamesPlayed: games, inPossession: inPossession ?? [form(oneStriker)],
                    outOfPossession: outOfPossession,
                    starts: rivalStarts.map { [LoanBidStarter(id: starterID, name: starterName, league: $0)] } ?? [])
    }

    func share(_ squad: [Player], _ club: LoanBidClub) throws -> LoanShare {
        try #require(try LoanCandidates.share(player: him, theirs: squad, club: club, own: [him], ownClub: "Oxford City",
                                              asOf: today, parameters: parameters))
    }

    @Test func aRegularRivalLowersAFirstChoice() throws {
        let lowered = try share(squad(rival: 80), club(rivalStarts: 20))
        #expect(lowered.share == 0.65)
        #expect(lowered.readings[0].step == .down && lowered.readings[0].rivalStarts == 20)
        let kept = try share(squad(rival: 80), club(rivalStarts: 15))
        #expect(kept.share == 0.8 && kept.readings[0].step == .none)
    }

    @Test func anIrregularRivalRaisesASecondChoice() throws {
        #expect(try share(squad(rival: 98), club(rivalStarts: 8)).share == 0.35)
        #expect(try share(squad(rival: 98), club(rivalStarts: 15)).share == 0.15)
        #expect(try share(squad(rival: 93), club(rivalStarts: 8)).share == 0.65)
    }

    @Test func fewStartsSayNothingOfAManHurtOrNew() throws {
        let few = club(rivalStarts: 2)
        #expect(try share(squad(rival: 98, injured: true), few).share == 0.15)
        #expect(try share(squad(rival: 98, joined: "11/24/2033"), few).share == 0.15)
        #expect(try share(squad(rival: 98, joined: nil), few).share == 0.15)
        #expect(try share(squad(rival: 98, joined: "9/1/2033"), few).share == 0.35)
    }

    @Test func aSeasonJustBegunSaysNothing() throws {
        #expect(try share(squad(rival: 98), club(rivalStarts: 0, games: 9)).share == 0.15)
        #expect(try share(squad(rival: 80), club(rivalStarts: 9, games: 9)).share == 0.8)
        #expect(try share(squad(rival: 98), club(rivalStarts: 0, games: 10)).share == 0.35)
    }

    @Test func aRivalWhoseStartsAreNotKnownChangesNothing() throws {
        let unknown = try share(squad(rival: 98), club(rivalStarts: nil))
        #expect(unknown.share == 0.15 && !unknown.rivalStartsKnown)
        let noGames = try share(squad(rival: 98), club(rivalStarts: 2, games: nil))
        #expect(noGames.share == 0.15 && !noGames.rivalStartsKnown)
        #expect(try share(squad(rival: 98), club(rivalStarts: 8)).rivalStartsKnown)
    }

    @Test func aRivalIsFoundByNameWhenHisNumberIsNot() throws {
        #expect(try share(squad(rival: 98), club(rivalStarts: 8, starterID: 999)).share == 0.35)
        #expect(try !share(squad(rival: 98), club(rivalStarts: 8, starterID: 999, starterName: "Someone Else")).rivalStartsKnown)
        var twins = club(rivalStarts: 8, starterID: 999)
        twins.starts.append(LoanBidStarter(id: 998, name: "Bob Rival", league: 20))
        #expect(try !share(squad(rival: 98), twins).rivalStartsKnown)
    }

    @Test func formationsAreAveragedByUseAndThePhasesEvenly() throws {
        // Clear first choice where there is a striker; no place of his where there is none.
        let mixed = club(rivalStarts: 15, inPossession: [form(oneStriker, 75), form(noStriker, 25)],
                         outOfPossession: [form(oneStriker)])
        #expect(abs(try share(squad(rival: 80), mixed).share - 0.7) < 1e-9)
    }

    @Test func aShapeWithoutTheBallHeDoesNotFitIsLeftOut() throws {
        let some = club(rivalStarts: 15, outOfPossession: [form(noStriker, 60), form(oneStriker, 40)])
        #expect(try share(squad(rival: 80), some).share == 0.8)
        let none = club(rivalStarts: 15, outOfPossession: [form(noStriker)])
        #expect(try share(squad(rival: 80), none).share == 0.65)
    }

    @Test func aFormationHardlyUsedIsNotRead() throws {
        let rare = club(rivalStarts: 15, inPossession: [form(oneStriker, 91), form(noStriker, 9)])
        let read = try share(squad(rival: 80), rare)
        #expect(read.readings.count == 1 && abs(read.share - 0.8) < 1e-9)
        let used = club(rivalStarts: 15, inPossession: [form(oneStriker, 90), form(noStriker, 10)])
        #expect(abs(try share(squad(rival: 80), used).share - 0.72) < 1e-9)
    }

    @Test func formationsAreWeightedByTheGamesStartedInThem() throws {
        // Thun, 1 January 2035: 29% of the minutes in shapes with his position, and not one start in them.
        let never = club(rivalStarts: 15, inPossession: [form(noStriker, 71.4, started: 20), form(oneStriker, 28.6, started: 0)])
        let read = try share(squad(rival: 80), never)
        #expect(read.share == 0 && read.readings.count == 1)
        #expect(read.readings[0].started == LoanStarted(games: 20, of: 20) && read.readings[0].weight == 100)
        let some = club(rivalStarts: 15, inPossession: [form(noStriker, 71.4, started: 5), form(oneStriker, 28.6, started: 15)])
        #expect(abs(try share(squad(rival: 80), some).share - 0.6) < 1e-9)
    }

    @Test func minutesAreReadWhenStartsSayNothing() throws {
        // An older file for one formation, or a season with no game started: 0.8 of the 29% of minutes.
        for starts in [(20, nil), (nil, nil), (0, 0)] as [(Int?, Int?)] {
            let one = club(rivalStarts: 15, inPossession: [form(noStriker, 71, started: starts.0), form(oneStriker, 29, started: starts.1)])
            let read = try share(squad(rival: 80), one)
            #expect(abs(read.share - 0.8 * 0.29) < 1e-9 && read.readings.allSatisfy { $0.started == nil })
        }
    }

    @Test func aShapeWithoutTheBallGivenNoMinutesIsReadByItsStarts() throws {
        // The game gives some clubs' only shape without the ball 0% of the minutes.
        let one = club(rivalStarts: 15, outOfPossession: [form(noStriker, 0, started: 20)])
        #expect(try share(squad(rival: 80), one).share == 0.65)
    }

    @Test func noFormationGivesNoFigure() throws {
        #expect(try LoanCandidates.share(player: him, theirs: squad(rival: 80), club: club(rivalStarts: 8, inPossession: []),
                                         own: [him], ownClub: "Oxford City", asOf: today, parameters: parameters) == nil)
    }
}
