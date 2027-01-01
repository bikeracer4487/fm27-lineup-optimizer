import Testing
@testable import LineupEngine

@Suite struct ReachTests {
    /// For the growth tests, where the ceiling would only move the figures; the ceiling's tests use `fm27`.
    let parameters = EngineParameters.fm27WithoutCeiling

    /// Room 45 by default, under `GrowthRules.roomCounted` (50), so the shares are read on all of it.
    private func estimate(
        age: Int = 16, professionalism: Int = 20, ambition: Int = 10, determination: Int = 10,
        ability: Int = 55, potential: Int = 100
    ) throws -> ReachEstimate {
        let player = Player.fixture(
            age: age,
            attributes: [.professionalism: professionalism, .ambition: ambition, .determination: determination],
            currentAbility: ability, potentialAbility: potential)
        return try Reach.estimate(for: player, parameters: parameters)
    }

    @Test func aSeasonsGrowthIsTheShareOfHisRoomForHisAge() throws {
        // Room 45 at Professionalism 20: 0.55 to 17, 0.46 to 23, 0.20 to 26, none after.
        for (age, share) in [(16, 0.55), (17, 0.55), (18, 0.46), (23, 0.46), (24, 0.20), (26, 0.20)] {
            let result = try estimate(age: age)
            #expect(abs(result.seasonGrowth - share * 45) < 1e-9, "age \(age)")
            #expect(abs(result.bySeason[1] - (55 + share * 45)) < 1e-9, "age \(age)")
        }
        let old = try estimate(age: 27)
        #expect(old.seasonGrowth == 0)
        #expect(old.bySeason == [55])
        #expect(try estimate(age: 26).bySeason.count == 2)
    }

    @Test func seasonGrowthCountsRoomToFifty() throws {
        // 18, ability 100 of 180: 0.46 of 50, not of his 80 (docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md, section 8).
        #expect(abs(try estimate(age: 18, ability: 100, potential: 180).seasonGrowth - 23.0) < 1e-9)
    }

    @Test func seasonGrowthUnderFiftyIsUnchanged() throws {
        #expect(abs(try estimate(age: 18, ability: 100, potential: 140).seasonGrowth - 18.4) < 1e-9)
        // Exactly 50 points of room is all counted.
        #expect(abs(try estimate(age: 18, ability: 100, potential: 150).seasonGrowth - 23.0) < 1e-9)
    }

    @Test func laterSeasonsCountTheRoomLeftToFifty() throws {
        let result = try estimate(age: 16, ability: 60, potential: 180)
        #expect(abs(result.bySeason[1] - 87.5) < 1e-9)    // 0.55 x 50
        #expect(abs(result.bySeason[2] - 115.0) < 1e-9)   // 0.55 x 50 at 17
        #expect(abs(result.bySeason[3] - 138.0) < 1e-9)   // 0.46 x 50 at 18
        #expect(abs(result.bySeason[4] - (138.0 + 0.46 * 42)) < 1e-9)   // 42 left, all counted
    }

    @Test func growthFollowsHisRoomNotHisAbility() throws {
        let narrow = try estimate(age: 21, ability: 100, potential: 120)
        let wide = try estimate(age: 21, ability: 100, potential: 140)
        #expect(abs(wide.seasonGrowth - 2 * narrow.seasonGrowth) < 1e-9)
        // The same room at another ability grows the same.
        let lower = try estimate(age: 21, ability: 60, potential: 80)
        #expect(abs(lower.seasonGrowth - narrow.seasonGrowth) < 1e-9)
    }

