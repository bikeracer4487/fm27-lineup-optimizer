# Training by potential, and the position to ask for on loan: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Train every U21 and U18 player at the place he has most potential in, and name the position and role to ask for in each loan suggestion.

**Architecture:** A new engine file works out each player's target from ratings as a natural against the club's average. Individual training judges the U21s and U18s there; a second new file turns target and familiarity into what to ask a loan club for. The app keeps each target in `training.json` so that near ties do not flip it.

**Tech Stack:** Swift 6, SwiftUI, Swift Testing; no third-party code.

**Spec:** `docs/superpowers/specs/2026-12-26-fm27-training-by-potential-and-loan-position-design.md`

**Execution:** native, in the session that wrote it; one fresh reviewer at the end.

## Global constraints

- Sentences are the engine's; the app shows them as written. Slots and positions in plain words.
- The numbers live in `EngineParameters.trainingTargetRules`, labelled derived, with this design as source: margin 1, learnt 16, other half 10, asked for from 10.
- No silent defaults: a missing familiarity or attribute is the engine's error, naming player and column.
- `training.json` files saved before this read unchanged. No build warnings. Sums run in a fixed order.

## Review focus

1. A refresh imports three squads in turn: targets are saved once, after the last, not from half-updated squads (Task 4).
2. The primary tactic is changed, then changed back: the kept targets survive, since only an import saves them (Task 4).
3. The kept slot is gone from the tactic: the best slot at the kept position, else a fresh target (Task 1).
4. A goalkeeper gets goal, and an outfield player never does (Tasks 1 and 3).
5. A player the owner is retraining: the loan line speaks of that place, not of another target (Task 3).

### Task 1: The targets

**Files:** create `Advisors/TrainingTargets.swift`; modify `Parameters/EngineParameters.swift`; test `TrainingTargetsTests.swift`.

**Produces:**
- `TrainingTargetRules { margin: Double; learnt, otherHalf, askFrom: Int }`
- `KeptTrainingTarget: Codable { slot: SlotID; position: Position }`
- `TrainingTarget { slot; ipPosition; oopPosition; aboveAverage: Double; var kept: KeptTrainingTarget }`
- `TrainingTargets.report(tactic:players:ownClub:kept:catalog:profile:parameters:) throws -> TrainingTargetsReport`, with `targets: [PlayerID: TrainingTarget]` and `margins: [PlayerID: [SlotID: Double]]`

- [ ] Failing tests: above average picks the biggest excess, not the highest rating; below everywhere picks the least below; familiarity changes nothing but a tie; a tie goes to the side he knows better, then the tactic's order; a kept slot holds at 1 point behind and moves beyond it; a kept slot gone from the tactic; goalkeepers in goal only, with their own average; a loaned-in player leaves the average alone, a loaned-out and an injured one count.
- [ ] Implement; tests pass; commit.

### Task 2: Individual training at the target

**Files:** modify `Advisors/IndividualTraining.swift`, `Reporting/AdvisorText+IndividualTraining.swift`, `Reporting/AdvisorText+Retraining.swift`; tests in `IndividualTrainingTests`, `IndividualTrainingTextTests`.

**Consumes:** `TrainingTargetsReport.targets`. **Produces:** `report(..., targets: [PlayerID: TrainingTarget] = [:], ...)`; `TrainingSlotBasis.potential`; `IndividualTrainingAdvice.target: TargetReason? { aboveAverage; familiarity }`.

- [ ] Failing tests: a U21 and a U18 player in the first eleven are judged at the target; a first-team player is not; a chosen and an accepted retraining win; the role menu is the In Possession position at 15, the Out of Possession one at 16 with 9 there, the slot's own at 16 and 10.
- [ ] Text: "Trained for central midfield, where he has most potential: 3 points above your squad's average there. He is 1 there now."; "…: the least below your squad's average (12 points). …"; one point; a figure that rounds to 0 reads "level with your squad's average there".
- [ ] Implement; tests pass; commit.

### Task 3: What to ask a loan club for

**Files:** create `Advisors/LoanAsk.swift`; modify `Reporting/AdvisorText+Loans.swift`; test `LoanAskTests.swift`.

**Produces:** `LoanAsk { position: Position; role: String?; notLearnt: (position, familiarity)? }`; `LoanAsk.asks(tactic:players:ownClub:targets:accepted:catalog:training:profile:parameters:) throws -> [PlayerID: LoanAsk]`; `AdvisorText.loanAskLines(_:) -> [String]`; `loanLines(_:rules:monthsOrFewer:ask: LoanAsk? = nil)`, the ask after the starts lines.

- [ ] Failing tests: the target at 10; at 9 the best margin among positions at 10 or more, with the second line; a first-team player never has the second line, since he is not trained by target; a retraining's place stands in for the target; no known position in the tactic names the one he knows best and no role; the role is the one individual training advises there; "better staying" rows have no ask.
- [ ] Implement; tests pass; commit.

### Task 4: The app and the command line

**Files:** modify `StoredTypes.swift` (`TrainingState.targets: [PlayerID: KeptTrainingTarget]`), `AppModel+Training.swift`, `AdviceState.swift`, `LoansPresentation.swift`, `LoanCandidatesPresentation.swift`, `LoanCandidatesScreen.swift`, `lineup-cli/main.swift`, `lineup-cli/Report.swift`; tests in `TrainingStateTests`, `LoansPresentationTests`, `LoanCandidatesPresentationTests`, new `TrainingTargetsKeptTests`.

- [ ] Failing tests: an old file reads with no targets and a new one round-trips; an import saves the targets, a held one stays within the margin; switching tactic saves nothing; a player in no squad is dropped; the Loans row and the Loan candidates player show the ask.
- [ ] Implement; tests pass; commit.

### Task 5: Check it on the squad, the pictures and the notes

- [ ] Run it read-only on the owner's data; read the targets and asks for sense.
- [ ] Both packages' full tests, the pictures (looked at), the scroll check.
- [ ] `engine.md`, `app.md`, `history.md`, `plans.md`, `proposed-changes-from-research.md`, test counts in `CLAUDE.md`.
- [ ] Fresh review of the whole diff; fix what is real. Offer the install, then commit, push and move `main`.

## What changed during the build

- A target held behind a slightly better place says it is kept, and is not called his best (from the closing review).
- A retraining at a slot's Out of Possession position is asked for, and named, as that position (from the review).
- A single paste keeps the target of a player in no squad; a refresh that read all three squads forgets him (from the review).

## Limits left

- The Retraining and Squad plan tabs can still tell the owner to train a U21 or U18 player at his place in an eleven first, while the Individual tab trains him for his target.
- Whether an agreed position shows in where a loanee starts has not been seen in play.
- The running app was not looked at; the pictures and the scroll check were.
