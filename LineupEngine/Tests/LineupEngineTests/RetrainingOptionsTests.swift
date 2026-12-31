import Foundation
import Testing
@testable import LineupEngine

@Suite struct RetrainingOptionsTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()

    func report(_ players: [Player], accepted: [Retraining] = [], rejected: Set<RetrainingChoice> = [],
                leaving: Set<PlayerID> = [], weeksToSolid: [RetrainingChoice: Int] = [:], trained: Bool = false,
                ownClub: String? = "Oxford City") throws -> RetrainingOptionsReport {
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let advice = trained ? try IndividualTraining.report(
            tactic: tactic, players: players, ownClub: ownClub, elevens: elevens, accepted: accepted, catalog: catalog,
            training: try TrainingCatalog.fm27(), profile: profile, parameters: .fm27).advice : []
        return try RetrainingOptions.report(tactic: tactic, players: players, ownClub: ownClub, elevens: elevens,
                                            accepted: accepted, rejected: rejected, leaving: leaving,
                                            weeksToSolid: weeksToSolid, trained: advice, catalog: catalog, profile: profile,
                                            parameters: .fm27)
    }

    // MARK: Retrainings under way are counted as finished (13 December 2026)

    /// The squad with no striker, two stopgaps who play there (rated 12 and 11), and two spare left backs, natural there
    /// and in no eleven at striker, the first the better finisher: striker is the place each would help most.
    private func shortUpFront() throws -> (players: [Player], a: Player, b: Player) {
        func leftBack(_ name: String, striker: Int = 1) -> Player {
            Player.fixture(name: name, all: 12, familiarity: [.defenderLeft: 20, .striker: striker])
        }
        let strikers = Set([named(.ST_C, "first"), named(.ST_C, "second")])
        let a = leftBack("Spare A")
        var b = leftBack("Spare B")
        b.attributes[.finishing] = 9
        let stopgaps = [leftBack("Stopgap A", striker: 12), leftBack("Stopgap B", striker: 11)]
        return (try PlannerFixture.squad().filter { !strikers.contains($0.name) } + stopgaps + [a, b], a, b)
    }

    /// Every position of the tactic but `position`, as choices of `player` to turn down, so he is judged at it alone.
    private func allBut(_ position: Position, for player: Player) throws -> Set<RetrainingChoice> {
        let positions = Set(try tactic.assignments(catalog: catalog).flatMap { [$0.ipPosition, $0.oopPosition] })
        return Set(positions.filter { $0 != position }.map { RetrainingChoice(player: player.id, position: $0) })
    }

    @Test func withNothingUnderWayASuggestionIsAsBefore() throws {
        let (players, a, _) = try shortUpFront()
        let r = try report(players)
        let first = try #require(r.top.first { $0.choice.player == a.id })
        #expect(!first.countsUnderWay && first.rivals.isEmpty)
        #expect(r.top.allSatisfy { !$0.countsUnderWay && $0.rivals.isEmpty })
        #expect(AdvisorText.retrainingReasons(first)[0].hasPrefix("As a natural at "))
    }

    @Test func aRetrainingUnderWayIsCountedAsFinished() throws {
        let (players, a, b) = try shortUpFront()
        // Striker: the tactic has one slot for it, so a second learner cannot simply take the slot beside the first.
        let position = Position.striker
        // The second outsider judged at that one position, before and after the first is accepted for it.
        let only = try allBut(position, for: b)
        let before = try #require(try report(players, rejected: only).top.first { $0.choice.player == b.id })
        let learning = Retraining(player: a.id, position: position, acceptedOn: day)
        let weeks = [RetrainingChoice(player: a.id, position: position): 12]
        let after = try report(players, accepted: [learning], rejected: only, weeksToSolid: weeks)
        // The learner is not suggested, as before.
        #expect(!after.top.contains { $0.choice.player == a.id })
        // He still lifts the second eleven, but adds less on top of a better player who is taken as finished.
        let second = try #require(after.top.first { $0.choice.player == b.id })
        #expect(second.benefit < before.benefit)
        #expect(second.countsUnderWay)
        #expect(second.rivals.map(\.name) == ["Spare A"])
        #expect(second.rivals[0].player == a.id && second.rivals[0].ratingGap > 0 && second.rivals[0].weeksToSolid == 12)
        let reasons = AdvisorText.retrainingReasons(second)
        #expect(reasons[0].hasPrefix("With the retrainings under way finished, as a natural at striker he would "))
        #expect(reasons[1] == AdvisorText.retrainingRivalLine(second.rivals[0], position: .striker))
        // Everyone else's suggestion says the retraining was counted, and names no rival at another position.
        #expect(after.top.allSatisfy { $0.countsUnderWay })
        #expect(after.top.filter { $0.choice.position != position }.allSatisfy { $0.rivals.isEmpty })
    }

    @Test func aLearnerWhoIsLeavingIsNotCounted() throws {
        let (players, a, b) = try shortUpFront()
        let position = Position.striker
        let only = try allBut(position, for: b)
        let before = try #require(try report(players, rejected: only).top.first { $0.choice.player == b.id })
        let leaving = try report(players, accepted: [Retraining(player: a.id, position: position, acceptedOn: day)],
                                 rejected: only, leaving: [a.id])
        let second = try #require(leaving.top.first { $0.choice.player == b.id })
        #expect(second.benefit == before.benefit && !second.countsUnderWay && second.rivals.isEmpty)
    }

    // MARK: Weeks from the owner's own retrainings (13 December 2026)

    /// A pace of `pace` points a week measured from six retrainings of players of 20 or under, and from two of 21 to 24.
    private func paces(young pace: Double) -> RetrainingPaces {
        RetrainingPaces(bands: [BandPace(band: AgeBand(upToAge: 20), count: 6, pointsPerWeek: pace, estimatedPointsPerWeek: 0.4),
                                BandPace(band: AgeBand(upToAge: 24), count: 2, pointsPerWeek: 0.9, estimatedPointsPerWeek: nil),
                                BandPace(band: AgeBand(upToAge: 29), count: 0, pointsPerWeek: 0, estimatedPointsPerWeek: nil),
                                BandPace(band: AgeBand(upToAge: nil), count: 0, pointsPerWeek: 0, estimatedPointsPerWeek: nil)])
    }

    private func suggestion(age: Int, paces: RetrainingPaces) throws -> RetrainingSuggestion {
        let young = Player.fixture(name: "Outsider", age: age, all: 16, familiarity: [.midfielderCentral: 20])
        let players = try PlannerFixture.squad() + [young]
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let r = try RetrainingOptions.report(tactic: tactic, players: players, ownClub: "Oxford City", elevens: elevens,
                                             accepted: [], rejected: [], paces: paces, catalog: catalog, profile: profile,
                                             parameters: .fm27)
        return try #require(r.top.first { $0.choice.player == young.id })
    }

    @Test func aMeasuredBandSetsTheWeeksAndTheSentenceSaysWhoseTheyAre() throws {
        let estimated = try suggestion(age: 19, paces: .none)
        #expect(estimated.weeksBasis == .estimate)
        let measured = try suggestion(age: 19, paces: paces(young: 0.2))
        // Rated 1 there: eleven points to solid at 0.2 a week is 55 weeks.
        let solid = EngineParameters.fm27.depthSolidFamiliarity.value
        #expect(measured.familiarity == 1 && measured.weeks == Int((Double(solid - 1) / 0.2).rounded(.up)))
        #expect(measured.weeksBasis == .measured(count: 6, band: AgeBand(upToAge: 20), after: nil))
        #expect(measured.weeks != estimated.weeks)
        let place = "at \(PositionText.plain(measured.choice.position))"
        #expect(AdvisorText.retrainingReasons(measured).contains(
            "About 55 weeks to be solid \(place), at the pace of 6 of your retrainings of players of 20 or under"))
        #expect(AdvisorText.retrainingReasons(estimated).contains(
            "About \(try #require(estimated.weeks)) weeks to be solid \(place), at his age and Versatility"))
    }

    @Test func aBandWithoutFiveLeavesTheCarriedOverEstimate() throws {
        // 22: his band has two retrainings, not five.
        let unmeasured = try suggestion(age: 22, paces: paces(young: 0.2))
        let plain = try suggestion(age: 22, paces: .none)
        #expect(unmeasured.weeks == plain.weeks && unmeasured.weeksBasis == .estimate)
    }

    @Test func aMeasuredPaceOfNothingGivesNoWeeks() throws {
        let none = try suggestion(age: 19, paces: paces(young: 0))
        #expect(none.weeks == nil && none.weeksBasis == .measured(count: 6, band: AgeBand(upToAge: 20), after: nil))
        // The card says why it gives no weeks.
        let reasons = AdvisorText.retrainingReasons(none)
        #expect(reasons.contains("No weeks are given: half or more of your 6 retrainings of players of 20 or under gained nothing"))
        #expect(!reasons.contains { $0.hasPrefix("About ") })
    }

    @Test func theRivalLineSaysWhoIsBetterAndHowFarOffHeIs() {
        let id = PlayerID(key: "a")
        func rival(_ gap: Double, _ weeks: Int?) -> RetrainingRival {
            RetrainingRival(player: id, name: "Jaden Dixon", ratingGap: gap, weeksToSolid: weeks)
        }
        #expect(AdvisorText.retrainingRivalLine(rival(-1.94, 55), position: .midfielderRight)
            == "Jaden Dixon is already learning right midfield: as a natural he would rate 1.9 lower there, and is about 55 weeks from solid.")
        #expect(AdvisorText.retrainingRivalLine(rival(3.0, 1), position: .striker)
            == "Jaden Dixon is already learning striker: as a natural he would rate 3.0 higher there, and is about 1 week from solid.")
        #expect(AdvisorText.retrainingRivalLine(rival(0.04, nil), position: .striker)
            == "Jaden Dixon is already learning striker: as a natural he would rate the same there.")
    }

    func named(_ slot: SlotID, _ tier: String) -> String { PlannerFixture.name(slot, tier) }
    func row(_ r: RetrainingOptionsReport, _ name: String) throws -> RetrainingOptionsRow { try #require(r.rows.first { $0.name == name }) }
    func column(_ r: RetrainingOptionsReport, _ slot: SlotID) throws -> Int {
        try #require(r.columns.firstIndex { $0.slots.contains(slot) })
    }
    func cell(_ r: RetrainingOptionsReport, _ name: String, _ slot: SlotID) throws -> RetrainingCell? {
        try row(r, name).cells[try column(r, slot)]
    }
    func assignment(_ slot: SlotID) throws -> SlotAssignment {
        try #require(try tactic.assignments(catalog: catalog).first { $0.slot == slot })
    }
    let day = Day(iso: "2026-11-13")!

    /// A versatile outsider: every attribute at `all`, natural in central midfield, which the tactic does not use.
    func outsider(_ name: String = "Outsider", all: Int = 16) -> Player {
        Player.fixture(name: name, all: all, familiarity: [.midfielderCentral: 20])
    }

    // MARK: The table

    @Test func slotsWithTheSamePositionsAndRolesShareAColumn() throws {
        let r = try report(try PlannerFixture.squad())
        #expect(r.columns.map(\.slots) == [[.GK], [.D_L], [.D_CL, .D_CR], [.D_R], [.DM_L, .DM_R], [.AM_L], [.AM_C], [.AM_R], [.ST_C]])
        let centre = r.columns[2]
        #expect(centre.ipPosition == .defenderCentral && centre.ipRole == "Ball-Playing Centre-Back")
        #expect(centre.oopPosition == .defenderCentral && centre.oopRole == "Centre-Back")
    }

    @Test func aCellHoldsHisRatingNowAndHisRatingIfHeWereNaturalThere() throws {
        let players = try PlannerFixture.squad()
        let r = try report(players)
        let back = try #require(players.first { $0.name == named(.D_L, "first") })
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        // At his own slot he is natural: nothing to learn, and the two ratings are one.
        let own = try #require(try cell(r, back.name, .D_L))
        #expect(own.learns == nil && own.ratingIfNatural == own.ratingNow && own.familiarity == 20)
        #expect(own.ratingNow == (try engine.rating(for: back, in: try assignment(.D_L)).value))
        // At the left attacking midfield slot, which defends at left midfield, he is rated 1 at both.
        let wing = try #require(try cell(r, back.name, .AM_L))
        var natural = back
        natural.familiarity[.attackingMidLeft] = 20
        natural.familiarity[.midfielderLeft] = 20
        #expect(wing.ratingNow == (try engine.rating(for: back, in: try assignment(.AM_L)).value))
        #expect(wing.ratingIfNatural == (try engine.rating(for: natural, in: try assignment(.AM_L)).value))
        #expect(wing.ratingIfNatural > wing.ratingNow)
        #expect(wing.familiarity == 1)
        // The In Possession position is learnt first; with that at 20, the Out of Possession one.
        #expect(wing.learns == .attackingMidLeft)
        var half = players
        half[try #require(half.firstIndex { $0.name == back.name })].familiarity[.attackingMidLeft] = 20
        #expect(try cell(try report(half), back.name, .AM_L)?.learns == .midfielderLeft)
    }

    @Test func aGoalkeeperLearnsOnlyInGoalAndNobodyElseDoes() throws {
        let r = try report(try PlannerFixture.squad())
        let keeper = try row(r, named(.GK, "first"))
        #expect(keeper.cells.compactMap { $0 }.count == 1)
        #expect(keeper.cells[try column(r, .GK)] != nil)
        let back = try row(r, named(.D_L, "first"))
        #expect(back.cells[try column(r, .GK)] == nil)
        #expect(back.cells.compactMap { $0 }.count == r.columns.count - 1)
    }

    @Test func aRetrainingUnderWayIsMarkedOnItsCells() throws {
        let players = try PlannerFixture.squad()
        let id = PlannerFixture.id(.D_L, "first")
        let r = try report(players, accepted: [Retraining(player: id, position: .attackingMidLeft, acceptedOn: day)])
        #expect(try row(r, named(.D_L, "first")).learning == .attackingMidLeft)
        #expect(try cell(r, named(.D_L, "first"), .AM_L)?.isBeingLearnt == true)
        #expect(try cell(r, named(.D_L, "first"), .AM_R)?.isBeingLearnt == false)
        #expect(try row(r, named(.D_R, "first")).learning == nil)
    }

    @Test func thePlayersRunBySquadThenNameAndAPlayerOutOnLoanIsLeftOut() throws {
        var players = try PlannerFixture.squad()
        let youth = try #require(players.firstIndex { $0.name == named(.ST_C, "second") })
        players[youth].squad = .u21
        let away = try #require(players.firstIndex { $0.name == named(.AM_C, "second") })
        players[away].loanedTo = "Elsewhere"
        let r = try report(players)
        #expect(r.rows.count == 21)
        #expect(r.rows.last?.name == named(.ST_C, "second"))
        #expect(r.rows.dropLast().map(\.name) == r.rows.dropLast().map(\.name).sorted())
        #expect(!r.rows.contains { $0.name == named(.AM_C, "second") })
        #expect(try report(players.reversed()) == r)
    }

    // MARK: The top five

    /// The sum of the two elevens' ratings for `players`.
    func totals(_ players: [Player]) throws -> (first: Double, second: Double) {
        let tiers = try SquadTiers.compute(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                           profile: profile, parameters: .fm27, ignoringInjuries: true)
        func total(_ eleven: [SlotID: PlayerID]) -> Double {
            SlotID.allCases.reduce(0.0) { sum, slot in sum + (eleven[slot].flatMap { tiers.ratings[$0]?[slot] } ?? 0) }
        }
        return (total(tiers.first), total(tiers.second))
    }

    /// `players` with this one natural at both halves of `place`.
    private func natural(_ players: [Player], _ id: PlayerID, at place: PlaceFamiliarity) -> [Player] {
        players.map { player in
            guard player.id == id else { return player }
            var learnt = player
            learnt.familiarity[place.ipPosition] = 20
            learnt.familiarity[place.oopPosition] = 20
            return learnt
        }
    }

    @Test func aSuggestionsGainsAreTheElevensWithHimNaturalAtThePlaceAndAtTheOneHeWouldFinish() throws {
        // Better than everyone, and natural nowhere the tactic plays: he starts somewhere, out of position.
        let players = try PlannerFixture.squad() + [outsider()]
        let before = try totals(players)
        let r = try report(players, trained: true)
        for one in r.top {
            let id = one.choice.player
            let there = try totals(natural(players, id, at: one.place))
            #expect(abs(one.firstElevenGain - (there.first - before.first)) < 1e-9)
            #expect(abs(one.secondElevenGain - (there.second - before.second)) < 1e-9)
            let finishes = try #require(one.staying.finishes)
            let stayed = try totals(natural(players, id, at: finishes))
            #expect(abs(one.staying.benefit - (stayed.first + stayed.second - before.first - before.second)) < 1e-9)
            #expect(abs(one.advantage - (one.benefit - one.staying.benefit)) < 1e-12 && one.advantage > 0)
        }
    }

    /// The owner's report of 31 December 2026: a suggestion to learn a position that was half of the place he had.
    @Test func hisOwnPlaceIsNeverSuggestedEvenWhenFinishingItIsWorthMost() throws {
        var players = try PlannerFixture.squad()
        let index = try #require(players.firstIndex { $0.name == named(.AM_L, "first") })
        players[index].familiarity[.attackingMidLeft] = 15
        players[index].familiarity[.midfielderLeft] = 16
        let before = try totals(players)
        let finished = try totals(players.map { player in
            var p = player
            if p.id == players[index].id { p.familiarity[.attackingMidLeft] = 20; p.familiarity[.midfielderLeft] = 20 }
            return p
        })
        #expect(finished.first > before.first)   // there is something to gain there
        for trained in [false, true] {
            #expect(try report(players, trained: trained).top.isEmpty)
        }
    }

    @Test func aPlaceIsSuggestedWithWhatHeDoesNow() throws {
        let r = try report(try PlannerFixture.squad() + [outsider()], trained: true)
        let one = try #require(r.top.first { $0.name == "Outsider" })
        let playsAt = try #require(one.staying.playsAt)
        #expect(one.place.slot != playsAt.slot)
        #expect(one.staying.training?.slot == one.staying.finishes?.slot)
        #expect(one.choice.position == one.place.toLearn.first)
        #expect(AdvisorText.playsNow(one.staying).contains(PositionText.plain(playsAt.slot)))
        #expect(AdvisorText.trainsNow(one.staying)?.hasPrefix("Training for ") == true)
    }

    /// A gain he makes somewhere else is not the suggested place's.
    @Test func hePlaysAtThePlaceOnceNaturalThere() throws {
        let players = try PlannerFixture.squad() + (1...6).map { outsider("Outsider \($0)", all: 14 + $0) }
        let r = try report(players, trained: true)
        #expect(!r.top.isEmpty)
        for one in r.top {
            let after = try SquadTiers.compute(tactic: tactic, players: natural(players, one.choice.player, at: one.place),
                                               ownClub: "Oxford City", catalog: catalog, profile: profile, parameters: .fm27,
                                               ignoringInjuries: true)
            let slot = try #require(after.slot(of: one.choice.player)?.slot)
            let played = try assignment(slot)
            #expect(played.ipPosition == one.place.ipPosition && played.oopPosition == one.place.oopPosition)
        }
    }

    @Test func theListHoldsAtMostFiveTheMostBeyondStayingFirst() throws {
        let players = try PlannerFixture.squad() + (1...6).map { outsider("Outsider \($0)", all: 14 + $0) }
        let r = try report(players)
        #expect(r.top.count == 5)
        #expect(r.top.map(\.advantage) == r.top.map(\.advantage).sorted(by: >))
        #expect(r.top.allSatisfy { $0.advantage > 0 })
        // A player is listed once, at the position that helps most: he learns one at a time.
        #expect(Set(r.top.map(\.choice.player)).count == 5)
    }

    @Test func aSquadOfNaturalsWithNobodyBetterElsewhereHasNothingToList() throws {
        // Two naturals a slot, the second weaker everywhere: no retraining lifts either eleven.
        #expect(try report(try PlannerFixture.squad()).top.isEmpty)
    }

    @Test func aSuggestionCarriesTheCautionsThatApplyToHim() throws {
        let players = try PlannerFixture.squad() + [outsider()]
        let best = try #require(try report(players).top.first)
        // Rated 1 there: the benefit is counted as a natural, which he may never be.
        #expect(best.cautions.contains("He may never become natural there"))
        // What is true of every estimate is said once over the list, not on every card (the owner, 13 December 2026).
        #expect(best.weeks != nil)
        #expect(!best.cautions.contains(AdvisorText.retrainingTimingsCaution))
        #expect(!best.cautions.contains { $0.hasPrefix("Low Versatility") })
        var stiff = players
        stiff[stiff.count - 1].attributes[.versatility] = 1
        #expect(try #require(try report(stiff).top.first).cautions.contains("Low Versatility: this may take 18 months or more"))
        // Rated 10 or more at both halves, the first caution does not apply.
        var (half, spare, _) = try shortUpFront()
        let index = try #require(half.firstIndex { $0.id == spare.id })
        half[index].familiarity[.striker] = 10
        let halfway = try #require(try report(half).top.first { $0.choice.player == spare.id })
        #expect(halfway.familiarity == 10)
        #expect(!halfway.cautions.contains("He may never become natural there"))
    }

    // MARK: The position of his place in an eleven first (16 December 2026)

    /// The outsider's place in the first eleven, and its positions he is under solid at, in possession first.
    private func outsidersPlace(_ players: [Player]) throws -> (assignment: SlotAssignment, under: [Position]) {
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: .fm27)
        let place = try #require(elevens.first.first { $0.name == "Outsider" })
        let assignment = try #require(try tactic.assignments(catalog: catalog).first { $0.slot == place.slot })
        let outsider = try #require(players.first { $0.name == "Outsider" })
        let solid = EngineParameters.fm27.depthSolidFamiliarity.value
        var under: [Position] = []
        for p in [assignment.ipPosition, assignment.oopPosition] where !under.contains(p) && outsider.familiarity[p]! < solid {
            under.append(p)
        }
        return (assignment, under)
    }

    @Test func aSuggestionForAPlayerUnderSolidAtHisElevenSlotIsCautioned() throws {
        let players = try PlannerFixture.squad() + [outsider()]
        let (assignment, under) = try outsidersPlace(players)
        let first = try #require(under.first)
        let him = try #require(players.last)
        // Turned down at his slot's positions, so another is suggested.
        let rejected = Set([assignment.ipPosition, assignment.oopPosition].map { RetrainingChoice(player: him.id, position: $0) })
        let other = try #require(try report(players, rejected: rejected).top.first { $0.choice.player == him.id })
        #expect(other.cautions.contains(AdvisorText.learnElevenSlotFirst(position: first, familiarity: 1, eleven: .firstEleven)))
    }

    /// A place that starts with the very position he lacks is not cautioned, and nor is a player solid where he plays.
    @Test func theCautionIsOnlyForAPositionThePlaceDoesNotTeach() throws {
        let (players, a, _) = try shortUpFront()
        let suggested = try #require(try report(players, rejected: try allBut(.striker, for: a)).top.first { $0.choice.player == a.id })
        #expect(suggested.choice.position == .striker)
        #expect(!suggested.cautions.contains { $0.hasSuffix("learn that first.") })
    }

    @Test func aPlayerAdvisedToLeaveIsInTheTableAndNotInTheList() throws {
        let players = try PlannerFixture.squad() + [outsider()]
        let id = try #require(players.last?.id)
        let r = try report(players, leaving: [id])
        #expect(!r.top.contains { $0.choice.player == id })
        #expect(r.rows.contains { $0.player == id })
    }

    @Test func aRetrainingTurnedDownOrUnderWayIsNotListedAgain() throws {
        let players = try PlannerFixture.squad() + [outsider()]
        let first = try #require(try report(players).top.first)
        let withoutIt = try report(players, rejected: [first.choice])
        #expect(!withoutIt.top.contains { $0.choice == first.choice })
        let underWay = try report(players, accepted: [Retraining(player: first.choice.player, position: first.choice.position, acceptedOn: day)])
        #expect(!underWay.top.contains { $0.choice.player == first.choice.player })
    }
}
