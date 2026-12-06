# Individual training: squad moves, loan changes and spent focuses — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** On the Individual tab, keep a player's setting through a move between squads, end it when his loan standing changes, offer a ruled-out focus again after its attributes drop by 2, and stop a Refresh from losing a player moved down between its imports.

**Architecture:** The engine gains the "offered again" rule, its parameter and its sentence. The app records loan standing with each Set and attribute values with each spent focus. One routine, `settleIndividualTraining()`, ends settings and spent lists and applies the engine's rule; Refresh calls it once after its last squad, and a single paste calls it at once.

**Tech Stack:** Swift 6, Swift Testing, SwiftUI (one view line), macOS 26.

**Spec:** `docs/superpowers/specs/2026-12-05-fm27-individual-training-moves-loans-and-spent-focuses-design.md`

## Global Constraints

- The engine decides; the app shows. Every sentence comes from `AdvisorText`; Core holds only plain labels.
- Every tunable number lives in `EngineParameters` with an evidence label and a source; `EngineParameters` stays under 1 KB (`MemoryLayout` test).
- Every rule gets a test where it changes an outcome and one where it does not.
- A training file from before reads with no notice: no standing recorded, no values kept, no notes.
- No build warnings. Engine: `cd LineupEngine && swift test`. App: `tools/test_app.sh` while working; `cd LineupApp && swift test` (unoptimized, in the background) once before calling it finished.
- Nothing in a test touches `~/Library/Application Support` or the real clipboard.
- Commits on `fm27-native`, saying why, ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **A mark from before this change, for the club's own player:** he must stay hidden, and his standing is filled in as `.own`. Test in Task 3 (`anOldMarkOfAnOwnPlayerStaysAndTakesHisStanding`).
2. **The club's name set or changed so a player now reads as loaned in:** his setting ends, as today a change to "out on loan" does. Test in Task 3 (`aChangeOfTheClubsNameDropsWhoNowReadsAsOutOnLoan`, extended for a loaned-in reading).
3. **A focus offered again and then ruled out again:** Change focus must accept it, since it left the spent list, and must keep the new day's values. Test in Task 3 (`aFocusOfferedAgainCanBeRuledOutAgainWithNewValues`).
4. **A drop of exactly 1 must not bring a focus back; exactly 2 must.** Test in Task 1 (`aDropOfOneDoesNotBringAFocusBackAndADropOfTwoDoes`).
5. **A spent focus with no values (from before, its player not found at the start)** must never be offered again by the rule, and must not stop the others being checked. Test in Task 3 (`aSpentFocusWithNoValuesIsLeftAlone`).

---

### Task 1: The engine's rule, parameter and sentence

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (declare beside `retrainingUntilFamiliarity`, set in `fm27` beside it)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/IndividualTraining.swift` (new types and function at the end)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+IndividualTraining.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/IndividualTrainingTests.swift`, `IndividualTrainingTextTests.swift`, `EngineParametersTests.swift` (add the name to the list at line 161)

**Interfaces:**
- Produces:
  - `EngineParameters.spentFocusReturnDrop: Parameter<Int>` = `Parameter(2, .derived, source: ...)`. The source names the design file and says: "a single displayed point can be one step of the game's finer scale, and four of the owner's players lost one point after their message with no known injury; players' reports name a long injury as the case in which a spent focus pays again. This design's call of 5 December 2026, the owner's to change".
  - `public struct SpentFocusValues: Equatable, Sendable { public let focus: String; public let values: [Attribute: Int] }` with a public memberwise init.
  - `public struct FocusOfferedAgain: Equatable, Codable, Sendable { public let focus: String; public let attribute: Attribute; public let was: Int; public let now: Int }` with a public memberwise init.
  - `IndividualTraining.offeredAgain(_ player: Player, spent: [SpentFocusValues], training: TrainingCatalog, parameters: EngineParameters) -> [FocusOfferedAgain]`. This is one result per spent focus that has an attribute now at least `spentFocusReturnDrop` below its kept value. Results are in `spent`'s order, and each names the first such attribute in the catalogue's order for that focus. A focus not in the catalogue, an attribute with no kept value and an attribute the player lacks are each never a reason.
  - `AdvisorText.focusOfferedAgain(_ r: FocusOfferedAgain) -> String` returns "Strength fell from 12 to 9 since Resistance was ended: it is offered again." It uses `Attribute.rawValue`.
  - `AdvisorText.individualTrainingLines` becomes a computed `static var`. Line 5 now reads: "This app cannot read what is set in the game. Press Set when a player's training is as advised: he is then hidden until the advice for him changes, an import finds him out on loan, or he joins or leaves the club's own players by a loan (the game clears his training then). A move between your squads keeps it." Line 6 gains a second sentence: "A focus moved on from is offered again if one of its attributes falls by \(EngineParameters.fm27.spentFocusReturnDrop.value) or more from where it stood, as after a long injury."

