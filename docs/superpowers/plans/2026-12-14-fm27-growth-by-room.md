# Growth From Room And Age Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A young player's expected growth becomes a share of his room below potential, by age, times the Professionalism factor the engine already has.

**Architecture:** One rule in `Reach.estimate`, read from `EngineParameters.growthPerSeason`, whose steps hold a share instead of points. Ambition and Determination leave the growth (three parameters and two flags go). The sentence keeps its form. Everything that reads a reach follows without change.

**Tech Stack:** Swift 6, Swift Testing, `LineupEngine` only; the app's tests follow moved figures.

**Spec:** `docs/superpowers/specs/2026-12-14-fm27-growth-by-room-design.md`

## Global Constraints

- Shares at Professionalism 20: 0.55 to age 17, 0.46 from 18 to 23, 0.20 from 24 to 26, none after.
- A season's growth = share for his age × Professionalism factor × (potential − ability at that season's start). Never above his ceiling; a stalled player does not grow.
- The Professionalism factor is unchanged (2.4 at 1, 8.2 at 10, 17 at 20, over the rate at 20).
- Every tunable number lives in `EngineParameters` with an evidence label and a source; `EngineParameters` stays under 1 KB.
- Every rule gets a test where it changes an outcome and one where it does not. Test output is clean: no warnings.
- Sentences are the engine's; no view changes.
- Another session's uncommitted one-line edits in `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText.swift` and `LineupEngine/Tests/LineupEngineTests/AdvisorTextTests.swift` (the tactical-training passage) are never staged. Stage this plan's hunks of `AdvisorTextTests.swift` with a patch that leaves that hunk out.
- Source strings naming `.py` files "(branch customizable-tactics)" are not reworded.

## Review Focus

- A player within a point or two of his potential: the sentence must not say "about 0 points a season".
- A player above his potential (room below zero): no negative growth, his ability stays.
- A share outside 0 to 1, or not a number, in the parameters: refused by `FitnessModel.problems`, never used.
- A player past the last step (27 and over): no growth, one entry in `bySeason`.
- A ceiling below his ability after a season's growth: the path stops at the ceiling and `reachesCeiling` is true.

---

### Task 1: The rule

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Reach.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`growthPerSeason`; remove `growthAmbitionAtOne`, `growthDeterminationAtOne`, `growthPersonalityFullFrom`)
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (the growth checks)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift`, `Scouting.swift`, `ScoutingCandidates.swift`, `RenewalWorth.swift` (evidence lists)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Development.swift` (the two trait lines only, so it compiles)
- Test: `LineupEngine/Tests/LineupEngineTests/ReachTests.swift`, `EngineParametersTests.swift`, and the hand-built `ReachEstimate`s in `AdvisorTextTests.swift`, `ScoutingTextTests.swift`, `ScoutingAllTests.swift`, `RemovalTests.swift`, `AdvisorTextCeilingTests.swift`, `ImportanceRulesTests.swift`, `RenewalWorthTests.swift`, `LineupApp/Tests/LineupAppCoreTests/RemovalPresentationTests.swift`

**Interfaces:**
- Produces: `GrowthStep(upToAge: Int, share: Double)`; `ReachEstimate` without `ambitionSlows` and `determinationSlows` (its memberwise `init` loses those two labels); `EngineParameters` without the three personality parameters. `seasonGrowth`, `bySeason`, `nextSeasonGrowth`, `growthFallsLater`, `professionalismHoldsBack`, `ceiling`, `reachesCeiling` keep their names and meanings.

- [ ] **Step 1: Write the failing tests** in `ReachTests.swift`, replacing the tests of the age steps, the two worked players, `ambitionAndDeterminationCountOnlyBelowTen`, `aFactorOfOneChangesNothing`, `growthFallsLaterOnlyWhenALaterSeasonsStepIsLower` and `anAmbitionOrDeterminationThatSlowsGrowthIsNamed`. The suite's `estimate()` defaults stay (age 16, Professionalism 20, ability 55, potential 140: room 85).

