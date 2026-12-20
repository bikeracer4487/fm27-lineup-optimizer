# A retraining the owner chooses: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** On the Retraining tab, choose any player and a slot of the primary tactic, and have his individual training worked out for that slot.

**Architecture:** `Retraining` gains an optional slot. The engine's individual training, review, record and sentences read it; the app adds one part with two menus and a button. Everything else that reads retrainings (minutes, progress) is unchanged.

**Tech Stack:** Swift 6, SwiftUI, Swift Testing; no third-party code.

**Spec:** `docs/superpowers/specs/2026-12-19-fm27-retraining-chosen-by-the-owner-design.md`

## Global constraints

- Sentences are the engine's; plain labels and headings are Core's; views hold layout only, with measures from `Theme`.
- Training files saved before this read unchanged (`chosenSlot` nil).
- No lazy stacks. No build warnings. Training actions go through `trainingAction` (half-second guard).

## Review focus

1. A position he is natural at must not read as a stalled retraining, or put a pace of 0 into the Record tab's age band (Tasks 1 and 2).
2. The tactic changes and the chosen slot goes, or no longer uses the position: judged by position, no error (Task 1).
3. He already has a retraining: the screen says it will be replaced, before the press (Tasks 2 and 3).
4. The player is changed from an outfield player to a goalkeeper with a slot chosen: the slot is cleared (Task 3).
5. Two players of one name in the menu stay apart, in a fixed order (Task 3).

### Task 1: The slot in the engine's records, training advice and review

**Files:** modify `Planner/PlanInputs.swift`, `Advisors/IndividualTraining.swift`, `Advisors/RetrainingReview.swift`, `Advisors/RetrainingRecord.swift`, `Reporting/AdvisorText*.swift`; tests in `PlanInputsTests`, `IndividualTrainingTests`, `RetrainingReviewTests`, `RetrainingRecordTests`, `IndividualTrainingTextTests`.

**Produces:** `Retraining.init(player:position:acceptedOn:chosenSlot: SlotID? = nil)`; `TrainingSlotBasis.chosen`.

- [ ] Failing tests:
  - `Retraining` with no `chosenSlot` key decodes to nil; one with a slot round-trips.
  - Individual training: learning centre-back with `chosenSlot` at either centre-back slot is judged at that slot, basis `.chosen`; a natural at the slot is too, with the role menu the slot's In Possession position; a slot absent from the tactic, or not using the position, gives basis `.retraining`; a slot learnt for its Out of Possession half keeps that position's role menu while he is under 20 there.
  - Review: a weak player who gets `.nothingToGain` gets `.keepGoing` with `chosenSlot`; one who is overtaken gets `.keepGoing`; stalled stays `.stalled`; at solid nil; the row's slot is the chosen one.
  - Record: a run whose first reading is 20 is not a run; a run ends at its first reading of 20.
  - Text: basis `.chosen` reads "Judged at left back, the place you chose for him."
- [ ] Run the five suites; see them fail. Implement. Run them; see them pass. Commit.

### Task 2: The sentences and the choice's reading

**Files:** create `Advisors/RetrainingChosen.swift` (engine); modify `Reporting/AdvisorText+Retraining.swift`; test `RetrainingChosenTests.swift`.

**Produces:**

    public struct ChosenSlotReading: Equatable, Sendable {
        let slot: SlotID; let position: Position   // the one he would learn, or the In Possession one when natural at both
        let familiarity: Int                       // at `position`
        let ratingNow, ratingIfNatural: Double; let isNatural: Bool
    }
    RetrainingOptionsReport.slots(for: PlayerID) -> [ChosenSlotReading]   // the tactic's slots in SlotID.allCases order
    AdvisorText.chosenSlotLines(_:learning: Position?, name:) -> [String]
    AdvisorText.chosenTraining(name:slot:) -> String    // the notice
    AdvisorText.chosenRetrainingIntro: String

- [ ] Failing tests: a goalkeeper has only goal, an outfield player every other slot; both slots of a merged column appear; a natural reads `isNatural`; the lines name the position learnt, his ratings, and, when he is learning something else, that it is replaced.
- [ ] See them fail, implement, see them pass. Run the whole engine suite (`cd LineupEngine && swift test`). Commit.

### Task 3: The app

**Files:** modify `AppModel.swift` (two unsaved selections), `AppModel+Training.swift`, `TrainingPresentation.swift`, `TrainingScreen.swift`, `Theme.swift` as needed, the pictures in `LineupApp/Sources/LineupApp/main.swift`; create `ChosenTrainingPresentation.swift`, `Advice/ChosenTrainingPart.swift`; tests `ChosenTrainingTests.swift`.

**Produces:** `AppModel.chosenTrainingPlayer`, `chosenTrainingSlot`, `chooseTrainingPlayer(_:)`, `chooseTrainingSlot(_:)`, `trainAtChosenSlot()`; `TrainingPart.choose(ChosenTrainingSheet)`, first in the parts by choice, heading "Choose for yourself".

- [ ] Failing tests:
  - Menu: every row of the options once, sorted by name without regard to case or accents, ties by id, labelled "Name, 17".
  - Choosing another player clears a slot he cannot train for; the button needs both, and is off for the slot he is already set to.
  - Pressing it accepts with the slot and the position still asked; another position ends the old one as past; another slot of the same position keeps `acceptedOn` and the readings; a second press within half a second does nothing; a turned-down pair is cleared; both menus are emptied.
  - The Individual tab judges him there; the row reads "Training for left back, your choice" and has no "Consider stopping".
  - The state survives a relaunch.
- [ ] See them fail, implement, see them pass. Run `tools/test_app.sh`, the pictures (add one with a player and slot chosen and one accepted) and the scroll check; look at the pictures. Commit.

### Task 4: Notes

- [ ] Update `docs/notes/engine.md`, `app.md`, `history.md`, `plans.md` and the test counts in `CLAUDE.md`. Commit. Offer the install before pushing.