- [ ] **Step 1: Write the failing tests**

In `IndividualTrainingTests.swift`, take the captured first team's first outfield player with Strength 12 or less set by hand on a copy (`player.attributes[.strength] = 9`), and `spent = [SpentFocusValues(focus: "Resistance", values: [.jumpingReach: J, .strength: 11])]` where J is his Jumping Reach. Then:
```swift
@Test func aDropOfOneDoesNotBringAFocusBackAndADropOfTwoDoes()
// with Strength 10 against 11 kept: #expect(result.isEmpty)
// with Strength 9 against 11 kept: #expect(result == [FocusOfferedAgain(focus: "Resistance", attribute: .strength, was: 11, now: 9)])
@Test func theFirstFallenAttributeInTheFocusesOrderIsNamed()
// both Jumping Reach and Strength down by 3: the result names the catalogue's first of Resistance's two
@Test func aFocusNotInTheCatalogueOrWithoutValuesIsNeverOfferedAgain()
// SpentFocusValues(focus: "Nonsense", values: [.strength: 20]) and SpentFocusValues(focus: "Quickness", values: [:]) → []
@Test func aRiseNeverBringsAFocusBack()
```
In `IndividualTrainingTextTests.swift`:
```swift
@Test func aFocusOfferedAgainIsSaidWithTheAttributeAndBothValues() {
    #expect(AdvisorText.focusOfferedAgain(FocusOfferedAgain(focus: "Resistance", attribute: .strength, was: 12, now: 9))
            == "Strength fell from 12 to 9 since Resistance was ended: it is offered again.")
}
@Test func thePassageSaysAMoveKeepsASettingAndALoanChangeEndsIt()
// the fifth line contains "A move between your squads keeps it." and the sixth contains "falls by 2 or more"
```
In `EngineParametersTests.swift`, add `"spentFocusReturnDrop"` to the name list. In a new test, check `EngineParameters.fm27.spentFocusReturnDrop.value == 2` with evidence `.derived`.

- [ ] **Step 2: Run them and see them fail**

Run: `cd LineupEngine && swift test --filter "IndividualTraining|EngineParameters"`
Expected: build errors for the missing names.

- [ ] **Step 3: Implement the parameter, the two types, `offeredAgain`, the sentence and the passage as in Interfaces**

- [ ] **Step 4: Run the engine's whole suite**

Run: `cd LineupEngine && swift test 2>&1 | tail -5`
Expected: every test passes, no warnings, the `MemoryLayout<EngineParameters>` tests included.

- [ ] **Step 5: Commit**: "Offer a spent focus again when one of its attributes falls by two" (the why: the research names a long injury as the one case a spent focus pays again).

