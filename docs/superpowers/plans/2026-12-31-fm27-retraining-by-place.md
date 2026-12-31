# Retraining by place Implementation Plan

> Built natively in one session, at the owner's word ("write up the design and build it").

**Goal:** Suggest retrainings by place in the tactic, against finishing what the player trains now.

**Architecture:** `IndividualTraining` picks the half to finish; `RetrainingOptions` takes its advice and compares each other place with staying; the app's card shows the engine's sentences.

**Spec:** `docs/superpowers/specs/2026-12-31-fm27-retraining-by-place-design.md`

## Review Focus

- A slot with one position in both phases: named once, no half to choose.
- A player in neither eleven, and one with no training advice: the card still reads as sentences.
- Slots sharing a pair of positions: not suggested to a player who holds one of them.
- A player at a U21 target who also has an eleven place: neither is suggested.
- Goalkeepers: never outfield, and nobody else in goal.

### Task 1: the half to finish (`IndividualTraining.swift`, `AdvisorText+IndividualTraining.swift`)
- [x] Tests: 15/16 trains the better half per point; keeps it at 15/19; both natural uses the slot's own menu; under solid unchanged; the sentence.
- [x] `PlaceFinishing { position, familiarity, otherPosition?, otherFamiliarity? }`, `IndividualTrainingAdvice.finishing`.

### Task 2: suggestions by place (`RetrainingOptions.swift`, `RetrainingWorth.swift`, `AdvisorText+Retraining.swift`)
- [x] Tests: never his own place or trained place; plays there; gain and staying equal the elevens solved from scratch; ranked by the difference; dropped when staying is worth as much; sentences.
- [x] `RetrainingOptions.report(..., trained: [IndividualTrainingAdvice] = [])`; `RetrainingSuggestion.slot`, `.place`, `.staying`, `.advantage`.

### Task 3: the card and accepting (`TrainingPresentation.swift`, `RetrainingCard.swift`, `AppModel+Training.swift`)
- [x] Tests: the card's lines; accepting ties the place; the player panel has the lines.

### Task 4: run on a copy of the owner's squad, all tests in parallel parts, pictures, scroll check, notes, offer to install