```swift
@Test func aSeasonsGrowthIsTheShareOfHisRoomForHisAge() throws {
    for (age, share) in [(16, 0.55), (17, 0.55), (18, 0.46), (23, 0.46), (24, 0.20), (26, 0.20)] {
        let result = try estimate(age: age)
        #expect(abs(result.seasonGrowth - share * 85) < 1e-9, "age \(age)")
        #expect(abs(result.bySeason[1] - (55 + share * 85)) < 1e-9, "age \(age)")
    }
    let old = try estimate(age: 27)
    #expect(old.seasonGrowth == 0)
    #expect(old.bySeason == [55])
    #expect(try estimate(age: 26).bySeason.count == 2)
}

@Test func growthFollowsHisRoomNotHisAbility() throws {
    let narrow = try estimate(age: 21, ability: 100, potential: 120)
    let wide = try estimate(age: 21, ability: 100, potential: 140)
    #expect(abs(wide.seasonGrowth - 2 * narrow.seasonGrowth) < 1e-9)
    let lower = try estimate(age: 21, ability: 60, potential: 80)
    #expect(abs(lower.seasonGrowth - narrow.seasonGrowth) < 1e-9)
}

@Test func eachSeasonTakesItsShareOfTheRoomThatIsLeft() throws {
    let result = try estimate(age: 24, ability: 100, potential: 200)
    #expect(result.bySeason.count == 4)
    for (got, want) in zip(result.bySeason, [100, 120, 136, 148.8]) { #expect(abs(got - want) < 1e-9) }
}

@Test func theDesignsTwoWorkedPlayers() throws {
    let young = try estimate(age: 16, professionalism: 13, ability: 53, potential: 114)
    #expect(abs(young.seasonGrowth - 21.4) <= 0.05)
    let older = try estimate(age: 24, professionalism: 13, ability: 105, potential: 145)
    #expect(abs(older.seasonGrowth - 5.1) <= 0.05)
    #expect(abs(older.reach - 118.4) <= 0.05)
}

@Test func professionalismIsReadOffStraightLines() throws {
    let rates: [Int: Double] = [1: 2.4, 5: 2.4 + 5.8 * 4 / 9, 10: 8.2, 15: 12.6, 20: 17]
    for (level, rate) in rates {
        let result = try estimate(age: 21, professionalism: level)
        #expect(abs(result.seasonGrowth - 0.46 * 85 * rate / 17) < 1e-9, "Professionalism \(level)")
    }
}

@Test func ambitionAndDeterminationDoNotMoveHisGrowth() throws {
    let base = try estimate(age: 21, ambition: 10, determination: 10)
    for level in [1, 5, 20] {
        #expect(try estimate(age: 21, ambition: level).bySeason == base.bySeason, "Ambition \(level)")
        #expect(try estimate(age: 21, determination: level).bySeason == base.bySeason, "Determination \(level)")
    }
}

@Test func growthFallsLaterWheneverALaterSeasonStillGrows() throws {
    for age in [16, 18, 23, 25] { #expect(try estimate(age: age).growthFallsLater, "age \(age)") }
    for age in [26, 27] { #expect(try !estimate(age: age).growthFallsLater, "age \(age)") }
    #expect(try !estimate(age: 18, ability: 100, potential: 100).growthFallsLater)
}

@Test func aPlayerAboveHisPotentialDoesNotShrink() throws {
    let above = try estimate(age: 18, ability: 120, potential: 100)
    #expect(above.seasonGrowth == 0)
    #expect(above.bySeason.allSatisfy { $0 == 120 })
}
```

Update `nextSeasonGrowthIsTheFirstSeasonsStep` to the new figures (age 19: `0.46 * 85`; ability 100, potential 102: `0.46 * 2`), and `reachIsNeverAbovePotentialNorBelowToday` so its last case expects every season at or under 100 and above 95 (no ceiling under his potential there, so `reachesCeiling` is false). In the ceiling tests (from "MARK: The ceiling") change only expected figures that came from the old steps. In `EngineParametersTests.swift` replace the tests of the three removed parameters and of `points` with:

```swift
@Test func aGrowthShareOutsideNoneToAllIsAProblem() {
    for bad in [-0.1, 1.1, Double.nan] {
        var q = EngineParameters.fm27
        q.growthPerSeason = Parameter([GrowthStep(upToAge: 17, share: bad)], .derived, source: "test")
        #expect(FitnessModel.problems(in: q).contains { $0.hasPrefix("growthPerSeason at up to age 17 is") })
    }
    for fine in [0.0, 1.0] {
        var q = EngineParameters.fm27
        q.growthPerSeason = Parameter([GrowthStep(upToAge: 17, share: fine)], .derived, source: "test")
        #expect(!FitnessModel.problems(in: q).contains { $0.hasPrefix("growthPerSeason") })
    }
}

@Test func theShippedGrowthSharesAreTheSavesAndMeasured() {
    let steps = EngineParameters.fm27.growthPerSeason
    #expect(steps.value == [GrowthStep(upToAge: 17, share: 0.55), GrowthStep(upToAge: 23, share: 0.46),
                            GrowthStep(upToAge: 26, share: 0.20)])
    #expect(steps.evidence == .fm27Measured)
    #expect(steps.source.contains("docs/Research/fm27-development-in-the-save.md"))
}
```