### Task 2: What is kept: loan standing with a Set, values with a spent focus, notes of focuses offered again

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/StoredTypes.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/IndividualTrainingSetTests.swift` (the saving tests near `whoIsSetIsSavedAndReadBack`)

**Interfaces:**
- Produces:
  - `public enum LoanStanding: Equatable, Codable, Sendable { case own; case loanedIn(from: String?) }`. `init?(_ status: LoanStatus)` gives nil for `.loanedOut`, and `func isSame(as other: LoanStanding) -> Bool` compares parent clubs as `PlayerID.normalise` leaves them.
  - `IndividualTrainingMark.standing: LoanStanding?` is a new last init parameter defaulting to nil, decoded with `decodeIfPresent` (nil: made before this change).
  - `SpentFocus.values: [Attribute: Int]?` is a new init parameter defaulting to nil, decoded with `decodeIfPresent` (nil: ruled out before this change, until the start fills it).
  - `TrainingState.individualFocusesOfferedAgain: [PlayerID: [FocusOfferedAgain]]` is decoded with `decodeIfPresent ?? [:]` and encoded in key order, as `individualFocusesMovedOn` is.

- [ ] **Step 1: Write the failing tests**: `aMarkKeepsHisLoanStandingAndAnOldOneReadsWithout`, `aSpentFocusKeepsItsValuesAndAnOldOneReadsWithout` and `theFocusesOfferedAgainAreSavedAndAFileFromBeforeReadsAsNone`. Each round-trips through `t.reopened()` and decodes a JSON literal from before, as `theFocusesMovedOnFromAreSavedAndForgottenWhenThePlayerLeaves` does. Add `#expect(LoanStanding.loanedIn(from: "Oxford  city").isSame(as: .loanedIn(from: "oxford city")))` and `#expect(!LoanStanding.own.isSame(as: .loanedIn(from: nil)))`.
- [ ] **Step 2: Run them and see them fail**: `tools/test_app.sh --filter IndividualTrainingSetTests`.
- [ ] **Step 3: Add the types and fields.**
- [ ] **Step 4: Run them and see them pass.**
- [ ] **Step 5: Commit**: "Keep a player's loan standing with each Set and a focus's values when it is ruled out".

### Task 3: Settling the settings and spent lists after imports

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Training.swift` (`markIndividualTrainingSet`, `changeIndividualFocus`, `offerFocusesAgain`, `showAllIndividualTraining`, `dropSpentIndividualTrainingMarks` renamed `settleIndividualTraining`, new `fillSpentFocusValues`, and `workedOutIndividualTraining` unchanged)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Squad.swift` (`importSquad` gains `settling: Bool = true`)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Refresh.swift` (`applyRefresh`)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Fixtures.swift:78` and `AppModel.swift:300` (callers)
- Test: `LineupApp/Tests/LineupAppCoreTests/IndividualTrainingSetTests.swift`, `RefreshTests.swift`

**Interfaces:**
- Consumes: Task 1's `offeredAgain` and `SpentFocusValues`; Task 2's fields.
- Produces:
  - `func settleIndividualTraining()` is internal and is called after an import (unless `settling` is false), after a Refresh's squads and when the club's name changes. In order:
    1. It ends each setting whose player is in no squad, or out on loan, or whose `LoanStanding(...)` from `squad.book.loanStatus(of:override: settings.clubOverride)` is not `isSame(as:)` the mark's standing. A mark with nil standing ends if he is loaned in now; otherwise its standing is set to `.own`. The squad is no longer compared.
    2. It drops the spent lists and the offered-again notes of players in no squad.
    3. For each held player with spent focuses that have values, it calls the engine's rule. It takes each returned focus off his spent list and appends the result to `individualFocusesOfferedAgain[player]`. If anything was taken off, it clears `adviceCache?.individualTraining`.
  - `func fillSpentFocusValues()` is called at the start beside `dateUndatedIndividualTrainingMarks()`. For each `SpentFocus` with nil values, it takes the last reading of the `individualPast` entry with the same player and focus whose `endedOn == on`. Failing that, it takes the player's attributes as the squads hold him; if he is not held, it leaves nil. Either way it keeps only the focus's attributes from `trainingCatalog`.
  - `markIndividualTrainingSet` records `standing` and drops `individualFocusesOfferedAgain[player]`.
  - `changeIndividualFocus` keeps `values` of the focus's attributes from the player as the squads hold him.
  - `showAllIndividualTraining` and `offerFocusesAgain(player)` also clear the notes (all of them, and his, respectively).
  - `applyRefresh` passes `settling: false` to each `importSquad`, and calls `settleIndividualTraining()` once after the squad loop if any squad was imported, before the replan.

