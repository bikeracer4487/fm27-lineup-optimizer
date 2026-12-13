# Retraining: Under Way, Record and Advice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Retraining tab counts retrainings under way, says what each is still worth and whether to go on, and a Record tab shows how long retraining has taken in the save and feeds the estimates from the owner's own retrainings.

**Architecture:** One engine helper solves the two elevens with chosen players taken as natural; `RetrainingOptions` and a new `RetrainingReview` both use it. A new `RetrainingRecord` reads the kept imports as the Loan record does. The app keeps past retrainings and the measured paces in the training state and reads the record off the main actor.

**Tech Stack:** Swift 6, Swift Testing, `LineupEngine`, `LineupApp` (Core, UI).

**Spec:** `docs/superpowers/specs/2026-12-13-fm27-retraining-under-way-record-and-advice-design.md`

## Global Constraints

- Work on `fm27-native`, in place. Another session's unstaged edits to `Reporting/AdvisorText.swift` and `AdvisorTextTests.swift` are not this plan's: stage only this plan's lines of those files, or keep out of them (new sentences go in `AdvisorText+Retraining.swift`).
- Every number in `EngineParameters` with an evidence label and source; `EngineParameters` stays under 1,024 bytes.
- The engine decides and writes every sentence; Core holds labels and headings; views hold layout; every measure from `Theme`.
- No lazy stack holds rows; the scroll check passes with the new tab.
- Nothing in a test, picture or sample run touches `~/Library/Application Support`.
- Record's numbers: a spell ends after 56 days with no rise; it is listed from 3 points over 14 days; a retraining counts for a pace from 42 days; a band needs 5; bands end at ages 20, 24 and 29.
- With no retraining under way and no measured pace, every suggestion, row and sentence is exactly as before.

## Review Focus

- Two players learning one position: each row's gain is on top of the other, and at most one is told he is overtaken.
- A retraining of a player who has left, or is advised to leave: counted as finished for nobody, no verdict, no crash.
- A kept import that cannot be read, or holds a player with a position rating missing: the record leaves it out or says why, and the Retraining tab still works.
- A retraining with one reading, or readings on one day: no pace, no division by zero, no "0 weeks".
- A training file saved before this change opens with no notice, no past retrainings and no paces.

---

### Task 1: The elevens with retrainings counted (`RetrainingWorth`), and suggestions on top of them

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/RetrainingWorth.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/RetrainingOptions.swift`, `Reporting/AdvisorText+Retraining.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/RetrainingOptionsTests.swift`, `RetrainingWorthTests.swift` (new)

**Interfaces:**
- Produces: `struct RetrainingWorth` (internal): `init(assignments:players:tiers:engine:parameters:)` over the trainable, rated players; `func totals(_ learnt: [RetrainingChoice]) throws -> (first: Double, second: Double)` (the two elevens solved with each choice's player natural at its position, at every slot that uses it and the game lets him train at); `func rating(of: PlayerID, at: SlotID, learnt: [RetrainingChoice]) throws -> Double?`; `func slots(using: Position, for: PlayerID) -> [SlotAssignment]`.
- `RetrainingOptions.report(...)` gains `weeksToSolid: [RetrainingChoice: Int] = [:]`. `RetrainingSuggestion` gains `countsUnderWay: Bool` and `rivals: [RetrainingRival]`; `RetrainingRival { player: PlayerID; name: String; ratingGap: Double; weeksToSolid: Int? }` (`ratingGap` is the learner's rating as a natural less the candidate's, at the slot where the candidate rates best).
- `AdvisorText.retrainingReasons(_:)` opens "With the retrainings under way finished, as a natural at …" when `countsUnderWay`; `AdvisorText.retrainingRivalLine(_:position:)`.

- [ ] **Step 1: Failing tests.** `RetrainingWorthTests`: with nobody learnt `totals([])` equals the sum of `tiers.first` and `tiers.second` ratings; a natural second choice learnt changes nothing; an outsider learnt at a slot raises a total. `RetrainingOptionsTests`: `aRetrainingUnderWayIsCountedAsFinished` (the squad plus two outsiders who would each lift the same slot: with neither accepted both are suggested with the same gain as today; with one accepted the other's benefit is smaller than before and `countsUnderWay` is true, and his `rivals` names the learner with the gap and the weeks handed in); `withNothingUnderWayASuggestionIsAsBefore` (`countsUnderWay` false, `rivals` empty, reasons unchanged); `aLearnerWhoIsLeavingIsNotCounted`; the two sentences.
- [ ] **Step 2: Run** `swift test --filter "RetrainingWorthTests|RetrainingOptionsTests"`. Expected: compile failure.
- [ ] **Step 3: Implement.** Move the `values`/`totals` code of `RetrainingOptions.report` into `RetrainingWorth`; the baseline is `accepted` less those in `leaving` or not eligible.
- [ ] **Step 4: Run** the same filter. Expected: pass.
- [ ] **Step 5: Commit** "Retraining: suggestions count the retrainings under way".

### Task 2: What a retraining under way is worth, and the verdict (`RetrainingReview`)

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/RetrainingReview.swift`
- Modify: `Reporting/AdvisorText+Retraining.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/RetrainingReviewTests.swift` (new)