- [ ] **Step 2: Run to see them fail**

Run: `cd LineupEngine && swift build --build-tests 2>&1 | tail -20`
Expected: does not compile (`GrowthStep` has no `share`).

- [ ] **Step 3: Implement**

- `GrowthStep`: `public let share: Double`, `init(upToAge:share:)`, doc "a player up to `upToAge` gains `share` of his room below potential a season, at Professionalism 20".
- `Reach.estimate`: `personality` is `professionalismFactor` alone. A season's growth at `age` from `ability` is `step.share * personality * max(0, potential - ability)`. `seasonGrowth` is that for today. `bySeason` appends `min(ceiling, last + growth(age, from: last))`, never below today's ability. `growthFallsLater`: walk the same seasons with no ceiling and say whether any later season's growth is under `seasonGrowth`. Remove `personalityFactor`, `ambitionSlows`, `determinationSlows`.
- `EngineParameters`: `growthPerSeason` = the three shares, `.fm27Measured`, source: "the owner's save, docs/Research/fm27-development-in-the-save.md section 9: 70 players' growth over 2030/31 as a share of their room below potential by age, times the Professionalism factor (each predicted from the other 69: R² 0.80, mean error 2.9 points; the first half of 2031/32, not fitted on: R² 0.65, mean error 2.8); docs/superpowers/specs/2026-12-14-fm27-growth-by-room-design.md". Remove the three personality parameters from the struct, its `init` and `fm27`. In `growthProfessionalismRates`' source add that the save agrees with the curve (same document).
- `FitnessModel.problems`: a share must be finite and within 0 to 1: "growthPerSeason at up to age 17 is 1.1, not between 0 and 1". Remove the checks of the three removed parameters.
- Evidence lists: drop the three removed parameters.
- `AdvisorText+Development.growthWorking`: drop the two lines that name Ambition and Determination.
- Hand-built `ReachEstimate`s in the tests listed: drop the two labels.

- [ ] **Step 4: Run the suites named**

Run: `cd LineupEngine && swift test --filter "ReachTests|EngineParametersTests" 2>&1 | tail -15`
Expected: every test of the two suites passes; no warnings.

- [ ] **Step 5: Commit** (`Reach.swift`, the parameters, `FitnessModel.swift`, the evidence lists, the text file, the tests; `AdvisorTextTests.swift` by patch without the other session's hunk)

---

### Task 2: The sentence

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Development.swift` (`growthWorking`, `points`)
- Test: `LineupEngine/Tests/LineupEngineTests/AdvisorTextTests.swift`, `ReachTests.swift`

**Interfaces:**
- Consumes: Task 1's `ReachEstimate`.
- Produces: `AdvisorText.reachWorking(_:)` with the same signature.

The new rule can never expect more than his room, so "His potential is the limit." can no longer be said, and his path nears his potential without landing on it.

- [ ] **Step 1: Write the failing tests** (in `AdvisorTextTests.swift`, replacing the tests of "His potential is the limit." and of the named Ambition and Determination; `working(age:)` there is a player of 70 and 130 with Professionalism 12 under `fm27WithoutCeiling`):

```swift
@Test func theWorkingGivesHisGrowthThisSeasonAndWhereItLeads() throws {
    // 0.46 x (10.0 / 17) x 60 = 16.2 at 20; three seasons at 24.
    #expect(try working(age: 20).hasPrefix("Ability 70, potential 130. At 20 with Professionalism 12 this tool expects about "
        + "16 points a season now, fewer later: could reach about 119."))
    #expect(try working(age: 26).hasPrefix("Ability 70, potential 130. At 26 with Professionalism 12 this tool expects about "
        + "7 points a season: could reach about 77."))
}

@Test func ambitionAndDeterminationAreNotNamedInTheWorking() throws {
    let player = Player.fixture(age: 19, attributes: [.professionalism: 15, .ambition: 3, .determination: 2],
                                currentAbility: 60, potentialAbility: 190)
    let text = AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: .fm27WithoutCeiling))
    #expect(text.contains("with Professionalism 15 this tool"))
    #expect(!text.contains("Ambition") && !text.contains("Determination"))
}

