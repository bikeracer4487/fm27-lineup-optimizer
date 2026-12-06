import Foundation
import Testing
@testable import LineupEngine
@testable import LineupAppCore

/// Choosing a player on the squad table, closing his panel, and the panel's links, which open each screen on him.
@MainActor @Suite struct PlayerPanelNavigationTests {
    private func sample() throws -> AppModel { try SampleData.model(repositoryRoot: Captures.repositoryRoot) }

    private func firstTeamPlayer(_ model: AppModel) throws -> PlayerID {
        try #require(model.squad.book.current[.firstTeam]?.first).id
    }

    @Test func clickingSelects() throws {
        let model = try sample(), navigation = Navigation()
        let player = try firstTeamPlayer(model)
        navigation.select(player)
        #expect(navigation.squadSelection == player)
        #expect(model.panelPlayer(navigation)?.player == player)
    }

    @Test func clickingAgainCloses() throws {
        let model = try sample(), navigation = Navigation()
        let player = try firstTeamPlayer(model)
        navigation.select(player)
        navigation.select(player)
        #expect(navigation.squadSelection == nil)
        #expect(model.panelPlayer(navigation) == nil)
    }

    @Test func clickingAnotherMovesThePanel() throws {
        let model = try sample(), navigation = Navigation()
        let players = try #require(model.squad.book.current[.firstTeam]).prefix(2).map(\.id)
        navigation.select(players[0])
        navigation.select(players[1])
        #expect(navigation.squadSelection == players[1])
    }

    @Test func closePanelClears() throws {
        let model = try sample(), navigation = Navigation()
        navigation.select(try firstTeamPlayer(model))
        navigation.closePanel()
        #expect(navigation.squadSelection == nil)
    }

    @Test func aPlayerWhoLeavesClosesThePanel() throws {
        let model = try sample(), navigation = Navigation()
        let player = try firstTeamPlayer(model)
        navigation.select(player)
        model.changePlayers(of: .firstTeam) { $0.removeAll { $0.id == player } }
        #expect(model.panelPlayer(navigation) == nil)
    }

    @Test func aFilteredOutPlayerKeepsHisPanel() throws {
        let model = try sample(), navigation = Navigation()
        let player = try firstTeamPlayer(model)
        navigation.select(player)
        navigation.squadShown = .u21
        navigation.squadSearch = "nobody of this name"
        #expect(model.panelPlayer(navigation)?.player == player)
    }

    @Test func followingMentoringShowsHisSquad() throws {
        let navigation = Navigation()
        navigation.follow(PanelLink(.mentoring, squad: .u21), rows: [])
        #expect(navigation.tab == .mentoring && navigation.mentoringSquad == .u21)
    }

    @Test func followingTheSecondElevenShowsIt() throws {
        let navigation = Navigation()
        navigation.follow(PanelLink(.elevens, eleven: .second), rows: [])
        #expect(navigation.tab == .elevens && navigation.elevensView == .second)
    }

    @Test func followingAnElevenShowsThePrimaryTactic() throws {
        let navigation = Navigation()
        navigation.elevensTacticID = UUID()
        navigation.follow(PanelLink(.elevens, eleven: .first), rows: [])
        #expect(navigation.elevensTacticID == nil)
    }

    @Test func followingDepthChoosesHisSlot() throws {
        let model = try sample(), navigation = Navigation()
        guard case .ready(_, let depth) = model.elevens(for: nil) else { Issue.record("not ready"); return }
        let slot = try #require(depth.slots.last).slot
        navigation.follow(PanelLink(.depth, slot: slot), rows: [])
        #expect(navigation.tab == .depth && navigation.elevensSlot == slot && navigation.elevensTacticID == nil)
    }

    @Test func followingRemovalOpensHisRow() throws {
        let model = try sample(), navigation = Navigation()
        let report = try #require(AdvicePresentation.report(model.adviceState))
        let rows = model.removalSheet(report).rows
        let closed = try #require(rows.first { !$0.opensByDefault })
        navigation.removalFilter = .criticalAndHigh
        navigation.select(closed.id)
        let link = try #require(model.playerPanel(for: closed.id)?.sections
            .flatMap(\.blocks).compactMap(\.link).first { $0.tab == .removal })
        navigation.follow(link, rows: rows)
        #expect(navigation.tab == .removal && navigation.removalFilter == .all)
        #expect(navigation.removalDisclosure.isOpen(closed))
    }

    @Test func openIsIdempotent() throws {
        let model = try sample()
        let report = try #require(AdvicePresentation.report(model.adviceState))
        let rows = model.removalSheet(report).rows
        for row in [rows.first { $0.opensByDefault }, rows.first { !$0.opensByDefault }].compactMap({ $0 }) {
            var disclosure = RemovalDisclosure()
            disclosure.open(row)
            disclosure.open(row)
            #expect(disclosure.isOpen(row))
        }
    }

    @Test func aRowClosedByTheOwnerOpensAgain() throws {
        let model = try sample()
        let report = try #require(AdvicePresentation.report(model.adviceState))
        let open = try #require(model.removalSheet(report).rows.first { $0.opensByDefault })
        var disclosure = RemovalDisclosure()
        disclosure.toggle(open)
        #expect(!disclosure.isOpen(open))
        disclosure.open(open)
        #expect(disclosure.isOpen(open))
    }

    @Test func aLinkIsNamedForItsTab() {
        #expect(PanelLink(.removal).buttonTitle == "Player Removal ›")
        #expect(PanelLink(.depth, slot: nil).buttonTitle == "Depth ›")
    }

    @Test func theModelFollowsALinkWithTheRemovalRows() throws {
        let model = try sample(), navigation = Navigation()
        let report = try #require(AdvicePresentation.report(model.adviceState))
        let closed = try #require(model.removalSheet(report).rows.first { !$0.opensByDefault })
        navigation.select(closed.id)
        model.follow(PanelLink(.removal, opensRemovalRow: true), in: navigation)
        #expect(navigation.tab == .removal && navigation.removalDisclosure.isOpen(closed))
    }

    @Test func thePanelIsOpenOnlyForAPlayerHeld() throws {
        let model = try sample(), navigation = Navigation()
        #expect(!model.panelIsOpen(navigation))
        let player = try firstTeamPlayer(model)
        navigation.select(player)
        #expect(model.panelIsOpen(navigation))
        model.changePlayers(of: .firstTeam) { $0.removeAll { $0.id == player } }
        #expect(!model.panelIsOpen(navigation))
    }
}

