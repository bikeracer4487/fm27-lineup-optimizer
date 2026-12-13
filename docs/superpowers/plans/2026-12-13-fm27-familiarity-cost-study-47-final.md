# The Familiarity Cost From the Finished Study 47 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The rating charges a position rating what the finished Study 47 measured for a real player, 1.8 times at a striker slot and 0.8 times elsewhere, and Depth's solid cover starts at 12.

**Architecture:** `FamiliarityCost` keeps its curve and gains two sizes; `RatingEngine` multiplies the slot's cost by the size of the slot's in-possession position. One parameter value changes for Depth. Everything else follows from the rating.

**Tech Stack:** Swift 6, Swift Testing, the `LineupEngine` and `LineupApp` packages.

**Spec:** `docs/superpowers/specs/2026-12-13-fm27-familiarity-cost-study-47-final-design.md`

## Global Constraints

- Work on `fm27-native`, in place. Another session's uncommitted edits to `Reporting/AdvisorText.swift` and `AdvisorTextTests.swift` are not this plan's: never stage them.
- The curve: 0 at 20, 0.28 at 15, 0.57 at 10, 0.71 at 5, 0.85 at 1. Sizes: striker 1.8, elsewhere 0.8. Solid: 12.
- Every number in `EngineParameters` with its evidence label and a source naming the Lab's `docs/studies/47-position-ratings-check.md` and `docs/app-findings/2026-12-13-position-rating-cost-real-players.md`.
- `EngineParameters` stays under 1,024 bytes: no new `Parameter`.
- Every rule has a test where it changes an outcome and one where it does not. Test output clean, no warnings.
- Source strings naming `.py` files "(branch customizable-tactics)" are not reworded.
- Nothing from the Lab's folder or the owner's save is committed.

## Review Focus

- A slot that is striker in one phase only: the in-possession position decides, in both phases.
- A natural at a striker slot loses nothing (a size multiplies a cost of 0).
- A size of 0, a negative size or a size that is not a number: the rule is reported by `FitnessModel.problems(in:)` and costs nothing.
- The goalkeeper's position, a goalkeeper outfield and the FM26 reference configuration pay no size (the 594 port cases pass untouched).
- A slot where the cost applies to one phase only pays that phase's cost times the size.

---

### Task 1: The curve's values and the two sizes

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`FamiliarityCost`, `fm27.familiarityCost`)
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (the problem sentence)
- Test: `LineupEngine/Tests/LineupEngineTests/EngineParametersTests.swift`

**Interfaces:**
- Produces: `FamiliarityCost.init(points: [CostPoint], atStriker: Double, elsewhere: Double)`; `init(perPoint:heldAt:)` unchanged in signature, both sizes 1; `let atStriker: Double`, `let elsewhere: Double`; `func size(at position: Position) -> Double` (`atStriker` for `.striker`, `elsewhere` for every other position); `points(at:)` unchanged; `isUsable` also needs both sizes finite and above 0.

- [ ] **Step 1: Failing tests** in `EngineParametersTests`: `familiarityCostFollowsTheMeasuredCurve` expects `points(at:)` 0, 0.112, 0.28, 0.454, 0.57, 0.71, 0.78, 0.85 at 20, 18, 15, 12, 10, 5, 3, 1 (within 1e-9); `theStrikersSlotIsChargedMore` expects `size(at: .striker) == 1.8`, `size(at:) == 0.8` for every other outfield position; `aSlopeAndAFloorStillMakeACost` also expects sizes 1 and 1; `aSizeMustBeAboveNothing` expects `isUsable` false for sizes 0, −1, `.nan`, `.infinity` on either size and true for 1.8 and 0.8; the source test expects the source to contain "Study 47", "47-position-ratings-check.md", "2026-12-13-position-rating-cost-real-players.md" and "Study 44".
- [ ] **Step 2: Run** `swift test --filter EngineParametersTests`. Expected: compile failure on `atStriker`.
- [ ] **Step 3: Implement** the struct, the shipped value and its source; the problem sentence becomes "familiarityCost needs a point or more, each at a different rating from 1 to 20, with a cost of 0 or more, and two sizes above 0".
- [ ] **Step 4: Run** the same filter. Expected: these tests pass (pins elsewhere fail until Task 4).
- [ ] **Step 5: Commit** "Familiarity cost: the finished Study 47's curve for a real player, and a size by slot".

