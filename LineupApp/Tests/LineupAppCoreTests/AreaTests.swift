import Testing
@testable import LineupAppCore

/// The four areas of the top row and the tabs under each.
@MainActor @Suite struct AreaTests {
    @Test func theAreasHoldTheirTabsInOrder() {
        #expect(Area.allCases.map(\.title) == ["Match day", "Squad", "Training", "Transfers"])
        #expect(Area.matchDay.tabs.map(\.title) == ["Match Selection", "Fixtures", "League", "Rest"])
        #expect(Area.squad.tabs.map(\.title) == ["Players", "Tactics", "Elevens", "Depth"])
        #expect(Area.training.tabs.map(\.title) == ["Retraining", "Squad plan", "Record", "Individual"])
        #expect(TrainingView.allCases.map(\.title) == ["Retraining", "Squad plan", "Record", "Individual"])
        #expect(Area.transfers.tabs.map(\.title) == ["Scouting", "Player Removal", "Loans", "Loan record", "Contracts", "Loan candidates"])
        #expect(Area.allCases.flatMap(\.tabs) == AreaTab.allCases)
        #expect(AreaTab.allCases.allSatisfy { $0.area.tabs.contains($0) })
    }

    @Test func everyScreenButSettingsIsUnderATab() {
        #expect(Set(AreaTab.allCases.map(\.screen)) == Set(Screen.allCases).subtracting([.settings]))
        #expect(AreaTab.shown(screen: .settings, elevensView: .first, trainingView: .retraining) == nil)
        #expect(AreaTab.shown(screen: nil, elevensView: .first, trainingView: .retraining) == nil)
    }

    @Test func theTabShownFollowsTheScreenAndItsView() {
        #expect(AreaTab.shown(screen: .squad, elevensView: .depth, trainingView: .individual) == .players)
        #expect(AreaTab.shown(screen: .elevens, elevensView: .first, trainingView: .individual) == .elevens)
        #expect(AreaTab.shown(screen: .elevens, elevensView: .second, trainingView: .individual) == .elevens)
        #expect(AreaTab.shown(screen: .elevens, elevensView: .depth, trainingView: .individual) == .depth)
        #expect(AreaTab.shown(screen: .training, elevensView: .depth, trainingView: .individual) == .individual)
        #expect(AreaTab.shown(screen: .training, elevensView: .depth, trainingView: .individual) == .individual)
    }

    @Test func choosingATabSetsTheScreenAndItsView() {
        let navigation = Navigation()
        navigation.show(AreaTab.depth)
        #expect(navigation.screen == .elevens && navigation.elevensView == .depth && navigation.tab == .depth)
        navigation.show(AreaTab.individual)
        #expect(navigation.screen == .training && navigation.trainingView == .individual)
        navigation.show(AreaTab.contracts)
        #expect(navigation.screen == .contracts && navigation.area == .transfers)
    }

    /// Choosing Elevens while Depth is showing never shows Depth.
    @Test func elevensShowsTheElevenLastLookedAtNeverDepth() {
        let navigation = Navigation()
        navigation.show(AreaTab.depth); navigation.show(AreaTab.elevens)
        #expect(navigation.elevensView == .first)
        navigation.elevensView = .second
        navigation.show(AreaTab.depth); navigation.show(AreaTab.elevens)
        #expect(navigation.elevensView == .second)
    }

    @Test func anAreaRemembersItsLastTab() {
        let navigation = Navigation()
        #expect(navigation.tab == .players)
        navigation.show(Area.transfers)
        #expect(navigation.tab == .scouting, "its first tab before any was shown")
        navigation.show(AreaTab.contracts); navigation.show(Area.squad)
        #expect(navigation.tab == .players)
        navigation.show(AreaTab.depth); navigation.show(Area.matchDay); navigation.show(Area.squad)
        #expect(navigation.tab == .depth)
        navigation.show(Area.transfers)
        #expect(navigation.tab == .contracts)
    }

    /// A notice's button and `ShowScreen` set the screen without going through a pill.
    @Test func aScreenSetFromElsewhereIsRememberedByItsArea() {
        // Not Match day's first tab, so the start is remembered and not just fallen back to.
        let navigation = Navigation(screen: .league)
        navigation.screen = .tactics
        #expect(navigation.area == .squad && navigation.tab == .tactics)
        navigation.show(Area.matchDay)
        #expect(navigation.tab == .league, "the screen it started on")
        navigation.show(Area.squad)
        #expect(navigation.tab == .tactics)
        navigation.screen = .settings
        #expect(navigation.area == nil && navigation.tab == nil)
        navigation.show(Area.squad)
        #expect(navigation.tab == .tactics)
    }

    @Test func aTrainingTabChosenOnTheScreenIsRemembered() {
        let navigation = Navigation()
        navigation.show(Area.training)
        #expect(navigation.tab == .retraining)
        navigation.trainingView = .individual
        navigation.show(Area.squad); navigation.show(Area.training)
        #expect(navigation.tab == .individual)
    }

    @Test func theContractsCountIsOnItsTabAndOnTransfers() {
        #expect(AppModel.title(AreaTab.contracts, count: 3) == "Contracts 3")
        #expect(AppModel.title(AreaTab.contracts, count: nil) == "Contracts")
        #expect(AppModel.title(Area.transfers, count: 3) == "Transfers 3")
        #expect(AppModel.title(Area.transfers, count: nil) == "Transfers")
        #expect(AppModel.title(Area.squad, count: 3) == "Squad")
        #expect(AppModel.accessibilityLabel(AreaTab.contracts, count: 1) == "Contracts, 1 player")
        #expect(AppModel.accessibilityLabel(AreaTab.contracts, count: 3) == "Contracts, 3 players")
        #expect(AppModel.accessibilityLabel(AreaTab.contracts, count: nil) == "Contracts")
        #expect(AppModel.accessibilityLabel(Area.transfers, count: 1) == "Transfers, 1 player on Contracts")
        #expect(AppModel.accessibilityLabel(Area.transfers, count: 3) == "Transfers, 3 players on Contracts")
        #expect(AppModel.accessibilityLabel(Area.transfers, count: nil) == "Transfers")
        #expect(AppModel.accessibilityLabel(Area.squad, count: 3) == "Squad")
    }

    /// Depth is a tab of its own, so the Elevens tab's switch is between the two elevens only.
    @Test func theElevensSwitchOffersTheTwoElevens() {
        #expect(ElevensView.elevens == [.first, .second])
        #expect(ElevensView.elevens.map(\.title) == ["First XI", "Second XI"])
        #expect(ElevensView.elevens.allSatisfy { AreaTab.shown(screen: .elevens, elevensView: $0, trainingView: .retraining) == .elevens })
    }

    @Test func aButtonToTheSquadScreenNamesItsTab() {
        #expect(Screen.squad.destinationTitle == "Players")
        #expect(Screen.allCases.filter { $0.destinationTitle != $0.title } == [.squad])
        #expect(MatchPresentation.goTo(.squad) == "Go to Players")
        #expect(MatchPresentation.goTo(.removal) == "Go to Player Removal")
    }
}
