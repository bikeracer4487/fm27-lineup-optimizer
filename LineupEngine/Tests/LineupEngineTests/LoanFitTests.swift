import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanFitTests {
    let parameters = EngineParameters.fm27
    let ownClub = "Oxford City"
    let fourFourTwo: [Position] = [.goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight,
                                   .midfielderLeft, .midfielderCentral, .midfielderCentral, .midfielderRight,
                                   .striker, .striker]
    let fourTwoThreeOne: [Position] = [.goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight,
                                       .defensiveMidfielder, .defensiveMidfielder, .attackingMidLeft,
                                       .attackingMidCentral, .attackingMidRight, .striker]
    let leagueTwo = LoanLeague(name: "Sky Bet League Two", nation: "England", reputation: 80, gamesPerSeason: 46,
                               monthsPerSeason: 10, evidence: .derived, source: "test")

    /// A player with a name, ability and familiarity map; every other position at 1.
    func man(_ name: String, _ ability: Int, _ familiarity: [Position: Int], club: String? = "Crawley",
             loanedTo: String? = nil, age: Int = 22) -> Player {
        .fixture(name: name, age: age, familiarity: familiarity, currentAbility: ability, potentialAbility: 140,
                 club: club, loanedTo: loanedTo)
    }

    /// Nine of the club's players, one or two to each place of a 4-4-2 but the strikers.
    var backNine: [Player] {
        [man("Gary Keeper", 80, [.goalkeeper: 20]),
         man("Lee Left", 80, [.defenderLeft: 20]),
         man("Dan Centre", 80, [.defenderCentral: 20]),
         man("Don Centre", 79, [.defenderCentral: 20]),
         man("Rob Right", 80, [.defenderRight: 20]),
         man("Mal Left", 80, [.midfielderLeft: 20]),
         man("Mick Centre", 80, [.midfielderCentral: 20]),
         man("Max Centre", 79, [.midfielderCentral: 20]),
         man("Ray Right", 80, [.midfielderRight: 20])]
    }

    func striker(_ name: String, _ ability: Int, familiarity: Int = 18) -> Player {
        man(name, ability, [.striker: familiarity])
    }

    func him(_ ability: Int, _ familiarity: [Position: Int] = [.striker: 20], loanedTo: String? = nil) -> Player {
        man("Sam Agholor", ability, familiarity, club: ownClub, loanedTo: loanedTo, age: 20)
    }

    func read(_ player: Player, _ theirs: [Player], named: String = "Crawley", own: [Player]? = nil,
              positions: [Position]? = nil, league: LoanLeague?? = nil, asked: LoanAsked? = nil) throws -> LoanFitReport {
        try LoanFit.read(player, theirs: theirs, named: named, own: own ?? [player], ownClub: ownClub,
                         positions: positions ?? fourFourTwo, league: league ?? leagueTwo, asked: asked,
                         parameters: parameters)
    }

    // MARK: Who stands between him and the place

    @Test func theRivalIsWhoWouldTakeHisPlaceOrHoldsIt() throws {
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let bob = squad.last!.id
        #expect(try read(him(100), squad).rival == bob)
        // Second choice: the weaker of the two strikers.
        #expect(try read(him(70), squad).rival == bob)
        // Nobody else can play there, and nowhere he is comfortable.
        #expect(try read(him(100), backNine + [striker("Tom Ninety", 90), man("Ted Spare", 60, [.goalkeeper: 20])]).rival == nil)
        #expect(try read(him(100, [.wingBackLeft: 20]), squad).rival == nil)
    }

    // MARK: His place

    @Test func aClearFirstChoiceStartsMostGames() throws {
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let r = try read(him(100), squad)
        #expect(r.place == .first(.striker, margin: 20, replacedBy: "Bob Eighty"))   // 80 takes his place without him
        #expect(r.share == 0.8)
        #expect(abs(r.startsAMonth! - 3.68) < 1e-9)
        #expect(r.club == "Crawley")
        #expect(r.counted == 11 && r.awayOnLoan == 0)
        #expect(r.charts.map(\.position) == [.striker])
        #expect(r.charts[0].places == 2)
        #expect(r.charts[0].rows.map(\.name) == ["Sam Agholor", "Tom Ninety", "Bob Eighty"])
        #expect(r.charts[0].rows.map(\.holdsAPlace) == [true, true, false])
        #expect(r.charts[0].rows[0].isHim && !r.charts[0].rows[0].isYours)
    }

    @Test func aCloseFirstChoiceStartsFewer() throws {
        let squad = backNine + [striker("Tom Ninety-Eight", 98), striker("Bob Ninety-Six", 96)]
        let r = try read(him(100), squad)
        #expect(r.place == .first(.striker, margin: 4, replacedBy: "Bob Ninety-Six"))
        #expect(r.share == 0.65)
    }

    @Test func aFirstChoiceNobodyCanReplaceHasNoMargin() throws {
        let squad = backNine + [striker("Tom Ninety", 90), man("Ian Spare", 60, [.goalkeeper: 20])]
        let r = try read(him(85), squad)
        #expect(r.place == .first(.striker, margin: nil, replacedBy: nil))
        #expect(r.share == 0.8)
    }

    @Test func theCrawleyPairGivesSecondChoiceOneBehind() throws {
        let howes = man("Martin Howes", 92, [.striker: 20], club: ownClub, loanedTo: "Crawley")
        let squad = backNine + [howes, striker("Tom Smith", 91), striker("Joe Bloggs", 78)]
        let agholor = him(90)
        let r = try read(agholor, squad, own: [agholor, howes])
        #expect(r.place == .second(.striker, behind: 1) && r.share == 0.35)
        #expect(r.charts[0].rows.map(\.name) == ["Martin Howes", "Tom Smith", "Sam Agholor", "Joe Bloggs"])
        #expect(r.charts[0].rows[0].isYours)
        #expect(!r.charts[0].rows[1].isYours && r.charts[0].rows[2].isHim)
        #expect(abs(r.startsAMonth! - 0.35 * 4.6) < 1e-9)
    }

    @Test func farBehindTheSecondPlaceStartsLittle() throws {
        let squad = backNine + [striker("Tom Smith", 99), striker("Joe Bloggs", 98)]
        let r = try read(him(90), squad)
        #expect(r.place == .second(.striker, behind: 8) && r.share == 0.15)
    }

    @Test func aPlayerStartingElsewhereIsNotAheadOfHim() throws {
        // 4-2-3-1: the 120 centre-back is the only one besides Dom Mid comfortable at DM, so he starts there.
        let squad = [man("Gary Keeper", 80, [.goalkeeper: 20]),
                     man("Lee Left", 80, [.defenderLeft: 20]),
                     man("Rob Right", 80, [.defenderRight: 20]),
                     man("Carl Hundred", 100, [.defenderCentral: 20]),
                     man("Dave Ninety-Eight", 98, [.defenderCentral: 20]),
                     man("Bruno Big", 120, [.defenderCentral: 20, .defensiveMidfielder: 15]),
                     man("Dom Mid", 70, [.defensiveMidfielder: 20]),
                     man("Al Left", 80, [.attackingMidLeft: 20]),
                     man("Cy Centre", 80, [.attackingMidCentral: 20]),
                     man("Ari Right", 80, [.attackingMidRight: 20]),
                     man("Stu Striker", 80, [.striker: 20])]
        let r = try read(him(95, [.defenderCentral: 20]), squad, positions: fourTwoThreeOne)
        #expect(r.place == .second(.defenderCentral, behind: 3))
        let chart = try #require(r.charts.first { $0.position == .defenderCentral })
        #expect(chart.places == 2)
        #expect(chart.rows.map(\.name) == ["Bruno Big", "Carl Hundred", "Dave Ninety-Eight", "Sam Agholor"])
        #expect(chart.rows[0].startsAt == .defensiveMidfielder && !chart.rows[0].holdsAPlace)
        #expect(chart.rows[1].holdsAPlace && chart.rows[1].startsAt == nil)
        #expect(chart.rows[3].startsAt == nil && !chart.rows[3].holdsAPlace)
        #expect(r.eleven.map(\.position) == fourTwoThreeOne)
        #expect(r.eleven.filter { $0.position == .defensiveMidfielder }.compactMap(\.name).sorted()
            == ["Bruno Big", "Dom Mid"])
    }

    @Test func twoPlacesMakeThirdTheSecondChoice() throws {
        var squad = backNine
        squad[2] = man("Dan Centre", 100, [.defenderCentral: 20])
        squad[3] = man("Don Centre", 96, [.defenderCentral: 20])
        squad += [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let r = try read(him(93, [.defenderCentral: 20]), squad)
        #expect(r.place == .second(.defenderCentral, behind: 3))
        #expect(r.share == 0.35)
        // One more centre-back above him, not in the eleven: he is the third choice, fourth in the chart.
        let lower = try read(him(93, [.defenderCentral: 20]), squad + [man("Nat Ninety-Four", 94, [.defenderCentral: 20])])
        #expect(lower.place == .lower(.defenderCentral, place: 3, behind: 3))
        #expect(lower.share == 0.05)
        #expect(AdvisorText.loanFitPlace(lower.place) == "Likely third choice at centre-back, 3 behind.")
    }

    @Test func hisBestPositionGivesTheVerdict() throws {
        // Second at striker by 8, second at centre-back by 1: centre-back, the smaller gap.
        var squad = backNine
        squad[2] = man("Dan Centre", 100, [.defenderCentral: 20])
        squad[3] = man("Don Centre", 91, [.defenderCentral: 20])
        squad += [striker("Tom Smith", 99), striker("Joe Bloggs", 98)]
        let r = try read(him(90, [.striker: 20, .defenderCentral: 20]), squad)
        #expect(r.place == .second(.defenderCentral, behind: 1))
        #expect(r.charts.map(\.position) == [.defenderCentral, .striker])
    }

    @Test func aNearerChoiceBeatsASmallerGap() throws {
        // Centre-back: third choice, 10 behind; striker: 6th choice, 8 behind. The third choice is his verdict.
        var squad = backNine
        squad[2] = man("Dan Centre", 100, [.defenderCentral: 20])
        squad[3] = man("Don Centre", 95, [.defenderCentral: 20])
        squad += [man("Nat Ninety-Four", 94, [.defenderCentral: 20])]
        squad += [93, 93, 92, 91, 90, 89].enumerated().map { striker("Striker \($0.offset)", $0.element) }
        let r = try read(him(85, [.striker: 20, .defenderCentral: 20]), squad)
        #expect(r.place == .lower(.defenderCentral, place: 3, behind: 10))
    }

    @Test func theCloseMarginIncludesFive() throws {
        func share(_ ability: Int, _ strikers: [Int]) throws -> (LoanFitPlace, Double?) {
            let squad = backNine + strikers.enumerated().map { striker("Striker \($0.offset)", $0.element) }
            let r = try read(him(ability), squad)
            return (r.place, r.share)
        }
        #expect(try share(100, [98, 95]) == (.first(.striker, margin: 5, replacedBy: "Striker 1"), 0.65))
        #expect(try share(100, [98, 94]) == (.first(.striker, margin: 6, replacedBy: "Striker 1"), 0.8))
        #expect(try share(90, [99, 95]) == (.second(.striker, behind: 5), 0.35))
        #expect(try share(90, [99, 96]) == (.second(.striker, behind: 6), 0.15))
    }

    @Test func notComfortableAnywhereGivesNoFigure() throws {
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let r = try read(him(100, [.wingBackLeft: 20]), squad)
        #expect(r.place == .notComfortable)
        #expect(r.share == nil && r.startsAMonth == nil)
        #expect(r.charts.isEmpty)
        #expect(r.eleven.count == 11)
    }

    @Test func noLeagueGivesNoStartsFigure() throws {
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let r = try read(him(100), squad, league: .some(nil))
        #expect(r.share == 0.8)
        #expect(r.startsAMonth == nil && r.league == nil)
    }

    /// A league abroad is a reputation band, whose games are not known until the owner types them.
    @Test func aBandGivesNoStartsFigureUntilItsSeasonIsGiven() throws {
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let band = ReputationBand.decent.league
        let r = try read(him(100), squad, league: .some(band))
        #expect(r.share == 0.8)
        #expect(r.startsAMonth == nil && r.league == band)
        let played = try read(him(100), squad, league: .some(band.playing(games: 46, months: 10)))
        let starts = try #require(played.startsAMonth)
        #expect(abs(starts - 3.68) < 1e-9)
        #expect(played.league?.name == band.name)
    }

    @Test func aPositionNobodyPlaysIsFilledOutOfPosition() throws {
        // 4-2-3-1 from a 4-4-2 squad: nobody is comfortable at DM or the attacking midfield.
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let r = try read(him(100), squad, positions: fourTwoThreeOne)
        #expect(r.place == .first(.striker, margin: 10, replacedBy: "Tom Ninety"))
        let filled = r.eleven.filter(\.outOfPosition)
        #expect(filled.map(\.position) == [.defensiveMidfielder, .defensiveMidfielder, .attackingMidLeft,
                                           .attackingMidCentral, .attackingMidRight])
        // The best players left over, in the order of ability then name; Max Centre (79) is left out.
        #expect(filled.map(\.name) == ["Tom Ninety", "Bob Eighty", "Mal Left", "Mick Centre", "Ray Right"])
        #expect(filled.map(\.ability) == [90, 80, 80, 80, 80])
        #expect(r.eleven.filter { !$0.outOfPosition }.count == 6)
        // The striker left out of the solve starts at DM, out of position: not ahead of him at striker.
        #expect(r.charts[0].rows.first { $0.name == "Tom Ninety" }?.startsAt == .defensiveMidfielder)
    }

    @Test func hisOwnRowInThePasteIsReplacedByHisRecord() throws {
        let pasted = man("Sam Agholor", 70, [.striker: 20], club: ownClub, loanedTo: "Crawley", age: 20)
        let squad = backNine + [pasted, striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let r = try read(him(95, loanedTo: "Crawley"), squad)
        let rows = r.charts[0].rows
        #expect(rows.filter { $0.name == "Sam Agholor" }.count == 1)
        #expect(rows.first { $0.isHim }?.ability == 95)
        #expect(r.counted == 11)
        #expect(r.place == .first(.striker, margin: 15, replacedBy: "Bob Eighty"))
    }

    @Test func aLoanedOutRowIsLeftOut() throws {
        let away = man("Ola Away", 99, [.striker: 20], club: "Crawley", loanedTo: "Barnet")
        let squad = backNine + [away, striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let r = try read(him(85), squad)
        #expect(r.awayOnLoan == 1 && r.counted == 11)
        #expect(!r.charts[0].rows.contains { $0.name == "Ola Away" })
        #expect(r.place == .first(.striker, margin: 5, replacedBy: "Bob Eighty"))
    }

    @Test func theRowsNameTheClubOverTheField() throws {
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        #expect(try read(him(100), squad, named: "Somebody Else").club == "Crawley")
        let clubless = squad.map { player -> Player in var p = player; p.club = nil; return p }
        #expect(try read(him(100), clubless, named: "  Crawley Town ").club == "Crawley Town")
    }

    @Test func theMarginIsToWhoTakesHisPositionNotWhoeverComesIn() throws {
        // Without him, Rob Right moves across from right back to left back and Rex Reserve comes in at right back:
        // Rob, 5 below him, takes his place, so he is first choice by 5, close; not 40 over Rex.
        let squad = [man("Gary Keeper", 80, [.goalkeeper: 20]),
                     man("Rob Right", 95, [.defenderRight: 20, .defenderLeft: 15]),
                     man("Rex Reserve", 60, [.defenderRight: 20]),
                     man("Dan Centre", 80, [.defenderCentral: 20]),
                     man("Don Centre", 79, [.defenderCentral: 20]),
                     man("Mal Left", 80, [.midfielderLeft: 20]),
                     man("Mick Centre", 80, [.midfielderCentral: 20]),
                     man("Max Centre", 79, [.midfielderCentral: 20]),
                     man("Ray Right", 80, [.midfielderRight: 20]),
                     striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let r = try read(him(100, [.defenderLeft: 20]), squad)
        #expect(r.place == .first(.defenderLeft, margin: 5, replacedBy: "Rob Right"))
        #expect(r.share == 0.65)
        #expect(AdvisorText.loanFitPlace(r.place)
            == "Likely first choice at left back, 5 ahead of Rob Right, who would take his place.")
    }

    @Test func aStrongerPlayerMovingAcrossGivesANegativeMargin() throws {
        // 4-1-4-1. With him, Zed Ninety plays defensive midfield (him at striker and Zed there beat Zed at striker and
        // Dom at DM); without him, Zed moves across to striker. Zed is 5 above him: the margin is -5, close.
        let fourOneFourOne: [Position] = [.goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight,
                                          .defensiveMidfielder, .midfielderLeft, .midfielderCentral, .midfielderCentral,
                                          .midfielderRight, .striker]
        let squad = backNine + [man("Zed Ninety", 90, [.striker: 20, .defensiveMidfielder: 20]),
                                man("Dom Mid", 70, [.defensiveMidfielder: 20]), striker("Eli Sixty", 60)]
        let r = try read(him(85), squad, positions: fourOneFourOne)
        #expect(r.place == .first(.striker, margin: -5, replacedBy: "Zed Ninety"))
        #expect(r.share == 0.65)
    }

    @Test func heIsNeverAFillIn() throws {
        // 4-2-3-1 from a 4-4-2 squad: nobody is comfortable at DM or the attacking midfield. He is second choice at
        // striker, behind Sid (Tom starts at DM out of position, so is not ahead of him), and the strongest player left
        // over after Tom; he is judged only at striker, so he fills no place.
        let squad = backNine + [striker("Sid Ninety-Nine", 99), striker("Tom Ninety-Eight", 98)]
        let r = try read(him(97), squad, positions: fourTwoThreeOne)
        #expect(!r.eleven.contains { $0.name == "Sam Agholor" })
        #expect(r.eleven.filter(\.outOfPosition).compactMap(\.name)
            == ["Tom Ninety-Eight", "Mal Left", "Mick Centre", "Ray Right", "Max Centre"])
        let rows = try #require(r.charts.first { $0.position == .striker }).rows
        #expect(rows.first { $0.isHim }?.startsAt == nil)
        #expect(rows.first { $0.isHim }?.holdsAPlace == false)
        #expect(r.place == .second(.striker, behind: 2))
        #expect(r.share == 0.35)
    }

    @Test func aGoalkeeperDoesNotFillAnOutfieldPlace() throws {
        // A spare goalkeeper of 95, the best left over, is passed over for the outfield places nobody plays.
        var squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80),
                                man("Ian Spare", 95, [.goalkeeper: 20])]
        squad[0] = man("Gary Keeper", 99, [.goalkeeper: 20])
        let r = try read(him(100), squad, positions: fourTwoThreeOne)
        #expect(!r.eleven.contains { $0.name == "Ian Spare" })
        #expect(r.eleven[0].name == "Gary Keeper")
        #expect(r.eleven.filter(\.outOfPosition).compactMap(\.name)
            == ["Tom Ninety", "Bob Eighty", "Mal Left", "Mick Centre", "Ray Right"])
    }

    @Test func anOutfieldPlayerDoesNotFillTheGoal() throws {
        // No goalkeeper among the counted: the goal is left empty, not given to the best outfield player left over.
        var squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        squad[0] = man("Gus Outfield", 99, [.midfielderLeft: 20])
        let r = try read(him(100), squad)
        #expect(r.eleven[0].position == .goalkeeper)
        #expect(r.eleven[0].name == nil && r.eleven[0].ability == nil)
        #expect(!r.eleven[0].outOfPosition)
        #expect(r.eleven.first { $0.name == "Gus Outfield" }?.position == .midfielderLeft)
        // And with only goalkeepers left for an outfield place nobody plays, it is left empty.
        let keepers = backNine.prefix(1) + (0..<10).map { man("Keeper \($0)", 70, [.goalkeeper: 20]) }
        let empty = try read(him(100), Array(keepers))
        #expect(empty.eleven.dropFirst().filter { $0.name == nil }.count == 9)
        #expect(empty.eleven.filter(\.outOfPosition).isEmpty)
    }

    // MARK: The checks without a player

    @Test func theSquadIsCheckedWithoutAPlayer() throws {
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        func refusal(_ body: () throws -> String) -> LoanFitError? {
            do { _ = try body(); return nil } catch { return error as? LoanFitError }
        }
        #expect(try LoanFit.check(theirs: squad, named: "", own: [], ownClub: ownClub) == "Crawley")
        let clubless = squad.map { p -> Player in var q = p; q.club = nil; return q }
        #expect(try LoanFit.check(theirs: clubless, named: " Crawley Town ", own: [], ownClub: ownClub) == "Crawley Town")
        #expect(refusal { try LoanFit.check(theirs: clubless, named: "  ", own: [], ownClub: ownClub) } == .noClubName)
        let ownSquad = squad.map { p -> Player in var q = p; q.club = ownClub; return q }
        #expect(refusal { try LoanFit.check(theirs: ownSquad, named: "", own: [], ownClub: ownClub) } == .ownSquadPasted)
        #expect(refusal { try LoanFit.check(theirs: clubless, named: "Crawley", own: clubless, ownClub: ownClub) }
            == .ownSquadPasted)
        #expect(refusal { try LoanFit.check(theirs: Array(squad.prefix(10)), named: "", own: [], ownClub: ownClub) }
            == .tooFewPlayers(10))
        let away = man("Ola Away", 99, [.striker: 20], club: "Crawley", loanedTo: "Barnet")
        #expect(refusal { try LoanFit.check(theirs: Array(squad.prefix(10)) + [away], named: "", own: [],
                                            ownClub: ownClub) } == .tooFewPlayers(10))
        // With him given, his own row does not count.
        let pasted = man("Sam Agholor", 70, [.striker: 20], club: ownClub, loanedTo: "Crawley", age: 20)
        let eleven = Array(squad.prefix(10)) + [pasted]
        #expect(try LoanFit.check(theirs: eleven, named: "", own: [], ownClub: ownClub) == "Crawley")
        #expect(refusal { try LoanFit.check(theirs: eleven, named: "", own: [], ownClub: ownClub, besides: him(95)) }
            == .tooFewPlayers(10))
    }

    // MARK: Refusals

    @Test func refusals() throws {
        let squad = backNine + [striker("Tom Ninety", 90), striker("Bob Eighty", 80)]
        let player = him(100)
        func refusal(_ body: () throws -> LoanFitReport) -> LoanFitError? {
            do { _ = try body(); return nil } catch { return error as? LoanFitError }
        }

        let ten = Array(fourFourTwo.prefix(10))
        #expect(refusal { try read(player, squad, positions: ten) } == .notElevenPositions(10))
        var noKeeper = fourFourTwo
        noKeeper[0] = .striker
        #expect(refusal { try read(player, squad, positions: noKeeper) } == .noGoalkeeperFirst)

        let ownSquad = squad.map { p -> Player in var q = p; q.club = ownClub; return q }
        #expect(refusal { try read(player, ownSquad, own: ownSquad) } == .ownSquadPasted)
        // Held by name, age and potential, with no club on the rows.
        let heldByName = squad.map { p -> Player in var q = p; q.club = nil; return q }
        #expect(refusal { try read(player, heldByName, own: heldByName + [player]) } == .ownSquadPasted)

        let clubless = squad.map { p -> Player in var q = p; q.club = nil; return q }
        #expect(refusal { try read(player, clubless, named: "  ") } == .noClubName)

        #expect(refusal { try read(player, Array(squad.prefix(10))) } == .tooFewPlayers(10))
        // His own row does not count towards the eleven.
        let pasted = man("Sam Agholor", 70, [.striker: 20], club: ownClub, loanedTo: "Crawley", age: 20)
        #expect(refusal { try read(player, Array(squad.prefix(10)) + [pasted]) } == .tooFewPlayers(10))

        #expect(ErrorDescriptions.describe(LoanFitError.noClubName as Error)
            == "Type the loan club's name before pasting: the rows pasted do not say which club they are from.")
        #expect(ErrorDescriptions.describe(LoanFitError.ownSquadPasted as Error)
            == "The rows pasted are your own players. Open the loan club's squad in FMRTE and copy that.")
        #expect(ErrorDescriptions.describe(LoanFitError.tooFewPlayers(10) as Error)
            == "The rows pasted have only 10 of the club's players besides him who are not away on loan; "
            + "eleven are needed.")
        #expect(ErrorDescriptions.describe(LoanFitError.notElevenPositions(10) as Error)
            == "The formation has 10 positions; it needs eleven.")
        #expect(ErrorDescriptions.describe(LoanFitError.noGoalkeeperFirst as Error)
            == "The formation's first position must be the goalkeeper.")
    }

    @Test func aMissingFamiliarityIsAnError() {
        var gap = striker("Tom Ninety", 90)
        gap.familiarity[.defenderLeft] = nil
        let squad = backNine + [gap, striker("Bob Eighty", 80)]
        #expect(throws: RatingError.missingFamiliarity(player: "Tom Ninety", position: .defenderLeft)) {
            try read(him(100), squad)
        }
    }

    // MARK: Same inputs, same answer

    @Test func sameInputsSameAnswerWithTies() throws {
        let squad = backNine + [striker("Zed Ninety", 90), striker("Abe Ninety", 90)]
        let first = try read(him(85), squad)
        #expect(first.charts[0].rows.map(\.name) == ["Abe Ninety", "Zed Ninety", "Sam Agholor"])
        #expect(first.place == .second(.striker, behind: 5))
        #expect(try read(him(85), squad) == first)
        #expect(try read(him(85), squad.reversed()) == first)
        // Level with a holder: the name decides who holds the place.
        let level = try read(him(90), squad)
        #expect(level.charts[0].rows.map(\.name) == ["Abe Ninety", "Sam Agholor", "Zed Ninety"])
        #expect(level.place == .first(.striker, margin: 0, replacedBy: "Zed Ninety"))
        #expect(try read(him(90), squad.reversed()) == level)
    }

    // MARK: The rules

    @Test func theRulesAreListedWithTheirEvidence() {
        let fit = LoanOutRules.fm27.fit
        #expect(fit.evidence == .derived)
        #expect(fit.source.contains("Howes and Agholor at Crawley"))
        #expect(fit.value.closeMargin == 5)
        #expect(fit.value.shares == LoanFitShares(firstClear: 0.8, firstClose: 0.65, secondClose: 0.35,
                                                  secondBehind: 0.15, lower: 0.05))
        #expect(fit.value.formations.map(\.name)
            == ["4-4-2", "4-4-1-1", "4-2-3-1", "4-3-3", "4-1-4-1", "4-5-1", "4-3-1-2", "3-5-2", "3-4-3", "5-3-2"])
        #expect(fit.value.formations.allSatisfy { $0.positions.count == 11 && $0.positions.first == .goalkeeper
            && $0.positions.dropFirst().allSatisfy { $0 != .goalkeeper } })
        #expect(fit.value.formations[0].positions == fourFourTwo)
        #expect(fit.value.formations[2].positions == fourTwoThreeOne)
        #expect(Set(fit.value.formations.map(\.positions)).count == fit.value.formations.count)
        #expect(LoanOutRules.fm27.all.contains { $0.name == "fit" && $0.evidence == .derived })
        #expect(fit.value.shares.firstClear == LoanOutRules.fm27.regularStarterShare.value)
    }

    // MARK: Sentences

    @Test func theSentences() {
        #expect(AdvisorText.loanFitPlace(.first(.defenderLeft, margin: 12, replacedBy: "Ollie Prentice"))
            == "Likely first choice at left back, 12 ahead of Ollie Prentice, who would take his place.")
        #expect(AdvisorText.loanFitPlace(.first(.defenderLeft, margin: 0, replacedBy: "Ollie Prentice"))
            == "Likely first choice at left back, level with Ollie Prentice, who would take his place.")
        #expect(AdvisorText.loanFitPlace(.first(.striker, margin: -5, replacedBy: "Zed Ninety"))
            == "Likely first choice at striker, 5 behind Zed Ninety, who would move across to take his place.")
        #expect(AdvisorText.loanFitPlace(.first(.striker, margin: nil, replacedBy: nil))
            == "Likely first choice at striker; nobody else can take his place.")
        #expect(AdvisorText.loanFitPlace(.second(.striker, behind: 1)) == "Likely second choice at striker, 1 behind.")
        #expect(AdvisorText.loanFitPlace(.lower(.striker, place: 3, behind: 12))
            == "Likely third choice at striker, 12 behind.")
        #expect(AdvisorText.loanFitPlace(.lower(.striker, place: 4, behind: 12))
            == "Likely fourth choice at striker, 12 behind.")
        #expect(AdvisorText.loanFitPlace(.lower(.striker, place: 5, behind: 12))
            == "Likely fifth choice at striker, 12 behind.")
        #expect(AdvisorText.loanFitPlace(.lower(.defenderCentral, place: 6, behind: 20))
            == "Likely 6th choice at centre-back, 20 behind.")
        #expect(AdvisorText.loanFitPlace(.lower(.striker, place: 11, behind: 20)) == "Likely 11th choice at striker, 20 behind.")
        #expect(AdvisorText.loanFitPlace(.lower(.striker, place: 21, behind: 20)) == "Likely 21st choice at striker, 20 behind.")
        #expect(AdvisorText.loanFitPlace(.second(.striker, behind: 0))
            == "Likely second choice at striker, level with the player ahead.")
        #expect(AdvisorText.loanFitPlace(.lower(.striker, place: 3, behind: 0))
            == "Likely third choice at striker, level with the player ahead.")
        #expect(AdvisorText.loanFitPlace(.notComfortable) == "He is not comfortable at any position this formation plays.")
        #expect(AdvisorText.loanFitStarts(1.3) == "About 1.3 starts a month (this tool's estimate).")
        #expect(AdvisorText.loanFitStarts(3.68) == "About 3.7 starts a month (this tool's estimate).")
        #expect(AdvisorText.loanFitAsked(LoanAsked(needed: 3.4), league: leagueTwo)
            == "The Loans tab asks about 3.4 a month of him in Sky Bet League Two.")
        // The bar is said whole when it is whole, as the Loans tab says it.
        #expect(AdvisorText.loanFitAsked(LoanAsked(needed: 3), league: leagueTwo)
            == "The Loans tab asks about 3 a month of him in Sky Bet League Two.")
        #expect(AdvisorText.loanFitNoLeague == "Choose the club's league to see his starts a month.")
        #expect(AdvisorText.loanFitPasteHint == "Copy the loan club's squad in FMRTE, then press Paste squad.")
        #expect(AdvisorText.loanFitChoosePlayer == "Choose one of your players to see where he would stand at this club.")
        #expect(AdvisorText.loanFitYours == "yours, on loan here")
        #expect(AdvisorText.loanFitStartsAt(.defensiveMidfielder) == "starts at defensive midfield")
        #expect(AdvisorText.loanFitOutOfPosition == "out of position")
        #expect(AdvisorText.loanFitStartsHere == "starts here")
    }

    // MARK: What the Loans tab asks

    @Test func startsAskedMatchesTheLoanCheck() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        let league = try #require(catalog.league(named: "Sky Bet League Two"))
        let player = Player.fixture(name: "Lad", age: 19, club: ownClub, loanedTo: "Crawley")
        let rules = LoanOutRules.fm27
        let asOf = Day(year: 2030, month: 12, day: 1)!
        let entry = LoanOutEntry(loanClub: "Crawley", loanSeen: Day(year: 2030, month: 9, day: 1)!, loanLeague: league.name)
        let check = LoanOut.check(for: player, inputs: LoanOutInputs(entries: [player.id: entry], leagues: catalog),
                                  asOf: asOf, rules: rules)
        // One bar in every league.
        let asked = LoanOut.startsAsked(rules: rules)
        #expect(asked == check.needed)
        #expect(asked == 3)
    }
}