**Interfaces:**
- Consumes: `RetrainingWorth`, `RetrainingProgress` (the tracker's).
- Produces:
  - `enum RetrainingVerdict: Equatable, Sendable { case keepGoing, nothingToGain, overtaken(by: String, ratingGap: Double, weeksNearer: Int), stalled }`
  - `enum WeeksBasis: Equatable, Sendable { case ownPace, measured(count: Int, upToAge: Int?), estimate }`
  - `enum PlaceToday: Equatable, Sendable { case first, second, neither }`
  - `struct RetrainingUnderWay: Equatable, Sendable { choice; name; slot: SlotID; firstElevenGain, secondElevenGain: Double; ratingNow, ratingIfNatural: Double; familiarity: Int; placeToday: PlaceToday; weeksLeft: Int?; weeksBasis: WeeksBasis?; verdict: RetrainingVerdict? }`
  - `RetrainingReview.report(tactic:players:ownClub:elevens:accepted:progress:leaving:paces:catalog:profile:parameters:) throws -> [RetrainingUnderWay]` (`progress: [RetrainingChoice: RetrainingProgress]`, `paces: RetrainingPaces`; one entry for each accepted retraining of a rated, trainable player not in `leaving`, in `accepted`'s order).
  - `AdvisorText.underWayLines(_:) -> (verdict: String?, isCaution: Bool, worth: String, today: String)`.
- Rules: gains are `totals(all counted) − totals(all counted but him)`; nothing to gain when `totals([him]) − totals([])` is no more than noise in both elevens; overtaken when his gain on top of the others is no more than noise, another counted retraining has his position, that learner's `ratingIfNatural` at his slot is higher, that learner has a pace of his own and `weeksLeft` no more than his; stalled from `progress.state`; a verdict in that order, `.keepGoing` otherwise; `nil` when `progress.state == .reached` and there is something to gain.

- [ ] **Step 1: Failing tests:** `oneLearnerAloneIsWorthWhatTheSuggestionSaid`; `twoLearnersOfOnePositionEachAddOnTopOfTheOther`; `theWeakerOfTwoIsOvertakenWhenTheOtherIsNoFurtherOff`; `aBetterButSlowerLearnerOvertakesNobodyAndBothKeepGoing`; `aLearnerWithNoPaceOfHisOwnOvertakesNobody`; `aNaturalSignedAtThePositionLeavesNothingToGain`; `aStalledRetrainingIsToldSo`; `nothingToGainComesBeforeOvertakenAndStalled`; `aRetrainingThatReachedSolidHasNoVerdictWhileItStillAdds`; `aLeavingPlayerHasNoEntryAndCountsForNobody`; `weeksLeftUseHisOwnPaceThenTheMeasuredPaceThenTheEstimate`; the sentences word for word.
- [ ] **Step 2: Run** `swift test --filter RetrainingReviewTests`. Expected: compile failure.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run.** Expected: pass.
- [ ] **Step 5: Commit** "Retraining: what a retraining under way is worth, and when to stop it".

### Task 3: The record from the kept imports (`RetrainingRecord`)

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/RetrainingRecord.swift`, `Reporting/AdvisorText+RetrainingRecord.swift`
- Modify: `Parameters/EngineParameters.swift` (`retrainingRecordRules`), `Selection/FitnessModel.swift` (its problems)
- Test: `LineupEngine/Tests/LineupEngineTests/RetrainingRecordTests.swift` (new), `EngineParametersTests.swift`

**Interfaces:**
- Produces:
  - `struct RetrainingRecordRules: Sendable, Equatable { spellGapDays: 56; spellMinimumPoints: 3; spellMinimumDays: 14; retrainingMinimumDays: 42; bandMinimum: 5; bandUpToAges: [20, 24, 29] }`, `.derived`, source "this tool's estimate" with the design's path.
  - `struct RetrainingReading: Equatable, Sendable { player: PlayerID; name: String; day: Day; age: Int; versatility: Int?; familiarity: [Position: Int] }`; `RetrainingRecord.readings(from: [SquadSnapshot], ownClub: String?) -> [RetrainingReading]` (one a player a day, as `LoanRecord.readings` chooses; loaned out or in left out).
  - `struct RetrainingSpell: Equatable, Sendable { player; name; position; from, to: Int; start, end: Day; age: Int; versatility: Int?; starts: Int; wasRetraining: Bool; pointsPerWeek: Double }`
  - `struct PastRetraining: Equatable, Codable, Sendable { player: PlayerID; position: Position; acceptedOn: Day; endedOn: Day?; observations: [FamiliarityObservation] }` and `struct RetrainingRun: Equatable, Sendable { player; name; position; from, to: Int; start, end: Day; age: Int?; versatility: Int?; starts: Int; isUnderWay: Bool; pointsPerWeek: Double; estimatedPointsPerWeek: Double? }`
  - `struct AgeBand: Equatable, Codable, Sendable { upToAge: Int? }`; `struct BandPace: Equatable, Codable, Sendable { band: AgeBand; count: Int; pointsPerWeek: Double; estimatedPointsPerWeek: Double? }`; `struct RetrainingPaces: Equatable, Codable, Sendable { bands: [BandPace]; static let none }` with `func measured(forAge:rules:) -> BandPace?` (only a band with `count >= bandMinimum`).
  - `struct RetrainingRecordReport: Equatable, Sendable { runs: [RetrainingRun]; runBands: [BandPace]; spells: [RetrainingSpell]; spellBands: [BandPace]; paces: RetrainingPaces; imports: Int }`
  - `RetrainingRecord.report(readings:imports:retrainings: [PastRetraining], confirmed: [ConfirmedLineup], players: [Player], parameters:) throws -> RetrainingRecordReport` (`retrainings` holds those under way with `endedOn` nil and those past).
- Median of an even count is the mean of the middle two. Lists are newest first, then name, then position order. A start is a confirmed line-up within the days whose slot's in-possession position is the position.

- [ ] **Step 1: Failing tests:** readings (two imports on a day, a loaned-out player, a missing Versatility); spells (a rise, a gap of 57 days that splits, a fall inside that does not, under three points not listed, under 14 days not listed, the reading before the first rise is the start); starts counted in the window only; `wasRetraining`; runs (a retraining of 41 days gives none, of 42 gives one; never moved gives 0; one reading gives none; the estimate's pace from `Training.estimatedWeeks`, nil for an inversion or a start at solid); bands (the age band edges 20/21, 24/25, 29/30; the median; four in a band is not measured and five is); `RetrainingPaces` round trip; the rules' problems (a gap under 1, a minimum under 1, ages not rising).
- [ ] **Step 2: Run** `swift test --filter "RetrainingRecordTests|EngineParametersTests"`. Expected: compile failure.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run.** Expected: pass; `EngineParameters` still under 1,024 bytes.
- [ ] **Step 5: Commit** "Retraining record: spells and the owner's retrainings read from the kept imports".

### Task 4: The estimates use the measured pace

**Files:**
- Modify: `Advisors/Training.swift`, `Advisors/RetrainingTracker.swift`, `Advisors/RetrainingOptions.swift`, `Reporting/AdvisorText+Retraining.swift`, `Reporting/AdvisorText.swift` (only if `progress(_:toward:)` lives there; then stage this plan's lines alone)
- Test: `RetrainingTrackerTests.swift`, `RetrainingOptionsTests.swift`, `TrainingTests.swift`

**Interfaces:**
- Produces: `Training.weeksToSolid(for: Player, learning: Position, from: Int, paces: RetrainingPaces, parameters:) throws -> (weeks: Int, basis: WeeksBasis)?` (the band's measured pace when there is one: `ceil((solid − from) / pace)`, nil when the pace is 0 or he is at solid; else `estimatedWeeks` with `.estimate`); `RetrainingOptions.report(..., paces: RetrainingPaces = .none)`; `RetrainingSuggestion.weeksBasis: WeeksBasis?`; `RetrainingTracker.progress(of:observations:player:paces:parameters:)`.
- The suggestion's line: "About 60 weeks to be solid there, at the pace of 6 of your retrainings of players of 20 or under" (bands worded "of 20 or under", "of 21 to 24", "of 25 to 29", "of 30 or over"); with the estimate, today's sentence unchanged.

- [ ] **Step 1: Failing tests:** a measured band changes a suggestion's weeks and basis and its sentence; no measured band leaves weeks, basis `.estimate` and the sentence as before; a pace of 0 gives no weeks; the tracker's "behind" test uses the measured weeks; the command line's path (no paces) is unchanged.
- [ ] **Step 2: Run** the three suites. Expected: fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `swift test` whole. Expected: every test passes, no warnings.
- [ ] **Step 5: Commit** "Retraining: weeks from the owner's own retrainings where a band has five".

### Task 5: The app keeps past retrainings and the paces

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/StoredTypes.swift` (`TrainingState.past`, `paces`), `AppModel+Training.swift` (`stopRetraining`, `accept`), `AppModel+Advice.swift` (`AdviceCache.retrainingReview`)
- Test: `LineupApp/Tests/LineupAppCoreTests/TrainingStateTests.swift`

**Interfaces:**
- Produces: `TrainingState.past: [PastRetraining]`, `TrainingState.paces: RetrainingPaces` (both default empty; a file without them reads so); `AppModel.retrainingReview: [RetrainingUnderWay]` (empty while the advice is not ready; kept with the advice); `retrainingOptions` hands `weeksToSolid` from the review and `paces`.

- [ ] **Step 1: Failing tests:** stopping keeps the retraining in `past` with its readings and today as `endedOn`; accepting another position for the player moves the first to `past`; a state saved before reads empty and round-trips; `names` keeps a past player's name.
- [ ] **Step 2: Run** `tools/test_app.sh --filter TrainingStateTests`. Expected: fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run.** Expected: pass.
- [ ] **Step 5: Commit** "App: a stopped retraining is kept with its readings".

### Task 6: The Retraining tab shows the comparison and the verdicts

**Files:**
- Modify: `LineupAppCore/TrainingPresentation.swift`, `LineupAppUI/Advice/TrainingScreen.swift` (`UnderWayRow`), `LineupAppUI/Advice/RetrainingCard.swift` only if a card needs a new kind of line
- Test: `TrainingPresentationTests.swift`, `RetrainingTableTests.swift`

**Interfaces:**
- Produces: `RecommendationCard.reasons` holds the rival lines after the benefit (the engine's words); `RetrainingRow.verdictText: String?`, `verdictIsCaution: Bool`, `worthText: String?`, `todayText: String?`; the recommended part's note is shown only when a card's `weeksBasis` is the estimate.

- [ ] **Step 1: Failing tests** on the sample with a retraining under way: the row carries the engine's three lines; a card for the same position carries the rival line; with a measured pace no timings note.
- [ ] **Step 2: Run.** Expected: fail.
- [ ] **Step 3: Implement.** In the row: the verdict first (a caution line when it says to consider stopping, a reason line with the green plus when it says to keep going), then worth, today, the track and the progress sentence.
- [ ] **Step 4: Run** `tools/test_app.sh`. Expected: pass.
- [ ] **Step 5: Commit** "App: Being retrained says what each retraining is worth and whether to go on".

### Task 7: The Record tab

**Files:**
- Create: `LineupAppCore/AppModel+RetrainingRecord.swift`, `LineupAppCore/RetrainingRecordPresentation.swift`, `LineupAppUI/Advice/RetrainingRecordTab.swift`
- Modify: `AdviceState.swift` (`TrainingView.record`), `Area.swift` (`AreaTab.record`), `Navigation.swift`, `TrainingScreen.swift`, `AppModel.swift`, `AppModel+Squad.swift` (forget the record at an import, as the Loan record), `SampleData+LoanRecord.swift` or a new `SampleData+RetrainingRecord.swift`, `LineupApp/main.swift` (pictures, scroll check), `Theme.swift`
- Test: `RetrainingRecordPresentationTests.swift` (new), `AreaTests.swift`

**Interfaces:**
- Consumes: `RetrainingRecord`, `SnapshotArchive`, `LoanRecord`'s read pattern (`readLoanRecord`).
- Produces: `enum RetrainingRecordState { notRead, reading(imports:), ready(RetrainingRecordReport), failed(String) }`; `AppModel.readRetrainingRecord() async` (saves `training.paces` when they changed, which replans); `RetrainingRecordSheet` (intro lines, two band tables, two lists of rows as text); tabs "Retraining", "Record", "Individual".

- [ ] **Step 1: Failing tests:** the sheet's rows and band tables hold the engine's figures as text; reading saves the paces and a second read does not read the files again; an import forgets the record; the tab order.
- [ ] **Step 2: Run.** Expected: fail.
- [ ] **Step 3: Implement**, the tables as plain stacks (`PinnedHeadingsTable` where headings stay in sight).
- [ ] **Step 4: Run** `tools/test_app.sh`, draw the pictures (`training-record-…`), run the scroll check. Expected: pass, exit 0.
- [ ] **Step 5: Commit** "App: the Record tab, how long retraining has taken in the save".

### Task 8: Notes

- [ ] **Step 1:** `docs/notes/engine.md`, `app.md`, `history.md`, `plans.md`, `CLAUDE.md` (counts): how each part works, what the owner chose, the calls that are his, what was found in his save.
- [ ] **Step 2: Commit** "Notes, design and plan for retraining under way, the record and the advice".
