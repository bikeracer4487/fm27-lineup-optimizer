# Scouting judges every slot a candidate could be trained for: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A pasted candidate is rated at every slot the game would let him train for. First XI, Second XI and Others read his rating today (familiarity cost included); Future Starter and Reach read his rating once retrained to natural at slots he is under solid at, with the weeks of retraining.

**Architecture:** The engine's `Scouting.slotsToday` stops filtering by `Depth.isOwnSlot` (through a new candidates-only function; `playableSlots` keeps its filter for Contracts and prospects). `CandidateSlot` gains `isPlayable`, `needsRetraining`, `ratingIfNatural` and `retraining`; the reach is grown from `ratingIfNatural` where `needsRetraining`. New sentences live in `AdvisorText+Scouting`; Core passes the owner's retraining paces and shows the engine's choice of other slots.

**Tech Stack:** Swift 6, Swift Testing, SwiftUI (no view changes expected).

**Spec:** `docs/superpowers/specs/2026-12-16-fm27-scouting-every-slot-design.md`

## Global Constraints

- No silent defaults: a missing familiarity is an error naming the player and the position (`RatingError.missingFamiliarity`).
- No new tunable number. Lines used: `outOfPositionBelow` (10), `depthSolidFamiliarity` (12), natural is 20.
- Every rule gets a test where it changes an outcome and one where it does not.
- Same inputs, same report: slots in the tactic's order, sums in a fixed order.
- Every sentence is the engine's (`AdvisorText`), shown as written by Core; a view holds no `if` about data.
- Only pasted candidates change: Contracts, `Scouting.prospects`, Depth, the elevens, the squad's outlooks and the retraining screen read as before.
- Test output clean: no build warnings.

## Review Focus

1. A goalkeeper candidate: judged only at the goalkeeper's slot; an outfield candidate never at it.
2. A candidate already listed today at a slot he is solid at (12 to 19): his reach, lists and lines are unchanged.
3. A slot where a position's retraining has no estimate (an inversion): the line says no estimate, the candidate is still judged and listed.
4. The league-points order: a candidate's figure comes only from slots he is playable at, so a slot at familiarity 1 never tops it.
5. A paste of a few hundred players: judging every slot must not make the Scouting tab noticeably slower (rivals per slot computed once per report, not per candidate).

Tests for each are named in the owning task.

---

