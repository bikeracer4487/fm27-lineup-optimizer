import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// Where each banned player is banned, as the owner says: kept, counted off as matches are played, and cleared by
/// imports (23 December 2026).
@MainActor @Suite struct BanTests {
    private static let bannedCell = 9

    /// The captured first team with the players on `rows` banned.
    private func paste(banned rows: [Int]) throws -> String {
        try Captures.firstTeam.split(whereSeparator: \.isNewline).enumerated().map { index, line in
            var cells = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            if rows.contains(index) { cells[Self.bannedCell] = "\"True\"" }
            return cells.joined(separator: "\t")
        }.joined(separator: "\n") + "\n"
    }

    private func importBanned(_ t: TestModel, _ rows: [Int]) throws {
        t.importSquad(.firstTeam, paste: try paste(banned: rows), grids: try Captures.firstTeamGrids)
    }

    /// The first team imported on 13 November with the player on row 0 banned, and matches on 14, 17, 20 and 23
    /// November: the league, the FA Cup, the league and the league.
    private func ready() throws -> (t: TestModel, player: PlayerID, matches: [FixtureID]) {
        let t = try TestModel()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        try importBanned(t, [0])
        t.model.addTactic(named: "Main")
        let ids = [Competition.league, .faCup, .league, .league].enumerated().map { index, competition in
            let id = t.model.addFixture(date: TestModel.today.adding(days: 1 + 3 * index), opponent: "Opponent \(index)",
                                        importance: .medium)
            var draft = t.model.fixtureDraft(for: t.model.fixtures.first { $0.id == id }!)
            draft.competition = competition
            draft.importance = .medium
            t.model.save(draft)
            return id
        }
        let player = try #require(t.model.players.first { $0.isBanned })
        return (t, player.id, ids)
    }

    /// The places of the matches the plan has him banned from.
    private func missed(_ model: AppModel, _ player: PlayerID, _ matches: [FixtureID]) throws -> [Int] {
        guard case .ready(let plans) = model.planState else {
            Issue.record("expected a ready plan, got \(model.planState)")
            return []
        }
        return matches.indices.filter { index in
            plans.first { $0.id == matches[index] }?.selection?.banned.contains(player) == true
        }
    }

    @Test func aBanIsHandedToThePlannerSavedAndReadBack() throws {
        let (t, player, matches) = try ready()
        #expect(try missed(t.model, player, matches) == [0])
        t.model.setBan([.league: 2, .carabaoCup: 1], for: player)
        #expect(t.model.bans[player]?.left == [.league: 2, .carabaoCup: 1])
        #expect(t.model.bans[player]?.enteredOn == TestModel.today)
        #expect(try missed(t.model, player, matches) == [0, 2])
        let reopened = t.reopened()
        #expect(reopened.bans == t.model.bans)
        #expect(reopened.notices.isEmpty)
        #expect(try missed(reopened, player, matches) == [0, 2])
        t.model.setBan([:], for: player)
        #expect(try missed(t.model, player, matches) == [])
        t.model.setBan(nil, for: player)
        #expect(t.model.bans.isEmpty)
        #expect(try missed(t.model, player, matches) == [0])
    }

    @Test func sayingWhatIsAlreadySaidDoesNotPlanAgain() throws {
        let (t, player, _) = try ready()
        t.model.setBan([.league: 1], for: player)
        let planned = t.model.timesPlanned
        t.model.setBan([.league: 1], for: player)
        t.model.setBan([.league: 1, .faCup: 0], for: player)
        #expect(t.model.timesPlanned == planned)
        t.model.setBan([.league: 2], for: player)
        #expect(t.model.timesPlanned == planned + 1)
    }

    @Test func confirmingAMatchTakesOneOffItsOwnCompetitionAndUnlockingPutsItBack() throws {
        let (t, player, matches) = try ready()
        t.model.setBan([.league: 2, .faCup: 1], for: player)
        t.model.confirm(matches[0])
        #expect(t.model.bans[player]?.left == [.league: 1, .faCup: 1])
        #expect(try missed(t.model, player, matches) == [1, 2])
        #expect(t.reopened().bans == t.model.bans)
        t.model.confirm(matches[1])
        #expect(t.model.bans[player]?.left == [.league: 1])
        t.model.unlock(matches[1])
        t.model.unlock(matches[0])
        #expect(t.model.bans[player]?.left == [.league: 2, .faCup: 1])
        #expect(try missed(t.model, player, matches) == [0, 1, 2])
    }

