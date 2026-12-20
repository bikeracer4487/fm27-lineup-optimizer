import Foundation
import Testing
@testable import LineupEngine

/// The part of the advice the planner reads before the rest is asked for (19 December 2026): the primary tactic's
/// elevens and depth and Player Removal's report. The app's plan works it out to know whom Player Removal advises to
/// leave, and the advice was working all of it out a second time.
@Suite struct AdvisorsRemovalPartTests {
    let fixture = AdvisorsTests()

    func part(_ request: AdvisorsRequest) throws -> AdvisorsRemovalPart {
        try Advisors.removalPart(request, money: .weeklyPounds, catalog: fixture.catalog, profile: fixture.profile,
                                 parameters: .fm27OnTheOldLines)
    }

    /// The busy squad with a player marked to sell, so the elevens with him still in are part of it too.
    func soldRequest() throws -> AdvisorsRequest {
        let players = try fixture.busySquad()
        var request = fixture.request(players)
        request.marks = [fixture.id(PlannerFixture.name(.D_R, "first")): .toSell]
        return request
    }

    @Test func thePartIsWhatTheReportHoldsOfIt() throws {
        for request in [fixture.request(try fixture.busySquad()), try soldRequest()] {
            let report = try fixture.report(request)
            let part = try part(request)
            #expect(part.primary == SquadView(elevens: report.elevens, depth: report.depth))
            #expect(part.withSold == report.withSold)
            #expect(part.removal == report.removal)
        }
        #expect(try part(try soldRequest()).withSold != nil)
    }

    @Test func theReportWithThePartHandedInIsTheReportWithout() throws {
        for request in [fixture.request(try fixture.busySquad()), try soldRequest()] {
            let handed = try Advisors.report(request, removalPart: try part(request), money: .weeklyPounds,
                                             catalog: fixture.catalog, profile: fixture.profile,
                                             parameters: .fm27OnTheOldLines)
            #expect(handed == (try fixture.report(request)))
        }
    }

    /// The part handed in is used as it is and not worked out again: one from another squad shows in the report.
    @Test func thePartHandedInIsTheOneUsed() throws {
        let request = fixture.request(try fixture.busySquad())
        let other = try part(fixture.request(try PlannerFixture.squad()))
        try #require(other.removal != (try part(request)).removal)
        let report = try Advisors.report(request, removalPart: other, money: .weeklyPounds, catalog: fixture.catalog,
                                         profile: fixture.profile, parameters: .fm27OnTheOldLines)
        #expect(report.removal == other.removal)
        #expect(report.elevens == other.primary.elevens && report.depth == other.primary.depth)
    }

    /// Parameters the fitness model refuses stop the report first, with a part handed in or without.
    @Test func badParametersStillStopTheReport() throws {
        let request = fixture.request(try fixture.busySquad())
        let good = try part(request)
        var parameters = EngineParameters.fm27OnTheOldLines
        parameters.conditionCost = Parameter([], .derived, source: "test")
        parameters.conditionCostUntested = Parameter([], .derived, source: "test")
        try #require(!FitnessModel.problems(in: parameters).isEmpty)
        #expect(throws: PlanError.badParameters(FitnessModel.problems(in: parameters))) {
            _ = try Advisors.report(request, removalPart: good, money: .weeklyPounds, catalog: fixture.catalog,
                                    profile: fixture.profile, parameters: parameters)
        }
        #expect(throws: PlanError.badParameters(FitnessModel.problems(in: parameters))) {
            _ = try Advisors.removalPart(request, money: .weeklyPounds, catalog: fixture.catalog,
                                         profile: fixture.profile, parameters: parameters)
        }
    }

    /// Two requests are the same only when everything the advisors read is.
    @Test func requestsCompareByEverythingTheyHold() throws {
        let request = fixture.request(try fixture.busySquad())
        #expect(request == fixture.request(try fixture.busySquad()))
        var marked = request
        marked.marks = [fixture.id("Tired"): .toSell]
        #expect(marked != request)
        var later = request
        later.asOf = Day(iso: "2026-11-14")!
        #expect(later != request)
    }
}
