import Testing
@testable import LineupEngine

@Suite struct EngineParametersTests {
    @Test func everyParameterHasEvidenceAndASource() {
        #expect(EngineParameters.fm27.all.allSatisfy { !$0.source.isEmpty })
    }

    @Test func allListsEveryStoredParameter() {
        // Unfiltered: a stored property that is not a Parameter (no evidence label) fails here.
        let stored = Mirror(reflecting: EngineParameters.fm27).children.count
        #expect(EngineParameters.fm27.all.count == stored)
        #expect(Set(EngineParameters.fm27.all.map(\.name)).count == stored)
    }

    @Test func theProfileNumbersAreNotEngineParameters() {
        // The shares and the key and preferable weights belong to a rating profile.
        let names = Set(EngineParameters.fm27.all.map(\.name))
        for moved in ["positionShare", "roleShare", "consensusShare", "keyWeight", "preferableWeight"] {
            #expect(!names.contains(moved), "\(moved)")
        }
        for kept in ["consensusCap", "balanceBonus", "thresholdPenaltyPerPoint", "thresholdPenaltyFloor", "emptyRoleScore",
                     "familiaritySteps", "familiarityCost", "defensivePhaseWeightIP", "otherPhaseWeightIP"] {
            #expect(names.contains(kept), "\(kept)")
        }
    }

    @Test func theEmptyRoleScoreIsCarriedOverFromCalculateRoleScore() {
        let p = EngineParameters.fm27.emptyRoleScore
        #expect(p.value == 50)
        #expect(p.evidence == .carriedOverFM26)
        #expect(p.source.contains("rating_calculator.py") && p.source.contains("calculate_role_score"))
    }

    @Test func theFitnessCostsThresholdAndFloorCiteWhereTheyCameFrom() {
        let p = EngineParameters.fm27
        #expect(p.kickOffSharpness.source.contains("FM27 Match Lab, Study 34") && p.kickOffSharpness.source.contains("fm27-jadedness-in-a-match.md"))
        #expect(p.jadedThreshold.source.contains("FM27 Match Lab, Study 32, found no cost in a match up to 400"))
        #expect(p.jadedThreshold.source.contains("Study 34 found that the drop in sharpness at kick-off starts at about 383"))
        #expect(p.sharpnessCost.source.contains("Study 34 measured the costs again on the two clubs' own squads"))
        #expect(p.jadedThreshold.evidence == .fm27Observation)
        // The floor is the lab's since 3 December 2026, no longer the old app's.
        #expect(p.conditionFloor.value == 0.70)
        #expect(p.conditionFloor.source.contains("FM27 Match Lab, Study 39"))
        #expect(p.conditionFloor.source.contains("docs/Research/fm27-injuries-in-a-match.md"))
        #expect(p.conditionFloor.source.contains("not checked against the game"))
        #expect(!p.conditionFloor.source.contains("fm_match_ready_selector.py"))
        #expect(p.injuryProneFloor.value == InjuryProneFloorRule(fromInjuryProneness: 15, floor: 0.75))
        #expect(p.injuryProneFloor.evidence == .derived)
        #expect(p.injuryProneFloor.source.contains("Study 39") && p.injuryProneFloor.source.contains("docs/Research/fm27-injuries-in-a-match.md"))
        for source in [p.kickOffSharpness.source, p.jadedThreshold.source, p.conditionFloor.source] {
            #expect(!source.contains("rating_calculator.py"), "\(source)")
        }
        #expect(p.kickOffSharpness.evidence == .fm27Measured)
        #expect(p.conditionFloor.evidence == .fm27Measured)
    }

    @Test func aBadInjuryProneFloorIsReported() {
        func problems(_ rule: InjuryProneFloorRule) -> [String] {
            var p = EngineParameters.fm27
            p.injuryProneFloor = Parameter(rule, .derived, source: "test")
            return FitnessModel.problems(in: p)
        }
        #expect(problems(InjuryProneFloorRule(fromInjuryProneness: 15, floor: 1.2)) == ["injuryProneFloor floor is 1.2, not from 0 to 1"])
        #expect(problems(InjuryProneFloorRule(fromInjuryProneness: 15, floor: -0.1)) == ["injuryProneFloor floor is -0.1, not from 0 to 1"])
        #expect(problems(InjuryProneFloorRule(fromInjuryProneness: 0, floor: 0.75)) == ["injuryProneFloor fromInjuryProneness is 0, not from 1 to 20"])
        #expect(problems(InjuryProneFloorRule(fromInjuryProneness: 21, floor: 0.75)) == ["injuryProneFloor fromInjuryProneness is 21, not from 1 to 20"])
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
        #expect(problems(InjuryProneFloorRule(fromInjuryProneness: 1, floor: 0)).isEmpty && problems(InjuryProneFloorRule(fromInjuryProneness: 20, floor: 1)).isEmpty)
    }

    @Test func thereIsNoJadednessCostOfItsOwn() {
        #expect(!EngineParameters.fm27.all.contains { $0.name == "jadednessCost" })
    }

    @Test func theKickOffRuleIsTheLabsAndSaysWhereItCameFrom() {
        let p = EngineParameters.fm27.kickOffSharpness
        #expect(p.value == KickOffSharpnessRule(line: 383, jadednessPerPoint: 20, floor: 0.50))
        #expect(p.evidence == .fm27Measured)
        #expect(p.source.contains("FM27 Match Lab, Study 34") && p.source.contains("fm27-jadedness-in-a-match.md"))
        #expect(EngineParameters.fm27.all.contains { $0.name == "kickOffSharpness" && $0.evidence == .fm27Measured })
    }

    @Test func familiarityStepsAreDescendingAndLabelled() {
        let steps = EngineParameters.fm27.familiaritySteps.value
        #expect(steps.map(\.minimum) == steps.map(\.minimum).sorted(by: >))
        #expect(EngineParameters.fm27.familiaritySteps.evidence == .carriedOverFM26)
        #expect(EngineParameters.fm27.familiaritySteps.source.contains("Study 5"))
        #expect(EngineParameters.fm27.outOfPositionBelow.value == 10)
        #expect(EngineParameters.fm27.outOfPositionBelow.evidence == .derived)
    }

    /// Studies 47 and 48 pooled for a real player at 15, 10, 5 and 1, straight lines between them (18, 12 and 3 are
    /// read off the lines), held at the ends outside 1...20.
    @Test(arguments: [(20, 0.0), (18, 0.104), (15, 0.26), (12, 0.458), (10, 0.59), (5, 0.76), (3, 0.83), (1, 0.90), (0, 0.90), (21, 0.0)])
    func familiarityCostFollowsTheMeasuredCurve(_ rating: Int, _ points: Double) {
        #expect(abs(EngineParameters.fm27.familiarityCost.value.points(at: rating) - points) < 1e-9)
    }

    @Test(arguments: [(20, 0.0), (15, 0.25), (5, 0.75), (1, 0.75)])
    func aSlopeAndAFloorStillMakeACost(_ rating: Int, _ points: Double) {
        let rule = FamiliarityCost(perPoint: 0.05, heldAt: 5)
        #expect(abs(rule.points(at: rating) - points) < 1e-12)
        // The rule until 12 December 2026 charged every slot alike.
        #expect(rule.atStriker == 1 && rule.elsewhere == 1)
    }

    @Test func theStrikersSlotIsChargedMore() {
        let rule = EngineParameters.fm27.familiarityCost.value
        #expect(rule.atStriker == 1.6 && rule.elsewhere == 0.85)
        // A slot that is attacking midfield centre in possession pays the striker's size too (Study 48's last run).
        #expect(rule.largerSizeAt == [.striker, .attackingMidCentral])
        for position in Position.allCases {
            let larger = position == .striker || position == .attackingMidCentral
            #expect(rule.size(at: position) == (larger ? 1.6 : 0.85), "\(position)")
        }
        // Two striker slots and eight others charge the curve on average, as the Lab scaled the sizes.
        #expect(abs((2 * rule.atStriker + 8 * rule.elsewhere) / 10 - 1) < 1e-12)
        // A rule given no positions charges the striker alone the larger size, as every rule did until then.
        let plain = FamiliarityCost(points: rule.points, atStriker: 1.6, elsewhere: 0.85)
        #expect(plain.largerSizeAt == [.striker])
        #expect(plain.size(at: .attackingMidCentral) == 0.85 && plain.size(at: .striker) == 1.6)
    }

    @Test func theOutOfPossessionRatingCarriesSixTenthsAndALowRatingBesideANaturalOneIsReadAsTen() {
        let rule = EngineParameters.fm27.familiarityCost.value
        #expect(rule.inPossessionShare == 0.4 && rule.naturalFrom == 15 && rule.floor == 10)
        // 0.4 of the first rating's cost and 0.6 of the second's; the floor only beside a rating of 15 or more.
        #expect(abs(rule.shared(inPossession: 20, outOfPossession: 1) - 0.6 * 0.59) < 1e-12)
        #expect(abs(rule.shared(inPossession: 1, outOfPossession: 20) - 0.4 * 0.59) < 1e-12)
        #expect(abs(rule.shared(inPossession: 15, outOfPossession: 1) - (0.4 * 0.26 + 0.6 * 0.59)) < 1e-12)
        #expect(abs(rule.shared(inPossession: 14, outOfPossession: 1) - (0.4 * 0.326 + 0.6 * 0.90)) < 1e-12)
        #expect(abs(rule.shared(inPossession: 1, outOfPossession: 1) - 0.90) < 1e-12)
        #expect(abs(rule.shared(inPossession: 12, outOfPossession: 12) - 0.458) < 1e-12)
        #expect(rule.shared(inPossession: 20, outOfPossession: 20) == 0)
        // A rule given no shares and no floor charges the mean, as every rule did until 13 December 2026.
        let mean = FamiliarityCost(points: rule.points, atStriker: 1, elsewhere: 1)
        #expect(mean.inPossessionShare == 0.5 && mean.floor == 1)
        #expect(abs(mean.shared(inPossession: 20, outOfPossession: 1) - 0.45) < 1e-12)
        #expect(abs(mean.shared(inPossession: 1, outOfPossession: 20) - 0.45) < 1e-12)
    }