    @Test func eachSeasonTakesItsShareOfTheRoomThatIsLeft() throws {
        // 40 of room, under the limit: 0.20 of 40, then of 32, then of 25.6.
        let result = try estimate(age: 24, ability: 100, potential: 140)
        #expect(result.bySeason.count == 4)
        for (got, want) in zip(result.bySeason, [100, 108, 114.4, 119.52]) { #expect(abs(got - want) < 1e-9) }
    }

    /// The design's two players (docs/superpowers/specs/2026-12-14-fm27-growth-by-room-design.md, "What the owner will see").
    @Test func theDesignsTwoWorkedPlayers() throws {
        let young = try estimate(age: 16, professionalism: 13, ability: 53, potential: 114)
        // Since 1 January 2027 only 50 of his 61 points of room count: 0.55 x 50 x 10.84 / 17 = 17.5 (it was 21.4).
        #expect(abs(young.seasonGrowth - 17.5) <= 0.05)
        let older = try estimate(age: 24, professionalism: 13, ability: 105, potential: 145)
        #expect(abs(older.seasonGrowth - 5.1) <= 0.05)
        #expect(abs(older.reach - 118.4) <= 0.05)
    }

    /// The Loans advice's "likely to keep developing" reads the first coming season's growth, capped as `bySeason` is.
    @Test func nextSeasonGrowthIsTheFirstSeasonsGrowth() throws {
        let young = try estimate(age: 19)
        #expect(young.nextSeasonGrowth == young.bySeason[1] - young.bySeason[0])
        #expect(abs(young.nextSeasonGrowth - 0.46 * 45) < 1e-9)
        let near = try estimate(age: 19, ability: 100, potential: 102)
        #expect(abs(near.nextSeasonGrowth - 0.46 * 2) < 1e-9)
        #expect(try estimate(age: 27).nextSeasonGrowth == 0)
    }

    @Test func growthFallsLaterWheneverALaterSeasonStillGrows() throws {
        // Each season takes a share of less room, so every season but his last grows more than the ones after it.
        for age in [16, 18, 23, 25] {
            #expect(try estimate(age: age).growthFallsLater, "age \(age)")
        }
        for age in [26, 27] {
            #expect(try !estimate(age: age).growthFallsLater, "age \(age)")
        }
        // No room, no growth to fall.
        #expect(try !estimate(age: 18, ability: 100, potential: 100).growthFallsLater)
    }

    @Test func professionalismIsReadOffStraightLines() throws {
        let rates: [Int: Double] = [1: 2.4, 5: 2.4 + 5.8 * 4 / 9, 10: 8.2, 15: 12.6, 20: 17]
        for (level, rate) in rates {
            let result = try estimate(age: 21, professionalism: level)
            #expect(abs(result.seasonGrowth - 0.46 * 45 * rate / 17) < 1e-9, "Professionalism \(level)")
        }
    }

    @Test func ambitionAndDeterminationDoNotMoveHisGrowth() throws {
        let base = try estimate(age: 21, ambition: 10, determination: 10)
        for level in [1, 5, 20] {
            #expect(try estimate(age: 21, ambition: level).bySeason == base.bySeason, "Ambition \(level)")
            #expect(try estimate(age: 21, determination: level).bySeason == base.bySeason, "Determination \(level)")
        }
    }

    @Test func aPlayerAboveHisPotentialDoesNotShrink() throws {
        let above = try estimate(age: 18, ability: 120, potential: 100)
        #expect(above.seasonGrowth == 0)
        #expect(above.bySeason.allSatisfy { $0 == 120 })
    }

    @Test func reachIsNeverAbovePotentialNorBelowToday() throws {
        let below = try estimate(age: 18, ability: 120, potential: 100)
        #expect(below.bySeason.allSatisfy { $0 == 120 })
        let equal = try estimate(age: 18, ability: 100, potential: 100)
        #expect(equal.bySeason.allSatisfy { $0 == 100 })
        let nothing = try estimate(age: 18, ability: 0, potential: 100)
        #expect(nothing.reach.isFinite)
        #expect(nothing.reach > 0 && nothing.reach <= 100)
        // With no ceiling under his potential he nears it and never passes it.
        let near = try estimate(age: 18, ability: 95, potential: 100)
        #expect(near.bySeason.allSatisfy { $0 >= 95 && $0 <= 100 })
        #expect(near.reach > 99)
    }

    @Test func aMissingPersonalityAttributeIsAnErrorNamingHim() {
        for attribute in [Attribute.professionalism, .ambition, .determination] {
            var player = Player.fixture(name: "Young Lad", age: 17)
            player.attributes[attribute] = nil
            do {
                _ = try Reach.estimate(for: player, parameters: parameters)
                Issue.record("expected an error for \(attribute.rawValue)")
            } catch let RatingError.missingAttribute(name, missing) {
                #expect(name == "Young Lad")
                #expect(missing == attribute)
            } catch {
                Issue.record("wrong error \(error)")
            }
        }
    }

    /// The working for a 19-year-old of ability 60 and potential 190, who falls short of his potential.
    private func working(professionalism: Int = 15, ambition: Int = 10, determination: Int = 10,
                         parameters: EngineParameters? = nil) throws -> String {
        let player = Player.fixture(
            age: 19, attributes: [.professionalism: professionalism, .ambition: ambition, .determination: determination],
            currentAbility: 60, potentialAbility: 190)
        return AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: parameters ?? self.parameters))
    }

    @Test func aProfessionalismUnderTheLineIsSaidToHoldHimBack() throws {
        let mentoring = "mentoring could change that."
        #expect(try estimate(professionalism: 9).professionalismHoldsBack)
        #expect(try !estimate(professionalism: 10).professionalismHoldsBack)
        #expect(try working(professionalism: 9).contains(mentoring))
        #expect(try !working(professionalism: 10).contains(mentoring))
        // The line is the parameter's.
        var q = EngineParameters.fm27
        q.professionalismHoldsBackBelow = Parameter(12, .derived, source: "test")
        #expect(try working(professionalism: 11, parameters: q).contains(mentoring))
        #expect(try !working(professionalism: 12, parameters: q).contains(mentoring))
    }

    // MARK: The ceiling

    private func sameCaps(_ a: [(share: Double, ability: Double)], _ b: [(share: Double, ability: Double)]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { abs($0.share - $1.share) < 1e-9 && abs($0.ability - $1.ability) < 1e-9 }
    }

    private func ceilingPlayer(professionalism: Int = 14, ambition: Int = 13, determination: Int = 12, age: Int = 18,
                               ability: Int = 60, potential: Int = 100) -> Player {
        Player.fixture(
            name: "Ceiling Lad", age: age,
            attributes: [.professionalism: professionalism, .ambition: ambition, .determination: determination],
            currentAbility: ability, potentialAbility: potential)
    }

    private func ceilingEstimate(_ player: Player, facilities: Int?, trends: [PlayerID: GrowthTrend] = [:]) throws -> ReachEstimate {
        try Reach.estimate(for: player, parameters: .fm27,
                           growth: GrowthContext(trainingFacilities: facilities, trends: trends))
    }

    @Test func aTypicalScoreStopsHimAtAboutEightyEightPercent() throws {
        let result = try ceilingEstimate(ceilingPlayer(), facilities: 16)
        #expect(result.score == 13)
        #expect(abs(result.ceiling - 88.4) < 1e-9)
        #expect(abs(result.reach - 88.4) < 1e-9)
        #expect(!result.facilitiesAssumed)
        #expect(result.stall == nil)
    }

    @Test func theScoreIsReadBetweenWholeRows() throws {
        let result = try ceilingEstimate(ceilingPlayer(), facilities: 18)
        #expect(result.score == 13.5)
        #expect(abs(result.ceiling - 88.8) < 1e-9)
    }

    @Test func facilitiesNotTypedCountAsTenAndSaySo() throws {
        let result = try Reach.estimate(for: ceilingPlayer(), parameters: .fm27, growth: .unknown)
        #expect(result.score == 11.5)
        #expect(abs(result.ceiling - 87.2) < 1e-9)
        #expect(result.facilitiesAssumed)
        // Typing the neutral level gives the same figures without the flag.
        let typed = try ceilingEstimate(ceilingPlayer(), facilities: 10)
        #expect(typed.ceiling == result.ceiling)
        #expect(!typed.facilitiesAssumed)
    }

    @Test func onlyCapsAboveHisAbilityAreCounted() throws {
        let player = ceilingPlayer(professionalism: 12, ambition: 12, determination: 12, ability: 88)
        let result = try ceilingEstimate(player, facilities: 8)
        #expect(result.score == 10)
        #expect(abs(result.ceiling - 96.0 - 2.0 / 3.0) < 1e-9)
        #expect(sameCaps(result.likelyCaps, [(share: 0.95, ability: 95), (share: 1.0, ability: 100)]))
    }

    @Test func aRowThatGivesTheCountedCapsNoChanceReadsTheTopCap() throws {
        // At ability 96 only the 100% cap counts in score 20's row, with chance 35.
        let player = ceilingPlayer(professionalism: 20, ambition: 20, determination: 20, ability: 96)
        let result = try ceilingEstimate(player, facilities: 20)
        #expect(result.ceiling == 100)
        #expect(sameCaps(result.likelyCaps, [(share: 1.0, ability: 100)]))
        // The counted caps' chances sum to 0 when the row gives them none: 1.00.
        var rules = EngineParameters.fm27.growthRules.value
        rules.tierChances[19] = [100, 0, 0, 0, 0]
        var q = EngineParameters.fm27
        q.growthRules = Parameter(rules, .derived, source: "test")
        let none = try Reach.estimate(for: player, parameters: q, growth: GrowthContext(trainingFacilities: 20, trends: [:]))
        #expect(none.ceiling == 100)
    }

    @Test func aStalledPlayerStaysWhereHeIs() throws {
        let player = ceilingPlayer()
        let stall = GrowthStall(capShare: 0.6, isAtCap: true, since: Day(year: 2026, month: 5, day: 1)!)
        let result = try ceilingEstimate(player, facilities: 16, trends: [player.id: .stalled(stall)])
        #expect(result.ceiling == 60)
        #expect(result.bySeason.allSatisfy { $0 == 60 })
        #expect(result.stall == stall)
        #expect(result.score == nil)
        #expect(result.likelyCaps.isEmpty)
        // A growing trend, or none, leaves the ceiling as the score gives it.
        let growing = try ceilingEstimate(player, facilities: 16,
                                          trends: [player.id: .growing(points: 4, since: Day(year: 2026, month: 5, day: 1)!)])
        #expect(abs(growing.ceiling - 88.4) < 1e-9)
        #expect(growing.stall == nil)
    }

    @Test func aPausedPlayerKeepsHisEstimate() throws {
        let player = ceilingPlayer()
        let since = Day(year: 2026, month: 5, day: 1)!
        let paused = try ceilingEstimate(player, facilities: 16, trends: [player.id: .paused(since: since)])
        let plain = try ceilingEstimate(player, facilities: 16, trends: [:])
        #expect(paused.stall == nil)
        #expect(paused.pausedSince == since)
        #expect(paused.ceiling == plain.ceiling && paused.bySeason == plain.bySeason)
        #expect(paused.nextSeasonGrowth > 0)
        #expect(plain.pausedSince == nil)
    }

    @Test func potentialAtOrBelowAbilityGivesHisAbility() throws {
        for (ability, potential) in [(90, 0), (90, 80), (90, 90)] {
            let result = try ceilingEstimate(ceilingPlayer(ability: ability, potential: potential), facilities: 16)
            #expect(result.ceiling == Double(ability))
            #expect(result.score == nil)
            #expect(result.likelyCaps.isEmpty)
            #expect(result.bySeason.allSatisfy { $0 == Double(ability) && $0.isFinite })
        }
    }

    @Test func aSlowGrowerUnderTheCeilingIsUnchangedByIt() throws {
        let player = ceilingPlayer(professionalism: 1, ambition: 1, determination: 1, age: 22)
        let result = try ceilingEstimate(player, facilities: 16)
        #expect(result.ceiling > result.reach)
        // His growth, season by season, as if nothing capped him but his potential: 0.46 to 23 and 0.20 from 24, at
        // Professionalism 1's rate of 2.4 over 17, of the room left under 100.
        var expected = 60.0
        for (index, value) in result.bySeason.enumerated() {
            #expect(abs(value - expected) < 1e-9, "season \(index)")
            expected += (22 + index <= 23 ? 0.46 : 0.20) * 2.4 / 17 * (100 - expected)
        }
    }

    @Test func likelyCapsAreTheTwoLikeliest() throws {
        let result = try ceilingEstimate(ceilingPlayer(), facilities: 16)
        #expect(sameCaps(result.likelyCaps, [(share: 0.85, ability: 85), (share: 0.95, ability: 95)]))
        // A tie in chance goes to the lower cap.
        var rules = EngineParameters.fm27.growthRules.value
        rules.tierChances[12] = [0, 40, 0, 40, 20]
        var q = EngineParameters.fm27
        q.growthRules = Parameter(rules, .derived, source: "test")
        let tie = try Reach.estimate(for: ceilingPlayer(), parameters: q,
                                     growth: GrowthContext(trainingFacilities: 16, trends: [:]))
        #expect(sameCaps(tie.likelyCaps, [(share: 0.75, ability: 75), (share: 0.95, ability: 95)]))
    }

    @Test func theScoreIsClampedToOneAndTwenty() throws {
        let low = try ceilingEstimate(ceilingPlayer(professionalism: 1, ambition: 1, determination: 1, ability: 40),
                                      facilities: 1)
        #expect(low.score == 1)
        #expect(abs(low.ceiling - 75) < 1e-9)
        let high = try ceilingEstimate(ceilingPlayer(professionalism: 20, ambition: 20, determination: 20),
                                       facilities: 20)
        #expect(high.score == 20)
        #expect(abs(high.ceiling - 96.25) < 1e-9)
    }

    @Test func aCapWithNoChanceInTheRowIsNeverLikely() throws {
        // Score 1's row is 30, 60, 5, 5, 0: above 85% of his potential the counted caps are 95% and 100%, and 100% has none.
        let player = ceilingPlayer(professionalism: 1, ambition: 1, determination: 1, ability: 90)
        let result = try ceilingEstimate(player, facilities: 1)
        #expect(result.score == 1)
        #expect(sameCaps(result.likelyCaps, [(share: 0.95, ability: 95)]))
    }
}