@Test func growthUnderHalfAPointIsSaidAsLessThanOne() throws {
    let near = Player.fixture(age: 24, attributes: [.professionalism: 12, .ambition: 10, .determination: 10],
                              currentAbility: 128, potentialAbility: 130)
    #expect(AdvisorText.reachWorking(try Reach.estimate(for: near, parameters: .fm27WithoutCeiling))
        .hasPrefix("Ability 128, potential 130. At 24 with Professionalism 12 this tool expects less than 1 point a season: "))
    let more = Player.fixture(age: 24, attributes: [.professionalism: 12, .ambition: 10, .determination: 10],
                              currentAbility: 120, potentialAbility: 130)
    #expect(AdvisorText.reachWorking(try Reach.estimate(for: more, parameters: .fm27WithoutCeiling))
        .contains("expects about 1 point a season now, fewer later"))
}

@Test func aReachThatRoundsToHisPotentialIsSaidAsHisPotential() throws {
    let close = Player.fixture(age: 16, attributes: [.professionalism: 20, .ambition: 10, .determination: 10],
                               currentAbility: 100, potentialAbility: 110)
    #expect(AdvisorText.reachWorking(try Reach.estimate(for: close, parameters: .fm27WithoutCeiling))
        .contains(": could reach his potential."))
    #expect(try working(age: 24).contains(": could reach about "))
}
```

Work the expected figures out again from the rule before running, and correct any that the arithmetic does not give (the rule is the authority, not these numbers).

- [ ] **Step 2: Run to see them fail**

Run: `cd LineupEngine && swift test --filter AdvisorTextTests 2>&1 | tail -20`
Expected: the new tests fail on the sentences.

- [ ] **Step 3: Implement** in `growthWorking`:
- a growth that rounds to 0 is "less than 1 point a season", with no "now, fewer later";
- "now, fewer later" as before, when `growthFallsLater`;
- the ending is ": could reach his potential." when his reach rounds to his potential or more, else ": could reach about N.";
- remove the "His potential is the limit." branch;
- the Professionalism sentence ("At his Professionalism this tool expects …; mentoring could change that.") stays, after "could reach about N." only, with the same rate words.
Update the doc comment's example to the rule's figures.

- [ ] **Step 4: Run**

Run: `cd LineupEngine && swift test --filter "AdvisorTextTests|ReachTests|AdvisorTextCeilingTests" 2>&1 | tail -15`
Expected: pass, no warnings.

- [ ] **Step 5: Commit**

---

### Task 3: Follow the moved figures

**Files:**
- Test: whatever the two full suites show (expected: `EndToEndTests`, `DevelopmentTests`, `RemovalTests`, `LoanOut*Tests`, `LoanRecord*Tests`, `Scouting*Tests`, `Contracts*`/`RenewalWorth*`, and the app's presentation tests that quote reach sentences).

**Interfaces:**
- Consumes: Tasks 1 and 2. Produces nothing new.

- [ ] **Step 1: Run the engine suite**

Run: `cd LineupEngine && swift test 2>&1 | tail -40` (to a file in the scratchpad; read its tail)
Expected: failures only where a figure, an order or a verdict follows the growth.

- [ ] **Step 2: For each failure, decide which it is.** A figure that follows the rule: work it out from the rule and correct the expectation. A test whose scenario no longer sets up what its name says (a player meant to out-grow a rival, a loan meant to be judged on match points): change the scenario's inputs so the name is true again, not the assertion. Anything else is a fault: use superpowers:systematic-debugging.

- [ ] **Step 3: Run the engine suite again.** Expected: all pass, no warnings.

- [ ] **Step 4: Run the app's suite**

Run: `tools/test_app.sh 2>&1 | tail -40`
Expected: failures only in quoted sentences and figures; correct them as in Step 2; run again until all pass with no warnings.

- [ ] **Step 5: The captured squad.** Run `advise` on the captured squad (`docs/notes/commands.md`) before and after (the commit before Task 1 against the head) and note which verdicts moved, for the history entry.

- [ ] **Step 6: Commit**

---

### Task 4: Notes

**Files:**
- Modify: `docs/notes/engine.md` (young players' reach; the parameter count), `docs/notes/history.md` (entry), `docs/notes/plans.md` (line), `docs/notes/proposed-changes-from-research.md` (P43 built), `docs/Research/fm27-development-in-the-save.md` (section 9: the fit with the app's Professionalism curve), `CLAUDE.md` (test counts)

- [ ] **Step 1:** Write each, with the counts the last runs gave.
- [ ] **Step 2:** Commit.
