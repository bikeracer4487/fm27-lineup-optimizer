import Testing
@testable import LineupEngine

/// The squad plan's future squad and its forecast of a player's ability and rating
/// (`docs/superpowers/specs/2026-12-20-fm27-squad-plan-design.md`, "The future squad" and "The forecast").
@Suite struct SquadPlanForecastTests {
    let parameters = EngineParameters.fm27WithoutCeiling
    let club = "Oxford City"

    private func player(_ name: String = "Kid", age: Int = 25, ability: Int = 100, potential: Int = 100,
                        club: String? = "Oxford City", loanedTo: String? = nil,
                        attributes: [Attribute: Int] = [:]) -> Player {
        Player.fixture(name: name, age: age, attributes: attributes, currentAbility: ability, potentialAbility: potential,
                       club: club, loanedTo: loanedTo)
    }

    private func then(_ player: Player, _ seasons: Int, growth: GrowthContext = .unknown) throws -> Double {
        try SquadPlan.abilityThen(player, seasons: seasons, growth: growth, parameters: parameters)
    }

    // MARK: - Who is going

    @Test func eachReasonToGoLeavesAPlayerOut() {
        let borrowed = player("Borrowed", club: "Wallingford", loanedTo: "Oxford City")
        let forSale = player("For Sale"), advised = player("Advised"), expiring = player("Expiring")
        let going = SquadPlan.going(players: [borrowed, forSale, advised, expiring], ownClub: club,
                                    marks: [forSale.id: .toSell], advisedToLeave: [advised.id],
                                    notBeingRenewed: [expiring.id])
        #expect(Dictionary(uniqueKeysWithValues: going.map { ($0.name, $0.reason) })
                == ["Borrowed": .onLoanHere, "For Sale": .markedToSell, "Advised": .advisedToLeave,
                    "Expiring": .notBeingRenewed])
    }

    @Test func aMarkToLoanOutAloneIsNotGoingAndNorIsAPlayerOutOnLoan() {
        let marked = player("Marked"), away = player("Away", loanedTo: "Wallingford"), plain = player("Plain")
        let going = SquadPlan.going(players: [marked, away, plain], ownClub: club, marks: [marked.id: .toLoanOut],
                                    advisedToLeave: [], notBeingRenewed: [])
        #expect(going.isEmpty)
    }

    @Test func aMarkToLoanOutDoesNotHideAnotherReasonToGo() {
        let advised = player("Advised"), expiring = player("Expiring")
        let going = SquadPlan.going(players: [advised, expiring], ownClub: club,
                                    marks: [advised.id: .toLoanOut, expiring.id: .toLoanOut],
                                    advisedToLeave: [advised.id], notBeingRenewed: [expiring.id])
        #expect(going.map(\.reason) == [.advisedToLeave, .notBeingRenewed])
    }

    // MARK: - His ability then

    @Test func aYoungPlayerGrowsAsHisReachEstimateSaysSeasonBySeason() throws {
        let kid = player(age: 19, ability: 100, potential: 160)
        let reach = try Reach.estimate(for: kid, parameters: parameters)
        #expect(reach.bySeason.count > 2)
        #expect(try then(kid, 1) == reach.bySeason[1])
        #expect(try then(kid, 2) == reach.bySeason[2])
        #expect(try then(kid, 2) > then(kid, 1))
    }

    @Test func aStalledPlayerKeepsHisAbility() throws {
        let kid = player(age: 19, ability: 100, potential: 160)
        let stall = GrowthStall(capShare: 0.7, isAtCap: true, since: Day(year: 2030, month: 7, day: 1)!)
        let growth = GrowthContext(trainingFacilities: nil, trends: [kid.id: .stalled(stall)])
        #expect(try then(kid, 2, growth: growth) == 100)
        #expect(try then(kid, 2) > 100)
    }

    /// Review focus 2: an estimate shorter than the horizon holds its last season.
    @Test func aPlayerOfTwentySixHoldsHisLastSeasonAtTwoSeasons() throws {
        let player = player(age: 26, ability: 100, potential: 160)
        let reach = try Reach.estimate(for: player, parameters: parameters)
        #expect(reach.bySeason.count == 2)
        #expect(try then(player, 1) == reach.bySeason[1])
        #expect(try then(player, 2) == reach.bySeason[1])
    }

    @Test func aPlayerBetweenGrowthAndDeclineKeepsHisAbility() throws {
        let player = player(age: 28, ability: 120, potential: 160)
        #expect(try then(player, 1) == 120)
        #expect(try then(player, 2) == 120)
    }

    /// Review focus 2: the seasons begun at 29 and at 30.
    @Test func aPlayerOfTwentyNineFallsOnlyInHisSecondSeason() throws {
        let player = player(age: 29, ability: 120)
        #expect(try then(player, 1) == 120)
        #expect(try then(player, 2) == 117)
    }

    @Test func declineTakesTheFallOfEachSeasonsAge() throws {
        let player = player(age: 31, ability: 120)
        #expect(try then(player, 1) == 117)
        #expect(try then(player, 2) == 111)   // 3 at 31, then 6 at 32
    }

    @Test func declineNeverGoesBelowNothing() throws {
        #expect(try then(player(age: 35, ability: 5), 1) == 0)
        #expect(try then(player(age: 35, ability: 5), 2) == 0)
    }

    @Test func aPlayerWithoutProfessionalismIsAnErrorThatNamesHim() {
        var blank = player("Blank", age: 19, potential: 160)
        blank.attributes[.professionalism] = nil
        #expect(throws: RatingError.missingAttribute(player: "Blank", attribute: .professionalism)) {
            try SquadPlan.abilityThen(blank, seasons: 2, growth: .unknown, parameters: parameters)
        }
    }

    // MARK: - His rating then

    @Test func aRatingGrowsAsTheOffsetPlusAbility() {
        #expect(parameters.ratingAbilityOffset.value == 90)
        let player = player(ability: 100)
        let rating = SquadPlan.ratingThen(150, of: player, abilityThen: 110, parameters: parameters)
        #expect(abs(rating - 150 * 200 / 190) < 1e-9)
    }

    @Test func aRatingAtTheSameAbilityIsUnchanged() {
        #expect(SquadPlan.ratingThen(150, of: player(ability: 100), abilityThen: 100, parameters: parameters) == 150)
    }

    // MARK: - The learning price

    @Test func theLearningPriceIsHalfAPointToStartAndATenthForEachPointToGain() {
        let entry = EngineParameters.fm27.all.first { $0.name == "squadPlanLearningPrice" }
        #expect(EngineParameters.fm27.squadPlanLearningPrice.value == SquadPlanLearningPrice(toStart: 0.5, perPoint: 0.1))
        #expect(entry?.evidence == .derived)
        #expect(entry?.source.contains("20 December 2026") == true)
        #expect(MemoryLayout<EngineParameters>.size <= 1024)
    }

    @Test func thePriceIsThePartToStartAndAPartForEachPointToGain() {
        let price = SquadPlanLearningPrice(toStart: 0.5, perPoint: 0.1)
        #expect(abs(price.price(points: 1) - 0.6) < 1e-12)
        #expect(abs(price.price(points: 5) - 1.0) < 1e-12)
        #expect(abs(price.price(points: 19) - 2.4) < 1e-12)
        #expect(abs(price.price(points: 38) - 4.3) < 1e-12)
        #expect(SquadPlanLearningPrice(toStart: 1, perPoint: 0).price(points: 38) == 1)
    }

    @Test func aNegativePartOfTheLearningPriceIsAProblemAndNothingIsNot() {
        func problems(_ toStart: Double, _ perPoint: Double) -> [String] {
            var q = EngineParameters.fm27
            q.squadPlanLearningPrice = Parameter(SquadPlanLearningPrice(toStart: toStart, perPoint: perPoint), .derived,
                                                 source: "test")
            return FitnessModel.problems(in: q).filter { $0.contains("squadPlanLearningPrice") }
        }
        #expect(problems(-0.5, 0.1) == ["squadPlanLearningPrice is -0.5 to start, not 0 or more"])
        #expect(problems(0.5, -0.1) == ["squadPlanLearningPrice is -0.1 for each point, not 0 or more"])
        #expect(problems(.nan, 0.1).count == 1)
        #expect(problems(0, 0).isEmpty)
        #expect(problems(0.5, 0.1).isEmpty)
    }

    @Test func theSeasonsOfferedAreOneAndTwo() {
        #expect(SquadPlan.seasonsOffered == [1, 2])
    }
}
