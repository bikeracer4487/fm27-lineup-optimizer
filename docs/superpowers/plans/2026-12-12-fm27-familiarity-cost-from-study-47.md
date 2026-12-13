# The Familiarity Cost from Study 47 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The engine charges a position rating what FM27 Match Lab Study 47 measured, shared evenly between a slot's two phases, and Depth's solid line returns to 15.

**Architecture:** `FamiliarityCost` holds a curve of `CostPoint`s (rating, attribute points) in place of a slope and a floor. `RatingEngine.rating(for:in:)` works out one cost for the slot (the mean of its two positions' costs) and reads it on each phase's own rating. Every screen follows because all of them rate through `RatingEngine`.

**Tech Stack:** Swift 6, Swift Testing, Foundation only (`LineupEngine/`); the app (`LineupApp/`) changes only where its tests pin a figure.

**Spec:** `docs/superpowers/specs/2026-12-12-fm27-familiarity-cost-from-study-47-design.md`

## Global Constraints

- The curve, in attribute points at a position rating: 20 → 0, 15 → 0.30, 10 → 1.04, 5 → 1.24, 1 → 1.28; straight lines between; held at the end values outside 1...20.
- `depthSolidFamiliarity` is 15; `depthCoverFamiliarity` stays 1; `outOfPositionBelow` stays 10.
- The goalkeeper's position, a goalkeeper at an outfield position, and the FM26 reference configuration keep the carried-over steps in each phase. The port check (`RatingReferenceTests`, 594 cases) must pass untouched.
- Every tunable number is in `EngineParameters` with an evidence label and a source; `EngineParameters` stays under 1 KB (its test).
- Every rule has a test where it changes an outcome and one where it does not. Test output is clean: no build warnings.
- The same inputs give the same lineup: sums run in a fixed order.
- The working tree holds another session's uncommitted edit to `Reporting/AdvisorText.swift` and `AdvisorTextTests.swift` (the tactical-training sentence). Never stage it: add files by name, and if one of those two files must change, stage only this plan's hunks.
- Nothing from the Lab's `runs/` or the owner's save is committed.

## Review Focus

- A rating between the measured levels (12): the cost is on the straight line from 10 to 15, 0.744. Task 1.
- A rating outside 1...20 reaching the curve (0, 21): held at 1.28 and 0, no trap. Task 1.
- A curve the check rejects (empty, two points at one rating, a negative or non-finite cost, a rating outside 1...20): costs nothing and `FitnessModel.problems(in:)` names `familiarityCost`. Task 1.
- A slot whose two positions are the same: both phases lose the curve's cost, exactly as before the sharing. Task 2.
- A slot with one phase rated nothing (base 0): that phase's factor is 1 and the other still loses the shared cost. Task 2.

---

### Task 0: Keep the figures from before

**Files:** none in the repository; output goes to the session scratchpad.

- [ ] **Step 1:** From `LineupEngine/`, run the `select`, `plan` and `advise` commands of `docs/notes/commands.md` on the captured squad and save each output as `before-select.txt`, `before-plan.txt`, `before-advise.txt` in the scratchpad. Expected: three non-empty files, exit 0.

### Task 1: The cost is a curve

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`FamiliarityCost`, lines 12-30; the `familiarityCost` value and source, about line 828)
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (the `familiarityCost` problem sentence, about line 146)
- Modify: `tools/lab_scoring/Sources/lab-scoring/Study42.swift:101-102`, `tools/lab_scoring/fit42.py:56`
- Test: `LineupEngine/Tests/LineupEngineTests/EngineParametersTests.swift`, `RatingEngineTests.swift`

**Interfaces:**
- Produces: `FamiliarityCost.init(points: [CostPoint])` (x is the position rating); `FamiliarityCost.init(perPoint: Double, heldAt: Int)`, kept, building the two-point curve `[(heldAt, perPoint × (20 − heldAt)), (20, 0)]`; `let points: [CostPoint]`; `func points(at rating: Int) -> Double` via `FitnessModel.cost(_:at:)`; `var isUsable: Bool` (not empty; every rating in 1...20 and distinct; every cost finite and ≥ 0). `perPoint` and `heldAt` are no longer stored.