- [ ] **Step 1: Rewrite the tests whose rule changes**
  - `aSetPlayerComesBackWhenHeMovesSquadGoesOnLoanOrLeaves` becomes `aSetPlayerStaysHiddenWhenHeMovesSquadAndComesBackWhenHeGoesOnLoanOrLeaves`. It now expects `Set(keys) == [stays.player, moved.player]` and `hiddenCount == 2`.
  - `aMarkFromAnotherSquadDoesNotHideHimEvenBeforeAnImport` becomes `aMarkFromAnotherSquadStillHidesHim` (`hiddenCount == 1`).
- [ ] **Step 2: Write the new failing tests**
  - `aSetPlayerComesBackWhenHisLoanStandingChanges`: give the mark `standing: .loanedIn(from: "Elsewhere")` for an own player, then `try t.importFirstTeam()` and expect the mark gone. Give another own player's mark `standing: .own`; after the import it is kept.
  - `anOldMarkOfAnOwnPlayerStaysAndTakesHisStanding`: a mark with nil standing; after an import it is kept with `standing == .own`.
  - `anOldMarkOfAPlayerNowLoanedInIsDropped`: set the club's name so that a captured player reads as loaned in (the method of `aChangeOfTheClubsNameDropsWhoNowReadsAsOutOnLoan`). The mark with nil standing ends.
  - `ruleOutKeepsTheFocusesValues`: after `changeIndividualFocus`, `individualFocusesMovedOn[p]?.last?.values` equals the player's values for the focus's attributes and no others.
  - `aSpentFocusComesBackAfterADropOfTwoAndTheNoteIsKept`: a hand-made `SpentFocus` whose values are 2 above the player's for one attribute is gone from the list after an import, and `individualFocusesOfferedAgain[p] == [FocusOfferedAgain(...)]`. One with values 1 above stays.
  - `aFocusOfferedAgainCanBeRuledOutAgainWithNewValues`: Review Focus 3.
  - `aSpentFocusWithNoValuesIsLeftAlone`: Review Focus 5.
  - `aSpentFocusFromBeforeTakesItsValuesFromThePastSettingThatEndedThatDay`: build an `individualPast` entry with a reading, a matching `SpentFocus` with nil values, and call `fillSpentFocusValues()`. Then one with no matching past entry takes the player's own values.
  - `settingAPlayerAgainClearsHisNote` and `showAllClearsTheNotes`.
  - In `RefreshTests`, `aPlayerMovedDownInARefreshKeepsHisSettingAndHisSpentFocuses`:
    - Write a test helper `relaid(_ row: String, from: Data, to: Data) -> String`. It reorders one tab-separated first-team row into the U21 grid's columns, matched by each column's `Path` in the two captures' `.grids.json` files (`Captures` gives their paths).
    - Mark a first-team player set with a spent focus.
    - Run `applyRefresh` with the first-team copy lacking his row and the U21 copy with his row relaid onto it.
    - Expect his mark and his spent list kept.
    - Expect that with `settling: true` on each import (call `importSquad` twice by hand in the same order) they would have been lost, so the test shows the order mattered.
- [ ] **Step 3: Run them and see them fail**: `tools/test_app.sh --filter "IndividualTrainingSetTests|RefreshTests"`.
- [ ] **Step 4: Implement as in Interfaces.**
- [ ] **Step 5: Run every app test**: `tools/test_app.sh`. Expected: all pass, no warnings.
- [ ] **Step 6: Commit**: "Keep a setting through squad moves, end it at a loan change, and settle once after a refresh".