    @Test func aMatchHeStartedTakesNothingOff() throws {
        let (t, player, matches) = try ready()
        t.model.setBan([.league: 1], for: player)
        t.model.setOverride(player, at: .GK, in: matches[0])
        let history = t.model.history.count
        t.model.confirm(matches[0])
        #expect(t.model.history.count == history + 1)
        #expect(t.model.history.last?.lineup.starters.values.contains(player) == true)
        #expect(t.model.bans[player]?.left == [.league: 1])
    }

    @Test func aMatchFromBeforeTheBanWasEnteredTakesNothingOff() throws {
        let (t, player, matches) = try ready()
        t.model.moveToday(by: 2)
        try importBanned(t, [0])
        t.model.setBan([.league: 1], for: player)
        t.model.confirmMissed(matches[0])
        #expect(t.model.history.count == 1)
        #expect(t.model.bans[player]?.left == [.league: 1])
    }

    @Test func aMissedMatchConfirmedLateCountsAsAnyOther() throws {
        let (t, player, matches) = try ready()
        t.model.setBan([.league: 2], for: player)
        t.model.moveToday(by: 2)
        try importBanned(t, [0])
        t.model.confirmMissed(matches[0])
        #expect(t.model.history.count == 1)
        #expect(t.model.bans[player]?.left == [.league: 1])
    }

    @Test func anImportThatShowsHimFreeClearsHisBan() throws {
        let (t, player, _) = try ready()
        t.model.setBan([.league: 2], for: player)
        try t.importU21()
        #expect(t.model.bans[player] != nil)
        try importBanned(t, [0])
        #expect(t.model.bans[player] != nil)
        try t.importFirstTeam()
        #expect(t.model.bans.isEmpty)
        #expect(t.reopened().bans.isEmpty)
    }

    /// Every match served and still banned at a later import: it is a new ban, and the app asks again.
    @Test func anImportAfterTheLastServedMatchAsksAboutANewBan() throws {
        let (t, player, matches) = try ready()
        t.model.setBan([.league: 1], for: player)
        t.model.confirm(matches[0])
        #expect(t.model.bans[player]?.left == [:])
        #expect(try missed(t.model, player, matches) == [])
        // On the match's own day, FMRTE's figures count as from before kick-off.
        #expect(t.model.settings.currentDate == TestModel.today.adding(days: 1))
        try importBanned(t, [0])
        #expect(t.model.bans[player] != nil)
        t.model.moveToday(by: 1)
        try importBanned(t, [0])
        #expect(t.model.bans[player] == nil)
        #expect(try missed(t.model, player, matches) == [1])
    }

    @Test func deletingAConfirmedMatchPutsItBack() throws {
        let (t, player, matches) = try ready()
        t.model.setBan([.league: 1], for: player)
        t.model.confirm(matches[0])
        t.model.deleteFixture(matches[0])
        #expect(t.model.bans[player]?.left == [.league: 1])
        #expect(try missed(t.model, player, matches) == [2])
        #expect(t.reopened().bans == t.model.bans)
    }

    @Test func aServedBanCanBeSaidToBeInNoneOfTheClubsCompetitions() throws {
        let (t, player, matches) = try ready()
        t.model.setBan([.league: 1], for: player)
        t.model.confirm(matches[0])
        var draft = t.model.banDraft(for: player)
        draft.tickNone(true)
        t.model.setBan(draft, for: player)
        #expect(t.model.banDraft(for: player).isNone)
        t.model.moveToday(by: 1)
        try importBanned(t, [0])
        #expect(try missed(t.model, player, matches) == [])
    }

    @Test func aBanForNoneOfTheClubsCompetitionsStaysThroughImports() throws {
        let (t, player, _) = try ready()
        t.model.setBan([:], for: player)
        t.model.moveToday(by: 1)
        try importBanned(t, [0])
        #expect(t.model.bans[player]?.left == [:])
    }