- [ ] **Step 1: Write the failing tests** in `EngineParametersTests`, replacing `familiarityCostFollowsTheLineAndIsHeldAtFive` and the value line of `familiarityCostIsMeasuredAndNamesItsStudies`:

```swift
@Test(arguments: [(20, 0.0), (18, 0.12), (15, 0.30), (12, 0.744), (10, 1.04), (5, 1.24), (3, 1.26), (1, 1.28), (0, 1.28), (21, 0.0)])
func familiarityCostFollowsTheMeasuredCurve(_ rating: Int, _ points: Double) {
    #expect(abs(EngineParameters.fm27.familiarityCost.value.points(at: rating) - points) < 1e-9)
}

@Test(arguments: [(20, 0.0), (15, 0.25), (5, 0.75), (1, 0.75)])
func aSlopeAndAFloorStillMakeACost(_ rating: Int, _ points: Double) {
    #expect(abs(FamiliarityCost(perPoint: 0.05, heldAt: 5).points(at: rating) - points) < 1e-12)
}

@Test func familiarityCostIsMeasuredAndNamesItsStudies() {
    let p = EngineParameters.fm27.familiarityCost
    #expect(p.value == FamiliarityCost(points: [CostPoint(x: 20, points: 0), CostPoint(x: 15, points: 0.30),
        CostPoint(x: 10, points: 1.04), CostPoint(x: 5, points: 1.24), CostPoint(x: 1, points: 1.28)]))
    #expect(p.evidence == .fm27Measured)
    for study in ["Study 47", "Study 35", "Study 38", "Study 44"] { #expect(p.source.contains(study)) }
}
```

  In `RatingEngineTests.aRuleTheCheckRejectsCostsNothing`, run the same three expectations over four rejected curves: `FamiliarityCost(points: [])`, two points at rating 10, a cost of −1, a point at rating 21 (and keep `perPoint: -1`).

- [ ] **Step 2:** Run `cd LineupEngine && swift test --filter "EngineParametersTests|RatingEngineTests"`. Expected: does not build (`init(points:)` missing).
- [ ] **Step 3: Implement** `FamiliarityCost` as in Interfaces; set `EngineParameters.fm27.familiarityCost` to the five points, `.fm27Measured`, the source saying: Study 47 on FM27 27.2, read on 12 December 2026 at 24,639 of 25,920 replays with the position arms complete (ten outfield starters at 15, 10, 5 and 1 in their slots cost 0.30, 1.04, 1.24 and 1.28 attribute points a player, SE 0.06); the owner's 24 saved line-ups fit it at 1.06 of its size (SE 0.25) against 1.76 for the earlier 0.05 a point held at 5; Studies 35 and 38 on 27.1, one man at a time, measured about 60% of it; Study 44's sizes up to 0.075 a point played the same in play and smaller ones lost; ratings 11 to 14 and 2 to 4 not measured, straight lines this design's call; the design's path. Reword the `FitnessModel` sentence to "familiarityCost needs a point or more, each at a different rating from 1 to 20, with a cost of 0 or more". In the tool, write `"familiarityCostAt"` as the costs at 15, 10, 5 and 1 and print those in `fit42.py`.
- [ ] **Step 4:** Run the same filter, then `cd tools/lab_scoring && swift build`. Expected: the two suites pass except tests that pin a rating under the old cost (note them for Task 4); the tool builds with no warning.
- [ ] **Step 5: Commit** the five files by name: "Familiarity cost: the curve Study 47 measured, in place of 0.05 a point held at 5" with the why.

