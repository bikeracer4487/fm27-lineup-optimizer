import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// Friendlies are left out of the matches a young player's starts are counted over (the owner, 1 January 2027): the
/// advice is asked with the saved fixtures that are friendlies.
@MainActor @Suite struct FriendliesNotCountedTests {
    @Test func theAdviceIsAskedWithTheFriendlies() throws {
        let model = try SampleData.modelMidSeason(repositoryRoot: Captures.repositoryRoot)
        let confirmed = Set(model.history.map(\.lineup.fixture))
        var played = try #require(model.fixtures.first { confirmed.contains($0.id) })
        played.competition = .league
        model.update(played)
        #expect(try #require(model.advisorsRequest()).friendlies.contains(played.id) == false)
        _ = model.adviceState
        let advised = model.timesAdvised

        played.competition = .friendly
        model.update(played)
        let request = try #require(model.advisorsRequest())
        #expect(request.friendlies == Set(model.fixtures.filter { $0.competition == .friendly }.map(\.id)))
        #expect(request.friendlies.contains(played.id))
        // The advice is worked out again for it.
        _ = model.adviceState
        #expect(model.timesAdvised == advised + 1)
    }
}
