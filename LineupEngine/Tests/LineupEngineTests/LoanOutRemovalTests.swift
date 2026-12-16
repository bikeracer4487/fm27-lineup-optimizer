import Foundation
import Testing
@testable import LineupEngine

/// Player Removal's "Loan for matches" comes from the Loans advice, so the two never disagree.
@Suite struct LoanOutRemovalTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    let parameters = EngineParameters.fm27ReachingPotential
    let asOf = Day(year: 2026, month: 11, day: 14)!

    func report(_ players: [Player], entries: [PlayerID: LoanOutEntry] = [:],
                clubLeague: String? = "Sky Bet League One", history: StartHistory = StartHistory([]),
                readings: [PlayerID: [FitnessReading]] = [:], squad: [Player]? = nil,
                parameters: EngineParameters? = nil, growth: GrowthContext = .unknown) throws -> RemovalReport {
        let loans = LoanOutInputs(entries: entries, leagues: try LoanLeagueCatalog.bundled(), clubLeague: clubLeague)
        return try Removal.report(tactic: tactic, players: try squad ?? PlannerFixture.squad() + players, ownClub: "Oxford City",
                                  money: .weeklyPounds, history: history, readings: readings, asOf: asOf, retraining: [],
                                  catalog: catalog, profile: profile, parameters: parameters ?? self.parameters, loans: loans,
                                  growth: growth)
    }

    /// A young left back of the club's own, in neither eleven, with 24 months left.
    func young(_ name: String, age: Int, all: Int = 13, professionalism: Int = 8, ability: Int = 100,
               potential: Int = 200, loanedTo: String? = nil, squad: Squad = .u21) -> Player {
        var player = Player.fixture(name: name, squad: squad, age: age, all: all,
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

    // MARK: The U18s (the owner's save, 14 December 2026)

    /// A player of 17 in the U18s is better staying: Player Removal keeps him to develop and points at the Loans tab,
    /// where the same player in the U21s is loaned for his matches.
    @Test func aSeventeenYearOldInTheU18sIsKeptToDevelopWhereOneInTheU21sIsLoaned() throws {
        let here = young("Here", age: 17, squad: .u18)
        let report = try report([here])
        let staying = try #require(report.loanOut.betterStaying.first { $0.player == here.id })
        #expect(staying.stayReason == .inTheU18s(age: 17))
        let kept = try advice(here.id, in: report)
        #expect(kept.action == .develop)
        #expect(kept.keepReason == .stayingBetter)
        #expect(!report.loanOut.loanOut.map(\.player).contains(here.id))
        let older = young("Older", age: 17, squad: .u21)
        let other = try self.report([older])
        #expect(try advice(older.id, in: other).action == .loanForMatches)
        #expect(other.loanOut.loanOut.map(\.player).contains(older.id))
    }

    /// "Better staying" is advice for a player here: one of 17 in the U18s who is already out on loan keeps his
    /// running check, at the same bar as anyone.
    @Test func aSeventeenYearOldInTheU18sOutOnLoanKeepsHisRunningCheck() throws {
        let away = young("Away", age: 17, loanedTo: "Barnet", squad: .u18)
        let report = try report([away])
        let check = try #require(report.loanOut.outOnLoan.first { $0.player == away.id })
        #expect(check.needed == 3)
        #expect(!report.loanOut.betterStaying.map(\.player).contains(away.id))
        #expect(!report.loanOut.loanOut.map(\.player).contains(away.id))
        #expect(!report.advice.contains { $0.player == away.id })
    }

    /// A loan does not raise a player's value (the owner's decision of 13 December 2026), so one not worth developing
    /// is offered none, unless he is growing to sell: then a loan grows him for a sale (the owner's decision of 15
    /// December 2026).
    @Test func aPlayerNotWorthDevelopingIsNotLoanedOut() throws {
        // Attributes of 10 against the first choices' 14, with room to reach about 140: cover at best, so not worth
        // developing; with nobody growing to sell (a line no growth reaches), he is not considered.
        let lad = young("Lad", age: 19, all: 10, potential: 141)
        var rules = parameters.loanOutRules.value
        rules.developingGrowthFrom = Parameter(1_000, .derived, source: "test: nobody grows to sell")
        var notGrowing = parameters
        notGrowing.loanOutRules = Parameter(rules, parameters.loanOutRules.evidence, source: parameters.loanOutRules.source)
        let report = try report([lad], parameters: notGrowing)
        let a = try advice(lad.id, in: report)
        try #require(a.outlook.map(Removal.isWorthDeveloping) == false && a.growingToSell == nil)
        #expect(a.action != .loanForMatches)
        #expect(!report.loanOut.loanOut.map(\.player).contains(lad.id))
        #expect(!report.loanOut.betterStaying.map(\.player).contains(lad.id))
        #expect(report.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .notWorthDeveloping)
    }

    @Test func aPlayerGrowingToSellIsLoanedOutAsAProspectIs() throws {
        // The same on the shipped line: still cover at best, but growing well over 5 a season.
        let lad = young("Lad", age: 19, all: 10, potential: 141)
        let report = try report([lad])
        let a = try advice(lad.id, in: report)
        try #require(a.outlook.map(Removal.isWorthDeveloping) == false && a.growingToSell != nil)
        #expect(a.action == .loanForMatches)
        let loan = try #require(report.loanOut.loanOut.first { $0.player == lad.id })
        #expect(loan.growingToSell)
        #expect(!report.loanOut.notConsidered.contains { $0.player == lad.id })
    }

    /// Like Brendan Clark: 16, on a youth contract in the U18s, cover at best and growing to sell: his youth contract
    /// keeps him from a loan until 17, and Player Removal keeps him to develop for a sale.
    @Test func aSixteenYearOldGrowingToSellOnAYouthContractWaitsForSeventeen() throws {
        var lad = young("Lad", age: 16, all: 10, ability: 60, potential: 90, squad: .u18)
        lad.contractType = .youth; lad.monthsLeft = 23
        let report = try report([lad])
        let a = try advice(lad.id, in: report)
        try #require(a.outlook?.level == .couldBeCover && a.growingToSell != nil)
        #expect(a.action == .develop && a.keepReason == .youthContract)
        #expect(AdvisorText.name(for: a) == "Keep and develop to sell")
        #expect(report.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .youthContract(loanFromAge: 17))
    }

    @Test func removalLoansExactlyWhomLoansLoansOut() throws {
        let lads = [young("A", age: 17), young("B", age: 19), young("C", age: 21, ability: 120),
                    young("D", age: 22, potential: 100)]
        let report = try report(lads)
        for advice in report.advice where advice.action == .loanForMatches {
            #expect(report.loanOut.loanOut.map(\.player).contains(advice.player))
        }
        for loan in report.loanOut.loanOut where !loan.renewFirst {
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
        #expect(report.loanOut.outOnLoan.first?.judgement == .developing(growth: estimate.nextSeasonGrowth))
    }

    @Test func aLoaneeWithLittleRoomIsCheckedOnPlayingTime() throws {
        let away = young("Away", age: 19, ability: 100, potential: 102, loanedTo: "Barnet")
        let report = try report([away])
        let estimate = try Reach.estimate(for: away, parameters: parameters)
        #expect(estimate.nextSeasonGrowth > 0 && estimate.nextSeasonGrowth < 2)
        #expect(report.loanOut.outOnLoan.first?.judgement == .playingTime(growth: estimate.nextSeasonGrowth))
    }

    /// On the shipped shares (this suite's own set closes his room in a season): at 19 and Professionalism 20 a season
    /// takes 0.46 of his room, so 10 of room is 4.6, under the line of 5, and 12 is 5.52, over it.
    @Test func onTheShippedSharesHisRoomDecidesHowHisLoanIsJudged() throws {
        let little = young("Little", age: 19, professionalism: 20, ability: 100, potential: 110, loanedTo: "Barnet")
        let more = young("More", age: 19, professionalism: 20, ability: 100, potential: 112, loanedTo: "Woking")
        let report = try report([little, more], parameters: .fm27WithoutCeiling)
        func judgement(_ player: Player) -> LoanJudgement? { report.loanOut.outOnLoan.first { $0.player == player.id }?.judgement }
        guard case .playingTime(let small)? = judgement(little) else {
            Issue.record("expected playing time, got \(String(describing: judgement(little)))"); return
        }
        #expect(abs(small - 4.6) < 1e-9)
        guard case .developing(let large)? = judgement(more) else {
            Issue.record("expected a developing player's judgement, got \(String(describing: judgement(more)))"); return
        }
        #expect(abs(large - 5.52) < 1e-9)
    }

    // MARK: Judged by growth (the owner's rule of 8 December 2026)

    @Test func aYoungPlayerStillGrowingKeepsTheEstablishedLevelRule() throws {
        let player = young("Growing", age: 19, ability: 100, potential: 170)
        let report = try report([player], entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        let stays = try #require(report.loanOut.betterStaying.first { $0.player == player.id })
        guard case .developing = stays.judgement else { Issue.record("judged on playing time"); return }
        #expect(stays.stayReason == .belowEstablished)
    }

    @Test func aStalledYoungPlayerIsLoanedForPlayingTime() throws {
        let player = young("Stalled", age: 19, ability: 100, potential: 170)
        let stall = GrowthStall(capShare: 0.6, isAtCap: true, since: Day(year: 2026, month: 5, day: 1)!)
        let report = try report([player], entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")],
                                growth: GrowthContext(trainingFacilities: nil, trends: [player.id: .stalled(stall)]))
        let loan = try #require(report.loanOut.loanOut.first { $0.player == player.id })
        #expect(loan.judgement == .playingTime(growth: 0))
        // Player Removal hands the stall through from his outlook's estimate, and the advice says what a loan did for
        // such players in the owner's save.
        #expect(loan.isStalled)
        #expect(AdvisorText.loanLines(loan, rules: parameters.loanOutRules.value, monthsOrFewer: 12)
            .contains("His growth has stalled: in your save a new loan club restarted one of six such players."))
        let growing = try self.report([young("Growing", age: 19)])
        #expect(growing.loanOut.loanOut.allSatisfy { !$0.isStalled })
    }

    @Test func aConsideredPlayerWithoutAmbitionNamesHim() throws {
        var player = young("NoAmbition", age: 19, ability: 100, potential: 150)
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

    /// Starts are counted to the oldest age a loan is considered at; past it he is too old whatever he starts (24 and
    /// 25 were considered from 5 to 13 December 2026, for loans to raise value).
    @Test func startsAreCountedToTheAgeConsidered() throws {
        let lad = young("Lad", age: 23, ability: 120)
        let started = try report([lad], history: history(startedBy: lad.id))
        #expect(started.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .gettingMatches)
        #expect(try report([lad]).loanOut.loanOut.map(\.player).contains(lad.id))
        let older = young("Older", age: 24, ability: 120)
        let report = try report([older], history: history(startedBy: older.id))
        #expect(report.loanOut.notConsidered.first { $0.player == older.id }?.reason == .tooOld(consideredToAge: 23))
    }

    /// A player whose current ability is not known has no outlook, so he reads as not worth developing here (a limit
    /// the design of 13 December 2026 accepts).
    @Test func aPlayerWithNoOutlookIsNotWorthDeveloping() throws {
        let unknown = young("Unknown", age: 19, ability: 0)
        let report = try report([unknown])
        try #require(try advice(unknown.id, in: report).outlook == nil)
        #expect(report.loanOut.notConsidered.first { $0.player == unknown.id }?.reason == .notWorthDeveloping)
    }

    /// A loan already running is checked at any age.
    @Test func aLoaneeOf24IsStillChecked() throws {
        let away = young("Away", age: 24, ability: 100, potential: 102, loanedTo: "Barnet")
        #expect(try report([away]).loanOut.outOnLoan.map(\.player) == [away.id])
    }

    /// The lines Depth draws today, which list a player at a slot he is unfamiliar with, and growth with no ceiling
    /// below potential.
    var todaysLines: EngineParameters {
        var q = EngineParameters.fm27
        q.growthRules = parameters.growthRules
        return q
    }

    /// A left winger's slot asks for attacking midfield left with the ball and left midfield without it: he is natural
    /// in one and 9 in the other, so he is never cover there by Depth's rule.
    func wideMan(age: Int, all: Int = 13) throws -> Player {
        var lad = young("Lad", age: age, all: all, ability: 120)
        let slot = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == .AM_L })
        try #require(slot.ipPosition != slot.oopPosition)
        lad.familiarity = Dictionary(uniqueKeysWithValues: Position.allCases.map { ($0, 1) })
        lad.familiarity[slot.oopPosition] = 20
        lad.familiarity[slot.ipPosition] = 9
        return lad
    }

    /// The fixture's squad without its second left winger, so only the first choice is cover there.
    func squadThinOnTheLeft() throws -> [Player] {
        try PlannerFixture.squad().filter { $0.id != PlannerFixture.id(.AM_L, "second") }
    }

    /// The owner's finding of 12 December 2026: his second choice at left midfield, 20 at left back and 9 at left
    /// midfield, was offered a loan because he does not count as cover there, though cover there was thin for that very
    /// reason. The next man at a thin slot stays, injured or not, at any age a loan is considered at.
    @Test func theNextManAtAThinSlotIsNotLoanedOut() throws {
        for (age, injured) in [(19, false), (19, true), (23, false)] {
            var lad = try wideMan(age: age)
            lad.isInjured = injured
            let report = try report([], squad: try squadThinOnTheLeft() + [lad], parameters: todaysLines)
            let advice = try advice(lad.id, in: report)
            try #require(advice.tier == .second(.AM_L))
            #expect(advice.neededAt == nil, "he is not cover by Depth's rule")
            #expect(report.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .nextWhereThin(.AM_L),
                    "\(age) \(injured)")
            #expect(!report.loanOut.loanOut.map(\.player).contains(lad.id), "\(age) \(injured)")
            // Player Removal says the same of one it has young players' advice for.
            if age == 19 {
                #expect(advice.action == .monitor && advice.watchReason == .neededForCover)
            }
        }
    }

    /// One too young to be loaned on a youth contract is kept for that reason, which comes first, in Player Removal too.
    @Test func aYouthContractComesBeforeTheNextManAtAThinSlot() throws {
        var lad = try wideMan(age: 16)
        lad.contractType = .youth
        let report = try report([], history: history(startedBy: PlayerID(key: "other")),
                                squad: try squadThinOnTheLeft() + [lad], parameters: todaysLines)
        let advice = try advice(lad.id, in: report)
        try #require(advice.tier == .second(.AM_L))
        #expect(report.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .youthContract(loanFromAge: 17))
        #expect(advice.action == .develop && advice.keepReason == .youthContract)
    }

    /// The same player where cover is enough without him is not held back by the rule.
    @Test func whereCoverIsEnoughTheNextManCanStillBeLoaned() throws {
        // A third man who covers the slot, rated below him.
        let slot = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == .AM_L })
        let third = Player.fixture(name: "Third", age: 30, all: 12,
                                   familiarity: [slot.ipPosition: 20, slot.oopPosition: 20])
        let lad = try wideMan(age: 19, all: 14)
        let report = try report([], squad: try squadThinOnTheLeft() + [lad, third], parameters: todaysLines)
        try #require(try advice(lad.id, in: report).tier == .second(.AM_L))
        #expect(report.loanOut.loanOut.map(\.player).contains(lad.id))
    }

    /// One too far below the first choice to be cover, whatever his familiarity, is not held back by it either.
    @Test func aNextManBelowTheCoverShareCanStillBeLoaned() throws {
        let lad = try wideMan(age: 19, all: 8)
        // Nobody else is left to be the second left winger.
        let seconds = Set(SlotID.allCases.map { PlannerFixture.id($0, "second") })
        let others = try PlannerFixture.squad().filter { !seconds.contains($0.id) }
        let report = try report([], squad: others + [lad], parameters: todaysLines)
        let advice = try advice(lad.id, in: report)
        guard case .second? = advice.tier else { Issue.record("not in the second eleven"); return }
        #expect(report.loanOut.notConsidered.first { $0.player == lad.id } == nil)
        #expect(report.loanOut.loanOut.map(\.player).contains(lad.id))
    }

    /// A second choice at a slot with cover enough, who does not play, can still be offered a loan; injured through
    /// those matches, he is not judged on them.
    @Test func aSecondChoiceWithCoverBehindHimIsJudgedOnTheMatchesHeCouldPlay() throws {
        var lad = young("Lad", age: 19, all: 13, ability: 120)
        lad.familiarity[.defenderLeft] = 20
        // A third who covers the slot too, so nobody there is needed.
        var third = young("Third", age: 30, all: 12)
        third.familiarity[.defenderLeft] = 20
        let players = [lad, third]
        let benched = history(startedBy: PlayerID(key: "other"))
        let fit = try report(players, history: benched)
        try #require(fit.advice.first { $0.player == lad.id }?.tier == .second(.D_L))
        #expect(fit.loanOut.loanOut.map(\.player).contains(lad.id))
        let injured = FitnessReading(day: asOf.adding(days: -50), jadedness: 0, condition: 0.7, sharpness: 0.35,
                                     isInjured: true, includes: [])
        let hurt = try report(players, history: benched, readings: [lad.id: [injured]])
        #expect(hurt.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .gettingMatches)
    }

    @Test func theFirstElevenIsNotConsidered() throws {
        let report = try report([])
        let first = PlannerFixture.id(.D_L, "first")
        // The fixture's first choice is past the oldest age considered, the reason that comes first.
        #expect(report.loanOut.notConsidered.first { $0.player == first }?.reason == .tooOld(consideredToAge: 23))
        let young = young("Starter", age: 19, ability: 200)
        var starter = young
        starter.attributes = Dictionary(uniqueKeysWithValues: Attribute.allCases.map { ($0, 20) })
        let withStarter = try self.report([starter])
        #expect(withStarter.loanOut.notConsidered.first { $0.player == starter.id }?.reason == .firstChoice(.D_L))
    }
}