### Task 1: Every slot for candidates, today

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/ScoutingCandidates.swift` (`CandidateSlot`, `slotsToday`, `with(later:against:)`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Scouting.swift` (add `trainableSlots` beside `playableSlots`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/RetrainingOptions.swift` (use the shared natural rating)
- Test: `LineupEngine/Tests/LineupEngineTests/ScoutingCandidatesTests.swift`

**Interfaces:**
- Produces:
  - `extension RatingEngine { func ratingIfNatural(for player: Player, in assignment: SlotAssignment) throws -> Double }`: the slot's two positions set to 20, everything else as it is; `RetrainingOptions` calls it in place of its private `asNatural` path.
  - `Scouting.trainableSlots(for: Player, assignments: [SlotAssignment], engine: RatingEngine, parameters: EngineParameters) throws -> [(assignment: SlotAssignment, ip: Int, oop: Int, rating: Double)]`: every slot the game lets him train for (goal iff `RatingEngine.isGoalkeeper(player, parameters:)`), in the tactic's order; throws `missingFamiliarity` for a slot's position.
  - `CandidateSlot` new stored properties: `isPlayable: Bool` (both familiarities ≥ `outOfPositionBelow`), `needsRetraining: Bool` (either familiarity < `depthSolidFamiliarity`), `ratingIfNatural: Double`, `retraining: CandidateRetraining?` (nil in this task; set in Task 2).
  - `public struct CandidateRetraining: Equatable, Sendable { public struct Step: Equatable, Sendable { public let position: Position; public let weeks: Int?; public let basis: WeeksBasis? }; public let steps: [Step]; public var totalWeeks: Int? }` (`totalWeeks` nil when any step's weeks is nil). Declared here, filled in Task 2.

- [ ] **Step 1: Write the failing tests** in `ScoutingCandidatesTests` (replace `aSlotHeCannotPlayIsNotJudged`):

```swift
@Test func everyOutfieldSlotIsJudgedAndOnlyThePlayableAreMarkedSo() throws {
    let c = candidate(.D_L, level: 14, also: [.D_R: 10])          // 1 everywhere else
    let slots = try today(c, players: PlannerFixture.squad())
    let outfield = try tactic.assignments(catalog: catalog).filter { $0.ipPosition != .goalkeeper }.map(\.slot)
    #expect(slots.map(\.slot) == outfield)
    #expect(slots.filter(\.isPlayable).map(\.slot) == [.D_L, .D_R])
    #expect(slots.first { $0.slot == .D_R }!.needsRetraining)           // 10 is under solid (12)
    #expect(!slots.first { $0.slot == .D_L }!.needsRetraining)
}
@Test func aGoalkeeperIsJudgedOnlyInGoal() throws { /* candidate(.GK, level: 14): slots == [.GK] */ }
@Test func atASlotHeCannotPlayHeIsNeverCover() throws {
    // squad(second: 13); a candidate at 1 in both positions of D_R whose rating today is within the cover share of
    // the D_R first choice: level == .belowCover. The same rating at familiarity 10 (playable, not solid): .wouldCountAsCover.
}
@Test func theFigureIsGivenOnlyWherePlayable() throws {
    // results != nil at D_L (playable, first choice present), results == nil at an unplayable slot with a first choice.
}
@Test func ratingIfNaturalIsTheRetrainingScreensFigure() throws {
    // for the D_R slot: slot.ratingIfNatural == RetrainingOptions' ratingIfNatural cell for the same player and slot (to 1e-9);
    // at D_L (natural): ratingIfNatural == rating.
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter ScoutingCandidatesTests`
Expected: FAIL (unknown members `isPlayable`, `needsRetraining`, `ratingIfNatural`; slot lists differ).

- [ ] **Step 3: Implement.** `slotsToday` loops over `trainableSlots`. Level is `Scouting.level(...)` as now, then `.wouldCountAsCover` becomes `.belowCover` when `!isPlayable` (in `slotsToday`, not in `level`, which Contracts also calls). `results` is set only when `isPlayable`. Compute `Development.rivals` once per slot for the whole report: `candidates` builds `[SlotID: (first: Rival?, second: Rival?)]` once and passes it to `slotsToday` and to the reach loop (keep a `slotsToday` overload with today's signature for the existing tests if that is simpler).

- [ ] **Step 4: Update every existing test the change moves, and only for this reason.** Run `swift test --filter "Scouting|Contracts"`. Tests that assumed a candidate had only his own slots (`.first`, `map(\.slot) == [...]`, list membership, counts on Others' "none" group) are updated to the new, intended result; a test of Contracts or prospects must not change (Global Constraints). Note each updated test's name in the commit message.

- [ ] **Step 5: Run the engine's suite**

Run: `cd LineupEngine && swift test 2>&1 | tail -5`
Expected: all pass, no warnings.

- [ ] **Step 6: Commit**

```bash
git add LineupEngine
git commit -m "Scouting: judge a candidate at every slot he could train for (today)"
```

### Task 2: The retraining and the reach grown from the natural rating

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/ScoutingCandidates.swift` (`Scouting.candidates`)
- Modify: `LineupEngine/Sources/lineup-cli/main.swift:442` (pass nothing new; it compiles with the default)
- Test: `LineupEngine/Tests/LineupEngineTests/ScoutingCandidatesTests.swift`, `ScoutingListsTests.swift`, `ScoutingAllTests.swift`

**Interfaces:**
- Consumes: Task 1's `CandidateSlot` fields and `CandidateRetraining`.
- Produces: `Scouting.candidates(pasted:held:hidden:ownClub:tactic:needs:catalog:profile:parameters:growth:paces: RetrainingPaces = .none) throws -> CandidatesReport`.

- [ ] **Step 1: Write the failing tests**

```swift
@Test func atASlotUnderSolidTheReachGrowsFromTheNaturalRating() throws {
    // A 19-year-old (PA well above CA) natural at D_L and 1 at D_R: at D_R, later.rating == slot.ratingIfNatural and
    // later.reachRating > the reach grown from slot.rating; at D_L later.rating == slot.rating.
}
@Test func atASlotHeIsSolidAtTheReachIsAsBefore() throws {
    // familiarity 14 at D_R (solid, not natural): later.rating == slot.rating, retraining == nil.
}
@Test func theRetrainingNamesInPossessionFirstWithItsWeeks() throws {
    // At a slot whose two positions differ, both under solid: steps.map(\.position) == [ip, oop]; each weeks ==
    // Training.weeksToSolid(for:learning:from:paces:.none,parameters:)?.weeks; totalWeeks == the sum.
    // Only the out-of-possession position under solid: one step.
}
@Test func aStepWithNoEstimateLeavesTheTotalUnknown() throws {
    // A step whose weeksToSolid is nil (an inversion, e.g. D_L natural learning D_R if the table marks it so; else a
    // measured band pace of 0 via paces): totalWeeks == nil, the candidate is still judged and listed.
}
@Test func measuredPacesAreUsedWhenGiven() throws {
    // paces with a band covering his age and pointsPerWeek 1: each step's weeks == 12 - familiarity, basis .measured.
}
@Test func aWingerWhoMustLearnFullBackCanBeAFutureStarter() throws {
    // In ScoutingListsTests: a young candidate natural at M_R-type positions, 1 at the slot's out-of-possession
    // position, whose natural reach passes the first choice: listedAt[.futureStarter] == that slot; listedAt[.firstEleven] == nil.
}
@Test func theLeaguePointsOrderReadsOnlyPlayableSlots() throws {
    // In ScoutingAllTests: bestLeaguePoints?.slot.isPlayable == true for every candidate of the captured search.
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter "ScoutingCandidatesTests|ScoutingListsTests|ScoutingAllTests"`
Expected: FAIL.

- [ ] **Step 3: Implement.** In `candidates`, for each slot with `needsRetraining`, build `CandidateRetraining`: steps for the in-possession then out-of-possession position, each only when its familiarity is under `depthSolidFamiliarity` and listed once if both phases share a position; weeks from `Training.weeksToSolid(for:learning:from:paces:parameters:)` (nil result → `weeks: nil, basis: nil`). The reach (`Development.slotOutlook(... rating:)`) takes `slot.needsRetraining ? slot.ratingIfNatural : slot.rating`. Set `retraining` through `with(later:against:)` or a sibling copy method.

- [ ] **Step 4: Run the engine's suite; update any test moved by the reach change, as in Task 1 Step 4**

Run: `cd LineupEngine && swift test 2>&1 | tail -5`
Expected: all pass, no warnings.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine
git commit -m "Scouting: a candidate's reach at a slot he must learn grows from his rating as a natural, with the weeks"
```

### Task 3: The sentences and which other slots a row shows

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Scouting.swift` (`todayLines(_:)`, `laterLines`, `otherSlotLines`, new `retrainingLine`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/ScoutingLists.swift` (new `Candidate.otherSlotsShown`)
- Test: `LineupEngine/Tests/LineupEngineTests/ScoutingTextTests.swift`, `ScoutingListsTests.swift`

**Interfaces:**
- Consumes: Tasks 1 and 2.
- Produces:
  - `AdvisorText.retrainingLine(_ retraining: CandidateRetraining) -> String`
  - `extension Candidate { public func otherSlotsShown(besides listed: SlotID?) -> [CandidateSlot] }`: in the tactic's order, without `listed`: every playable slot, and every other slot whose level today is `.wouldStart` or `.wouldMakeSecond`, or whose `later?.level` is `.couldPassFirst` or `.couldMakeSecond`.

- [ ] **Step 1: Write the failing tests** (exact copy):

```swift
@Test func anUnplayableSlotSaysOutOfPosition() {
    // todayLines at a slot with isPlayable false, familiarity 1 and 3: contains
    // "Out of position there today: familiarity 1 in possession, 3 out." and not the "Not yet solid there" line.
    // At familiarity 10 and 11 (playable, not solid) the existing "Not yet solid there: familiarity 10 in possession, 11 out." stays.
}
@Test func theRetrainingLineInEachShape() {
    // two steps, estimate basis:
    #expect(AdvisorText.retrainingLine(.init(steps: [.init(position: .midfielderRight, weeks: 6, basis: .estimate),
                                                     .init(position: .defenderRight, weeks: 14, basis: .estimate)]))
        == "Once retrained there: right midfield, about 6 weeks to be solid, then right back, about 14; about 20 weeks in all, at his age and Versatility.")
    // one step: "Once retrained there: right back, about 14 weeks to be solid, at his age and Versatility."
    // one week: "... about 1 week to be solid ..."
    // a step with no estimate: "Once retrained there: right midfield, about 6 weeks to be solid, then right back, with no estimate of the weeks."
    // measured basis: "..., " + AdvisorText.measuredPace(count:band:after:) + "." in place of "at his age and Versatility."
}
@Test func theLaterLinesAtASlotToLearnStartWithTheRetraining() {
    // laterLines(candidate, at: slot) with slot.retraining set: first line == retrainingLine(slot.retraining!);
    // otherSlotLines: the retraining line precedes the "Later: ..." line. Without retraining: unchanged.
}
@Test func otherSlotsShownKeepsPlayableAndElevenSlotsOnly() {
    // In ScoutingListsTests: a candidate with D_L, D_R playable, a belowCover unplayable slot whose reach is
    // couldBeCover, and an unplayable slot whose reach is couldPassFirst: otherSlotsShown(besides: .D_L) == [.D_R, that last slot].
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter "ScoutingTextTests|ScoutingListsTests"`
Expected: FAIL.

- [ ] **Step 3: Implement** the sentences and `otherSlotsShown` to the tests' copy. Every `switch` over `WeeksBasis` is exhaustive with no `default` (`.ownPace` reads as `.estimate` does, as `AdvisorText+Retraining` has it).

- [ ] **Step 4: Run the engine's suite**

Run: `cd LineupEngine && swift test 2>&1 | tail -5`
Expected: all pass, no warnings.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine
git commit -m "Scouting: say where a candidate is out of position today and what he must learn for later"
```

### Task 4: The app, the pictures and the notes

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Scouting.swift:240-250` (pass `paces: training.paces`; a change of `training.paces` clears the kept judgement, as a hide does)
- Modify: `LineupApp/Sources/LineupAppCore/ScoutingPresentation.swift:455` (`otherSlots` from `candidate.otherSlotsShown(besides: listed.slot?.slot)`)
- Test: `LineupApp/Tests/LineupAppCoreTests/ScoutingPresentationTests.swift` (and `ScoutingTests.swift` for the paces)
- Docs: `docs/notes/engine.md` (Scouting), `docs/notes/app.md` (Scouting, pictures checked), `docs/notes/history.md`, `docs/notes/plans.md`, `CLAUDE.md` (test counts only)

**Interfaces:**
- Consumes: `Scouting.candidates(..., paces:)`, `Candidate.otherSlotsShown(besides:)`.

- [ ] **Step 1: Write the failing tests**

```swift
@Test func anOpenedRowShowsTheEnginesOtherSlots() {
    // a row's otherSlots.map(\.slot) == candidate.otherSlotsShown(besides: listed slot).map(\.slot)
}
@Test func aNewReadingOfTheRetrainingPacesJudgesTheCandidatesAgain() {
    // set training.paces; the next read of the candidates calls the engine again (timesCandidatesJudged + 1), and the
    // weeks in a retraining line follow the measured pace.
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `tools/test_app.sh --filter ScoutingPresentationTests` (from the repository root)
Expected: FAIL.

- [ ] **Step 3: Implement** the two Core changes.

- [ ] **Step 4: Run every app test; update only what this change moves**

Run: `tools/test_app.sh`
Expected: all pass, no warnings.

- [ ] **Step 5: Draw the pictures and look at every Scouting picture, light and dark**

Run: `swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --pictures "$(pwd)/LineupApp/.build/pictures"`
Expected: the sample's Scouting tabs show candidates at slots they could not play before, with the out-of-position and retraining lines, nothing clipped or overlapping.

- [ ] **Step 6: Scroll check**

Run: `swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --scroll-check`
Expected: exit 0.

- [ ] **Step 7: Notes.** Engine notes' Scouting: the slots judged, the two new lines, the reach from the natural rating under solid, cover and figures only where playable, `otherSlotsShown`. App notes: the opened row and which pictures were checked. History: the entry with the owner's request of 16 December 2026, approach A and the four calls of the design. Plans: one line. `CLAUDE.md`: the two test counts.

- [ ] **Step 8: Commit**

```bash
git add LineupApp docs CLAUDE.md
git commit -m "Scouting tab: candidates at every slot they could train for, with the retraining weeks"
```

Then, per CLAUDE.md's order: offer to install the app (`tools/build_app.sh`) before any unoptimized run.