    @Test func aRelatedNaturalPositionMakesALowRatingCountAsTen() {
        let rule = EngineParameters.fm27.familiarityCost.value
        // The game's own pairs, each both ways; a striker and a goalkeeper have none.
        let pairs: [(Position, Position)] = [
            (.defenderLeft, .defenderCentral), (.defenderRight, .defenderCentral), (.defensiveMidfielder, .midfielderCentral),
            (.midfielderCentral, .midfielderLeft), (.midfielderCentral, .midfielderRight),
            (.midfielderCentral, .attackingMidCentral), (.attackingMidLeft, .midfielderLeft),
            (.attackingMidRight, .midfielderRight), (.attackingMidLeft, .attackingMidCentral),
            (.attackingMidRight, .attackingMidCentral), (.midfielderLeft, .wingBackLeft), (.midfielderRight, .wingBackRight)]
        #expect(rule.related == FamiliarityCost.related(pairs))
        for (a, b) in pairs { #expect(rule.related[a]?.contains(b) == true && rule.related[b]?.contains(a) == true) }
        #expect(rule.related[.striker] == nil && rule.related[.goalkeeper] == nil)
        #expect(rule.related.values.map(\.count).reduce(0, +) == 2 * pairs.count)
        // Natural from 15 at a related position, and at no other.
        #expect(rule.isRelatedNatural(at: .defenderLeft, ratings: [.defenderCentral: 15]))
        #expect(!rule.isRelatedNatural(at: .defenderLeft, ratings: [.defenderCentral: 14]))
        #expect(!rule.isRelatedNatural(at: .defenderLeft, ratings: [.striker: 20, .defenderRight: 20]))
        #expect(!rule.isRelatedNatural(at: .striker, ratings: [.attackingMidCentral: 20]))
        // A low rating beside one counts as 10; a rating of 10 or more is as it is; and never less than at 10.
        #expect(abs(rule.shared(inPossession: 1, outOfPossession: 1, relatedNatural: (true, true)) - 0.59) < 1e-12)
        #expect(abs(rule.shared(inPossession: 9, outOfPossession: 9, relatedNatural: (true, true)) - 0.59) < 1e-12)
        #expect(abs(rule.shared(inPossession: 12, outOfPossession: 12, relatedNatural: (true, true)) - 0.458) < 1e-12)
        #expect(abs(rule.shared(inPossession: 1, outOfPossession: 1, relatedNatural: (false, false)) - 0.90) < 1e-12)
        // One of the slot's two ratings alone: 0.4 x 0.59 + 0.6 x 0.90, and the other way round.
        #expect(abs(rule.shared(inPossession: 1, outOfPossession: 1, relatedNatural: (true, false)) - (0.4 * 0.59 + 0.6 * 0.90)) < 1e-12)
        #expect(abs(rule.shared(inPossession: 1, outOfPossession: 1, relatedNatural: (false, true)) - (0.4 * 0.90 + 0.6 * 0.59)) < 1e-12)
        // A rule given no pairs has none, as every rule had until 13 December 2026.
        #expect(FamiliarityCost(points: rule.points, atStriker: 1, elsewhere: 1).related.isEmpty)
    }

    @Test(arguments: [-0.1, 1.1, Double.nan])
    func aShareMustBeFromNothingToOne(_ share: Double) {
        let points = [CostPoint(x: 20, points: 0), CostPoint(x: 1, points: 0.85)]
        #expect(FamiliarityCost(points: points, atStriker: 1, elsewhere: 1, inPossessionShare: 0.4, naturalFrom: 15, floor: 10).isUsable)
        #expect(!FamiliarityCost(points: points, atStriker: 1, elsewhere: 1, inPossessionShare: share, naturalFrom: 15, floor: 10).isUsable)
    }

    @Test(arguments: [(0, 10), (22, 10), (15, 0), (15, 21)])
    func theFloorsTwoRatingsMustBeRatings(_ from: Int, _ floor: Int) {
        let points = [CostPoint(x: 20, points: 0), CostPoint(x: 1, points: 0.85)]
        #expect(!FamiliarityCost(points: points, atStriker: 1, elsewhere: 1, inPossessionShare: 0.4, naturalFrom: from,
                                 floor: floor).isUsable)
    }

    @Test(arguments: [0.0, -1.0, Double.nan, Double.infinity])
    func aSizeMustBeAboveNothing(_ size: Double) {
        let points = [CostPoint(x: 20, points: 0), CostPoint(x: 1, points: 0.85)]
        #expect(FamiliarityCost(points: points, atStriker: 1.8, elsewhere: 0.8).isUsable)
        #expect(!FamiliarityCost(points: points, atStriker: size, elsewhere: 0.8).isUsable)
        #expect(!FamiliarityCost(points: points, atStriker: 1.8, elsewhere: size).isUsable)
    }

    @Test func theConditionAMatchCostsIsMeasured() {
        let p = EngineParameters.fm27
        for (evidence, source) in [(p.matchConditionCost.evidence, p.matchConditionCost.source),
                                   (p.staminaCostPerPoint.evidence, p.staminaCostPerPoint.source),
                                   (p.positionConditionLoad.evidence, p.positionConditionLoad.source)] {
            #expect(evidence == .fm27Measured && source.contains("Study 36"))
        }
        #expect(Set(p.positionConditionLoad.value.keys) == Set(Position.allCases))
    }

    @Test func familiarityCostIsMeasuredAndNamesItsStudies() {
        let p = EngineParameters.fm27.familiarityCost
        #expect(p.value == FamiliarityCost(points: [CostPoint(x: 20, points: 0), CostPoint(x: 15, points: 0.26),
            CostPoint(x: 10, points: 0.59), CostPoint(x: 5, points: 0.76), CostPoint(x: 1, points: 0.90)], atStriker: 1.6, elsewhere: 0.85,
            inPossessionShare: 0.4, naturalFrom: 15, floor: 10, related: EngineParameters.fm27.familiarityCost.value.related,
            largerSizeAt: [.striker, .attackingMidCentral]))
        #expect(p.evidence == .fm27Measured)
        for named in ["Study 47", "47-position-ratings-check.md", "2026-12-13-position-rating-cost-real-players.md", "Study 44",
                      "Study 48", "48-position-cost-by-slot.md", "2026-12-13-position-cost-by-slot-and-phase.md", "79,863",
                      "29,915", "10,789", "23,909"] {
            #expect(p.source.contains(named), "\(named)")
        }
    }

    @Test func theProjectionParametersHaveNoProblems() {
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
    }

    @Test func projectionProblemsAreReported() {
        var q = EngineParameters.fm27
        var load = q.positionConditionLoad.value
        load[.striker] = nil
        q.positionConditionLoad = Parameter(load, .derived, source: "test")
        q.conditionRecoveryPerDay = Parameter([], .derived, source: "test")
        q.sharpnessGainTaper = Parameter([], .derived, source: "test")
        var missing = q.trainingRecovery.value
        missing.jadednessByChoice[.double] = nil
        q.trainingRecovery = Parameter(missing, .derived, source: "test")
        let found = FitnessModel.problems(in: q)
        #expect(found.contains { $0.contains("positionConditionLoad") && $0.contains("ST (C)") })
        #expect(found.contains { $0.contains("conditionRecoveryPerDay is empty") })
        #expect(found.contains { $0.contains("sharpnessGainTaper is empty") })
        #expect(found.contains("trainingRecovery has no jadedness for double"))
    }

    @Test func theCostCurvesAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        for name in ["conditionCost", "conditionCostUntested", "sharpnessCost", "sharpnessCostUntested", "kickOffSharpness"] {
            #expect(listed[name] != nil, "\(name) is not listed")
            #expect(!(listed[name]?.source.isEmpty ?? true), "\(name) has no source")
        }
        for (name, document) in [("conditionCost", "fm27-condition-and-sharpness-per-player"),
                                 ("sharpnessCost", "fm27-condition-and-sharpness-per-player"),
                                 ("kickOffSharpness", "fm27-jadedness-in-a-match")] {
            #expect(listed[name]?.evidence == .fm27Measured)
            #expect(listed[name]?.source.contains("FM27 Match Lab") == true)
            #expect(listed[name]?.source.contains(document) == true)
        }
        #expect(listed["conditionCostUntested"]?.evidence == .derived)
        #expect(listed["sharpnessCostUntested"]?.evidence == .derived)
    }

    @Test func theImportanceRuleParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        let names = ["loanedInFactor", "consecutiveStartSteps", "sharpnessNeedFull", "sharpnessNeedMost", "sharpnessNeedStrengthLow",
                     "sharpnessNeedStrengthBuild", "sharpnessNeedShareOutsideFirstEleven", "fullySharpFactor", "prospectHeadroom", "developmentFactors",
                     "developmentFactorLowProfessionalism", "developmentLowProfessionalismUpTo",
                     "developmentLowProfessionalismUpToAge", "developmentStartsPerMonth", "developmentMonthDays",
                     "successorFactorLow", "successorFactorMedium", "successorsFavouredAtMedium", "successorCloseOnlyUpToAge",
                     "shopWindowFactor",
                     "retrainingLines",
                     "retrainingFactorLow", "retrainingFactorMedium", "retrainingFactorMediumOutsideFirst", "spentFocusReturnDrop", "focusNoRiseDays", "stabilityAnchorRun", "stabilityAnchorBonus", "stabilityRecentBonus"]
        for name in names {
            #expect(listed[name] != nil, "\(name) is not listed")
            #expect(!(listed[name]?.source.isEmpty ?? true), "\(name) has no source")
        }
        #expect(listed["sharpnessNeedMost"]?.evidence == .derived)
        #expect(listed["shopWindowFactor"]?.evidence == .derived)
        #expect(listed["loanedInFactor"]?.evidence == .carriedOverFM26)
        #expect(listed["spentFocusReturnDrop"]?.evidence == .derived)
        #expect(EngineParameters.fm27.spentFocusReturnDrop.value == 2)
        #expect(listed["focusNoRiseDays"]?.evidence == .derived)
        #expect(EngineParameters.fm27.focusNoRiseDays.value == 365)
    }

    @Test func theDevelopmentFloorParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        let expected: [(String, Evidence, String)] = [
            ("developmentFactors", .derived, "fm27-development-matches-vs-training.md recommendation 3"),
            ("developmentFactorLowProfessionalism", .derived, "recommendation 3"),
            ("developmentLowProfessionalismUpTo", .derived, "recommendation 3"),
            ("developmentLowProfessionalismUpToAge", .derived, "recommendation 3"),
            ("developmentStartsPerMonth", .carriedOverFM26, "150 match points a month"),
            ("developmentMonthDays", .carriedOverFM26, "150 match points a month")]
        for (name, evidence, quoted) in expected {
            #expect(listed[name]?.evidence == evidence, "\(name)")
            #expect(listed[name]?.source.contains(quoted) == true, "\(name) source")
        }
        // The flat favour and its age limit are gone; the headroom stays.
        #expect(listed["prospectMaxAge"] == nil)
        #expect(listed["developmentFactor"] == nil)
        #expect(listed["prospectHeadroom"] != nil)
        let q = EngineParameters.fm27
        #expect(q.developmentFactors.value == [AgeFactor(upToAge: 17, factor: 1.02), AgeFactor(upToAge: 20, factor: 1.07),
                                               AgeFactor(upToAge: 23, factor: 1.10)])
        #expect(q.developmentFactorLowProfessionalism.value == 1.04)
        #expect(q.developmentLowProfessionalismUpTo.value == 14)
        #expect(q.developmentLowProfessionalismUpToAge.value == 17)
        #expect(q.developmentStartsPerMonth.value == 4)
        #expect(q.developmentMonthDays.value == 30)
        #expect(q.prospectHeadroom.value == 1.15)
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func developmentFloorParameterProblemsAreReported() {
        func problems(_ change: (inout EngineParameters) -> Void) -> [String] {
            var q = EngineParameters.fm27
            change(&q)
            return FitnessModel.problems(in: q)
        }
        #expect(problems {
            $0.developmentFactors = Parameter([AgeFactor(upToAge: 20, factor: 1.07), AgeFactor(upToAge: 20, factor: 1.10)],
                                              .derived, source: "test")
        } == ["developmentFactors upToAge values are not strictly increasing"])
        for bad in [0.99, -1, Double.nan, .infinity] {
            #expect(problems { $0.developmentFactors = Parameter([AgeFactor(upToAge: 20, factor: bad)], .derived, source: "test") }
                == ["developmentFactors at up to age 20 is \(bad), not a finite number of 1 or more"])
            #expect(problems { $0.developmentFactorLowProfessionalism = Parameter(bad, .derived, source: "test") }
                == ["developmentFactorLowProfessionalism is \(bad), not a finite number of 1 or more"])
        }
        #expect(problems { $0.developmentStartsPerMonth = Parameter(0, .derived, source: "test") }
            == ["developmentStartsPerMonth is 0, not 1 or more"])
        #expect(problems { $0.developmentMonthDays = Parameter(0, .derived, source: "test") }
            == ["developmentMonthDays is 0, not 1 or more"])
        #expect(problems { $0.developmentLowProfessionalismUpToAge = Parameter(0, .derived, source: "test") }
            == ["developmentLowProfessionalismUpToAge is 0, not 1 or more"])
        #expect(problems { $0.developmentLowProfessionalismUpTo = Parameter(21, .derived, source: "test") }
            == ["developmentLowProfessionalismUpTo is 21, not between 0 and 20"])
        #expect(problems { $0.developmentLowProfessionalismUpTo = Parameter(-1, .derived, source: "test") }
            == ["developmentLowProfessionalismUpTo is -1, not between 0 and 20"])
        // The edges that are allowed: a factor of exactly 1, an empty table (no floor at any age), Professionalism 0
        // (nobody counts as low) and a month of one day.
        #expect(problems {
            $0.developmentFactors = Parameter([AgeFactor(upToAge: 20, factor: 1)], .derived, source: "test")
            $0.developmentFactorLowProfessionalism = Parameter(1, .derived, source: "test")
            $0.developmentLowProfessionalismUpTo = Parameter(0, .derived, source: "test")
            $0.developmentMonthDays = Parameter(1, .derived, source: "test")
            $0.developmentStartsPerMonth = Parameter(1, .derived, source: "test")
        }.isEmpty)
        #expect(problems { $0.developmentFactors = Parameter([], .derived, source: "test") }.isEmpty)
    }

    @Test func theSuccessorParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        let expected: [(String, String)] = [
            ("successorFactorLow", "retrainingFactorLow"),
            ("successorFactorMedium", "section 8"),
            ("successorsFavouredAtMedium", "section 8"),
            ("successorCloseOnlyUpToAge", "section 8")]
        for (name, quoted) in expected {
            #expect(listed[name]?.evidence == .derived, "\(name)")
            #expect(listed[name]?.source.contains(quoted) == true, "\(name) source")
        }
        let q = EngineParameters.fm27
        #expect(q.successorFactorLow.value == 1.15)
        #expect(q.successorFactorLow.value == q.retrainingFactorLow.value)
        #expect(q.successorFactorMedium.value == 1.05)
        #expect(q.successorsFavouredAtMedium.value == 2)
        #expect(q.successorCloseOnlyUpToAge.value == 17)
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func successorParameterProblemsAreReported() {
        func problems(_ change: (inout EngineParameters) -> Void) -> [String] {
            var q = EngineParameters.fm27
            change(&q)
            return FitnessModel.problems(in: q)
        }
        for bad in [0.99, -1, Double.nan, .infinity] {
            #expect(problems { $0.successorFactorLow = Parameter(bad, .derived, source: "test") }
                == ["successorFactorLow is \(bad), not a finite number of 1 or more"])
            #expect(problems { $0.successorFactorMedium = Parameter(bad, .derived, source: "test") }
                == ["successorFactorMedium is \(bad), not a finite number of 1 or more"])
        }
        #expect(problems { $0.successorsFavouredAtMedium = Parameter(-1, .derived, source: "test") }
            == ["successorsFavouredAtMedium is -1, not 0 or more"])
        #expect(problems { $0.successorCloseOnlyUpToAge = Parameter(-1, .derived, source: "test") }
            == ["successorCloseOnlyUpToAge is -1, not 0 or more"])
        // The edges that are allowed: factors of exactly 1 (the rule off), nobody favoured at medium, and no age that
        // needs to be close.
        #expect(problems {
            $0.successorFactorLow = Parameter(1, .derived, source: "test")
            $0.successorFactorMedium = Parameter(1, .derived, source: "test")
            $0.successorsFavouredAtMedium = Parameter(0, .derived, source: "test")
            $0.successorCloseOnlyUpToAge = Parameter(0, .derived, source: "test")
        }.isEmpty)
    }

    @Test func theDepthParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        for name in ["depthCoverFamiliarity", "depthSolidFamiliarity", "depthThinBelow"] {
            #expect(listed[name] != nil, "\(name) is not listed")
            #expect(!(listed[name]?.source.isEmpty ?? true), "\(name) has no source")
        }
        // The two lines are the lab's: anyone outfield is an option (2 December 2026), and solid starts at 12 since the
        // finished Study 47 (13 December 2026).
        for name in ["depthCoverFamiliarity", "depthSolidFamiliarity"] {
            #expect(listed[name]?.evidence == .fm27Measured && listed[name]?.source.contains("Study 47") == true, "\(name)")
        }
        #expect(listed["depthSolidFamiliarity"]?.source.contains("13 December 2026") == true)
        #expect(listed["depthThinBelow"]?.evidence == .derived)
        #expect(EngineParameters.fm27.depthCoverFamiliarity.value == 1)
        #expect(EngineParameters.fm27.depthSolidFamiliarity.value == 12)
        #expect(EngineParameters.fm27.depthThinBelow.value == 2)
        #expect(listed["depthCoverShare"]?.evidence == .carriedOverFM26)
        #expect(listed["depthCoverShare"]?.source.contains("lineup-depth-strategy") == true)
        #expect(EngineParameters.fm27.depthCoverShare.value == 0.80)
    }

    @Test func theRestParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        let expected: [(String, Evidence)] = [("restLimitRules", .carriedOverFM26), ("restWatchShare", .carriedOverFM26),
                                              ("holidayMargin", .derived), ("holidayJadednessRecoveryPerDay", .carriedOverFM26),
                                              ("restConditionEstimateDays", .derived)]
        for (name, evidence) in expected {
            #expect(listed[name]?.evidence == evidence, "\(name)")
            #expect(!(listed[name]?.source.isEmpty ?? true), "\(name) has no source")
        }
        let p = EngineParameters.fm27
        #expect(p.restWatchShare.value == 0.8)
        #expect(p.holidayMargin.value == 200)
        #expect(p.holidayJadednessRecoveryPerDay.value == 50)
        #expect(p.restLimitRules.source.contains("_get_adjusted_fatigue_threshold"))
        // What Study 39 found is added after the old source, which is not reworded.
        #expect(p.restLimitRules.source.contains("_get_adjusted_fatigue_threshold; no FM27 evidence beyond the 400 line"))
        #expect(p.restLimitRules.source.contains("Study 39") && p.restLimitRules.source.contains("the owner's word of 3 December 2026"))
        #expect(p.restLimitRules.evidence == .carriedOverFM26)
        #expect(p.jadedThreshold.value == 400)
        #expect(p.jadedThreshold.source.contains("Study 39") && p.jadedThreshold.source.contains("not on injury"))
        #expect(p.restLimitRules.value.lowest == 200 && p.restLimitRules.value.highest == 550)
        #expect(p.restConditionEstimateDays.value == 14)
        #expect(p.restConditionEstimateDays.source == "this design's choice: an estimate is given up to two weeks ahead")
    }

    @Test func aNegativeHolidayMarginIsReported() {
        var q = EngineParameters.fm27
        q.holidayMargin = Parameter(-1, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["holidayMargin is -1, not 0 or more"])
        q.holidayMargin = Parameter(0, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func restLimitBoundsTheWrongWayRoundAreReported() {
        var q = EngineParameters.fm27
        var rules = q.restLimitRules.value
        rules.lowest = 600
        q.restLimitRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["restLimitRules lowest (600) is above its highest (550)"])
        rules.lowest = 550
        q.restLimitRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func restLimitAgeBandsOutOfOrderAreReported() {
        var q = EngineParameters.fm27
        var rules = q.restLimitRules.value
        rules.olderFromAge = 32
        q.restLimitRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["restLimitRules olderFromAge (32) is not below oldestFromAge (32)"])
        rules.olderFromAge = 31
        q.restLimitRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func aConditionEstimateOfNoDaysIsReported() {
        var q = EngineParameters.fm27
        q.restConditionEstimateDays = Parameter(0, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["restConditionEstimateDays is 0, not 1 or more"])
        q.restConditionEstimateDays = Parameter(1, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func theTrainingParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        let expected: [(String, Evidence, String)] = [
            ("learnabilityRules", .carriedOverFM26, "fm_training_advisor.py"),
            ("retrainingMinimumLearnability", .derived, "0.6"),
            ("retrainingMinimumShare", .carriedOverFM26, "docs/Research/lineup-depth-strategy.md"),
            ("retrainingPerPosition", .carriedOverFM26, "fm_training_advisor.py"),
            ("retrainingTransitions", .carriedOverFM26, "POSITION_TRANSITIONS"),
            ("retrainingWeeks", .carriedOverFM26, "RETRAINING_DIFFICULTY"),
            ("retrainingPace", .carriedOverFM26, "ui/api/api_training_advisor.py"),
            ("retrainingStalledAfterWeeks", .derived, "this design's choice"),
            ("retrainingBehindShare", .derived, "this design's choice"),
        ]
        for (name, evidence, cited) in expected {
            #expect(listed[name]?.evidence == evidence, "\(name)")
            #expect(listed[name]?.source.contains(cited) == true, "\(name) does not cite \(cited)")
        }
        let p = EngineParameters.fm27
        let learn = p.learnabilityRules.value
        #expect([learn.versatilityWeight, learn.ageWeight, learn.professionalismWeight, learn.roomToGrowWeight] == [0.45, 0.25, 0.20, 0.10])
        #expect(learn.lowVersatilityBelow == 10 && learn.lowVersatilityFactor == 0.3)
        #expect(learn.ageSteps == [AgeFactorStep(upTo: 20, factor: 1.0), AgeFactorStep(upTo: 23, factor: 0.95),
                                   AgeFactorStep(upTo: 25, factor: 0.70), AgeFactorStep(upTo: 27, factor: 0.40),
                                   AgeFactorStep(upTo: 29, factor: 0.15)])
        #expect(learn.ageAbove == 0.05 && learn.roomToGrowSpan == 30 && learn.attributeMaximum == 20)
        #expect(p.retrainingMinimumLearnability.value == 0.40)
        #expect(p.retrainingMinimumShare.value == 0.80)
        #expect(p.retrainingPerPosition.value == 2)
        #expect(p.retrainingTransitions.value.fromFamiliarity == 18)
        #expect(p.retrainingTransitions.value.sameGroupDifficulty == .structural)
        #expect(p.retrainingTransitions.value.otherDifficulty == .spatial)
        #expect(p.retrainingTransitions.value.defensiveGroup
                == [.goalkeeper, .defenderLeft, .defenderCentral, .defenderRight, .wingBackLeft, .wingBackRight, .defensiveMidfielder])
        #expect(p.retrainingTransitions.value.attackingGroup == [.attackingMidLeft, .attackingMidCentral, .attackingMidRight, .striker])
        let weeks = p.retrainingWeeks.value
        #expect(weeks.fluid == WeekRange(fewest: 4, most: 8))
        #expect(weeks.structural == WeekRange(fewest: 12, most: 20))
        #expect(weeks.spatial == WeekRange(fewest: 24, most: 36))
        let pace = p.retrainingPace.value
        #expect(pace.ageSteps == [AgeFactorStep(upTo: 21, factor: 1.0), AgeFactorStep(upTo: 26, factor: 1.3),
                                  AgeFactorStep(upTo: 31, factor: 1.6)])
        #expect(pace.ageAbove == 1.9)
        #expect(pace.highVersatilityFrom == 15 && pace.highVersatilityFactor == 0.6)
        #expect(pace.lowVersatilityUpTo == 9 && pace.lowVersatilityFactor == 1.5)
        #expect(pace.headStartSteps == [FamiliarityStep(minimum: 13, factor: 0.5), FamiliarityStep(minimum: 10, factor: 0.7)])
        #expect(pace.minimumWeeks == 4)
        #expect(p.retrainingStalledAfterWeeks.value == 6)
        #expect(p.retrainingBehindShare.value == 0.5)
    }

    @Test func anEmptyWeekRangeIsReported() {
        var q = EngineParameters.fm27
        var weeks = q.retrainingWeeks.value
        weeks.structural = WeekRange(fewest: 20, most: 12)
        q.retrainingWeeks = Parameter(weeks, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["retrainingWeeks for structural is 20 to 12, not a range of 0 or more weeks"])
        weeks.structural = WeekRange(fewest: -1, most: 12)
        q.retrainingWeeks = Parameter(weeks, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["retrainingWeeks for structural is -1 to 12, not a range of 0 or more weeks"])
        // A range of one length is allowed.
        weeks.structural = WeekRange(fewest: 12, most: 12)
        q.retrainingWeeks = Parameter(weeks, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func anUnusablePaceFactorIsReported() {
        var q = EngineParameters.fm27
        var pace = q.retrainingPace.value
        pace.ageAbove = .infinity
        pace.lowVersatilityFactor = -1
        pace.headStartSteps = [FamiliarityStep(minimum: 13, factor: .nan), FamiliarityStep(minimum: 10, factor: 0.7)]
        q.retrainingPace = Parameter(pace, .derived, source: "test")
        let found = FitnessModel.problems(in: q)
        #expect(found.contains("retrainingPace age factor above 31 is inf, not a finite number of 0 or more"))
        #expect(found.contains("retrainingPace low Versatility factor is -1.0, not a finite number of 0 or more"))
        #expect(found.contains("retrainingPace head start factor from familiarity 13 is nan, not a finite number of 0 or more"))
        #expect(found.count == 3)
        var r = EngineParameters.fm27
        var other = r.retrainingPace.value
        other.ageSteps = [AgeFactorStep(upTo: 21, factor: -0.5)]
        other.highVersatilityFactor = .nan
        r.retrainingPace = Parameter(other, .derived, source: "test")
        #expect(FitnessModel.problems(in: r) == ["retrainingPace age factor up to 21 is -0.5, not a finite number of 0 or more",
                                                 "retrainingPace high Versatility factor is nan, not a finite number of 0 or more"])
        // Zero is allowed: the minimum number of weeks still applies.
        other.ageSteps = [AgeFactorStep(upTo: 21, factor: 0)]
        other.highVersatilityFactor = 0.6
        r.retrainingPace = Parameter(other, .derived, source: "test")
        #expect(FitnessModel.problems(in: r).isEmpty)
    }

    @Test func ageStepsOutOfOrderAreReported() {
        var q = EngineParameters.fm27
        var rules = q.learnabilityRules.value
        rules.ageSteps = [AgeFactorStep(upTo: 23, factor: 0.95), AgeFactorStep(upTo: 20, factor: 1.0)]
        q.learnabilityRules = Parameter(rules, .derived, source: "test")
        var pace = q.retrainingPace.value
        pace.ageSteps = [AgeFactorStep(upTo: 21, factor: 1.0), AgeFactorStep(upTo: 21, factor: 1.3)]
        q.retrainingPace = Parameter(pace, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["learnabilityRules ageSteps upTo values are not strictly increasing",
                                                 "retrainingPace ageSteps upTo values are not strictly increasing"])
        rules.ageSteps = [AgeFactorStep(upTo: 20, factor: 1.0), AgeFactorStep(upTo: 23, factor: 0.95)]
        q.learnabilityRules = Parameter(rules, .derived, source: "test")
        pace.ageSteps = [AgeFactorStep(upTo: 21, factor: 1.0), AgeFactorStep(upTo: 22, factor: 1.3)]
        q.retrainingPace = Parameter(pace, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func headStartStepsOutOfOrderAreReported() {
        var q = EngineParameters.fm27
        var pace = q.retrainingPace.value
        pace.headStartSteps = [FamiliarityStep(minimum: 10, factor: 0.7), FamiliarityStep(minimum: 13, factor: 0.5)]
        q.retrainingPace = Parameter(pace, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["retrainingPace headStartSteps minimum values are not strictly decreasing"])
        pace.headStartSteps = [FamiliarityStep(minimum: 13, factor: 0.5)]
        q.retrainingPace = Parameter(pace, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func aNegativeLearnabilityWeightIsReported() {
        var q = EngineParameters.fm27
        var rules = q.learnabilityRules.value
        rules.ageWeight = -0.25
        q.learnabilityRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["learnabilityRules ageWeight is -0.25, not a finite number of 0 or more"])
        rules.ageWeight = 0
        q.learnabilityRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func noRetrainingPlacesPerPositionIsReported() {
        var q = EngineParameters.fm27
        q.retrainingPerPosition = Parameter(0, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["retrainingPerPosition is 0, not 1 or more"])
        q.retrainingPerPosition = Parameter(1, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func aCoverShareThatIsNotANumberIsReported() {
        var q = EngineParameters.fm27
        q.depthCoverShare = Parameter(.nan, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["depthCoverShare is nan, not a finite number"])
        // Nothing or everything as the line is the owner's to choose.
        q.depthCoverShare = Parameter(0, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func retrainingLinesThatAreNotNumbersAreReported() {
        var q = EngineParameters.fm27
        q.retrainingMinimumShare = Parameter(.nan, .derived, source: "test")
        q.retrainingMinimumLearnability = Parameter(.infinity, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["retrainingMinimumShare is nan, not a finite number",
                                                 "retrainingMinimumLearnability is inf, not a finite number"])
        q.retrainingMinimumShare = Parameter(1.5, .derived, source: "test")
        q.retrainingMinimumLearnability = Parameter(0, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func learnabilityDivisorsMustBeAboveZero() {
        var q = EngineParameters.fm27
        var rules = q.learnabilityRules.value
        rules.roomToGrowSpan = 0
        rules.attributeMaximum = -20
        q.learnabilityRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["learnabilityRules roomToGrowSpan is 0.0, not a finite number above 0",
                                                 "learnabilityRules attributeMaximum is -20.0, not a finite number above 0"])
        rules.roomToGrowSpan = 1
        rules.attributeMaximum = 20
        q.learnabilityRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func restParameterProblemsAreReported() {
        var q = EngineParameters.fm27
        q.restWatchShare = Parameter(1.2, .derived, source: "test")
        q.holidayJadednessRecoveryPerDay = Parameter(0, .derived, source: "test")
        var afterMatch = q.trainingRecovery.value
        afterMatch.jadednessAfterMatch = -1
        q.trainingRecovery = Parameter(afterMatch, .derived, source: "test")
        let found = FitnessModel.problems(in: q)
        #expect(found.contains("restWatchShare is 1.2, not between 0 and 1"))
        #expect(found.contains("holidayJadednessRecoveryPerDay is 0.0, not a finite number above 0"))
        #expect(found.contains("trainingRecovery's jadedness after a match is -1.0, not a finite number above 0"))
        var r = EngineParameters.fm27
        r.restWatchShare = Parameter(-0.1, .derived, source: "test")
        #expect(FitnessModel.problems(in: r) == ["restWatchShare is -0.1, not between 0 and 1"])
        // The ends of the range are allowed.
        r.restWatchShare = Parameter(1, .derived, source: "test")
        #expect(FitnessModel.problems(in: r).isEmpty)
    }

    @Test func theRemovalParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        let expected: [(String, Evidence, String)] = [
            ("removalRules", .carriedOverFM26, "ui/api/api_player_removal.py"),
            ("removalWageRules", .derived, "median"),
            ("mutualTerminationShare", .carriedOverFM26, "docs/Research/player-management-and-sales.md"),
            ("contractMonthsAllowance", .fm27Observation, "five release quotes in FM27 on 14 November 2026"),
            ("removalLevels", .carriedOverFM26, "ui/api/api_player_removal.py"),
        ]
        // Thin cover earns no points: what it protected is kept on the advice as where he is needed.
        #expect(listed["removalThinCoverPoints"] == nil)
        for (name, evidence, cited) in expected {
            #expect(listed[name]?.evidence == evidence, "\(name)")
            #expect(listed[name]?.source.contains(cited) == true, "\(name) does not cite \(cited)")
        }
        let p = EngineParameters.fm27
        let r = p.removalRules.value
        #expect(r.notFullTimePoints == 50)
        #expect([r.firstElevenPoints, r.secondElevenPoints, r.neitherElevenPoints] == [-40, -20, 15])
        #expect(r.weakestShare == 0.30 && r.weakestPoints == 30)
        #expect(r.farBelowAverageShare == 0.85 && r.farBelowAveragePoints == 25 && r.belowAveragePoints == 10)
        #expect(r.contractEndingSoonUpTo == 6 && r.contractEndingSoonPoints == 25)
        #expect(r.contractEndingUpTo == 12 && r.contractEndingPoints == 15)
        #expect(r.consistencyLowBelow == 8 && r.importantMatchesBelow == 8)
        #expect(r.injuryPronenessAbove == 14 && r.injuryPronenessPoints == 25)
        #expect(r.professionalismLowBelow == 8 && r.professionalismLowPoints == 25)
        #expect(r.professionalismFairUpTo == 9 && r.professionalismFairPoints == 15)
        #expect(r.ambitionBelow == 6 && r.ambitionPoints == 25)
        #expect(r.controversyAbove == 16 && r.controversyPoints == 25)
        #expect(r.temperamentBelow == 8 && r.temperamentPoints == 15)
        #expect(r.falseProspectUpToAge == 20 && r.falseProspectTargetAge == 24 && r.falseProspectRateAbove == 15)
        #expect(r.falseProspectProfessionalismBelow == 14)
        #expect(r.stallingFromAge == 24 && r.stallingUpToAge == 24 && r.stallingRoomBelow == 0.10 && r.stallingPoints == 20)
        #expect(r.mentorFromAge == 30 && r.mentorProfessionalismFrom == 16 && r.mentorDeterminationFrom == 15)
        #expect(r.mentorPoints == -40 && r.lesserMentorPoints == -20)
        #expect(r.noGrowthFromAge == 30 && r.noGrowthRoomBelow == 0.05 && r.noGrowthPoints == 10)
        #expect(r.oldFromAge == 32 && r.oldPoints == 5)
        #expect(r.terminateWithinMonths == 12)
        let l = r.loanReview
        #expect(l.weakestPoints == 30)
        #expect([l.firstElevenPoints, l.secondElevenPoints, l.neitherElevenPoints] == [-30, -15, 20])
        #expect(l.farBelowAveragePoints == 25 && l.belowAveragePoints == 10)
        #expect(l.injuryPronenessPoints == 25)
        #expect(l.endEarlyFrom == 50 && l.doNotExtendFrom == 25)
        let w = p.removalWageRules.value
        #expect(w.highMultiple == 1.5 && w.highPoints == 35 && w.abovePoints == 20)
        #expect(p.mutualTerminationShare.value == 0.55)
        #expect(p.contractMonthsAllowance.value == 0.5)
        let levels = p.removalLevels.value
        #expect(levels.critical == 80 && levels.high == 50 && levels.medium == 30)
    }

    @Test func removalParameterProblemsAreReported() {
        var q = EngineParameters.fm27
        var rules = q.removalRules.value
        rules.weakestShare = -0.1
        rules.falseProspectUpToAge = 24
        q.removalRules = Parameter(rules, .derived, source: "test")
        q.mutualTerminationShare = Parameter(.nan, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == [
            "removalRules weakestShare is -0.1, not between 0 and 1",
            "removalRules falseProspectUpToAge (24) is not below falseProspectTargetAge (24)",
            "mutualTerminationShare is nan, not between 0 and 1",
        ])
        // The ends of the ranges are allowed, and a false prospect's age may be one below the target age.
        rules.weakestShare = 1
        rules.falseProspectUpToAge = 23
        q.removalRules = Parameter(rules, .derived, source: "test")
        q.mutualTerminationShare = Parameter(0, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
        q.mutualTerminationShare = Parameter(1.1, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["mutualTerminationShare is 1.1, not between 0 and 1"])
        q.mutualTerminationShare = Parameter(0.55, .derived, source: "test")
        q.contractMonthsAllowance = Parameter(1, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
        q.contractMonthsAllowance = Parameter(1.5, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["contractMonthsAllowance is 1.5, not between 0 and 1"])
        q.contractMonthsAllowance = Parameter(.nan, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["contractMonthsAllowance is nan, not between 0 and 1"])
    }

    @Test func removalLevelsOutOfOrderAreReported() {
        var q = EngineParameters.fm27
        q.removalLevels = Parameter(RemovalLevels(critical: 40, high: 50, medium: 60), .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["removalLevels critical (40) is below high (50)",
                                                 "removalLevels high (50) is below medium (60)"])
        // Equal levels are allowed.
        q.removalLevels = Parameter(RemovalLevels(critical: 50, high: 50, medium: 50), .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func aWageMultipleBelowTheMedianOrNotFiniteIsReported() {
        var q = EngineParameters.fm27
        q.removalWageRules = Parameter(RemovalWageRules(highMultiple: 0.9, highPoints: 35, abovePoints: 20), .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["removalWageRules highMultiple is 0.9, not a finite number of 1 or more"])
        q.removalWageRules = Parameter(RemovalWageRules(highMultiple: .infinity, highPoints: 35, abovePoints: 20), .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["removalWageRules highMultiple is inf, not a finite number of 1 or more"])
        // A multiple of exactly 1, the median itself, is allowed.
        q.removalWageRules = Parameter(RemovalWageRules(highMultiple: 1, highPoints: 35, abovePoints: 20), .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func importanceRuleProblemsAreReported() {
        var q = EngineParameters.fm27
        var r = q.importanceRules.value
        r.cupBase = .infinity
        r.weakerFactor = -0.8
        r.crowdedFactor = 0
        r.biggerMatchSteps = [BiggerMatchStep(withinDays: 0, factor: 0.6), BiggerMatchStep(withinDays: 3, factor: .nan)]
        r.highFrom = .nan
        r.sharpnessBelow = .infinity
        r.restedAfterDays = 0
        r.sharpnessMinDaysToNext = 0
        q.importanceRules = Parameter(r, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == [
            "importanceRules cupBase is inf, not a finite number",
            "importanceRules weakerFactor is -0.8, not a finite number above 0",
            "importanceRules crowdedFactor is 0.0, not a finite number above 0",
            "importanceRules biggerMatchSteps withinDays is 0, not 1 or more",
            "importanceRules biggerMatchSteps factor within 3 days is nan, not a finite number above 0",
            "importanceRules highFrom is nan, not a finite number",
            "importanceRules sharpnessBelow is inf, not a finite number",
            "importanceRules restedAfterDays is 0, not 1 or more",
            "importanceRules sharpnessMinDaysToNext is 0, not 1 or more",
        ])
        // At the edges: a base of 0 or less, a factor just above 0, counts and windows of 1.
        var edges = EngineParameters.fm27.importanceRules.value
        edges.friendlyBase = -10
        edges.muchWeakerFactor = 0.01
        edges.biggerMatchSteps = [BiggerMatchStep(withinDays: 1, factor: 0.01)]
        edges.crowdedWindowDays = 1
        edges.restedAfterDays = 1
        edges.sharpnessMinDaysToNext = 1
        q.importanceRules = Parameter(edges, .derived, source: "test")
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func theImportanceRulesAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        #expect(listed["importanceRules"]?.evidence == .carriedOverFM26)
        #expect(listed["importanceRules"]?.source.contains("scoring_parameters.py") == true)
        #expect(listed["importanceRules"]?.source.contains("docs/Research/player-rotation-guide.md") == true)
        let r = EngineParameters.fm27.importanceRules.value
        #expect([r.leagueBase, r.cupBase, r.minorCupBase, r.friendlyBase, r.unsetBase] == [80, 60, 30, 10, 50])
        #expect([r.leagueTitleRaceBase, r.leagueMidTableBase, r.leagueNothingToPlayForBase] == [100, 60, 20])
        #expect([r.muchStrongerFactor, r.strongerFactor, r.similarFactor, r.weakerFactor, r.muchWeakerFactor, r.unsetOpponentFactor]
                == [1.2, 1.1, 1.0, 0.8, 0.6, 1.0])
        #expect(r.biggerMatchFrom == 80)
        #expect(r.biggerMatchSteps == [BiggerMatchStep(withinDays: 2, factor: 0.6), BiggerMatchStep(withinDays: 3, factor: 0.7),
                                       BiggerMatchStep(withinDays: 4, factor: 0.9)])
        #expect(r.crowdedWindowDays == 7 && r.crowdedMatches == 2 && r.crowdedFactor == 0.8)
        #expect(r.restedAfterDays == 7 && r.restedFactor == 1.1)
        #expect(r.highFrom == 85 && r.mediumFrom == 50)
        #expect(r.sharpnessBelowScore == 50 && r.sharpnessMinDaysToNext == 4)
        #expect(r.sharpnessMinPlayers == 3 && r.sharpnessBelow == 0.70)
    }

    /// FM27 Match Lab, Study 49 (14 December 2026) replayed the studies behind these on FM27 27.2 and found each holds;
    /// injuries are about a fifth more frequent with the same shape by condition.
    @Test func theRecheckOn272IsInTheSourcesOfWhatItRechecked() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        for name in ["conditionCost", "sharpnessCost", "kickOffSharpness", "conditionFloor", "injuryProneFloor",
                     "jadedThreshold", "matchConditionCost", "staminaCostPerPoint", "positionConditionLoad"] {
            #expect(listed[name]?.source.contains("Study 49") == true, "\(name)")
            #expect(listed[name]?.evidence == .fm27Measured || name == "jadedThreshold" || name == "injuryProneFloor", "\(name)")
        }
        let floor = listed["conditionFloor"]?.source ?? ""
        #expect(floor.contains("on 27.2") && floor.contains("11.0 at 95 to 100%") && floor.contains("30.0 at 65 to 69%"))
        // A parameter the recheck did not reach does not claim it.
        #expect(listed["conditionCostUntested"]?.source.contains("Study 49") == false)
    }

    @Test func theGrowthParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        let expected: [(String, Evidence, String)] = [
            ("developingUpToAge", .carriedOverFM26, "player-rotation-guide.md"),
            ("growthPerSeason", .fm27Measured, "docs/Research/fm27-development-in-the-save.md"),
            ("growthProfessionalismRates", .carriedOverFM26, "skill-potential-factors.md")]
        for (name, evidence, quoted) in expected {
            #expect(listed[name]?.evidence == evidence, "\(name)")
            #expect(listed[name]?.source.contains(quoted) == true, "\(name) source")
        }
        // Ambition and Determination no longer move the growth: the save showed neither (the same document).
        for gone in ["growthAmbitionAtOne", "growthDeterminationAtOne", "growthPersonalityFullFrom"] {
            #expect(listed[gone] == nil, "\(gone)")
        }
        let q = EngineParameters.fm27
        #expect(listed["growthProfessionalismRates"]?.source.contains("fm27-development-in-the-save.md") == true)
        #expect(q.developingUpToAge.value == 23)
        #expect(q.growthPerSeason.value == [GrowthStep(upToAge: 17, share: 0.55), GrowthStep(upToAge: 23, share: 0.46),
                                            GrowthStep(upToAge: 26, share: 0.20)])
        #expect(q.growthProfessionalismRates.value == [1: 2.4, 10: 8.2, 20: 17])
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func growthParameterProblemsAreReported() {
        func problems(_ change: (inout EngineParameters) -> Void) -> [String] {
            var q = EngineParameters.fm27
            change(&q)
            return FitnessModel.problems(in: q)
        }
        #expect(problems { $0.growthPerSeason = Parameter([], .derived, source: "test") } == ["growthPerSeason is empty"])
        #expect(problems {
            $0.growthPerSeason = Parameter([GrowthStep(upToAge: 20, share: 0.4), GrowthStep(upToAge: 20, share: 0.2)], .derived, source: "test")
        } == ["growthPerSeason upToAge values are not strictly increasing"])
        // A share is a part of his room: none to all of it.
        #expect(problems {
            $0.growthPerSeason = Parameter([GrowthStep(upToAge: 20, share: -0.1)], .derived, source: "test")
        } == ["growthPerSeason at up to age 20 is -0.1, not between 0 and 1"])
        #expect(problems {
            $0.growthPerSeason = Parameter([GrowthStep(upToAge: 20, share: 1.1)], .derived, source: "test")
        } == ["growthPerSeason at up to age 20 is 1.1, not between 0 and 1"])
        #expect(problems {
            $0.growthPerSeason = Parameter([GrowthStep(upToAge: 20, share: .nan)], .derived, source: "test")
        }.count == 1)
        #expect(problems {
            $0.growthPerSeason = Parameter([GrowthStep(upToAge: 20, share: 0), GrowthStep(upToAge: 26, share: 1)], .derived, source: "test")
        }.isEmpty)
        #expect(problems { $0.growthProfessionalismRates = Parameter([1: 2.4, 20: 17], .derived, source: "test") }
            == ["growthProfessionalismRates has anchors at 1 and 20, not at exactly 1, 10 and 20"])
        #expect(problems { $0.growthProfessionalismRates = Parameter([1: 2.4, 10: 0, 20: 17], .derived, source: "test") }
            == ["growthProfessionalismRates has a rate that is not a finite number above 0"])
        #expect(problems { $0.growthProfessionalismRates = Parameter([1: 9, 10: 8.2, 20: 17], .derived, source: "test") }
            == ["growthProfessionalismRates does not rise from Professionalism 1 to 10 to 20"])
        #expect(problems { $0.growthProfessionalismRates = Parameter([1: 2.4, 5: 4, 10: 8.2, 20: 17], .derived, source: "test") }
            == ["growthProfessionalismRates has anchors at 1, 5, 10 and 20, not at exactly 1, 10 and 20"])
        #expect(problems { $0.growthProfessionalismRates = Parameter([1: 2.4, 20: 17], .derived, source: "test") }
            == ["growthProfessionalismRates has anchors at 1 and 20, not at exactly 1, 10 and 20"])
        #expect(problems { $0.developingUpToAge = Parameter(0, .derived, source: "test") }
            == ["developingUpToAge is 0, not 1 or more"])
        // The edges that are allowed.
        #expect(problems { $0.developingUpToAge = Parameter(1, .derived, source: "test") }.isEmpty)
    }

    @Test func theOutlookParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        let expected: [(String, Evidence, String)] = [
            ("onCourseBeforeAge", .carriedOverFM26, "player-retention-strategy.md"),
            ("markedlyLowerShare", .carriedOverFM26, "cover can be about 20% worse than the first choice"),
            ("markedlyLowerShareYoungest", .derived, "7.1"),
            ("youngestUpToAge", .derived, "7.1")]
        for (name, evidence, quoted) in expected {
            #expect(listed[name]?.evidence == evidence, "\(name)")
            #expect(listed[name]?.source.contains(quoted) == true, "\(name) source")
        }
        let q = EngineParameters.fm27
        #expect(q.onCourseBeforeAge.value == 24)
        #expect(q.markedlyLowerShare.value == 0.80)
        #expect(q.markedlyLowerShareYoungest.value == 0.70)
        #expect(q.youngestUpToAge.value == 16)
        #expect(FitnessModel.problems(in: q).isEmpty)
    }

    @Test func outlookParameterProblemsAreReported() {
        func problems(_ change: (inout EngineParameters) -> Void) -> [String] {
            var q = EngineParameters.fm27
            change(&q)
            return FitnessModel.problems(in: q)
        }
        #expect(problems { $0.markedlyLowerShare = Parameter(1.1, .derived, source: "test") }
            == ["markedlyLowerShare is 1.1, not between 0 and 1"])
        #expect(problems {
            $0.markedlyLowerShare = Parameter(-0.1, .derived, source: "test")
            $0.markedlyLowerShareYoungest = Parameter(-0.2, .derived, source: "test")
        } == ["markedlyLowerShare is -0.1, not between 0 and 1", "markedlyLowerShareYoungest is -0.2, not between 0 and 1"])
        #expect(problems { $0.markedlyLowerShareYoungest = Parameter(.nan, .derived, source: "test") }
            == ["markedlyLowerShareYoungest is nan, not between 0 and 1"])
        #expect(problems { $0.markedlyLowerShareYoungest = Parameter(0.85, .derived, source: "test") }
            == ["markedlyLowerShareYoungest (0.85) is above markedlyLowerShare (0.8)"])
        #expect(problems { $0.onCourseBeforeAge = Parameter(0, .derived, source: "test") }
            == ["onCourseBeforeAge is 0, not 1 or more"])
        #expect(problems { $0.youngestUpToAge = Parameter(0, .derived, source: "test") }
            == ["youngestUpToAge is 0, not 1 or more"])
        // The edges that are allowed.
        #expect(problems {
            $0.markedlyLowerShare = Parameter(1, .derived, source: "test")
            $0.markedlyLowerShareYoungest = Parameter(1, .derived, source: "test")
            $0.onCourseBeforeAge = Parameter(1, .derived, source: "test")
            $0.youngestUpToAge = Parameter(1, .derived, source: "test")
        }.isEmpty)
        #expect(problems {
            $0.markedlyLowerShare = Parameter(0, .derived, source: "test")
            $0.markedlyLowerShareYoungest = Parameter(0, .derived, source: "test")
        }.isEmpty)
    }

    @Test func theMatchesHereParametersAreListedAndTheirProblemsReported() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        for name in ["matchesHereShare", "matchesHereWindowDays", "matchesHereMinimumConfirmed"] {
            #expect(listed[name]?.evidence == .derived, "\(name)")
            #expect(listed[name]?.source.isEmpty == false, "\(name) source")
        }
        #expect(listed["matchesHereShare"]?.source.contains("docs/Research/fm27-development-matches-vs-training.md") == true)
        #expect(listed["matchesHereShare"]?.source.contains("46 league matches") == true)
        let q = EngineParameters.fm27
        #expect(q.matchesHereShare.value == 1.0 / 3 && q.matchesHereWindowDays.value == 60
            && q.matchesHereMinimumConfirmed.value == 6)
        func problems(_ change: (inout EngineParameters) -> Void) -> [String] {
            var q = EngineParameters.fm27
            change(&q)
            return FitnessModel.problems(in: q)
        }
        #expect(problems { $0.matchesHereShare = Parameter(1.2, .derived, source: "test") }
            == ["matchesHereShare is 1.2, not between 0 and 1"])
        #expect(problems { $0.matchesHereShare = Parameter(-0.1, .derived, source: "test") }
            == ["matchesHereShare is -0.1, not between 0 and 1"])
        #expect(problems { $0.matchesHereWindowDays = Parameter(0, .derived, source: "test") }
            == ["matchesHereWindowDays is 0, not 1 or more"])
        #expect(problems { $0.matchesHereMinimumConfirmed = Parameter(0, .derived, source: "test") }
            == ["matchesHereMinimumConfirmed is 0, not 1 or more"])
        #expect(problems {
            $0.matchesHereShare = Parameter(0, .derived, source: "test")
            $0.matchesHereWindowDays = Parameter(1, .derived, source: "test")
            $0.matchesHereMinimumConfirmed = Parameter(1, .derived, source: "test")
        }.isEmpty)
    }

    @Test func theLoanRulesTakeTheOldAgesPlace() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        #expect(listed["loanForMatchesFromAge"] == nil)
        #expect(listed["loanOutRules"]?.evidence == .derived)
        #expect(listed["loanOutRules"]?.source.contains("2026-12-04-fm27-loans-tab-design.md") == true)
        #expect(EngineParameters.fm27.loanOutRules.value.startsAMonth.evidence == .fm27Measured)
        #expect(listed["loanForMatchesMonthsAbove"]?.evidence == .derived)
        #expect(EngineParameters.fm27.loanForMatchesMonthsAbove.value == 12)
        #expect(MemoryLayout<EngineParameters>.size <= 1024)
        func problems(_ change: (inout LoanOutRules) -> Void) -> [String] {
            var q = EngineParameters.fm27
            var rules = q.loanOutRules.value
            change(&rules)
            q.loanOutRules = Parameter(rules, .derived, source: "test")
            return FitnessModel.problems(in: q)
        }
        #expect(problems { _ in }.isEmpty)
        #expect(problems { $0.startsAMonth = Parameter(0, .derived, source: "test") }
            == ["loanOutRules startsAMonth is 0.0, not a finite number above 0"])
        #expect(problems { $0.regularStarterShare = Parameter(0, .derived, source: "test") }
            == ["loanOutRules' regular starter share is 0.0, not over 0 and at most 1"])
        #expect(problems { $0.regularStarterShare = Parameter(1.1, .derived, source: "test") }
            == ["loanOutRules' regular starter share is 1.1, not over 0 and at most 1"])
        #expect(problems { $0.seasonMonths = Parameter(0, .derived, source: "test") }
            == ["loanOutRules' season months is 0, not 1 to 12"])
        var q = EngineParameters.fm27
        q.loanForMatchesMonthsAbove = Parameter(-1, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["loanForMatchesMonthsAbove is -1, not 0 or more"])
    }

    @Test func theWordsThresholdsAreListedAndTheirProblemsReported() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        #expect(listed["professionalismHoldsBackBelow"]?.evidence == .derived)
        #expect(listed["professionalismHoldsBackBelow"]?.source.contains("middle anchor") == true)
        #expect(listed["firstChoiceAgeNamedFrom"]?.evidence == .derived)
        #expect(listed["firstChoiceAgeNamedFrom"]?.source.contains("decline is not measured") == true)
        #expect(EngineParameters.fm27.professionalismHoldsBackBelow.value == 10)
        #expect(EngineParameters.fm27.firstChoiceAgeNamedFrom.value == 30)
        func problems(_ change: (inout EngineParameters) -> Void) -> [String] {
            var q = EngineParameters.fm27
            change(&q)
            return FitnessModel.problems(in: q)
        }
        #expect(problems { $0.professionalismHoldsBackBelow = Parameter(0, .derived, source: "test") }
            == ["professionalismHoldsBackBelow is 0, not between 1 and 21"])
        #expect(problems { $0.professionalismHoldsBackBelow = Parameter(22, .derived, source: "test") }
            == ["professionalismHoldsBackBelow is 22, not between 1 and 21"])
        #expect(problems { $0.firstChoiceAgeNamedFrom = Parameter(0, .derived, source: "test") }
            == ["firstChoiceAgeNamedFrom is 0, not 1 or more"])
        #expect(problems {
            $0.professionalismHoldsBackBelow = Parameter(1, .derived, source: "test")
            $0.firstChoiceAgeNamedFrom = Parameter(1, .derived, source: "test")
        }.isEmpty)
        #expect(problems { $0.professionalismHoldsBackBelow = Parameter(21, .derived, source: "test") }.isEmpty)
    }

    @Test func theScoutingWeakShareIsListedAndItsProblemsReported() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        #expect(listed["scoutingWeakShare"]?.evidence == .derived)
        #expect(EngineParameters.fm27.scoutingWeakShare.value == 0.95)
        func problems(_ value: Double) -> [String] {
            var q = EngineParameters.fm27
            q.scoutingWeakShare = Parameter(value, .derived, source: "test")
            return FitnessModel.problems(in: q)
        }
        #expect(problems(0) == ["scoutingWeakShare is 0.0, not between 0 and 1"])
        #expect(problems(1) == ["scoutingWeakShare is 1.0, not between 0 and 1"])
        #expect(problems(.nan) == ["scoutingWeakShare is nan, not between 0 and 1"])
        #expect(problems(0.95).isEmpty)
    }

    @Test func theRatingOffsetIsListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        #expect(listed["ratingAbilityOffset"]?.evidence == .derived)
        let source = listed["ratingAbilityOffset"]?.source ?? ""
        // Fitted again on 3 December 2026 with the role score's share at 0.05 and the lab's cells; the former fit is kept
        // in the source beside it.
        for quoted in ["least squares", "61.0", "0.686", "88.8", "0.72", "22 outfield players", "injured players kept in",
                       "goalkeeper familiarity under", "3 December 2026", "57.0", "0.798"] {
            #expect(source.contains(quoted), "\(quoted)")
        }
        #expect(EngineParameters.fm27.ratingAbilityOffset.value == 90)
    }

    @Test func ratingOffsetProblemsAreReported() {
        func problems(_ value: Double) -> [String] {
            var q = EngineParameters.fm27
            q.ratingAbilityOffset = Parameter(value, .derived, source: "test")
            return FitnessModel.problems(in: q)
        }
        #expect(problems(-1) == ["ratingAbilityOffset is -1.0, not a finite number of 0 or more"])
        #expect(problems(.infinity) == ["ratingAbilityOffset is inf, not a finite number of 0 or more"])
        #expect(problems(.nan).count == 1)
        #expect(problems(0).isEmpty)
    }

    @Test func theJadednessParametersAreListedWithEvidenceAndSource() {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        #expect(listed["jadednessTrendRules"]?.evidence == .derived)
        #expect(EngineParameters.fm27.jadednessTrendRules.value
                == JadednessTrendRules(windowDays: 42, longestGapDays: 14, fewestOwnIntervals: 3, fewestSharedIntervals: 5,
                                       fewestSharedDays: 3, onCourseDays: 42, steadyPerWeek: 5, keptDays: 120,
                                       passDateWithinDays: 120))
        #expect(listed["conditionRecoveryByJadedness"]?.evidence == .derived)
        #expect(listed["conditionRecoveryByJadedness"]?.source.contains("Fishi") == true)
        #expect(EngineParameters.fm27.conditionRecoveryByJadedness.value.map { [$0.x, $0.factor] }
                == [[-500, 1], [0, 1], [500, 0.832], [1_000, 0.574]])
        #expect(listed["jadednessCeiling"]?.evidence == .fm27Observation)
        #expect(EngineParameters.fm27.jadednessCeiling.value == 1_000)
    }
}