### Task 2: The two phases share the cost

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Rating/RatingEngine.swift` (`rating(for:in:)`, `phaseRating`, `familiarityFactor`, their comments)
- Test: `LineupEngine/Tests/LineupEngineTests/RatingEngineTests.swift`

**Interfaces:**
- Consumes: `FamiliarityCost.points(at:)`, `isUsable`.
- Produces: no new public name. `PhaseRating.familiarityFactor` now means: where the cost applies to both phases (configuration uses the cost, neither position is the goalkeeper's, the player is no goalkeeper), `max(0, 1 − c × (1 − lowered / base))` with `c` the mean of the two positions' costs and `lowered`, `base` the phase's own; 1 where `c` is 0 or `base` is 0. Otherwise each phase as before: the steps in goal or for a goalkeeper, the phase's own cost at an outfield position.

- [ ] **Step 1: Write the failing tests**, replacing `theCostFallsOnThePhaseItBelongsTo`:

```swift
@Test func theTwoPhasesShareTheCostEvenly() throws {
    // AM_L slot: in possession AM (L), out of possession M (L)
    let s = try slot(.AM_L)
    let ipLow = try engine.rating(for: Player.fixture(familiarity: [aml: 1, ml: 20]), in: s)
    let oopLow = try engine.rating(for: Player.fixture(familiarity: [aml: 20, ml: 1]), in: s)
    let both = try engine.rating(for: Player.fixture(familiarity: [aml: 20, ml: 20]), in: s)
    #expect(ipLow.inPossession.familiarityFactor < 1 && ipLow.outOfPossession.familiarityFactor < 1)
    #expect(abs(ipLow.value - oopLow.value) < 1e-9 && ipLow.value < both.value)
    #expect(ipLow.inPossession.familiarity == 1 && ipLow.outOfPossession.familiarity == 20)
}

@Test func halfTheCostIsWhatOnePhaseAtOneCosts() throws {
    // 0.64 attribute points: the mean of 1.28 and 0, read on each phase's own rating
    let s = try slot(.AM_L), p = Player.fixture(familiarity: [aml: 20, ml: 1])
    let natural = try engine.rating(for: Player.fixture(familiarity: [aml: 20, ml: 20]), in: s)
    let lowered = try engine.rating(for: oneLower(Player.fixture(familiarity: [aml: 20, ml: 20])), in: s)
    #expect(abs(try engine.rating(for: p, in: s).value - (natural.value - 0.64 * (natural.value - lowered.value))) < 1e-9)
}

@Test func aSlotOfOnePositionLosesTheCurvesCostInBothPhases() throws {
    let s = try slot(.D_CL), natural = Player.fixture(familiarity: [dc: 20])
    let base = try engine.rating(for: natural, in: s).value, lowered = try engine.rating(for: oneLower(natural), in: s).value
    #expect(abs(try engine.rating(for: Player.fixture(familiarity: [dc: 10]), in: s).value - (base - 1.04 * (base - lowered))) < 1e-9)
}

@Test func aPhaseRatedNothingLosesNothingAndTheOtherStillPays() throws
```

  The last: a player whose attributes rate 0 at the slot's out-of-possession position but not in possession (build him from the profile's position weights, or use a test profile), familiarity 1 in both; expect the out-of-possession factor 1.0 and the in-possession factor below 1. Change `theFeetAreLeftAloneWhenTheCostIsRead`'s 0.5 to 1.04. Leave `theReferenceKeepsTheStepsInEachPhase` and the goalkeeper tests as they are.

- [ ] **Step 2:** Run `swift test --filter RatingEngineTests`. Expected: the new tests fail (`ipLow.outOfPossession.familiarityFactor` is 1).
- [ ] **Step 3: Implement** in `rating(for:in:)`: score both phases, decide once whether the shared cost applies, pass each phase its cost. Keep the fixed order of sums. Rewrite the doc comments on `familiarityFactor` and `RatingConfiguration.usesFamiliarityCost` to say the cost is the slot's.
- [ ] **Step 4:** Run `swift test --filter "RatingEngineTests|RatingReferenceTests"`. Expected: pass, the 594 reference cases untouched.
- [ ] **Step 5: Commit** the two files: "Rating: a slot's two phases share the familiarity cost evenly" with Study 47's phase arms as the why.

### Task 3: Depth's solid line back to 15, and the sources

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`depthCoverFamiliarity`, `depthSolidFamiliarity`, `retrainingLinesSource`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Depth.swift` (comments that give the date and figures)
- Test: `LineupEngine/Tests/LineupEngineTests/EngineParametersTests.swift:335-345` and the Depth, Training, Scouting, Development, RetrainingTracker tests that pin 10

