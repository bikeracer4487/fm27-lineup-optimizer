# Individual training at the slot a player plays in the elevens: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Individual training judges a player at his first- or second-eleven slot even where he has not learnt it, so the advised role trains that position, with a line saying so; Retraining suggestions carry a caution while a position of his eleven's slot is under solid.

**Architecture:** Engine only: `IndividualTraining.slot(for:...)` drops the `Depth.isOwnSlot` test for eleven places and `IndividualTrainingAdvice` gains what he learns there; `AdvisorText.judgedAt` words it; `RetrainingOptions.report` adds a caution from the elevens. Core already shows `judgedAt` and a suggestion's cautions as written.

**Tech Stack:** Swift 6, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-16-fm27-training-at-the-eleven-slot-design.md`

## Global Constraints

- No new tunable number: lines are `depthSolidFamiliarity` (solid) and natural 20.
- Every rule tested where it changes an outcome and where it does not; exhaustive switches, no `default`; every word in `AdvisorText`.
- An accepted retraining still decides the slot first.

## Review Focus

1. A player whose eleven slot he is solid at (12+ both phases): advice unchanged, no new line.
2. Only the Out of Possession position under solid: In Possession roles listed under that position, as for an out-of-possession retraining.
3. A goalkeeper: unchanged (his eleven slot is in goal).
4. A Retraining suggestion for the very position he is under solid at in his eleven slot: no caution.
5. A player in neither eleven: judged as before (best own slot, else option).

---

### Task 1: Individual training at the eleven's slot

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/IndividualTraining.swift` (`slot(for:...)`, `report`, `IndividualTrainingAdvice`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+IndividualTraining.swift` (`judgedAt`)
- Test: `LineupEngine/Tests/LineupEngineTests/IndividualTrainingTests.swift`, `IndividualTrainingTextTests.swift`

**Interfaces:**
- Produces: `IndividualTrainingAdvice.learning: ElevenSlotLearning?` with `public struct ElevenSlotLearning: Equatable, Sendable { public let position: Position; public let familiarity: Int; public let ratingNow: Double; public let ratingIfNatural: Double }`, set only for a `.firstEleven`/`.secondEleven` basis where a position of the slot is under `depthSolidFamiliarity` (`position`: the In Possession one while under solid, else the Out of Possession one).

- [ ] **Step 1: Failing tests**
  - `aPlayerInTheFirstElevenOutOfPositionIsJudgedThere`: a player placed in the first eleven at a slot where he is 1 at its In Possession position and 20 at its Out of Possession one: `basis == .firstEleven`, `slot` is that slot, `ipRolePosition == ipPosition`, `learning?.position == ipPosition`, `learning?.familiarity == 1`, `ratingIfNatural > ratingNow`.
  - `onlyTheOutOfPossessionPositionToLearnListsRolesUnderIt`: natural in possession, 1 out of possession: `ipRolePosition == oopPosition`, `learning?.position == oopPosition`.
  - `aSolidElevenSlotHasNoLearningLine`: at solid in both: `learning == nil`, `AdvisorText.judgedAt(advice) == nil`.
  - Text: `judgedAt` for the first case == "He plays left defensive midfield in your first eleven but is 1 at defensive midfield: this role trains it. As a natural there he would rate 74 (68 now)." (figures rounded as `Int(x.rounded())`; "second eleven" for `.secondEleven`; position words from `PositionText.plain(slot)` and `PositionText.plain(position)`).
- [ ] **Step 2:** `cd LineupEngine && swift test --filter IndividualTraining` → FAIL.
- [ ] **Step 3: Implement.** In `slot(for:)`, the eleven places match any assignment (not only own ones); in `report`, for an eleven basis compute `learning` and set the In Possession menu to `learning.position` when only the Out of Possession position is under solid. `judgedAt` returns the line for `.firstEleven`/`.secondEleven` with `learning`, nil without.
- [ ] **Step 4:** `swift test --filter "IndividualTraining|Training"`; update only tests this moves, naming them in the commit.
- [ ] **Step 5:** Commit.

### Task 2: The Retraining caution

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/RetrainingOptions.swift` (suggestion cautions)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Retraining.swift` (`learnElevenSlotFirst`)
- Test: `RetrainingOptionsTests.swift`, `RetrainingOptionsTextTests.swift`

**Interfaces:**
- Produces: `AdvisorText.learnElevenSlotFirst(position: Position, familiarity: Int, eleven: TrainingSlotBasis) -> String` == "He is 1 at defensive midfield, where he plays in your first eleven: learn that first." ("second eleven").

- [ ] **Step 1: Failing tests**
  - `aSuggestionForAPlayerUnderSolidAtHisElevenSlotIsCautioned`: a player in an eleven at a slot under solid at one position, suggested another position: cautions contain the line.
  - `aSuggestionForThatVeryPositionIsNotCautioned`.
  - `aPlayerSolidAtHisElevenSlotIsNotCautioned`.
- [ ] **Step 2:** `swift test --filter RetrainingOptions` → FAIL.
- [ ] **Step 3: Implement** from `elevens.first`/`elevens.second` places (first eleven first), the same position rule as Task 1.
- [ ] **Step 4:** Engine suite, `cd LineupEngine && swift test` → all pass, no warnings.
- [ ] **Step 5:** Commit.

### Task 3: App tests, pictures, notes

- [ ] `tools/test_app.sh` → all pass (update only what the engine change moves).
- [ ] Pictures: look at `training-individual-*` and `training-retraining-*`, light and dark; scroll check (exit 0).
- [ ] Notes: `engine.md` (Individual training; Retraining by choice), `app.md` (pictures checked), `history.md`, `plans.md`, `CLAUDE.md` counts.
- [ ] Commit; then install the app (the owner asked for it once Scouting and training are ready).
