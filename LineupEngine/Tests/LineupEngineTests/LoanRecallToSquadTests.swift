import Foundation
import Testing
@testable import LineupEngine

/// A player out on loan who would make an eleven and get his games is to be recalled (16 December 2026).
/// The fixture squad has a first choice at 14 and a second at 12 at every slot of the sample 4-2-3-1.
@Suite struct LoanRecallToSquadTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    let asOf = Day(year: 2026, month: 11, day: 14)!

    /// A left back of the club's own out on loan at Barnet, every attribute at `level`.
    func loanee(_ level: Int, name: String = "Loanee") throws -> Player {
        let back = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == .D_L })
        var p = Player.fixture(name: name, all: level, loanedTo: "Barnet")
        p.familiarity[back.ipPosition] = 20
        p.familiarity[back.oopPosition] = 20
        p.club = "Oxford City"
        return p
    }

    /// Six confirmed matches before `asOf`, the second-choice left back starting `starts` of them.
    func history(secondLeftBackStarts starts: Int) -> StartHistory {
        let days = ["2026-10-01", "2026-10-08", "2026-10-15", "2026-10-22", "2026-10-29", "2026-11-05"]
        return StartHistory(days.enumerated().map { index, day in
            ConfirmedLineup(fixture: FixtureID("f\(index)"), date: Day(iso: day)!,
                            starters: index < starts ? [.D_L: PlannerFixture.id(.D_L, "second")] : [:])
        })
    }

    func recalls(_ players: [Player], history: StartHistory = StartHistory([])) throws -> [PlayerID: LoanRecall] {
        try LoanOut.recalls(tactic: tactic, players: players, ownClub: "Oxford City", history: history, asOf: asOf,
                            catalog: catalog, profile: profile, parameters: .fm27)
    }

    @Test func aLoaneeWhoWouldStartIsRecalled() throws {
        let p = try loanee(16)
        let r = try #require(try recalls(try PlannerFixture.squad() + [p])[p.id])
        #expect(r.slot == .D_L && r.eleven == .first && r.incumbent == nil)
        #expect(r.timing == LoanOut.recallTiming(on: asOf, rules: EngineParameters.fm27.loanOutRules.value.recall.value))
    }

    @Test func aSecondElevenPlaceWhoseHolderGetsHisGamesRecallsHim() throws {
        let p = try loanee(13)
        let r = try #require(try recalls(try PlannerFixture.squad() + [p], history: history(secondLeftBackStarts: 4))[p.id])
        #expect(r.slot == .D_L && r.eleven == .second && r.incumbent == PlannerFixture.name(.D_L, "second"))
    }

    /// The second-choice left back started none of six: the place would not give him his games, so he stays on loan.
    @Test func aSecondElevenPlaceWithoutGamesDoesNotRecallHim() throws {
        let p = try loanee(13)
        #expect(try recalls(try PlannerFixture.squad() + [p], history: history(secondLeftBackStarts: 0))[p.id] == nil)
    }

    @Test func aLoaneeInNeitherElevenIsNotRecalled() throws {
        let p = try loanee(9)
        #expect(try recalls(try PlannerFixture.squad() + [p], history: history(secondLeftBackStarts: 6))[p.id] == nil)
    }

    /// Under the cover share of the first choice, a second-eleven place is not a real one, as on Scouting's Second XI.
    @Test func aSecondPlaceUnderTheCoverShareDoesNotRecallHim() throws {
        let p = try loanee(13)
        let players = try PlannerFixture.squad().map { q in
            var q = q
            if q.name == PlannerFixture.name(.D_L, "first") { q.attributes = q.attributes.mapValues { _ in 20 } }
            if q.name == PlannerFixture.name(.D_L, "second") { q.attributes = q.attributes.mapValues { _ in 8 } }
            return q
        } + [p]
        let elevens = try Elevens.report(tactic: tactic, players: players.map { q in var q = q; q.loanedTo = nil; return q },
                                         ownClub: "Oxford City", catalog: catalog, profile: profile, parameters: .fm27)
        try #require(elevens.tiers.second[.D_L] == p.id)
        #expect(try recalls(players, history: history(secondLeftBackStarts: 6))[p.id] == nil)
    }

    /// Each loanee is put back alone: a second loanee does not push the first out.
    @Test func twoLoaneesAreEachJudgedAlone() throws {
        let a = try loanee(16, name: "Loanee A"), b = try loanee(16, name: "Loanee B")
        let r = try recalls(try PlannerFixture.squad() + [a, b])
        #expect(r[a.id]?.eleven == .first && r[b.id]?.eleven == .first)
    }

    @Test func playersHereAndLoaneesInAreNeverRecalled() throws {
        var here = try loanee(16, name: "Here")
        here.loanedTo = nil
        var loanedIn = try loanee(16, name: "Loaned in")
        loanedIn.club = "Other FC"
        loanedIn.loanedTo = "Oxford City"
        #expect(try recalls(try PlannerFixture.squad() + [here, loanedIn]).isEmpty)
    }

    // MARK: The words

    @Test func theRecallLines() {
        let rules = EngineParameters.fm27.loanOutRules.value
        let first = LoanRecall(slot: .D_L, eleven: .first, incumbent: nil, timing: .opensOn(Day(iso: "2027-01-01")!))
        #expect(AdvisorText.loanRecallLines(first) == [
            "Recall him at the next chance: he would make your first eleven at left back.",
            "The next recall window opens on \(AdvisorText.fullDay(Day(iso: "2027-01-01")!)), if the loan allows it."])
        let second = LoanRecall(slot: .D_L, eleven: .second, incumbent: "Josh Ashby", timing: .openUntil(Day(iso: "2027-02-01")!))
        #expect(AdvisorText.loanRecallLines(second) == [
            "Recall him at the next chance: he would make your second eleven at left back, where Josh Ashby gets his matches now.",
            "A recall window is open until \(AdvisorText.fullDay(Day(iso: "2027-02-01")!)), if the loan allows it."])
        let none = LoanRecall(slot: .D_L, eleven: .first, incumbent: nil, timing: .noWindowBeforeLoanEnds)
        #expect(AdvisorText.loanRecallLines(none).last
                == "No recall window opens before his loan ends: he returns at the end of the season.")
        // First among a loan's lines; a loan with none reads as before.
        var check = LoanOut.check(for: try! loanee(16), inputs: .none, asOf: asOf, rules: rules)
        let before = AdvisorText.loanCheckLines(check, rules: rules)
        check.recallToSquad = first
        #expect(AdvisorText.loanCheckLines(check, rules: rules) == AdvisorText.loanRecallLines(first) + before)
    }
}