### Task 4: The row's note, the pictures, the notes and the install

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/IndividualTrainingPresentation.swift`
  - `list` stops comparing squads.
  - `IndividualTrainingRow` gains `offeredAgain: [String]`, the engine's sentences. It is set from a new `list(..., offeredAgain: [PlayerID: [FocusOfferedAgain]] = [:])` parameter and spoken after `changed`.
  - The doc comment drops the squad rule.
- Modify: `LineupApp/Sources/LineupAppUI/Advice/IndividualTrainingTab.swift:38` (pass `model.training.individualFocusesOfferedAgain`) and `:317` (each sentence under `changed`, styled as `changed` is)
- Modify: `LineupApp/Sources/LineupAppCore/SampleData.swift` only if the sample needs a player with a note for the pictures (give one sample player a spent focus with values 2 above his own, so the picture run shows the line)
- Modify: `docs/notes/app.md` and `docs/notes/engine.md` (Individual training), `docs/notes/history.md` (a new entry), `CLAUDE.md` (a line under the design list, and the test counts), and the design doc (closing sections: what changed in the build, limits left)
- Test: `LineupApp/Tests/LineupAppCoreTests/IndividualTrainingPresentationTests.swift`

- [ ] **Step 1: Write the failing test**: `aRowShowsWhyAFocusIsOfferedAgain`. A list with `offeredAgain: [p: [FocusOfferedAgain(focus: "Resistance", attribute: .strength, was: 12, now: 9)]]` gives his row `offeredAgain == ["Strength fell from 12 to 9 since Resistance was ended: it is offered again."]`, and `spokenText` contains it.
- [ ] **Step 2: Run it and see it fail, implement, run `tools/test_app.sh`.**
- [ ] **Step 3: Draw the pictures** with the command in CLAUDE.md. Look at the Individual tab's pictures, light and dark, and check that the note sits under the row and does not wrap early. Record which pictures were checked in `docs/notes/app.md`.
- [ ] **Step 4: Run the unoptimized app suite** in the background: `cd LineupApp && swift test`. Expected: all pass.
- [ ] **Step 5: Write the notes and history,** with the design's closing sections: what changed and the limits left (a single pasted squad still settles at once).
- [ ] **Step 6: Commit**: "Show why a focus is offered again, and record the change in the notes".
- [ ] **Step 7: Ask the owner before installing** with `tools/build_app.sh`. After the install, the next Refresh should list Billie Tourle again; say so.
- [ ] **Step 8: Push and move `main` forward,** after checking every unpushed commit for the owner's data (`git log origin/fm27-native..` with `--stat`): `git push origin fm27-native && git fetch . fm27-native:main && git push origin main`.

## What changed during the build

- **`EngineParameters` crossed 1 KB** with the new field. The planner's three retraining lines (`retrainingFromFamiliarity`, `retrainingFromFamiliarityMedium`, `retrainingUntilFamiliarity`), which share one source and label, became one parameter, `retrainingLines` (`RetrainingLines`), with the same values.
- **The list's squad comparison** came out in Task 3, not Task 4, since the test that pins it is Task 3's.
- **The Refresh test** moves a U21 player down to the U18 copy, which shares the U21 layout, in place of re-laying a first-team row into the U21 layout. It is the same order fault, with no row conversion.
- **A loaned-in player's standing names his parent club** (`player.club`), so a test's expectation of `nil` was corrected.
- **`aSetPlayerDroppedAtAnImportIsKeptAsPast`** now ends a setting by a loan change, since a squad move no longer ends one.

## Limits and small faults left

- **A single pasted squad still settles at once.** Pasting the squad a player left before the one he joined loses his setting and spent focuses (pinned by `aPlayerMovedDownAcrossTwoPastesIsLostBetweenThem`). Refresh does not.
- **The note stays only on a shown row.** If a focus comes back but the advice for the player does not change, he stays hidden and the note is kept until he is set again, with nothing on screen.
- **The dark pictures came out light** in this run for every screen, Contracts too. That is a fault of the picture run, not of this change, and is left for later.
- **Not checked in the running app.**