    @Test func aFixtureFromBeforeBansWerePlacedStillLoads() throws {
        let fixture = StoredFixture(id: FixtureID("a"), date: TestModel.today, opponent: "A", importance: .medium, competition: .cup)
        var object = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(fixture)) as? [String: Any])
        object["bansApply"] = false
        let old = try JSONSerialization.data(withJSONObject: object)
        #expect(try JSONDecoder().decode(StoredFixture.self, from: old) == fixture)
    }
}

/// The banned players' lines on Match Selection and the list of competitions each opens, on the sample.
@MainActor @Suite struct BanLineTests {
    private func plans(_ model: AppModel) throws -> [FixturePlan] {
        guard case .ready(let plans) = model.planState else {
            throw SampleDataError(description: "The sample plan is not ready: \(model.planState)")
        }
        return plans
    }

    private func player(_ name: String, _ model: AppModel) throws -> PlayerID {
        try #require(model.players.first { $0.name == name }).id
    }

    private func isExcluded(_ player: PlayerID, _ plan: FixturePlan) -> Bool {
        guard case .planned(let lineup, _) = plan.body else { return false }
        return lineup.omissions.contains { $0.player == player && $0.cause == .excluded(.banned) }
    }

    @Test func nobodyBannedMeansNoLines() throws {
        let model = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        #expect(try plans(model).allSatisfy { model.banRows(in: $0).isEmpty })
    }

