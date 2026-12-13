@testable import LineupEngine

extension EngineParameters {
    /// The parameters as shipped, spelt out in suites that otherwise run on `fm27OnTheOldLines`.
    static var shipped: EngineParameters { .fm27 }

    /// The fm27 parameters with the two lines the advisors' scenarios were written on: a player is an option for a slot
    /// from a position rating of 10 in both phases, and solid from 15. Since 2 December 2026 the shipped option line is
    /// 1; the shipped solid line was 10 until 12 December 2026, 15 for a day, and is 12 since 13 December 2026. Both are parameters, and what the advisors do with them does not depend on their values, so the scenarios
    /// keep the lines that let a squad hold a player who is no option, or an option who is not solid. The shipped lines
    /// are tested in `DepthTests` ("Who is an option, and who is solid") and on the captured squads in `EndToEndTests`.
    static var fm27OnTheOldLines: EngineParameters {
        var q = EngineParameters.fm27
        q.depthCoverFamiliarity = Parameter(10, .derived, source: "test: an option from a position rating of 10")
        q.depthSolidFamiliarity = Parameter(15, .derived, source: "test: solid from a position rating of 15")
        return q
    }

    /// The fm27 parameters with the familiarity cost the selector's scenarios were written on, the shipped rule from 2 to
    /// 12 December 2026: 0.05 attribute points for each rating point below 20, held at 5, the same at every slot, so a
    /// rival at 11 costs 0.45
    /// attribute points (a rating exactly 5% lower for a player at 10 throughout) and nobody costs over 0.75. The
    /// scenarios are about fitness, favours and reasons, and use a position rating only to make one player a known
    /// amount worse than another. What the shipped curve costs is tested in `RatingEngineTests`, where it decides a
    /// place in `LineupSelectorTests` ("The shipped familiarity cost"), and on the captured squads in `EndToEndTests`.
    static var fm27OnTheStraightLineCost: EngineParameters {
        var q = EngineParameters.fm27
        q.familiarityCost = Parameter(FamiliarityCost(perPoint: 0.05, heldAt: 5), .derived,
                                      source: "test: 0.05 attribute points a rating point below 20, held at 5")
        return q
    }
}
