import Foundation
import Testing
@testable import LineupEngine

/// Player Removal's "Loan for matches" comes from the Loans advice, so the two never disagree.
@Suite struct LoanOutRemovalTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    let parameters = EngineParameters.fm27WithoutCeiling
    let asOf = Day(year: 2026, month: 11, day: 14)!

    func report(_ players: [Player], entries: [PlayerID: LoanOutEntry] = [:],
                clubLeague: String? = "Sky Bet League One", history: StartHistory = StartHistory([]),
                growth: GrowthContext = .unknown) throws -> RemovalReport {
        let loans = LoanOutInputs(entries: entries, leagues: try LoanLeagueCatalog.bundled(), clubLeague: clubLeague)
        return try Removal.report(tactic: tactic, players: try PlannerFixture.squad() + players, ownClub: "Oxford City",
                                  money: .weeklyPounds, history: history, asOf: asOf, retraining: [],
                                  catalog: catalog, profile: profile, parameters: parameters, loans: loans,
                                  growth: growth)
    }

    /// A young left back of the club's own, in neither eleven, with 24 months left.
    func young(_ name: String, age: Int, all: Int = 13, professionalism: Int = 8, ability: Int = 100,
               potential: Int = 200, loanedTo: String? = nil) -> Player {
        var player = Player.fixture(name: name, squad: .u21, age: age, all: all,
                                    attributes: [.professionalism: professionalism],
                                    familiarity: [.defenderLeft: 12], currentAbility: ability,
                                    potentialAbility: potential, loanedTo: loanedTo)
        player.monthsLeft = 24
        return player
    }

    func advice(_ id: PlayerID, in report: RemovalReport) throws -> RemovalAdvice {
        try #require(report.advice.first { $0.player == id })
    }

    @Test func aSeventeenYearOldCanNowBeLoaned() throws {
        let lad = young("Lad", age: 17)
        let report = try report([lad])
        #expect(try advice(lad.id, in: report).action == .loanForMatches)
        #expect(report.loanOut.loanOut.map(\.player).contains(lad.id))
    }

    @Test func oneWhomLoansKeepsIsKeptToDevelop() throws {
        let lad = young("Lad", age: 19)
        let report = try report([lad], entries: [lad.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        let advice = try advice(lad.id, in: report)
        #expect(advice.action == .develop)
        #expect(advice.keepReason == .stayingBetter)
        #expect(report.loanOut.betterStaying.map(\.player) == [lad.id])
    }

    @Test func aValueLoanLeavesRemovalsVerdictAndPointsToLoans() throws {
        // Attributes of 10 against the first choices' 14: cover at best, so not worth developing.
        let lad = young("Lad", age: 19, all: 10)
        let report = try report([lad])
        let advice = try advice(lad.id, in: report)
        #expect(advice.action != .loanForMatches)
        #expect(advice.loanForValue)
        #expect(report.loanOut.loanOut.first { $0.player == lad.id }?.purpose == .raiseValue)
    }

    @Test func removalLoansExactlyWhomLoansLoansOut() throws {
        let lads = [young("A", age: 17), young("B", age: 19), young("C", age: 21, ability: 120),
                    young("D", age: 22, potential: 100)]
        let report = try report(lads)
        for advice in report.advice where advice.action == .loanForMatches {
            #expect(report.loanOut.loanOut.map(\.player).contains(advice.player))
        }
        for loan in report.loanOut.loanOut where loan.purpose == .develop && !loan.renewFirst {
            #expect(try self.advice(loan.player, in: report).action == .loanForMatches)
        }
        #expect(!report.loanOut.loanOut.isEmpty)
    }

    @Test func withNoClubLeagueTheReportIsStillMade() throws {
        let lads = [young("A", age: 17), young("B", age: 20)]
        let known = try report(lads)
        for league in [nil, "Vanarama North"] {
            let unknown = try report(lads, clubLeague: league)
            #expect(unknown.loanOut.clubLeague == nil)
            #expect(unknown.loanOut.clubLeagueName == league)
            #expect(unknown.loanOut.loanOut.map(\.player) == known.loanOut.loanOut.map(\.player))
            #expect(unknown.advice.map(\.action) == known.advice.map(\.action))
        }
        #expect(known.loanOut.clubLeague?.name == "Sky Bet League One")
    }

    @Test func playersOutOnLoanAreChecked() throws {
        let away = young("Away", age: 19, loanedTo: "Barnet")
        let report = try report([away])
        #expect(report.loanOut.outOnLoan.map(\.player) == [away.id])
        #expect(!report.advice.contains { $0.player == away.id })
        let estimate = try Reach.estimate(for: away, parameters: parameters)
        #expect(report.loanOut.outOnLoan.first?.judgement == .matchPoints(growth: estimate.nextSeasonGrowth))
    }

    @Test func aLoaneeWithLittleRoomIsCheckedOnPlayingTime() throws {
        let away = young("Away", age: 19, ability: 100, potential: 102, loanedTo: "Barnet")
        let report = try report([away])
        #expect(report.loanOut.outOnLoan.first?.judgement == .playingTime(growth: 2))
    }

    // MARK: Judged by growth (the owner's rule of 8 December 2026)

    @Test func aPlayerOf24WithLittleRoomIsLoanedForPlayingTime() throws {
        let player = young("Room", age: 24, ability: 100, potential: 102)
        let report = try report([player], entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        let loan = try #require(report.loanOut.loanOut.first { $0.player == player.id })
        #expect(loan.judgement == .playingTime(growth: 2))
    }

    @Test func aYoungPlayerStillGrowingKeepsThePointsRule() throws {
        let player = young("Growing", age: 19, ability: 100, potential: 170)
        let report = try report([player], entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        let stays = try #require(report.loanOut.betterStaying.first { $0.player == player.id })
        guard case .matchPoints = stays.judgement else { Issue.record("judged on playing time"); return }
        #expect(stays.stayReason == .belowEstablished)
    }

    @Test func aStalledYoungPlayerIsLoanedForPlayingTime() throws {
        let player = young("Stalled", age: 19, ability: 100, potential: 170)
        let stall = GrowthStall(capShare: 0.6, isAtCap: true, since: Day(year: 2026, month: 5, day: 1)!)
        let report = try report([player], entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")],
                                growth: GrowthContext(trainingFacilities: nil, trends: [player.id: .stalled(stall)]))
        let loan = try #require(report.loanOut.loanOut.first { $0.player == player.id })
        #expect(loan.judgement == .playingTime(growth: 0))
    }

    @Test func aConsideredPlayerWithoutAmbitionNamesHim() throws {
        var player = young("NoAmbition", age: 24, ability: 100, potential: 150)
        player.attributes[.ambition] = nil
        #expect(throws: RatingError.missingAttribute(player: "NoAmbition", attribute: .ambition)) {
            try report([player])
        }
    }

    /// Twelve confirmed matches three days apart up to the day of the plan; he started every third, a third of them.
    func history(startedBy player: PlayerID) -> StartHistory {
        StartHistory((0..<12).map { n in
            ConfirmedLineup(fixture: FixtureID("f\(n)"), date: asOf.adding(days: -3 * n),
                            starters: n % 3 == 0 ? [.D_L: player] : [:])
        })
    }

    /// Starts are counted at every age a loan is considered, not only at the ages young players' reach covers: a
    /// player of 24 or 25 who starts a third of the matches is getting his matches (the owner's finding of 6 December
    /// 2026, when two of his second eleven at 24 and 25 were offered a loan).
    @Test func startsAreCountedAtEveryAgeConsidered() throws {
        for age in [23, 24, 25] {
            let lad = young("Lad", age: age, ability: 120)
            let started = try report([lad], history: history(startedBy: lad.id))
            #expect(started.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .gettingMatches,
                    "age \(age)")
            let benched = try report([lad])
            #expect(benched.loanOut.loanOut.map(\.player).contains(lad.id), "age \(age)")
        }
        let older = young("Older", age: 26, ability: 120)
        let report = try report([older], history: history(startedBy: older.id))
        #expect(report.loanOut.notConsidered.first { $0.player == older.id }?.reason == .tooOld(consideredToAge: 25))
    }

    @Test func theFirstElevenIsNotConsidered() throws {
        let report = try report([])
        let first = PlannerFixture.id(.D_L, "first")
        #expect(report.loanOut.notConsidered.first { $0.player == first }?.reason == .firstChoice(.D_L))
        let young = young("Starter", age: 19, ability: 200)
        var starter = young
        starter.attributes = Dictionary(uniqueKeysWithValues: Attribute.allCases.map { ($0, 20) })
        let withStarter = try self.report([starter])
        #expect(withStarter.loanOut.notConsidered.first { $0.player == starter.id }?.reason == .firstChoice(.D_L))
    }
}