    @Test func withNothingSaidEachMissesTheFirstMatchAndHisLineAsks() throws {
        let model = try SampleData.modelWithBans(repositoryRoot: Captures.repositoryRoot)
        let all = try plans(model)
        #expect(model.banRows(in: all[0]).map(\.name) == SampleData.bannedNames)
        #expect(model.banRows(in: all[0]).allSatisfy {
            $0.field == "Which competition?" && $0.standing == .askingMissesThis && $0.needsAttention
        })
        #expect(model.banRows(in: all[1]).allSatisfy { $0.standing == .askingFree })
        // The sample's fourth match is a friendly.
        #expect(all[3].fixture.competition == .friendly)
        #expect(model.banRows(in: all[3]).allSatisfy { $0.standing == .friendly && !$0.needsAttention })
        for name in SampleData.bannedNames {
            let player = try player(name, model)
            #expect(isExcluded(player, all[0]))
        }
    }

    @Test func eachFieldSaysWhatWasSaid() throws {
        let model = try SampleData.modelWithBans(repositoryRoot: Captures.repositoryRoot, placed: true)
        let all = try plans(model)
        #expect(model.banRows(in: all[1]).map(\.field)
            == ["Premier League (3), FA Cup (1)", "None of our competitions", "Which competition?"])
        #expect(all[1].fixture.competition == .league)
        #expect(model.banRows(in: all[1]).map(\.standing) == [.missesThis, .free, .askingFree])
        // The first match is saved as a minor cup, which could be the FA Cup.
        #expect(all[0].fixture.competition == .minorCup)
        #expect(model.banRows(in: all[0]).map(\.standing) == [.competitionUnclear, .free, .askingMissesThis])
    }

    /// A ban placed while the match was saved as "Cup" does not follow it when the paste names its cup, so the line asks.
    @Test func aBanInACupNotNamedCautionsOnANamedCupsMatch() throws {
        let model = try SampleData.modelWithBans(repositoryRoot: Captures.repositoryRoot)
        let marsh = try player("Tyrone Marsh", model)
        model.setBan([.cup: 1], for: marsh)
        var draft = model.fixtureDraft(for: try plans(model)[1].fixture)
        draft.competition = .faCup
        model.save(draft)
        let all = try plans(model)
        #expect(model.banRows(in: all[1]).first { $0.player == marsh }?.standing == .cupNotNamed)
        #expect(model.banRows(in: all[1]).first { $0.player == marsh }?.needsAttention == true)
        #expect(model.banRows(in: all[2]).first { $0.player == marsh }?.standing == .free)
    }

    @Test func aPlayerBannedInTheFACupAloneCanPlayInTheLeague() throws {
        let model = try SampleData.modelWithBans(repositoryRoot: Captures.repositoryRoot)
        let marsh = try player("Tyrone Marsh", model)
        model.setBan([.faCup: 1], for: marsh)
        let all = try plans(model)
        #expect(!isExcluded(marsh, all[1]))
        let inLeague = try #require(model.candidates(for: .ST_C, in: all[1].id).first { $0.player == marsh })
        #expect(inLeague.unavailable == nil)
        model.setBan([.league: 1], for: marsh)
        let after = try plans(model)
        #expect(isExcluded(marsh, after[1]) && !isExcluded(marsh, after[2]))
        let banned = try #require(model.candidates(for: .ST_C, in: after[1].id).first { $0.player == marsh })
        #expect(banned.unavailable?.contains("banned") == true)
    }

    @Test func aServedBanSaysSoAndClosingItsListChangesNothing() throws {
        let model = try SampleData.modelWithBans(repositoryRoot: Captures.repositoryRoot)
        let marsh = try player("Tyrone Marsh", model)
        let first = try #require(try plans(model).first)
        model.setBan([.minorCup: 1], for: marsh)
        model.confirm(first.id)
        let next = try #require(try plans(model).dropFirst().first)
        #expect(model.banRows(in: next).first { $0.player == marsh }?.field == "Served")
        #expect(model.banRows(in: next).first { $0.player == marsh }?.standing == .free)
        let bans = model.bans, planned = model.timesPlanned
        model.setBan(model.banDraft(for: marsh), for: marsh)
        #expect(model.bans == bans && model.timesPlanned == planned)
    }

    @Test func anInjuredPlayerHasNoLine() throws {
        let model = try SampleData.modelWithBans(repositoryRoot: Captures.repositoryRoot)
        let marsh = try player("Tyrone Marsh", model)
        model.changePlayers(of: .firstTeam) { players in
            for index in players.indices where players[index].id == marsh { players[index].isInjured = true }
        }
        let first = try plans(model)[0]
        #expect(model.banRows(in: first).map(\.name) == ["Darnell Johnson", "Dejan Tetek"])
    }

    @Test func theListHoldsTheClubsCompetitionsAndAnyOtherCupOnlyWhileAMatchIsSavedAsOne() throws {
        let model = try SampleData.modelWithBans(repositoryRoot: Captures.repositoryRoot)
        let marsh = try player("Tyrone Marsh", model)
        let usual = ["Premier League", "Champions League", "Europa League", "Conference League", "FA Cup", "Carabao Cup"]
        #expect(model.banDraft(for: marsh).choices.map(\.title) == usual + ["Cup", "Minor cup"])
        for fixture in model.fixtures where fixture.competition == .cup || fixture.competition == .minorCup {
            model.deleteFixture(fixture.id)
        }
        #expect(model.banDraft(for: marsh).choices.map(\.title) == usual)
        var settings = model.settings
        settings.fmrteLeagueTab = nil
        model.update(settings)
        #expect(model.banDraft(for: marsh).choices.first?.title == "League")
    }

    @Test func theListsTicksAndCountsSayTheBan() throws {
        let model = try SampleData.modelWithBans(repositoryRoot: Captures.repositoryRoot)
        let marsh = try player("Tyrone Marsh", model)
        var draft = model.banDraft(for: marsh)
        #expect(draft.result == nil && !draft.isNone)
        draft.tick(.league, true)
        #expect(draft.result == [.league: 1])
        draft.setMatches(3, in: .league)
        draft.tick(.faCup, true)
        #expect(draft.result == [.league: 3, .faCup: 1])
        draft.setMatches(0, in: .faCup)
        #expect(draft.result == [.league: 3, .faCup: 1])
        draft.setMatches(99, in: .faCup)
        #expect(draft.result == [.league: 3, .faCup: 20])
        draft.tickNone(true)
        #expect(draft.result == [:] && !draft.choices.contains(where: \.isTicked))
        draft.tick(.carabaoCup, true)
        #expect(draft.result == [.carabaoCup: 1] && !draft.isNone)
        let planned = model.timesPlanned
        model.setBan(draft, for: marsh)
        #expect(model.timesPlanned == planned + 1)
        #expect(model.banDraft(for: marsh).result == draft.result)
        model.setBan(draft, for: marsh)
        #expect(model.timesPlanned == planned + 1)
        draft.tick(.carabaoCup, false)
        model.setBan(draft, for: marsh)
        #expect(model.bans[marsh] == nil)
        #expect(BanText.matches(1) == "1 match" && BanText.matches(2) == "2 matches")
    }
}