### Task 2: The rating multiplies by the slot's size

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Rating/RatingEngine.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/RatingEngineTests.swift`

**Interfaces:**
- Consumes: `FamiliarityCost.size(at:)`.
- Produces: no new public API. The slot's cost (shared, or one phase's where only one pays) is multiplied by `size(at: assignment.ipPosition)`.

- [ ] **Step 1: Failing tests:** `outOfPositionCostsThatManyPointsOfHisOwnRating` at `.D_CL` with (18, 0.0896), (15, 0.224), (12, 0.3632), (10, 0.456), (5, 0.568), (1, 0.68); `aStrikersSlotCostsOnePointEightTimesTheCurve` (the sample's striker slot, rating 10: 1.026; rating 1: 1.53); `aNaturalAtAStrikersSlotKeepsHisWholeRating`; `theInPossessionPositionDecidesTheSize` (a slot striker in possession and attacking midfield centre out of it pays 1.8 in both phases; the reverse pays 0.8); `halfTheCostIsWhatOnePhaseAtOneCosts` becomes 0.34 (0.8 × 0.425); `aSlotOfOnePositionLosesTheCurvesCostInBothPhases` becomes 0.456; `aRuleTheCheckRejectsCostsNothing` gains two curves with a bad size.
- [ ] **Step 2: Run** `swift test --filter RatingEngineTests`. Expected: the new and changed tests fail on values.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `swift test --filter "RatingEngineTests|RatingReferenceTests"`. Expected: pass, the 594 port cases among them.
- [ ] **Step 5: Commit** "Rating: a striker's slot pays 1.8 times the familiarity cost, other outfield slots 0.8".

### Task 3: Solid from 12, and the sources that quoted the first run

**Files:**
- Modify: `EngineParameters.swift` (`depthSolidFamiliarity` 12 and source; `depthCoverFamiliarity`, `retrainingLinesSource`, `ratingAbilityOffset` sources; doc comments in `RatingEngine.swift` and `FitnessModel.swift` that give the old figures)
- Test: `EngineParametersTests.swift`, `DepthTests.swift`, `RetrainingTrackerTests.swift`, `ShippedLinesTests.swift`

- [ ] **Step 1: Failing tests:** the depth parameters test expects 12 and a source containing "Study 47" and "13 December 2026"; Depth: a rating of 12 in both phases is solid, 11 in either is not; the tracker: a retraining has arrived at 12 on the shipped line, not at 11.
- [ ] **Step 2: Run** the four suites. Expected: fail on 15.
- [ ] **Step 3: Implement** the value and the sources; fit `ratingAbilityOffset` again with `EndToEndTests.theRatingOffsetIsCloseToTheCapturedSquadsFit` and write what the fit gives.
- [ ] **Step 4: Run** the four suites. Expected: pass.
- [ ] **Step 5: Commit** "Depth: solid cover from a position rating of 12".

### Task 4: The engine's pinned outcomes follow

**Files:** the engine tests that pin ratings and outcomes on the captured squad (`PointScaleTests`, `EndToEndTests`, `ShippedLinesTests`, `LineupSelectorTests`'s two shipped-curve tests, any other the run names).

- [ ] **Step 1: Run** `swift test` whole. Each failure is read: a pin that follows the rule is updated to the new outcome; anything else is a finding.
- [ ] **Step 2: Run** `swift test` whole. Expected: every test passes, no warnings.
- [ ] **Step 3:** Run `select`, `plan` and `advise` on the captured squad and compare with the outputs saved before the change.
- [ ] **Step 4: Commit** "Tests follow the finished Study 47's familiarity cost".

### Task 5: The lab tool, the app's tests and sample, the pictures

**Files:** `tools/lab_scoring/Sources/lab-scoring/Study42.swift`, `tools/lab_scoring/fit42.py` (header gains `familiarityCostSizes`); `LineupApp` tests that pin figures; `SampleData.swift` only if the Loans pictures show the Pollock change is no longer needed.

- [ ] **Step 1:** `swift build` in `tools/lab_scoring`. Expected: builds.
- [ ] **Step 2:** `tools/test_app.sh`; update pins that follow the rule. Expected: every test passes.
- [ ] **Step 3:** Draw the pictures, look at Match Selection, Elevens' depth, Training, Scouting's needs and Loans; run the scroll check. Expected: exit 0.
- [ ] **Step 4: Commit** "App: the tests follow the finished Study 47's familiarity cost".

### Task 6: Notes

**Files:** `docs/notes/engine.md`, `docs/notes/app.md`, `docs/notes/history.md`, `docs/notes/plans.md`, `CLAUDE.md` (test counts), the memory note.

- [ ] **Step 1:** Write how the cost works now, what moved on the captured squad, the calls that are the owner's, and what Study 48 was asked.
- [ ] **Step 2: Commit** "Notes, design and plan for the finished Study 47's familiarity cost".
