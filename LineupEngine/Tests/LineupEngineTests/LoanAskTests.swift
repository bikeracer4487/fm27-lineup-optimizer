import Foundation
import Testing
@testable import LineupEngine

/// The position and role to ask a loan club for.
@Suite struct LoanAskTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let training = try! TrainingCatalog.fm27()
    let profile = try! RatingProfile.standard()

    func player(_ familiarity: [Position: Int], squad: Squad = .u21) -> Player {
        .fixture(name: "Forward", squad: squad, age: 17, all: 8,
                 attributes: [.finishing: 15, .offTheBall: 15, .marking: 1, .tackling: 1, .positioning: 1], familiarity: familiarity)
    }

    func ask(_ player: Player, accepted: [Retraining] = []) throws -> LoanAsk? {
        let players = try PlannerFixture.squad() + [player]
        let targets = try TrainingTargets.report(tactic: tactic, players: players, ownClub: "Oxford City", kept: [:],
                                                 catalog: catalog, profile: profile, parameters: .fm27)
        #expect(targets.targets[player.id]?.slot == .ST_C)
        return try LoanAsk.asks(tactic: tactic, players: players, ownClub: "Oxford City", targets: targets, accepted: accepted,
                                catalog: catalog, training: training, profile: profile, parameters: .fm27)[player.id]
    }

    @Test func hisTargetOnceHeIsTenThere() throws {
        let ask = try #require(try ask(player([.striker: 10, .defenderCentral: 20])))
        #expect(ask.position == .striker && ask.notLearnt == nil)
        #expect(catalog.roles(phase: .inPossession, at: .striker).map(\.name).contains(try #require(ask.role)))
    }

    @Test func atNineTheBestPositionHeKnowsAndTheTargetToTrain() throws {
        let ask = try #require(try ask(player([.striker: 9, .defenderCentral: 20, .attackingMidLeft: 10])))
        #expect(ask.position == .attackingMidLeft)   // the better by the same measure, though he knows centre-back better
        #expect(ask.notLearnt == LoanAsk.NotLearnt(position: .striker, familiarity: 9))
    }

    /// A first-team player is not trained by target, so he is not said to have one.
    @Test func aFirstTeamPlayerHasNoTargetToTrain() throws {
        let ask = try #require(try ask(player([.striker: 1, .defenderCentral: 20], squad: .firstTeam)))
        #expect(ask.position == .defenderCentral && ask.notLearnt == nil)
    }

    @Test func aRetrainingsPlaceStandsInForTheTarget() throws {
        let known = player([.striker: 20, .defensiveMidfielder: 4])
        let learning = Retraining(player: known.id, position: .defensiveMidfielder, acceptedOn: Day(year: 2030, month: 1, day: 1)!)
        let ask1 = try #require(try ask(known, accepted: [learning]))
        #expect(ask1.position == .striker && ask1.notLearnt == LoanAsk.NotLearnt(position: .defensiveMidfielder, familiarity: 4))
        let ask2 = try #require(try ask(player([.striker: 20, .defensiveMidfielder: 12]), accepted: [learning]))
        #expect(ask2.position == .defensiveMidfielder && ask2.notLearnt == nil)
        // A first-team player's retraining is his training, so it is said for him too.
        let ask3 = try #require(try ask(player([.striker: 20, .defensiveMidfielder: 4], squad: .firstTeam), accepted: [learning]))
        #expect(ask3.notLearnt?.position == .defensiveMidfielder)
    }

    /// The left winger of the tactic defends at left midfield: a retraining there is asked for and named as that.
    @Test func aRetrainingOutOfPossessionIsNamedAsThePositionHeIsLearning() throws {
        let day = Day(year: 2030, month: 1, day: 1)!
        func learning(_ familiarity: Int) throws -> LoanAsk {
            let him = player([.striker: 20, .attackingMidLeft: 5, .midfielderLeft: familiarity])
            return try #require(try ask(him, accepted: [Retraining(player: him.id, position: .midfielderLeft, acceptedOn: day)]))
        }
        let early = try learning(4)
        #expect(early.position == .striker && early.notLearnt == LoanAsk.NotLearnt(position: .midfielderLeft, familiarity: 4))
        let late = try learning(12)
        #expect(late.position == .midfielderLeft && late.notLearnt == nil)
        #expect(catalog.roles(phase: .inPossession, at: .midfielderLeft).map(\.name).contains(try #require(late.role)))
    }

    /// The tactic uses no wing-back in possession.
    @Test func aPositionTheTacticDoesNotUseIsNamedWithNoRole() throws {
        let ask = try #require(try ask(player([.wingBackLeft: 18])))
        #expect(ask.position == .wingBackLeft && ask.role == nil && ask.notLearnt?.position == .striker)
    }

    @Test func aPlayerOnLoanHereHasNone() throws {
        var borrowed = player([.striker: 20])
        borrowed.club = "Other"; borrowed.loanedTo = "Oxford City"
        #expect(try ask(borrowed) == nil)
    }

    @Test func aGoalkeeperAsksForGoal() throws {
        let players = try PlannerFixture.squad()
        let targets = try TrainingTargets.report(tactic: tactic, players: players, ownClub: "Oxford City", kept: [:],
                                                 catalog: catalog, profile: profile, parameters: .fm27)
        let asks = try LoanAsk.asks(tactic: tactic, players: players, ownClub: "Oxford City", targets: targets, accepted: [],
                                    catalog: catalog, training: training, profile: profile, parameters: .fm27)
        #expect(asks.filter { $0.value.position == .goalkeeper }.count == 2 && asks.count == players.count)
    }

    @Test func theWords() {
        #expect(AdvisorText.loanAskLines(LoanAsk(position: .midfielderCentral, role: "Midfield Playmaker", notLearnt: nil))
            == ["Ask for: central midfield, as Midfield Playmaker."])
        #expect(AdvisorText.loanAskLines(LoanAsk(position: .striker, role: nil,
                                                 notLearnt: .init(position: .midfielderCentral, familiarity: 1)))
            == ["Ask for: striker.",
                "His target is central midfield, where he is only 1: train it before he goes, since loans hardly ever teach a position."])
    }
}
