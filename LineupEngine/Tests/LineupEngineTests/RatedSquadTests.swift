import Foundation
import Testing
@testable import LineupEngine

/// The squad rated once and solved many times (19 December 2026): the loan recall rule puts each loaned-out player back
/// alone, and rating everyone again for each of them took most of a replan's time. The tiers from a rated squad, and
/// from one with a player added, are those `SquadTiers.compute` gives for the same players.
@Suite struct RatedSquadTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    let asOf = Day(year: 2026, month: 11, day: 14)!

    func compute(_ players: [Player], ignoringInjuries: Bool = true) throws -> SquadTiers {
        try SquadTiers.compute(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                               profile: profile, parameters: .fm27, ignoringInjuries: ignoringInjuries)
    }

    func rated(_ players: [Player], ignoringInjuries: Bool = true) throws -> RatedSquad {
        try RatedSquad(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                       profile: profile, parameters: .fm27, ignoringInjuries: ignoringInjuries)
    }

    /// A player of the club's own out on loan at Barnet, natural at `slot`, every attribute at `level`.
    func loanee(_ name: String, _ level: Int, at slot: SlotID) throws -> Player {
        let assignment = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == slot })
        var p = Player.fixture(name: name, all: level, loanedTo: "Barnet")
        p.familiarity[assignment.ipPosition] = 20
        p.familiarity[assignment.oopPosition] = 20
        p.club = "Oxford City"
        return p
    }

    /// The fixture squad with loaned-out players of several levels at several slots, some of whom would start, some
    /// make the second eleven and some neither.
    func mixedSquad() throws -> [Player] {
        try PlannerFixture.squad() + [
            try loanee("Aaron Early", 16, at: .D_L), try loanee("Zed Late", 13, at: .D_L),
            try loanee("Mid Fielder", 15, at: .AM_C), try loanee("Weak Winger", 9, at: .AM_R),
            try loanee("Keeper Out", 13, at: .GK), try loanee("Striker Out", 12, at: .ST_C),
        ]
    }

    @Test func theTiersOfARatedSquadAreThoseComputed() throws {
        let players = try mixedSquad()
        #expect(try rated(players).tiers() == compute(players))
    }

    @Test func injuredPlayersAreLeftOutUnlessIgnored() throws {
        var players = try PlannerFixture.squad()
        players[0].isInjured = true
        #expect(try rated(players, ignoringInjuries: false).tiers() == compute(players, ignoringInjuries: false))
        #expect(try rated(players, ignoringInjuries: true).tiers() == compute(players, ignoringInjuries: true))
        #expect(try rated(players, ignoringInjuries: false).tiers() != rated(players, ignoringInjuries: true).tiers())
    }

    /// Whatever his key, first or last among the squad's: the tiers are those of the squad with him in it.
    @Test func addingAPlayerGivesTheTiersOfTheSquadWithHim() throws {
        let players = try mixedSquad()
        let base = try rated(players)
        for name in ["Aaron Early", "Zed Late", "Mid Fielder", "Weak Winger", "Keeper Out", "Striker Out"] {
            var back = try #require(players.first { $0.name == name })
            back.loanedTo = nil
            let squad = players.map { $0.id == back.id ? back : $0 }
            #expect(try base.adding(back).tiers() == compute(squad), "\(name)")
        }
    }

    /// Adding a player leaves the squad it was added to as it was.
    @Test func addingDoesNotChangeTheSquadAddedTo() throws {
        let players = try mixedSquad()
        let base = try rated(players)
        var back = try #require(players.first { $0.name == "Aaron Early" })
        back.loanedTo = nil
        _ = try base.adding(back)
        #expect(try base.tiers() == compute(players))
    }

    @Test func addingAPlayerAlreadyRatedIsRefused() throws {
        let players = try PlannerFixture.squad()
        let base = try rated(players)
        #expect(throws: DuplicatePlayerError(id: players[3].id, names: [players[3].name, players[3].name])) {
            _ = try base.adding(players[3])
        }
    }

    @Test func aPlayerWithMissingDataIsRefusedAsComputeRefusesHim() throws {
        var players = try mixedSquad()
        players[5].attributes[.pace] = nil
        #expect(throws: RatingError.self) { _ = try rated(players) }
        var back = try loanee("Broken", 14, at: .D_L)
        back.loanedTo = nil
        back.attributes[.pace] = nil
        let base = try rated(try mixedSquad())
        #expect(throws: RatingError.self) { _ = try base.adding(back) }
    }

    /// The recall rule as it was first written: the whole squad's tiers computed again with each loanee put back.
    func recallsComputedEachTime(_ players: [Player], history: StartHistory) throws -> [PlayerID: LoanRecall] {
        let parameters = EngineParameters.fm27
        let loanees = players.sorted { $0.id.key < $1.id.key }.filter {
            if case .loanedOut = LoanStatus.of($0, ownClub: "Oxford City") { return true }
            return false
        }
        let assignments = try tactic.assignments(catalog: catalog)
        let without = try compute(players)
        let byID = Dictionary(players.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let timing = LoanOut.recallTiming(on: asOf, rules: parameters.loanOutRules.value.recall.value)
        var found: [PlayerID: LoanRecall] = [:]
        for loanee in loanees {
            var back = loanee
            back.loanedTo = nil
            let with = try compute(players.map { $0.id == loanee.id ? back : $0 })
            guard let (slot, tier) = with.slot(of: loanee.id) else { continue }
            if tier == 1 {
                found[loanee.id] = LoanRecall(slot: slot, eleven: .first, incumbent: nil, timing: timing)
                continue
            }
            guard let first = with.first[slot], let mine = with.ratings[loanee.id]?[slot],
                  let firstRating = with.ratings[first]?[slot],
                  Depth.isWithinCoverShare(rating: mine, firstChoiceRating: firstRating, parameters: parameters),
                  let holder = without.second[slot].flatMap({ byID[$0] }) else { continue }
            let here = try Development.matchesHere(for: holder, assignments: assignments, tiers: without, history: history,
                                                   readings: [], asOf: asOf, ownClub: "Oxford City", parameters: parameters)
            guard here.isEnough else { continue }
            found[loanee.id] = LoanRecall(slot: slot, eleven: .second, incumbent: holder.name, timing: timing)
        }
        return found
    }

    @Test func theRecallsAreThoseOfComputingTheTiersForEachLoanee() throws {
        let players = try mixedSquad()
        let days = ["2026-10-01", "2026-10-08", "2026-10-15", "2026-10-22", "2026-10-29", "2026-11-05"]
        let history = StartHistory(days.enumerated().map { index, day in
            ConfirmedLineup(fixture: FixtureID("f\(index)"), date: Day(iso: day)!,
                            starters: Dictionary(uniqueKeysWithValues: SlotID.allCases.compactMap { slot in
                                tactic.inPossession[slot] == nil ? nil : (slot, PlannerFixture.id(slot, "second"))
                            }))
        })
        let recalls = try LoanOut.recalls(tactic: tactic, players: players, ownClub: "Oxford City", history: history,
                                          asOf: asOf, catalog: catalog, profile: profile, parameters: .fm27)
        #expect(recalls == (try recallsComputedEachTime(players, history: history)))
        // The squad is one where the rule finds both kinds and leaves some out.
        #expect(recalls.values.contains { $0.eleven == .first })
        #expect(recalls.values.contains { $0.eleven == .second })
        #expect(recalls.count < 6)
    }
}