- [ ] **Step 1: Write the failing test:** `EngineParameters.fm27.depthSolidFamiliarity.value == 15`, its source contains "Study 47" and "12 December 2026"; `depthCoverFamiliarity.value == 1` and its source contains "Study 47".
- [ ] **Step 2:** Run `swift test --filter EngineParametersTests`. Expected: FAIL on the value 10.
- [ ] **Step 3: Implement:** value 15, evidence `.fm27Measured`, source "FM27 Match Lab, Study 47: a position rating of 15 costs 0.30 attribute points and one of 10 costs 1.04, nearly a stranger's 1.28, so 10 (the line from 2 December 2026, when Studies 35 and 38 put 10 at 0.5) was laxer than the game; the owner's choice of 12 December 2026". `depthCoverFamiliarity`'s source: any outfield player covers any outfield slot for 1.28 attribute points or less (Study 47; a rating of 5 costs 1.24), the owner's choice of 2 December 2026 kept. `retrainingLinesSource`: after "0.75 attribute points" add "(1.28 by Study 47, 12 December 2026)" unless a test pins the string whole, in which case leave it and say so in the history entry.
- [ ] **Step 4:** Run `swift test --filter "EngineParametersTests|Depth|Training|Scouting|Development|Retraining"`. Fix each test that pinned 10 as the solid line by reading its intent: a test about the line moves to 15 and 14; a test about something else gets a player solid at 15. Expected: pass.
- [ ] **Step 5: Commit** by name: "Depth: solid cover from 15 again" with the why.

### Task 4: The whole engine suite, and what moves on the captured squad

**Files:** whichever engine tests pin a rating, a lineup or an advisor's verdict under the old cost (`EndToEndTests` and the advisors' captured-squad tests are the likely ones); `LineupEngine/Tests/LineupEngineTests/Support/SpecialistParameters.swift` only if it no longer builds.

- [ ] **Step 1:** Run `cd LineupEngine && swift test 2>&1 | tail -80` (about three minutes; check `uptime` first, a Lab study is running and slows it). List every failure.
- [ ] **Step 2:** For each failure decide which it is: (a) a pinned figure that follows from the new cost: update the figure, and write down the player and the before and after for the report; (b) a scenario whose point was something else and which the new cost upset: restore the scenario's intent (usually `withSpecialists()` or a familiarity of 20), not the figure; (c) a real fault in Tasks 1 to 3: fix the code. Never loosen an assertion to make it pass.
- [ ] **Step 3:** Run the three commands of Task 0 again into `after-*.txt` and `diff` each against its `before-*.txt`. Write, for the owner: who enters and leaves the eleven and each planned fixture, which slots turn thin on Depth, and which advisor verdicts change (Training, Removal, Loans, Scouting), with names and figures.
- [ ] **Step 4:** Run `swift test` whole. Expected: every test passes, no warning.
- [ ] **Step 5: Commit** the tests by name: "Tests follow the familiarity cost from Study 47".

### Task 5: The app

**Files:** `LineupApp/Tests/**` where a figure is pinned; no view and no Core logic is expected to change.

- [ ] **Step 1:** Run `tools/test_app.sh` from the repository root. List every failure and sort each as in Task 4 Step 2.
- [ ] **Step 2:** Fix them; run `tools/test_app.sh` again. Expected: every test passes.
- [ ] **Step 3:** Draw the pictures (the command in `CLAUDE.md`) and look at Match Selection, Elevens, Depth, Training, Player Removal, Loans and Scouting, light and dark, for a figure or sentence the change made wrong or a layout a longer list broke. No screen's layout changed, so the scroll check is run only if Depth's or Training's lists grew.
- [ ] **Step 4: Commit** the app's tests by name.

### Task 6: Notes

**Files:** `docs/notes/engine.md` (Rating profiles or Selection where the familiarity cost is described; Advisors where Depth's line is given; the test count), `docs/notes/app.md` (pictures checked), `docs/notes/history.md` (the entry: what the owner asked, the study's figures, what moved on the real squad, this design's calls and what is not settled), `docs/notes/plans.md` (one line), `CLAUDE.md` (test counts, only if they changed).

- [ ] **Step 1:** Write them. The history entry lists, as the owner's to change: the straight lines between measured ratings, the even share between phases, the solid line at 15, and that the size is ten men at once on 27.2 (Studies 35 and 38 measured about 60% of it one man at a time on 27.1). It also records that the source must be checked against the Lab's page once Study 47 is written up.
- [ ] **Step 2: Commit** the notes with the design and this plan.

### After the tasks

Offer to install the app (`tools/build_app.sh`); this change touches no view, so the optimized run is the last test run. Then look at every unpushed commit, push `fm27-native`, and move `main` forward (`git fetch . fm27-native:main && git push origin main`).