@Suite struct DeclineRulesParameterTests {
    @Test func theDeclineRulesAreDerivedAndTheSetStaysSmall() {
        let entry = EngineParameters.fm27.all.first { $0.name == "declineRules" }
        #expect(entry?.evidence == .derived)
        #expect(entry?.source.isEmpty == false)
        #expect(MemoryLayout<EngineParameters>.size <= 1024)
    }

    @Test func theSaveStudysFiguresAreMeasuredWithTheirSource() throws {
        let listed = Dictionary(uniqueKeysWithValues: EngineParameters.fm27.all.map { ($0.name, $0) })
        for name in ["trainingRecovery", "conditionRecoveryPerDay", "jadednessPerMatch", "assumedMinutes", "sharpnessGainTaper",
                     "sharpnessDecayHigh"] {
            let entry = try #require(listed[name], "\(name)")
            #expect(entry.evidence == .fm27Measured, "\(name)")
            #expect(entry.source.contains("the owner's save") && entry.source.contains("fm27-training-and-recovery-in-the-save.md"),
                    "\(name)")
        }
        // Replaced by the table and its figures.
        #expect(listed["jadednessRecoveryPerDay"] == nil && listed["trainingIntensityRecovery"] == nil)
        // Unchanged, with what the save and Study 44 said.
        #expect(listed["staminaCostPerPoint"]?.source.contains("The owner's save found no Stamina effect") == true)
        #expect(listed["positionConditionLoad"]?.source.contains("goalkeepers lost 10.0") == true)
        #expect(listed["holidayJadednessRecoveryPerDay"]?.source.contains("Unconfirmed") == true)
        #expect(listed["familiarityCost"]?.source.contains("Study 44") == true)
        let profile = try RatingProfile.standard()
        #expect(profile.evidence.first { $0.name == "labEmphasis" }?.source.contains("Study 44") == true)
        let values = EngineParameters.fm27
        #expect(values.jadednessPerMatch.value == 80 && values.assumedMinutes.value == 96)
        #expect(values.sharpnessDecayHigh.value == SharpnessDecayStep(from: 0.90, perDay: 0.003))
    }

    /// FM27 Match Lab, Analysis A2 (17 December 2026): injured starters by position on 27.2, for Rest's sentence.
    @Test func injuryRiskByPositionIsStudyA2s() {
        let p = EngineParameters.fm27
        let r = p.positionInjuryRisk.value
        #expect(r[.striker] == 1.9 && r[.attackingMidLeft] == 1.85 && r[.attackingMidRight] == 1.85)
        #expect(r[.attackingMidCentral] == 1.65 && r[.midfielderCentral] == 1.2)
        #expect(r[.midfielderLeft] == 1.1 && r[.midfielderRight] == 1.1 && r[.defensiveMidfielder] == 0.4)
        #expect(r[.defenderLeft] == 0.5 && r[.defenderRight] == 0.5 && r[.defenderCentral] == 0.1 && r[.goalkeeper] == 0.5)
        #expect(r[.wingBackLeft] == 0.5 && r[.wingBackRight] == 0.5)
        #expect(Set(r.keys) == Set(Position.allCases))
        #expect(p.positionInjuryRisk.evidence == .fm27Measured)
        #expect(p.positionInjuryRisk.source.contains("Analysis A2") && p.positionInjuryRisk.source.contains("wing backs")
                && p.positionInjuryRisk.source.contains("untested"))
        #expect(p.fitInjuryRate.value == 0.0071 && p.fitInjuryRate.evidence == .fm27Measured)
        #expect(p.injuryByCondition.value == [CurvePoint(x: 0.62, factor: 5.7), CurvePoint(x: 0.67, factor: 2.74),
                                              CurvePoint(x: 0.72, factor: 1.37), CurvePoint(x: 0.77, factor: 1.12),
                                              CurvePoint(x: 0.87, factor: 0.96), CurvePoint(x: 0.975, factor: 1.0)])
        #expect(p.injuryByCondition.evidence == .fm27Measured && p.injuryByCondition.source.contains("Study 49"))
        #expect(p.injuryRiskNoteFrom.value == 1.5 && p.injuryRiskNoteFrom.evidence == .derived)
        #expect(p.injuryRiskNoteFrom.source.contains("17 December 2026"))
    }

    /// The Lab's Analyses A1 and A2 (17 December 2026) back the values the owner kept; the sources say so.
    @Test func thePhaseWeightsAndTheFloorCiteTheNightOf16December() {
        let p = EngineParameters.fm27
        for w in [p.defensivePhaseWeightIP, p.otherPhaseWeightIP] {
            #expect(w.evidence == .carriedOverFM26)
            #expect(w.source.hasPrefix("rating_calculator.py (branch customizable-tactics)"))
            #expect(w.source.contains("Analysis A1") && w.source.contains("0.57 and 0.32"))
        }
        #expect(p.defensivePhaseWeightIP.value == 0.5 && p.otherPhaseWeightIP.value == 0.7)
        #expect(p.conditionFloor.value == 0.70)
        #expect(p.conditionFloor.source.contains("Analysis A2") && p.conditionFloor.source.contains("7.1 in 1,000"))
    }
}
