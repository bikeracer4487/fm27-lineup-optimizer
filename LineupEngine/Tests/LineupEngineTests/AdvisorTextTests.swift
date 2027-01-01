import Testing
@testable import LineupEngine

@Suite struct AdvisorTextTests {
    let parameters = EngineParameters.fm27OnTheOldLines

    @Test func thePointScalesSentence() {
        #expect(AdvisorText.pointScale(PointScale(shares: [1, 0.898, 0.791])) == "In this squad one point on every attribute is worth 10.2% of a starter's rating.")
        #expect(AdvisorText.pointScale(PointScale(shares: [1])) == "There is nobody to measure what an attribute point is worth on.")
    }

    @Test func levelsActionsAndVerdicts() {
        #expect(RestLevel.allCases.map { AdvisorText.name($0) } == ["Holiday", "Rest", "Watch"])
        #expect(RemovalLevel.allCases.map { AdvisorText.name($0) } == ["Critical", "High", "Medium", "Keep"])
        #expect(RemovalAction.allCases.map { AdvisorText.name($0) }
                == ["Release", "Terminate", "Sell", "Monitor", "Keep and develop", "Keep and play", "Loan for matches", "Keep"])
        #expect(LoanVerdict.allCases.map { AdvisorText.name($0) } == ["End early", "Do not extend", "Keep to the end", "Make permanent"])
        #expect(RetrainingDifficulty.allCases.map { AdvisorText.name($0) } == ["Fluid", "Structural", "Spatial", "Inversion"])
        #expect(Competition.allCases.map { AdvisorText.name($0) } == ["League", "Champions League", "Europa League",
                                                                      "Conference League", "FA Cup", "Carabao Cup", "Cup",
                                                                      "Minor cup", "Friendly"])
        #expect(OpponentStrength.allCases.map { AdvisorText.name($0) }
                == ["Much stronger", "Stronger", "Similar", "Weaker", "Much weaker"])
        #expect(Venue.allCases.map { AdvisorText.name($0) } == ["Home", "Away"])
    }

    @Test func theMarksHaveTheirNamesAndTheNoteSaysItIsUntested() {
        #expect(AdvisorText.name(SaleMark.toSell) == "To sell")
        #expect(AdvisorText.name(SaleMark.toLoanOut) == "To loan out")
        #expect(AdvisorText.marksNote == "A player marked to loan out gets a little more playing time in low-importance and "
                + "sharpness fixtures; one marked to sell is left out of your elevens, depth and training "
                + "advice, and is picked only for High importance. Whether playing a player brings offers has not been tested.")
        #expect(AdvisorText.leftOutAsSold([]) == nil)
        #expect(AdvisorText.leftOutAsSold(["Ann"]) == "Left out, as you have marked him to sell: Ann.")
        #expect(AdvisorText.leftOutAsSold(["Ann", "Bea", "Cat"])
                == "Left out, as you have marked them to sell: Ann, Bea and Cat.")
    }

    @Test func eachStandingOfABannedPlayerHasItsSentence() {
        #expect(BanStanding.allCases.map { AdvisorText.banStanding($0) } == [
            "Left out of this match until you say where he is banned.", "Can play here. Say where he is banned.",
            "Banned from this match.", "Can play in this match.", "Can play: bans do not count in a friendly.",
            "Can play as far as the app knows: this match does not say which competition it is in.",
            "Can play as far as the app knows: his ban is in a cup that is not named. Say which.",
        ])
    }

    @Test func eachImportanceHasItsName() {
        #expect(Importance.allCases.map { AdvisorText.name($0) } == ["High", "Medium", "Low", "Sharpness"])
    }

    @Test func eachLeagueSituationHasItsName() {
        #expect(LeagueSituation.allCases.map { AdvisorText.name($0) }
                == ["Title race or relegation fight", "In contention", "Nothing close", "Nothing to play for"])
    }

    @Test func aSuggestionNamesItsImportance() {
        func suggestion(_ importance: Importance) -> ImportanceSuggestion {
            ImportanceSuggestion(importance: importance, score: 6, reasons: ["League match: 6"], basis: .derived)
        }
        #expect(AdvisorText.suggested(suggestion(.high)) == "Suggested: High")
        #expect(AdvisorText.suggested(suggestion(.sharpness)) == "Suggested: Sharpness")
        #expect(Importance.allCases.map { AdvisorText.suggested(suggestion($0)) }
                == Importance.allCases.map { "Suggested: \(AdvisorText.name($0))" })
    }

    @Test func evidenceNotes() {
        #expect(AdvisorText.note(for: .fm27Measured) == nil)
        #expect(AdvisorText.note(for: .fm27Official) == nil)
        #expect(AdvisorText.note(for: .fm27Observation) == nil)
        #expect(AdvisorText.note(for: .carriedOverFM26) == "FM26-era numbers")
        #expect(AdvisorText.note(for: .derived) == "this tool's estimate")
    }

    func rest(_ level: RestLevel, days: Int?) -> RestAdvice {
        RestAdvice(player: PlayerID(key: "p"), name: "P", level: level, jadedness: 500, limit: 400, limitNotes: [],
                   condition: 0.9, consecutiveStarts: 3, days: days, reasons: [], basis: .derived, trend: .unmeasured)
    }

    @Test func clearIn() {
        #expect(AdvisorText.clear(in: rest(.holiday, days: 3)) == "Clear in about 3 days")
        #expect(AdvisorText.clear(in: rest(.rest, days: 1)) == "Clear in about 1 day")
        #expect(AdvisorText.clear(in: rest(.rest, days: nil)) == "Clear in more days than the estimate covers")
        #expect(AdvisorText.clear(in: rest(.holiday, days: nil)) == "Clear in more days than the estimate covers")
        #expect(AdvisorText.clear(in: rest(.watch, days: nil)) == nil)
    }

    func rest(jadedness: Int, limit: Int, notes: [String] = []) -> RestAdvice {
        RestAdvice(player: PlayerID(key: "p"), name: "P", level: .rest, jadedness: jadedness, limit: limit,
                   limitNotes: notes, condition: 0.9, consecutiveStarts: 0, days: nil, reasons: [], basis: .derived,
                   trend: .unmeasured)
    }

    @Test func jadednessAgainstHisLimit() {
        #expect(AdvisorText.jadedness(of: rest(jadedness: 450, limit: 400)) == "450 against a limit of 400")
        #expect(AdvisorText.jadedness(of: rest(jadedness: 0, limit: 300)) == "0 against a limit of 300")
    }

    @Test func aNegativeJadednessIsWrittenWithATrueMinusSign() {
        #expect(AdvisorText.jadedness(of: rest(jadedness: -121, limit: 300)) == "\u{2212}121 against a limit of 300")
    }

    @Test func limitNotesJoinedInTheirOrder() {
        #expect(AdvisorText.limitNotes(of: rest(jadedness: 450, limit: 250, notes: ["aged 32 or over", "Stamina below 10"]))
                == "aged 32 or over, Stamina below 10")
        #expect(AdvisorText.limitNotes(of: rest(jadedness: 450, limit: 350, notes: ["under 19"])) == "under 19")
    }

    @Test func noLimitNotesWhenHisLimitIsTheStandardOne() {
        #expect(AdvisorText.limitNotes(of: rest(jadedness: 450, limit: 400)) == nil)
    }

    func removal(action: RemovalAction = .sell, release: Int?, mutual: Int?, matchesHere: MatchesHere? = nil,
                 keepReason: KeepReason? = nil, watchReason: WatchReason? = nil,
                 onYouthContract: Bool = false) -> RemovalAdvice {
        RemovalAdvice(player: PlayerID(key: "p"), name: "P", level: .high, action: action, score: 10, reasons: [],
                      tier: nil, neededAt: nil, worth: nil, outlook: nil, matchesHere: matchesHere, keepReason: keepReason, watchReason: watchReason,
                      onYouthContract: onYouthContract, youthContractLoanFromAge: nil, isFalseProspect: false,
                      isMentor: false, releaseCost: release, mutualCost: mutual, basis: .derived)
    }

    @Test func costs() {
        #expect(AdvisorText.costs(of: removal(release: 24_700, mutual: 13_585), money: .weeklyPounds)
                == "Releasing him costs about £24,700; a mutual termination about £13,585")
        #expect(AdvisorText.costs(of: removal(release: 0, mutual: 0), money: .weeklyPounds) == "Releasing him costs nothing")
        #expect(AdvisorText.costs(of: removal(release: nil, mutual: nil), money: .weeklyPounds)
                == "The cost of releasing him is not known")
    }

    @Test func costsTakeTheSymbolOfTheSquads() {
        let dollars = MoneyStyle(symbol: "$", period: .monthly)
        #expect(AdvisorText.costs(of: removal(release: 33_222, mutual: 18_272), money: dollars)
                == "Releasing him costs about $33,222; a mutual termination about $18,272")
        #expect(AdvisorText.costs(of: removal(release: 0, mutual: 0), money: dollars) == "Releasing him costs nothing")
    }

    @Test func costsWithOnlyOneKnownAreNotKnown() {
        #expect(AdvisorText.costs(of: removal(release: 26_000, mutual: nil), money: .weeklyPounds)
                == "The cost of releasing him is not known")
        #expect(AdvisorText.costs(of: removal(release: nil, mutual: 14_300), money: .weeklyPounds)
                == "The cost of releasing him is not known")
    }

    @Test func whyEachAction() {
        let advice = removal(release: nil, mutual: nil)
        #expect(AdvisorText.why(.release, for: advice) == "He is out of contract, so releasing him costs nothing")
        // The contract decides, not the cost.
        for (release, mutual) in [(Int?.none, Int?.none), (0, 0), (24_700, 13_585)] {
            #expect(AdvisorText.why(.release, for: removal(release: release, mutual: mutual, onYouthContract: true))
                    == "He is on a youth contract that is nearly up, so releasing him is the way to move him on")
        }
        #expect(AdvisorText.why(.terminate, for: advice)
                == "His contract is nearly over and no fee is likely to beat the cost of ending it")
        #expect(AdvisorText.why(.sell, for: advice) == "Selling is the way left: nothing cheaper applies")
        #expect(AdvisorText.why(.monitor, for: advice) == "Not enough against him to act: watch how he does")
        #expect(AdvisorText.why(.keep, for: advice) == "Nothing here says he should go")
    }

    @Test func whyAYoungPlayerIsKeptPlayedOrLoaned() {
        func why(_ action: RemovalAction, _ keepReason: KeepReason? = nil) -> String {
            AdvisorText.why(action, for: removal(action: action, release: nil, mutual: nil, keepReason: keepReason))
        }
        #expect(why(.develop, .stayingBetter) == "Staying is better for his growth: see Loans.")
        #expect(why(.develop, .youthContract)
                == "He is not getting matches here, and is too young to be loaned out on a youth contract.")
        #expect(why(.develop, .shortContract) == "He is not getting matches here: renew his contract before a loan.")
        #expect(why(.develop) == "He is worth developing here.")
        func play(_ basis: MatchesHereBasis) -> String {
            AdvisorText.why(.play, for: removal(action: .play, release: nil, mutual: nil,
                                                matchesHere: MatchesHere(starts: 0, matches: 0, basis: basis)))
        }
        #expect(play(.firstChoice) == "He is first choice here.")
        #expect(play(.startedEnough) == "He is getting his matches here.")
        #expect(play(.solidSecondChoice) == "He is second choice here, and too few matches he could play in are confirmed to count his starts.")
        #expect(why(.loanForMatches)
                == "He is worth developing and is not getting matches here: a loan gives him matches. See Loans for where and on what terms.")
    }

    @Test func whenHisStartsWereNotCountedTheWhySaysSo() {
        func why(_ action: RemovalAction, _ keepReason: KeepReason? = nil, _ basis: MatchesHereBasis) -> String {
            AdvisorText.why(action, for: removal(action: action, release: nil, mutual: nil,
                                                 matchesHere: MatchesHere(starts: 1, matches: 2, basis: basis),
                                                 keepReason: keepReason))
        }
        // Too few matches confirmed: his starts were not counted.
        #expect(why(.develop, .youthContract, .tooFewConfirmed)
                == "He has no solid place in the first or second eleven, and is too young to be loaned out on a "
                    + "youth contract. Too few matches he could play in are confirmed to count his starts.")
        #expect(why(.develop, .shortContract, .tooFewConfirmed)
                == "He has no solid place in the first or second eleven: renew his contract before a loan. "
                    + "Too few matches he could play in are confirmed to count his starts.")
        #expect(why(.loanForMatches, nil, .tooFewConfirmed)
                == "He is worth developing and has no solid place in the first or second eleven: a loan gives him "
                    + "matches. Too few matches he could play in are confirmed to count his starts. See Loans for where and on what terms.")
        // Counted, and he started too few: today's sentences.
        #expect(why(.develop, .youthContract, .startedTooFew)
                == "He is not getting matches here, and is too young to be loaned out on a youth contract.")
        #expect(why(.develop, .shortContract, .startedTooFew)
                == "He is not getting matches here: renew his contract before a loan.")
        #expect(why(.loanForMatches, nil, .startedTooFew)
                == "He is worth developing and is not getting matches here: a loan gives him matches. See Loans for where and on what terms.")
        // Staying being better says so whatever his starts.
        #expect(why(.develop, .stayingBetter, .tooFewConfirmed) == "Staying is better for his growth: see Loans.")
    }

    @Test func whyAYoungPlayerIsWatched() {
        func why(_ reason: WatchReason?) -> String {
            AdvisorText.why(.monitor, for: removal(action: .monitor, release: nil, mutual: nil, watchReason: reason))
        }
        #expect(why(.neededForCover) == "He is needed as cover here, so a loan would leave the squad short.")
        #expect(why(nil) == "Not enough against him to act: watch how he does")
    }

    /// Why a young player at `level` (best at `slot`, or compared with the average when nil) is watched for `reason`.
    func whyWatched(_ reason: WatchReason, _ level: ReachLevel?, at slot: SlotID? = .D_L) -> String {
        let watched = RemovalAdvice(
            player: PlayerID(key: "young"), name: "Young", level: .keep, action: .monitor, score: 0, reasons: [],
            tier: nil, neededAt: nil, worth: nil, outlook: outlook(level, at: slot), matchesHere: MatchesHere(starts: 0, matches: 6, basis: .startedTooFew),
            keepReason: nil, watchReason: reason, onYouthContract: false, youthContractLoanFromAge: nil,
            isFalseProspect: false, isMentor: false, releaseCost: nil, mutualCost: nil, basis: .derived)
        return AdvisorText.why(.monitor, for: watched)
    }

    @Test func whyAYoungPlayerKeptToPlayFollowsHisLevel() {
        func why(_ basis: MatchesHereBasis, _ level: ReachLevel?) -> String {
            let playing = RemovalAdvice(
                player: PlayerID(key: "young"), name: "Young", level: .keep, action: .play, score: 0, reasons: [],
                tier: nil, neededAt: nil, worth: nil, outlook: outlook(level), matchesHere: MatchesHere(starts: 3, matches: 6, basis: basis),
                keepReason: nil, watchReason: nil, onYouthContract: false, youthContractLoanFromAge: nil,
                isFalseProspect: false, isMentor: false, releaseCost: nil, mutualCost: nil, basis: .derived)
            return AdvisorText.why(.play, for: playing)
        }
        let cases: [(MatchesHereBasis, String)] = [
            (.firstChoice, "He is first choice here."),
            (.startedEnough, "He is getting his matches here."),
            (.solidSecondChoice, "He is second choice here, and too few matches he could play in are confirmed to count his starts."),
        ]
        for (basis, sentence) in cases {
            // Worth developing, or with no level: as before.
            for level in [ReachLevel.couldPassFirst, .couldMakeSecond, nil] {
                #expect(why(basis, level) == sentence, "\(basis) \(String(describing: level))")
            }
            // Not worth developing: told why he keeps the place.
            for level in [ReachLevel.couldBeCover, .markedlyLower] {
                #expect(why(basis, level) == sentence + " He keeps the place until the squad has someone better there.",
                        "\(basis) \(level)")
            }
        }
    }

    @Test func whyAYoungPlayerNeededForCoverIsWatchedFollowsHisLevel() {
        let loan = "He is needed as cover here, so a loan would leave the squad short."
        let stays = "He is needed as cover here: he stays until the squad has someone better there."
        // Worth developing, or with no level: a loan would leave the squad short.
        for level in [ReachLevel.couldPassFirst, .couldMakeSecond, nil] {
            #expect(whyWatched(.neededForCover, level) == loan, "\(String(describing: level))")
        }
        // Not worth developing: never considered for a loan, so the sentence does not speak of one.
        for level in [ReachLevel.couldBeCover, .markedlyLower] {
            #expect(whyWatched(.neededForCover, level) == stays, "\(level)")
            #expect(whyWatched(.neededForCover, level, at: nil) == stays, "\(level)")
        }
    }

    @Test func whyAYoungPlayerNotWorthDevelopingIsWatchedFollowsHisLevel() {
        func why(_ level: ReachLevel?, at slot: SlotID? = .D_L) -> String { whyWatched(.notWorthDeveloping, level, at: slot) }
        #expect(why(.couldBeCover) == "This tool expects him to become cover at best: watch how he does.")
        #expect(why(.markedlyLower) == "This tool does not expect him to reach the level of the squad: watch how he does.")
        // Compared with the first team's average, the same sentences.
        #expect(why(.couldBeCover, at: nil) == "This tool expects him to become cover at best: watch how he does.")
        #expect(why(.markedlyLower, at: nil)
                == "This tool does not expect him to reach the level of the squad: watch how he does.")
        // Player Removal watches only a player at those two levels for this reason; built otherwise, said plainly.
        for level in [ReachLevel.couldPassFirst, .couldMakeSecond, nil] {
            #expect(why(level) == "Not enough against him to act: watch how he does", "\(String(describing: level))")
        }
    }

    @Test func aYouthContractCannotBeLoaned() {
        #expect(AdvisorText.youthContractNotLoaned(fromAge: 17)
                == "A player on a youth contract can be loaned out only from 17; he can be sold or released.")
    }

    // MARK: Development

    /// A young player's outlook at `level`: best at `slot` behind Smith, or with no slot and compared with the first
    /// team's average when `slot` is nil.
    func outlook(_ level: ReachLevel?, at slot: SlotID? = .D_L) -> Outlook {
        let estimate = ReachEstimate(age: 19, current: 80, potential: 120, professionalism: 15, seasonGrowth: 10, bySeason: [80, 90, 100, 110, 120],
                                     ceiling: Double(120), score: nil, likelyCaps: [],
                      assumedFacilities: nil, stall: nil,
                                     professionalismHoldsBack: false, growthFallsLater: true)
        let best = slot.map { slot in
            SlotOutlook(slot: slot, rating: 50, reachRating: 75, isFirstChoice: false,
                        firstChoice: Rival(player: PlayerID(key: "smith"), name: "Smith", age: 28, rating: 70, compared: 70, ability: 70, comparedAbility: 70,
                                           isAgeNamed: false),
                        secondChoice: nil, band: .onCourse, pointsNeeded: 32, level: level)
        }
        return Outlook(player: PlayerID(key: "young"), estimate: estimate, slots: best.map { [$0] } ?? [], best: best,
                       level: level, average: slot == nil ? 100 : nil)
    }

    @Test func aReachLineForEachLevelNamesHisBestSlot() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        #expect(AdvisorText.reachLine(outlook(.couldPassFirst), names: names) == "Could pass Smith at left back")
        #expect(AdvisorText.reachLine(outlook(.couldMakeSecond), names: names) == "Could make the second eleven at left back")
        #expect(AdvisorText.reachLine(outlook(.couldBeCover), names: names) == "Could become cover at left back, no more")
        #expect(AdvisorText.reachLine(outlook(.markedlyLower), names: names)
                == "Not expected to reach the level of the squad at any position")
        // The slot is named by the function handed in, and it is the best slot's.
        #expect(AdvisorText.reachLine(outlook(.couldPassFirst, at: .AM_L), names: names)
                == "Could pass Smith at left attacking midfield")
        #expect(AdvisorText.reachLine(outlook(.couldMakeSecond), names: { _ in "the wing" })
                == "Could make the second eleven at the wing")
    }

    @Test func withNoSlotTheReachLineComparesWithTheFirstTeam() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        #expect(AdvisorText.reachLine(outlook(.couldMakeSecond, at: nil), names: names)
                == "Could reach the level of the first team")
        #expect(AdvisorText.reachLine(outlook(.couldBeCover, at: nil), names: names)
                == "Could come close to the level of the first team, no more")
        #expect(AdvisorText.reachLine(outlook(.markedlyLower, at: nil), names: names)
                == "Not expected to reach the level of the first team")
    }

    @Test func anOutlookWithNoLevelHasNoReachLine() {
        #expect(AdvisorText.reachLine(outlook(nil), names: { PositionText.plain($0.position) }) == nil)
        #expect(AdvisorText.reachLine(outlook(nil, at: nil), names: { PositionText.plain($0.position) }) == nil)
    }

    /// A hand-built estimate with `bySeason` running from `current` to `reach` under a ceiling at his potential: a
    /// Professionalism under 10 holds him back, and his growth falls later unless `fallsLater` says it is his last season.
    func estimate(age: Int, current: Int, potential: Int, professionalism: Int, seasonGrowth: Double, reach: Double,
                  fallsLater: Bool = true) -> ReachEstimate {
        ReachEstimate(age: age, current: current, potential: potential, professionalism: professionalism, seasonGrowth: seasonGrowth,
                      bySeason: [Double(current), reach], ceiling: Double(potential),
                      score: nil, likelyCaps: [], assumedFacilities: nil, stall: nil,
                      professionalismHoldsBack: professionalism < 10, growthFallsLater: fallsLater)
    }

    @Test func theReachWorkingForEachEnding() {
        // A reach at his potential under a ceiling at his potential.
        #expect(AdvisorText.reachWorking(estimate(age: 16, current: 55, potential: 140, professionalism: 15,
                                                  seasonGrowth: 13.3, reach: 140))
                == "Ability 55, potential 140. At 16 with Professionalism 15 this tool expects about 13 points a season "
                    + "now, fewer later: could reach his potential.")
        // Professionalism under 10 is said to hold him back.
        #expect(AdvisorText.reachWorking(estimate(age: 16, current: 40, potential: 130, professionalism: 3,
                                                  seasonGrowth: 3.2, reach: 66.9))
                == "Ability 40, potential 130. At 16 with Professionalism 3 this tool expects about 3 points "
                    + "a season now, fewer later: could reach about 67. His Professionalism holds his growth back; "
                    + "mentoring could change that.")
        // Short of his potential at Professionalism 10 or over, in his last season of growth.
        #expect(AdvisorText.reachWorking(estimate(age: 26, current: 70, potential: 130, professionalism: 12,
                                                  seasonGrowth: 6.4, reach: 95.6, fallsLater: false))
                == "Ability 70, potential 130. At 26 with Professionalism 12 this tool expects about 6 points a season: "
                    + "could reach about 96.")
        // His path nears his potential without landing on it: a reach that rounds to it is said as his potential.
        #expect(AdvisorText.reachWorking(estimate(age: 20, current: 130, potential: 135, professionalism: 15,
                                                  seasonGrowth: 1.7, reach: 134.6))
                == "Ability 130, potential 135. At 20 with Professionalism 15 this tool expects about 2 points a season "
                    + "now, fewer later: could reach his potential.")
        // One that rounds below it is a figure.
        #expect(AdvisorText.reachWorking(estimate(age: 20, current: 130, potential: 135, professionalism: 15,
                                                  seasonGrowth: 1.7, reach: 134.4))
                == "Ability 130, potential 135. At 20 with Professionalism 15 this tool expects about 2 points a season "
                    + "now, fewer later: could reach about 134.")
        // Growth that rounds to nothing is said as less than a point, with no "fewer later".
        #expect(AdvisorText.reachWorking(estimate(age: 20, current: 133, potential: 135, professionalism: 15,
                                                  seasonGrowth: 0.4, reach: 134.2))
                == "Ability 133, potential 135. At 20 with Professionalism 15 this tool expects less than 1 point a season: "
                    + "could reach about 134.")
        #expect(AdvisorText.reachWorking(estimate(age: 20, current: 133, potential: 135, professionalism: 15,
                                                  seasonGrowth: 0.5, reach: 134.2))
                .contains("expects about 1 point a season now, fewer later"))
        // Past the last growth step.
        #expect(AdvisorText.reachWorking(ReachEstimate(age: 27, current: 90, potential: 95, professionalism: 15, seasonGrowth: 0, bySeason: [90],
                                                       ceiling: Double(95), score: nil, likelyCaps: [],
                      assumedFacilities: nil, stall: nil, professionalismHoldsBack: false,
                                                       growthFallsLater: false))
                == "Ability 90, potential 95. At 27 this tool expects no more growth.")
    }

    @Test func aPausedPlayersWorkingKeepsHisGrowthAndSaysThePause() throws {
        let since = Day(year: 2035, month: 5, day: 7)!
        let line = "His growth has paused: no rise in his readings since 7 May 2035. In your save three in four such players "
            + "with more than 20 points of room rose again within a year."
        #expect(AdvisorText.pausedLine(since: since) == line)
        let player = Player.fixture(age: 20, attributes: [.professionalism: 12, .ambition: 10, .determination: 10],
                                    currentAbility: 100, potentialAbility: 130)
        let context = GrowthContext(trainingFacilities: nil, trends: [player.id: .paused(since: since)])
        let working = AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: .fm27, growth: context))
        #expect(working.hasSuffix(line))
        #expect(working.contains("this tool expects about"))
        let plain = AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: .fm27))
        #expect(working == plain + " " + line)
    }

    @Test func reachWorkingSaysWhenOnlyFiftyPointsOfRoomCount() throws {
        func working(potential: Int) throws -> String {
            let player = Player.fixture(age: 18, attributes: [.professionalism: 12, .ambition: 10, .determination: 10],
                                        currentAbility: 100, potentialAbility: potential)
            return AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: .fm27WithoutCeiling))
        }
        let sentence = "Only 50 points of his room are counted: in your save more room than that did not add to a season."
        #expect(try working(potential: 180).contains(sentence))
        // Exactly the limit, or under it: all his room counts and nothing is said.
        #expect(try !working(potential: 150).contains(sentence))
        #expect(try !working(potential: 130).contains("Only 50"))
    }

    @Test func theReachWorkingSaysFewerLaterWhileALaterSeasonStillGrows() throws {
        func working(age: Int, ability: Int = 70, potential: Int = 130, professionalism: Int = 12) throws -> String {
            let player = Player.fixture(age: age, attributes: [.professionalism: professionalism, .ambition: 10, .determination: 10],
                                        currentAbility: ability, potentialAbility: potential)
            return AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: .fm27WithoutCeiling))
        }
        // Professionalism 12's factor is 9.96 / 17. At 20: 0.46 of it of 50 of his 60 of room (13.5), then a share of what is left.
        #expect(try working(age: 20).hasPrefix("Ability 70, potential 130. At 20 with Professionalism 12 this tool expects about "
                + "13 points a season now, fewer later: could reach about 118."))
        #expect(try working(age: 23).hasPrefix("Ability 70, potential 130. At 23 with Professionalism 12 this tool expects about "
                + "13 points a season now, fewer later: could reach about 98."))
        // At 26 there is no later season.
        #expect(try working(age: 26).hasPrefix("Ability 70, potential 130. At 26 with Professionalism 12 this tool expects about "
                + "6 points a season: could reach about 76."))
        // Close to his potential he gains little, and still less each season.
        #expect(try working(age: 22, potential: 74).hasPrefix("Ability 70, potential 74. At 22 with Professionalism 12 this tool "
                + "expects about 1 point a season now, fewer later: could reach about 73."))
        // A young player of the highest Professionalism all but closes his room.
        #expect(try working(age: 16, ability: 100, potential: 110, professionalism: 20)
                .hasPrefix("Ability 100, potential 110. At 16 with Professionalism 20 this tool expects about 6 points a season "
                    + "now, fewer later: could reach his potential."))
    }

    /// A ceiling below his potential is not his potential: the sentence says "could reach about", never that his potential
    /// is the limit or that he could reach it.
    @Test func theReachWorkingDoesNotCallACeilingBelowHisPotentialHisPotential() throws {
        let player = Player.fixture(age: 18, attributes: [.professionalism: 12, .ambition: 12, .determination: 12],
                                    currentAbility: 90, potentialAbility: 100)
        let estimate = try Reach.estimate(for: player, parameters: .fm27OnTheOldLines, growth: GrowthContext(trainingFacilities: 8, trends: [:]))
        #expect(estimate.ceiling < 100 && estimate.reach == estimate.ceiling)
        let text = AdvisorText.reachWorking(estimate)
        #expect(text.contains("could reach about 97. "))
        #expect(!text.contains("potential is the limit") && !text.contains("reach his potential"))
        // The same reach under a ceiling at his potential is said as his potential.
        let top = ReachEstimate(age: 18, current: 90, potential: 100, professionalism: 12,
                                seasonGrowth: estimate.seasonGrowth, bySeason: [90, 99.6], ceiling: 100,
                                score: nil, likelyCaps: [], assumedFacilities: nil, stall: nil,
                                professionalismHoldsBack: false, growthFallsLater: true)
        #expect(AdvisorText.reachWorking(top).contains(": could reach his potential."))
        let under = ReachEstimate(age: 18, current: 90, potential: 100, professionalism: 12,
                                  seasonGrowth: estimate.seasonGrowth, bySeason: [90, 99.6], ceiling: 99.6,
                                  score: nil, likelyCaps: [], assumedFacilities: nil, stall: nil,
                                  professionalismHoldsBack: false, growthFallsLater: true)
        #expect(AdvisorText.reachWorking(under).contains(": could reach about 100."))
    }

    @Test func theReachWorkingNamesNeitherAmbitionNorDetermination() throws {
        func working(ambition: Int, determination: Int) throws -> String {
            let player = Player.fixture(age: 19, attributes: [.professionalism: 15, .ambition: ambition, .determination: determination],
                                        currentAbility: 80, potentialAbility: 150)
            return AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: .fm27WithoutCeiling))
        }
        let plain = try working(ambition: 10, determination: 10)
        #expect(plain.hasPrefix("Ability 80, potential 150. At 19 with Professionalism 15 this tool expects about 17 points a season "
                                + "now, fewer later: could reach about "))
        #expect(!plain.contains("Ambition") && !plain.contains("Determination"))
        #expect(try working(ambition: 4, determination: 6) == plain)
        #expect(try working(ambition: 1, determination: 1) == plain)
    }

    @Test func theReachWorkingSaysOnePoint() {
        #expect(AdvisorText.reachWorking(estimate(age: 26, current: 60, potential: 120, professionalism: 1,
                                                  seasonGrowth: 0.8, reach: 64.8, fallsLater: false))
                == "Ability 60, potential 120. At 26 with Professionalism 1 this tool "
                    + "expects about 1 point a season: could reach about 65. His Professionalism holds his growth back; "
                    + "mentoring could change that.")
    }

    /// An outlook whose best slot is left back behind `smith`, needing `points`, with the band On course; with
    /// `firstAt`, a slot he is first choice at, before it.
    func standingOutlook(smith: Rival?, points: Int? = 14, firstAt: SlotID? = nil, seasonGrowth: Double = 12.3,
                         fallsLater: Bool = true) -> Outlook {
        let estimate = ReachEstimate(age: 19, current: 80, potential: 150, professionalism: 15, seasonGrowth: seasonGrowth, bySeason: [80, 92, 104],
                                     ceiling: Double(150), score: nil, likelyCaps: [],
                      assumedFacilities: nil, stall: nil,
                                     professionalismHoldsBack: false, growthFallsLater: fallsLater)
        let best = smith.map { smith in
            SlotOutlook(slot: .D_L, rating: 50, reachRating: 75, isFirstChoice: false, firstChoice: smith,
                        secondChoice: nil, band: .onCourse, pointsNeeded: points, level: .couldPassFirst)
        }
        let first = firstAt.map { slot in
            SlotOutlook(slot: slot, rating: 70, reachRating: 90, isFirstChoice: true, firstChoice: nil, secondChoice: nil,
                        band: nil, pointsNeeded: nil, level: nil)
        }
        return Outlook(player: PlayerID(key: "young"), estimate: estimate, slots: [first, best].compactMap { $0 },
                       best: best, level: best?.level, average: nil)
    }

    /// Smith, named with his age when the engine says so (at 30 or over under the fm27 parameters).
    func smith(age: Int, rating: Double = 70, compared: Double = 70) -> Rival {
        Rival(player: PlayerID(key: "smith"), name: "Smith", age: age, rating: rating, compared: compared, ability: 70, comparedAbility: 70,
              isAgeNamed: age >= 30)
    }

    @Test func theStandingAtHisBestSlot() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 28)), names: names)
                == "Needs about 14 more ability points to match Smith at left back; this tool expects about 12 a season now, fewer later. "
                    + "On course.")
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 31)), names: names)
                == "Needs about 14 more ability points to match Smith at left back; this tool expects about 12 a season now, fewer later. "
                    + "On course. Smith is 31.")
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 29)), names: names)?.hasSuffix("On course.") == true)
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 30)), names: names)?.hasSuffix(" Smith is 30.") == true)
        // A first choice still growing is compared at his reach.
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 20, compared: 78)), names: names)
                == "Needs about 14 more ability points to match Smith at left back; this tool expects about 12 a season now, fewer later. "
                    + "On course. Smith is 20 and still growing.")
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 20)), names: names)?.hasSuffix("On course.") == true)
        // The position is named by the function handed in.
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 28)), names: { _ in "the flank" })?
                    .contains("to match Smith at the flank;") == true)
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 28), points: 1), names: names)?
                    .hasPrefix("Needs about 1 more ability point to match Smith") == true)
    }

    /// The standing gives his pace in the working's words: a growth that is a share of his room falls each season and
    /// can round to nothing.
    @Test func theStandingSaysHisPaceAsTheWorkingDoes() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        func standing(_ growth: Double, fallsLater: Bool) -> String? {
            AdvisorText.standing(standingOutlook(smith: smith(age: 28), seasonGrowth: growth, fallsLater: fallsLater), names: names)
        }
        #expect(standing(7, fallsLater: true)
                == "Needs about 14 more ability points to match Smith at left back; this tool expects about 7 a season now, "
                    + "fewer later. On course.")
        // His last season: no later one to fall.
        #expect(standing(7, fallsLater: false)
                == "Needs about 14 more ability points to match Smith at left back; this tool expects about 7 a season. On course.")
        // Under half a point is less than one, never "about 0", and too small to say it falls.
        #expect(standing(0.3, fallsLater: true)
                == "Needs about 14 more ability points to match Smith at left back; this tool expects less than 1 a season. "
                    + "On course.")
        #expect(standing(0, fallsLater: false)?.contains("; this tool expects less than 1 a season. ") == true)
        #expect(standing(0.5, fallsLater: true)?.contains("; this tool expects about 1 a season now, fewer later. ") == true)
    }

    /// A player at or above his potential has no room: the working says so, and never that he could reach it.
    @Test func aPlayerAtOrAboveHisPotentialIsSaidToBeThere() throws {
        func working(_ ability: Int, _ potential: Int, _ parameters: EngineParameters) throws -> String {
            let player = Player.fixture(age: 22, attributes: [.professionalism: 12, .ambition: 10, .determination: 10],
                                        currentAbility: ability, potentialAbility: potential)
            return AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: parameters,
                                                               growth: GrowthContext(trainingFacilities: 16, trends: [:])))
        }
        for parameters in [EngineParameters.fm27, .fm27WithoutCeiling] {
            #expect(try working(95, 95, parameters)
                    == "Ability 95, potential 95. At 22 he is at his potential: this tool expects no more growth.")
            #expect(try working(120, 100, parameters)
                    == "Ability 120, potential 100. At 22 he is above his potential: this tool expects no more growth.")
        }
        // A point short he still has growth to name.
        #expect(try working(94, 95, .fm27WithoutCeiling)
                .hasPrefix("Ability 94, potential 95. At 22 with Professionalism 12 this tool expects less than 1 point a season: "))
    }

    @Test func whyAReachCannotPassARivalOfHigherAbility() {
        func rival(_ name: String, ability: Int, compared: Double) -> Rival {
            Rival(player: PlayerID(key: name.lowercased()), name: name, age: 25, rating: 70, compared: 70, ability: ability,
                  comparedAbility: compared, isAgeNamed: false)
        }
        // The owner's case: his reach is his potential.
        let milburn = ReachEstimate(age: 18, current: 54, potential: 72, professionalism: 11,
                                    seasonGrowth: 6.2, bySeason: [54, 60.2, 65, 69.8, 72], ceiling: Double(72), score: nil, likelyCaps: [],
                      assumedFacilities: nil, stall: nil, professionalismHoldsBack: false,
                                    growthFallsLater: true)
        #expect(AdvisorText.fallsShortLine(milburn, of: rival("Matthew Lusty", ability: 83, compared: 83))
                == "His potential, 72, is below Matthew Lusty's ability, 83.")
        // A rival who is developing is named by where he could get.
        #expect(AdvisorText.fallsShortLine(milburn, of: rival("Billie Tourle", ability: 82, compared: 162))
                == "His potential, 72, is below the ability Billie Tourle could reach, about 162.")
        // Level, or below his reach: nothing to say.
        #expect(AdvisorText.fallsShortLine(milburn, of: rival("Smith", ability: 72, compared: 72)) == nil)
        #expect(AdvisorText.fallsShortLine(milburn, of: rival("Smith", ability: 60, compared: 60)) == nil)
        // His path nears his potential without landing on it: under a ceiling at his potential a reach that rounds to it
        // is named as his potential, as his working names it ("could reach his potential").
        func near(reach: Double, ceiling: Double) -> ReachEstimate {
            ReachEstimate(age: 18, current: 54, potential: 72, professionalism: 11, seasonGrowth: 6.2, bySeason: [54, 65, reach],
                          ceiling: ceiling, score: nil, likelyCaps: [], assumedFacilities: nil, stall: nil,
                          professionalismHoldsBack: false, growthFallsLater: true)
        }
        let lusty = rival("Matthew Lusty", ability: 83, compared: 83)
        #expect(AdvisorText.fallsShortLine(near(reach: 71.6, ceiling: 72), of: lusty)
                == "His potential, 72, is below Matthew Lusty's ability, 83.")
        // One that rounds below it, or a ceiling under his potential, is his reach.
        #expect(AdvisorText.fallsShortLine(near(reach: 71.4, ceiling: 72), of: lusty)
                == "His reach, about 71, is below Matthew Lusty's ability, 83.")
        #expect(AdvisorText.fallsShortLine(near(reach: 71.6, ceiling: 71.6), of: lusty)
                == "His reach, about 72, is below Matthew Lusty's ability, 83.")
        // A reach that stops short of his potential is named as his reach.
        let slow = standingOutlook(smith: nil).estimate
        #expect(AdvisorText.fallsShortLine(slow, of: rival("Smith", ability: 110, compared: 110))
                == "His reach, about 104, is below Smith's ability, 110.")
    }

    @Test func theStandingSaysWhenAbilityOrAnOvertakingSecondChoiceDecides() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        let able = Rival(player: PlayerID(key: "smith"), name: "Smith", age: 28, rating: 70, compared: 70, ability: 110,
                         comparedAbility: 110, isAgeNamed: false)
        #expect(AdvisorText.standing(standingOutlook(smith: able), names: names)
                == "Needs about 14 more ability points to match Smith at left back; this tool expects about 12 a season now, fewer later. "
                    + "On course. His reach, about 104, is below Smith's ability, 110.")
        // A second choice of 17 whose reach rates 90 and reaches 140 passes Smith first: a reach rating of 75 passes
        // Smith's 70 and not him.
        func behind(level: ReachLevel, reachRating: Double = 75) -> Outlook {
            let base = standingOutlook(smith: smith(age: 28))
            let jones = Rival(player: PlayerID(key: "jones"), name: "Jones", age: 17, rating: 60, compared: 90, ability: 70,
                              comparedAbility: 140, isAgeNamed: false)
            let best = SlotOutlook(slot: .D_L, rating: 50, reachRating: reachRating, isFirstChoice: false,
                                   firstChoice: smith(age: 28), secondChoice: jones, band: .notExpected, pointsNeeded: 14,
                                   level: level)
            return Outlook(player: base.player, estimate: base.estimate, slots: [best], best: best, level: level, average: nil)
        }
        #expect(AdvisorText.standing(behind(level: .couldMakeSecond), names: names)
                == "Needs about 14 more ability points to match Smith at left back; this tool expects about 12 a season now, fewer later. "
                    + "Not expected. Jones is 17 and expected to pass Smith there first.")
        // Not when he could pass the first choice after all, or when his reach does not rate past Smith anyway.
        #expect(AdvisorText.standing(behind(level: .couldPassFirst), names: names)?.hasSuffix("Not expected.") == true)
        #expect(AdvisorText.standing(behind(level: .couldBeCover, reachRating: 69), names: names)?
                    .hasSuffix("Not expected.") == true)
    }

    @Test func theStandingOfAFirstChoice() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        #expect(AdvisorText.standing(standingOutlook(smith: nil, firstAt: .ST_C), names: names) == "First choice at striker.")
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 28), firstAt: .ST_C), names: names)
                == "First choice at striker. Needs about 14 more ability points to match Smith at left back; this tool "
                    + "expects about 12 a season now, fewer later. On course.")
    }

    @Test func aFirstChoiceAtASlotOfTheSameNameIsNotComparedWithTheOther() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        // First choice at one left-back-named slot, best at the other: only the first sentence.
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 28), firstAt: .D_L), names: names)
                == "First choice at left back.")
        // Named the same by the function handed in.
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 28), firstAt: .ST_C), names: { _ in "the middle" })
                == "First choice at the middle.")
        // Different words: the comparison is kept.
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 28), firstAt: .ST_C), names: names)?
                    .hasPrefix("First choice at striker. Needs about 14") == true)
    }

    @Test func noStandingWithNoSlotToPass() {
        #expect(AdvisorText.standing(standingOutlook(smith: nil), names: { PositionText.plain($0.position) }) == nil)
        #expect(AdvisorText.standing(outlook(.couldMakeSecond, at: nil), names: { PositionText.plain($0.position) }) == nil)
    }

    @Test func matchesHereCountedOrNot() {
        #expect(AdvisorText.matchesHere(MatchesHere(starts: 1, matches: 9, basis: .startedTooFew))
                == "He has started 1 of the last 9 matches here, not counting friendlies.")
        // Some left out: he was injured or not yet at the club.
        #expect(AdvisorText.matchesHere(MatchesHere(starts: 1, matches: 6, missed: 3, basis: .startedTooFew))
                == "He has started 1 of the last 6 matches here he could play in, not counting friendlies.")
        #expect(AdvisorText.matchesHere(MatchesHere(starts: 0, matches: 3, basis: .solidSecondChoice))
                == "Too few matches he could play in are confirmed to count his starts.")
        // A first choice is counted whatever is confirmed; with nothing confirmed there is nothing to count.
        #expect(AdvisorText.matchesHere(MatchesHere(starts: 0, matches: 0, basis: .firstChoice))
                == "Too few matches he could play in are confirmed to count his starts.")
    }

    // MARK: A young player's lines

    /// A young player's advice: `action`, with the standing outlook behind Smith (or with no slot to pass when `smith`
    /// is nil), his matches here on `basis` (none when nil), and `keepReason`.
    func young(_ action: RemovalAction, _ basis: MatchesHereBasis?, keepReason: KeepReason? = nil,
               smith rival: Rival? = Rival(player: PlayerID(key: "smith"), name: "Smith", age: 28, rating: 70,
                                           compared: 70, ability: 70, comparedAbility: 70, isAgeNamed: false)) -> RemovalAdvice {
        RemovalAdvice(player: PlayerID(key: "young"), name: "Young", level: .keep, action: action, score: 0, reasons: [],
                      tier: nil, neededAt: nil, worth: nil, outlook: standingOutlook(smith: rival),
                      matchesHere: basis.map { MatchesHere(starts: 1, matches: 9, basis: $0) }, keepReason: keepReason,
                      watchReason: nil, onYouthContract: false, youthContractLoanFromAge: nil, isFalseProspect: false,
                      isMentor: false, releaseCost: nil, mutualCost: nil, basis: .derived)
    }

    /// What `youngLines` should give for `advice`: the working, the standing, the matches line when `showsMatches`,
    /// then why, ending with a full stop.
    func expectedLines(_ advice: RemovalAdvice, showsMatches: Bool) throws -> [String] {
        let outlook = try #require(advice.outlook)
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        let why = AdvisorText.why(advice.action, for: advice)
        return [AdvisorText.reachWorking(outlook.estimate), AdvisorText.standing(outlook, names: names),
                showsMatches ? advice.matchesHere.map(AdvisorText.matchesHere) : nil,
                why.hasSuffix(".") ? why : why + "."].compactMap { $0 }
    }

    @Test func everyLineOfAYoungPlayerEndsWithAFullStop() throws {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        // A why without one gains one in the lines; the table's own why keeps its form.
        let released = young(.release, .startedTooFew)
        #expect(AdvisorText.why(.release, for: released) == "He is out of contract, so releasing him costs nothing")
        #expect(AdvisorText.youngLines(released, names: names).last
                == "He is out of contract, so releasing him costs nothing.")
        // One with a full stop is unchanged.
        let playing = young(.play, .firstChoice)
        #expect(AdvisorText.youngLines(playing, names: names).last == "He is first choice here.")
        for action in RemovalAction.allCases {
            for line in AdvisorText.youngLines(young(action, .startedTooFew), names: names) {
                #expect(line.hasSuffix("."), "\(action): \(line)")
                #expect(!line.hasSuffix(".."), "\(action): \(line)")
            }
        }
    }

    @Test func aYoungPlayersLinesShowHisMatchesWhereTheWhyDoesNotSayThem() throws {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        let shown: [RemovalAdvice] = [
            young(.play, .firstChoice), young(.play, .startedEnough),
            young(.loanForMatches, .startedTooFew),
            young(.develop, .startedTooFew, keepReason: .youthContract),
            young(.develop, .startedTooFew, keepReason: .shortContract),
        ]
        for advice in shown {
            let lines = AdvisorText.youngLines(advice, names: names)
            #expect(lines == (try expectedLines(advice, showsMatches: true)))
            #expect(lines.contains("He has started 1 of the last 9 matches here, not counting friendlies."))
        }
        // The lines in full, in their order.
        let counted = young(.play, .firstChoice)
        #expect(AdvisorText.youngLines(counted, names: names) == [
            AdvisorText.reachWorking(try #require(counted.outlook).estimate),
            "Needs about 14 more ability points to match Smith at left back; this tool expects about 12 a season now, fewer later. "
                + "On course.",
            "He has started 1 of the last 9 matches here, not counting friendlies.",
            "He is first choice here."])
    }

    @Test func aYoungPlayersLinesLeaveOutTheMatchesWhereTheWhySaysThemOrTheyDoNotCount() throws {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        let hidden: [RemovalAdvice] = [
            // When his starts were not counted the why says so.
            young(.play, .solidSecondChoice),
            young(.loanForMatches, .tooFewConfirmed),
            young(.develop, .tooFewConfirmed, keepReason: .youthContract),
            young(.develop, .tooFewConfirmed, keepReason: .shortContract),
            // Any other action says nothing about matches.
            young(.release, .startedTooFew), young(.terminate, .startedTooFew), young(.sell, .startedTooFew),
            young(.monitor, .startedTooFew), young(.keep, .startedTooFew),
            // No matches worked out: none to show.
            young(.play, nil),
        ]
        for advice in hidden {
            let lines = AdvisorText.youngLines(advice, names: names)
            #expect(lines == (try expectedLines(advice, showsMatches: false)))
            #expect(!lines.contains("He has started 1 of the last 9 matches here, not counting friendlies."))
        }
        // The why still says the starts were not counted, once.
        let solid = AdvisorText.youngLines(young(.play, .solidSecondChoice), names: names)
        #expect(solid.last == "He is second choice here, and too few matches he could play in are confirmed to count his starts.")
        #expect(solid.filter { $0.contains("too few matches he could play in are confirmed") || $0.contains("Too few matches") }.count == 1)
    }

    @Test func aYoungPlayersLinesLeaveOutAStandingHeHasNot() throws {
        let advice = young(.play, .firstChoice, smith: nil)
        let lines = AdvisorText.youngLines(advice, names: { PositionText.plain($0.position) })
        #expect(lines == [AdvisorText.reachWorking(try #require(advice.outlook).estimate),
                          "He has started 1 of the last 9 matches here, not counting friendlies.", "He is first choice here."])
    }

    @Test func aYoungPlayersLinesNameHisPositionThroughTheFunctionHandedIn() {
        let lines = AdvisorText.youngLines(young(.play, .firstChoice), names: { _ in "the flank" })
        #expect(lines[1].contains("to match Smith at the flank;"))
    }

    @Test func aPlayerWithNoOutlookHasNoYoungLines() {
        #expect(AdvisorText.youngLines(removal(action: .keep, release: nil, mutual: nil), names: { _ in "x" }).isEmpty)
    }

    @Test func eachReachBandHasItsName() {
        #expect(ReachBand.allCases.map { AdvisorText.name($0) } == ["Close", "On course", "Possible", "Not expected"])
    }

    @Test func aReasonsPointsAreSignedWithATrueMinus() {
        #expect(AdvisorText.points(of: RemovalReason(text: "In neither eleven", points: 25)) == "+25")
        #expect(AdvisorText.points(of: RemovalReason(text: "A model professional", points: -40)) == "\u{2212}40")
        #expect(AdvisorText.points(of: RemovalReason(text: "Contract type", points: 0)) == "0")
    }

    @Test func aScoreHasATrueMinusAndNoPlus() {
        #expect(AdvisorText.score(45) == "45")
        #expect(AdvisorText.score(0) == "0")
        #expect(AdvisorText.score(-12) == "\u{2212}12")
    }

    func depth(cover: Int) -> SlotDepth {
        SlotDepth(slot: .D_L, ipPosition: .defenderLeft, oopPosition: .defenderLeft, options: [], onLoan: [], cover: cover, standIns: cover,
                  isThin: cover < 2, dropToNextBest: nil, nextBest: nil)
    }

    @Test func coverWords() {
        #expect(parameters.depthThinBelow.value == 2)
        #expect(AdvisorText.cover(depth(cover: 0), parameters: parameters) == "Nobody counts as cover; 2 needed")
        #expect(AdvisorText.cover(depth(cover: 1), parameters: parameters) == "1 player counts as cover; 2 needed")
        #expect(AdvisorText.cover(depth(cover: 2), parameters: parameters) == "2 players count as cover")
        #expect(AdvisorText.cover(depth(cover: 4), parameters: parameters) == "4 players count as cover")
    }

    @Test func thinCoverNamesTheThinSlotsInTheirOrderWithoutSayingToRecruit() {
        #expect(AdvisorText.thinCover(DepthReport(slots: [], thin: [.GK, .D_L], basis: .derived))
                == "Thin cover: goalkeeper, left back")
        #expect(AdvisorText.thinCover(DepthReport(slots: [], thin: [.D_CL], basis: .derived))
                == "Thin cover: left centre-back")
        #expect(AdvisorText.thinCover(DepthReport(slots: [], thin: [], basis: .derived)) == nil)
    }

    func stepIn(drop: Double?) -> SlotDepth {
        SlotDepth(slot: .D_L, ipPosition: .defenderLeft, oopPosition: .defenderLeft, options: [], onLoan: [], cover: 1, standIns: 1,
                  isThin: true, dropToNextBest: drop, nextBest: drop.map { _ in PlayerID(key: "josh ashby") })
    }

    @Test func nextBestSaysWhoStepsInAndHowFarBelow() {
        #expect(AdvisorText.nextBest(stepIn(drop: 6.66), name: "Josh Ashby") == "Next best: Josh Ashby, 6.7 lower")
        #expect(AdvisorText.nextBest(stepIn(drop: 12), name: "Josh Ashby") == "Next best: Josh Ashby, 12.0 lower")
        #expect(AdvisorText.nextBest(stepIn(drop: -1.24), name: "Josh Ashby") == "Next best: Josh Ashby, 1.2 higher")
        #expect(AdvisorText.nextBest(stepIn(drop: 0.02), name: "Josh Ashby") == "Next best: Josh Ashby, rated the same")
        #expect(AdvisorText.nextBest(stepIn(drop: -0.04), name: "Josh Ashby") == "Next best: Josh Ashby, rated the same")
    }

    @Test func nextBestWithNobodyToStepIn() {
        #expect(AdvisorText.nextBest(stepIn(drop: nil), name: nil) == "Nobody else can step in")
        #expect(AdvisorText.nextBest(stepIn(drop: nil), name: "Josh Ashby") == "Nobody else can step in")
    }

    @Test func alsoNeededNamesTheOtherSlotsInTheOrderGiven() {
        #expect(AdvisorText.alsoNeeded(at: []) == nil)
        #expect(AdvisorText.alsoNeeded(at: [.D_L]) == "Also needed at left back")
        #expect(AdvisorText.alsoNeeded(at: [.D_L, .D_C]) == "Also needed at left back and centre-back")
        #expect(AdvisorText.alsoNeeded(at: [.D_L, .D_C, .ST_C]) == "Also needed at left back, centre-back and striker")
    }

    @Test func nobodyCanPlayOnlyWhereTheSlotHasNoOptions() {
        let option = DepthOption(player: PlayerID(key: "p"), name: "P", squad: .firstTeam, rating: 100, ipFamiliarity: 20,
                                 oopFamiliarity: 20, isSolid: true, unavailable: nil, tier: nil, alsoNeededAt: [],
                                 isBelowCoverShare: false, isStandIn: true, countsAsCover: true)
        func slot(_ options: [DepthOption]) -> SlotDepth {
            SlotDepth(slot: .GK, ipPosition: .goalkeeper, oopPosition: .goalkeeper, options: options, onLoan: [],
                      cover: options.count, standIns: options.count, isThin: options.count < 2, dropToNextBest: nil, nextBest: nil)
        }
        #expect(AdvisorText.nobodyCanPlay(slot([])) == "Nobody can play here")
        #expect(AdvisorText.nobodyCanPlay(slot([option])) == nil)
    }

    @Test func whatCoverCountsWithItsEvidenceNoteInsideTheSentence() {
        #expect(AdvisorText.whatCoverCounts(parameters, basis: .derived)
                == "Cover counts players solid in the slot (familiarity 15 or over in both phases) who rate at least 80% of the first choice there, not injured and not first choice elsewhere; fewer than 2 is thin (this tool's estimate).")
        #expect(AdvisorText.whatCoverCounts(parameters, basis: .carriedOverFM26)
                == "Cover counts players solid in the slot (familiarity 15 or over in both phases) who rate at least 80% of the first choice there, not injured and not first choice elsewhere; fewer than 2 is thin (FM26-era numbers).")
        #expect(AdvisorText.whatCoverCounts(parameters, basis: .fm27Measured) == AdvisorText.whatCoverCounts(parameters))
    }

    @Test func anOptionTooFarBelowTheFirstChoiceIsToldSo() {
        #expect(AdvisorText.belowCoverShare(parameters) == "Under 80% of the first choice: not counted as cover")
        var q = parameters
        q.depthCoverShare = Parameter(0.75, .derived, source: "test")
        #expect(AdvisorText.belowCoverShare(q) == "Under 75% of the first choice: not counted as cover")
        #expect(AdvisorText.whatCoverCounts(q).contains("who rate at least 75% of the first choice there"))
    }

    @Test func whatCoverCounts() {
        #expect(AdvisorText.whatCoverCounts(parameters)
                == "Cover counts players solid in the slot (familiarity 15 or over in both phases) who rate at least 80% of the first choice there, not injured and not first choice elsewhere; fewer than 2 is thin.")
    }

    func progress(_ state: RetrainingProgress.State, start: Int?, latest: Int?, weeks: Double,
                  rate: Double? = nil, toSolid: Int? = nil, expected: Int? = nil) -> RetrainingProgress {
        RetrainingProgress(state: state, start: start, latest: latest, weeks: weeks, gainedPerWeek: rate, weeksToSolid: toSolid,
                           expectedWeeks: expected)
    }

    @Test func aRetrainingBehindItsEstimateSaysSoAndWhatToCheck() {
        #expect(AdvisorText.progress(progress(.behind, start: 1, latest: 4, weeks: 21.1, rate: 0.142, toSolid: 78, expected: 21),
                                     toward: .defenderLeft, parameters: parameters)
                == "Familiarity at left back 1 to 4 in 21 weeks: about 0.1 a week, 78 weeks to solid. That is well behind "
                + "the estimate of about 21 weeks in all: check in the game that he is training there")
        // An estimate does not change what an improving retraining says.
        #expect(AdvisorText.progress(progress(.improving, start: 8, latest: 11, weeks: 3, rate: 1.0, toSolid: 4, expected: 9),
                                     toward: .defenderLeft, parameters: parameters)
                == "Familiarity at left back 8 to 11 in 3 weeks: about 1.0 a week, 4 weeks to solid")
    }

    @Test func aRetrainingNoSlotNeedsSaysSo() {
        #expect(AdvisorText.notNeededForCover(.defenderLeft)
                == "No saved tactic is thin at left back now: this retraining is not needed for cover")
    }

    @Test func progressWords() {
        let p = parameters
        #expect(AdvisorText.progress(progress(.noData, start: nil, latest: nil, weeks: 0), toward: .defenderLeft, parameters: p)
                == "No familiarity recorded yet: it is read at each import")
        #expect(AdvisorText.progress(progress(.improving, start: 8, latest: 11, weeks: 3, rate: 1.0, toSolid: 4),
                                     toward: .defenderLeft, parameters: p)
                == "Familiarity at left back 8 to 11 in 3 weeks: about 1.0 a week, 4 weeks to solid")
        #expect(AdvisorText.progress(progress(.improving, start: 8, latest: 8, weeks: 0.4), toward: .defenderLeft, parameters: p)
                == "Familiarity at left back 8 so far: too early to tell")
        #expect(AdvisorText.progress(progress(.improving, start: 8, latest: 8, weeks: 3, rate: 0), toward: .defenderLeft, parameters: p)
                == "Familiarity at left back 8 so far: too early to tell")
        #expect(AdvisorText.progress(progress(.stalled, start: 9, latest: 9, weeks: 6), toward: .defenderLeft, parameters: p)
                == "Familiarity at left back has not moved from 9 in 6 weeks")
        #expect(AdvisorText.progress(progress(.reached, start: 9, latest: 15, weeks: 6, rate: 1, toSolid: nil),
                                     toward: .defenderLeft, parameters: p)
                == "Solid at left back: familiarity 15")
    }

    @Test func progressRoundsWeeksAndRate() {
        #expect(AdvisorText.progress(progress(.improving, start: 8, latest: 11, weeks: 2.6, rate: 1.153, toSolid: 3),
                                     toward: .striker, parameters: parameters)
                == "Familiarity at striker 8 to 11 in 3 weeks: about 1.2 a week, 3 weeks to solid")
    }

    // MARK: Retraining

    @Test func learnAndLearningNameThePositionInWords() {
        #expect(AdvisorText.learn(.defenderLeft) == "Learn left back")
        #expect(AdvisorText.learn(.defensiveMidfielder) == "Learn defensive midfield")
        #expect(AdvisorText.learning(.defenderLeft) == "Learning left back")
        #expect(AdvisorText.learning(.goalkeeper) == "Learning goalkeeper")
        for position in Position.allCases {
            #expect(AdvisorText.learn(position) == "Learn \(PositionText.plain(position))")
            #expect(!AdvisorText.learn(position).contains("("), "\(position)")
        }
    }

    @Test func aNeedIsItsSlotInWordsThenItsTactic() {
        #expect(AdvisorText.need(RetrainingNeed(tactic: "Sample 4-2-3-1", slot: .D_L)) == "Left back in Sample 4-2-3-1")
        #expect(AdvisorText.need(RetrainingNeed(tactic: "Another", slot: .D_CL)) == "Left centre-back in Another")
        #expect(AdvisorText.need(RetrainingNeed(tactic: "Sample 4-2-3-1", slot: .GK)) == "Goalkeeper in Sample 4-2-3-1")
        // Cover that is advised to leave is named, since Depth still counts it.
        #expect(AdvisorText.need(RetrainingNeed(tactic: "Sample 4-2-3-1", slot: .GK, going: ["Jonny Maxted"]))
                == "Goalkeeper in Sample 4-2-3-1 (not counting Jonny Maxted, whom Player Removal advises moving on)")
        #expect(AdvisorText.need(RetrainingNeed(tactic: "Another", slot: .AM_R, going: ["A", "B", "C"]))
                == "Right attacking midfield in Another (not counting A, B and C, whom Player Removal advises moving on)")
    }

    @Test func coversNamesEachNeedInItsOrder() {
        let a = RetrainingNeed(tactic: "Sample 4-2-3-1", slot: .D_L)
        let b = RetrainingNeed(tactic: "Another", slot: .D_CL)
        let c = RetrainingNeed(tactic: "Third", slot: .WB_L)
        #expect(AdvisorText.covers([]) == nil)
        #expect(AdvisorText.covers([a]) == "Covers left back in Sample 4-2-3-1")
        #expect(AdvisorText.covers([a, b]) == "Covers left back in Sample 4-2-3-1 and left centre-back in Another")
        #expect(AdvisorText.covers([b, a]) == "Covers left centre-back in Another and left back in Sample 4-2-3-1")
        #expect(AdvisorText.covers([a, b, c])
                == "Covers left back in Sample 4-2-3-1, left centre-back in Another and left wing-back in Third")
        // The same need twice is named once.
        #expect(AdvisorText.covers([a, a]) == "Covers left back in Sample 4-2-3-1")
    }

    @Test func alreadyBeingRetrainedNamesTheNeedsOrNothing() {
        let a = RetrainingNeed(tactic: "Sample 4-2-3-1", slot: .D_L)
        let b = RetrainingNeed(tactic: "Another", slot: .GK)
        #expect(AdvisorText.alreadyBeingRetrained([]) == nil)
        #expect(AdvisorText.alreadyBeingRetrained([a]) == "Already being retrained for: left back in Sample 4-2-3-1")
        #expect(AdvisorText.alreadyBeingRetrained([a, b])
                == "Already being retrained for: left back in Sample 4-2-3-1 and goalkeeper in Another")
    }

    func trainingReport(recommending needs: [[RetrainingNeed]] = [], withoutCandidates: [RetrainingNeed] = [],
                        beingRetrained: [RetrainingNeed] = []) -> TrainingReport {
        let recommendations = needs.enumerated().map { index, needs in
            RetrainingRecommendation(
                choice: RetrainingChoice(player: PlayerID(key: "p\(index)"), position: .defenderLeft), name: "P\(index)",
                age: 20, currentFamiliarity: 8, needs: needs, ratingIfLearnt: 100, shareOfFirstChoice: 0.95,
                learnability: 0.7, from: .defenderRight, difficulty: .fluid, weeks: 12, reasons: [], cautions: [],
                basis: .derived)
        }
        return TrainingReport(recommendations: recommendations, needsWithoutCandidates: withoutCandidates,
                              needsBeingRetrained: beingRetrained)
    }

    @Test func nothingRecommendedOnlyWhenTheReportRecommendsNobody() {
        let a = RetrainingNeed(tactic: "Sample 4-2-3-1", slot: .D_L)
        #expect(AdvisorText.nothingRecommended(trainingReport()) == "No retraining is recommended today.")
        #expect(AdvisorText.nothingRecommended(trainingReport(withoutCandidates: [a], beingRetrained: [a]))
                == "No retraining is recommended today.")
        #expect(AdvisorText.nothingRecommended(trainingReport(recommending: [[a]])) == nil)
    }

    @Test func nothingToRecruitTellsNoThinSlotFromThinSlotsAllCovered() {
        let a = RetrainingNeed(tactic: "Sample 4-2-3-1", slot: .D_L)
        let b = RetrainingNeed(tactic: "Sample 4-2-3-1", slot: .GK)
        // No thin slot in any tactic.
        #expect(AdvisorText.nothingToRecruit(trainingReport()) == "No slot is thin.")
        // Thin slots, each with someone recommended for it or already learning it.
        let covered = "Every thin slot has someone learning it or recommended for it."
        #expect(AdvisorText.nothingToRecruit(trainingReport(recommending: [[a]])) == covered)
        #expect(AdvisorText.nothingToRecruit(trainingReport(beingRetrained: [a])) == covered)
        #expect(AdvisorText.nothingToRecruit(trainingReport(recommending: [[a]], beingRetrained: [b])) == covered)
        // A thin slot nobody suits: the list names it, so there is no sentence in its place.
        #expect(AdvisorText.nothingToRecruit(trainingReport(withoutCandidates: [b])) == nil)
        #expect(AdvisorText.nothingToRecruit(trainingReport(recommending: [[a]], withoutCandidates: [b])) == nil)
    }

    @Test func advisedToLeaveSaysPlayerRemovalWouldMoveHimOn() {
        #expect(AdvisorText.advisedToLeave("Keegan Bloom") == "Player Removal advises moving him on.")
    }

    @Test func whatAcceptingAndTurningDownSay() {
        #expect(AdvisorText.nowLearning(name: "Keegan Bloom", position: .defenderLeft)
                == "Keegan Bloom is now learning left back. Set it up in the game as well.")
        #expect(AdvisorText.nowLearning(name: "Alice Archer", position: .goalkeeper)
                == "Alice Archer is now learning goalkeeper. Set it up in the game as well.")
        #expect(AdvisorText.notOfferedAgain(name: "Ewan Clark", position: .defenderLeft)
                == "Ewan Clark will not be offered left back again.")
        #expect(AdvisorText.notOfferedAgain(name: "Ewan Clark", position: .midfielderLeft)
                == "Ewan Clark will not be offered left midfield again.")
    }

    @Test func aRealRecommendationsWordsHaveNoCodes() throws {
        // The planner squad without its second-choice left back, so left back is thin, and a right back to learn it.
        let players = try PlannerFixture.squad().filter { $0.name != PlannerFixture.name(.D_L, "second") } + [
            Player.fixture(name: "Right Back", age: 20, all: 13, attributes: [.versatility: 14, .professionalism: 12],
                           familiarity: [.defenderRight: 20, .defenderLeft: 8], currentAbility: 100,
                           potentialAbility: 120, club: "Oxford City")]
        let report = try Training.report(tactics: [try PlannerFixture.tactic()], players: players, ownClub: "Oxford City",
                                         accepted: [], rejected: [], catalog: try RoleCatalog.fm27(),
                                         profile: try RatingProfile.standard(), parameters: parameters)
        let recommendation = try #require(report.recommendations.first { $0.name == "Right Back" })
        #expect(AdvisorText.learn(recommendation.choice.position) == "Learn left back")
        #expect(AdvisorText.covers(recommendation.needs) == "Covers left back in Sample 4-2-3-1")
        for sentence in [AdvisorText.learn(recommendation.choice.position), AdvisorText.covers(recommendation.needs) ?? ""]
            + recommendation.needs.map(AdvisorText.need) {
            for code in ["(", "_", "D L", "D_L"] {
                #expect(!sentence.contains(code), "\(sentence)")
            }
        }
    }

    @Test func aReasonNamesThePositionInWords() throws {
        // A real Player Removal reason for the planner squad's first-choice left back.
        let players = try PlannerFixture.squad()
        let report = try Removal.report(tactic: try PlannerFixture.tactic(), players: players, ownClub: "Oxford City",
                                        money: .weeklyPounds, history: StartHistory([]),
                                        asOf: Day(year: 2026, month: 11, day: 14)!, retraining: [],
                                        catalog: try RoleCatalog.fm27(), profile: try RatingProfile.standard(),
                                        parameters: parameters)
        let advice = try #require(report.advice.first { $0.player == PlannerFixture.id(.D_L, "first") })
        let sentence = try #require(advice.reasons.map(\.text).first { $0.hasPrefix("In the first eleven") })
        #expect(sentence == "In the first eleven at left back")
        for code in [Position.defenderLeft.rawValue, Position.defenderLeft.tableKey, SlotID.D_L.rawValue, "D L", "("] {
            #expect(!sentence.contains(code), "\(code)")
        }
    }

    @Test func anOpponentReadingIsOneSentenceAndListsWhereLoaneesAre() {
        let day = Day(year: 2026, month: 11, day: 15)!
        func reading(_ away: [String]) -> OpponentReading {
            OpponentReading(club: "Banbury United", day: day, theirTotal: 816, ownTotal: 754, strength: .stronger,
                            awayOnLoanAt: away)
        }
        let plain = "Squad pasted for Banbury United on Sun 15 Nov: their best eleven averages 74.2 ability, yours 68.5, "
            + "which reads as Stronger (this tool's estimate)."
        #expect(AdvisorText.opponentReading(reading([]), on: "Sun 15 Nov") == plain)
        #expect(AdvisorText.opponentReading(reading(["Wallingford"]), on: "Sun 15 Nov")
                == plain + " Left out as away on loan: players at Wallingford.")
        #expect(AdvisorText.opponentReading(reading(["Reading", "Wallingford"]), on: "Sun 15 Nov")
                == plain + " Left out as away on loan: players at Reading and Wallingford.")
        #expect(AdvisorText.opponentReading(reading(["Marlow", "Reading", "Wallingford"]), on: "Sun 15 Nov")
                == plain + " Left out as away on loan: players at Marlow, Reading and Wallingford.")
    }

    @Test func theAbilityBesideAnOpponentIsBothBestElevensAverages() {
        let reading = OpponentReading(club: "Banbury United", day: Day(year: 2026, month: 11, day: 15)!, theirTotal: 816,
                                      ownTotal: 754, strength: .stronger, awayOnLoanAt: ["Wallingford"])
        #expect(AdvisorText.opponentAbility(reading) == "Ability 74.2, yours 68.5")
    }

    @Test func aCarriedReadingNamesTheDayYoursWasMeasuredAndAsksForTheSquadIfItHasChanged() {
        let day = Day(year: 2026, month: 11, day: 15)!
        func reading(_ away: [String]) -> OpponentReading {
            OpponentReading(club: "Banbury United", day: day, theirTotal: 816, ownTotal: 754, strength: .stronger,
                            awayOnLoanAt: away, ownDay: Day(year: 2026, month: 11, day: 25)!)
        }
        let text = "Squad pasted for Banbury United on Sun 15 Nov, against yours on Wed 25 Nov: their best eleven "
            + "averages 74.2 ability, yours 68.5, which reads as Stronger (this tool's estimate)."
        let ask = " Paste their squad again if it has changed."
        #expect(AdvisorText.opponentReading(reading([]), on: "Sun 15 Nov") == text + ask)
        #expect(AdvisorText.opponentReading(reading(["Wallingford"]), on: "Sun 15 Nov")
                == text + " Left out as away on loan: players at Wallingford." + ask)
        let sameDay = OpponentReading(club: "Banbury United", day: day, theirTotal: 816, ownTotal: 754, strength: .stronger,
                                      awayOnLoanAt: [], ownDay: day)
        #expect(AdvisorText.opponentReading(sameDay, on: "Sun 15 Nov")
                == "Squad pasted for Banbury United on Sun 15 Nov, against yours that day: their best eleven averages "
                    + "74.2 ability, yours 68.5, which reads as Stronger (this tool's estimate)." + ask)
    }

    @Test func theTacticalTrainingPassageAndTheUnlearnedTacticLine() {
        #expect(AdvisorText.tacticalTrainingLines == [
            "Keep In-Possession Shape and Pressing Trap at 51 or more for every regular starter, then Line of Engagement. The other five tactical areas matter little (FM27, read from the game's code and simulated).",
            "Letting either fall to 20 cost about 0.07 points a game in tests; raising them to 80 added at most 0.02.",
            "Second-hand, from one small test: at least 8 tactical sessions a month for seniors and none for under-18s, run training yourself, and rest the day after a match.",
            "This app cannot read these values: check them in the game."])
        #expect(AdvisorText.unlearnedTacticLine
                == "A tactic the squad has not learned wins about 10 fewer matches in 100 at first, and learning it wins back about 8 (FM27 measured, one club).")
    }
}
