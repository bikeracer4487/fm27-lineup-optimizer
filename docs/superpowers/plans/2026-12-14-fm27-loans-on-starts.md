# Loans On Starts And The Loan Record's Stalled Months Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Loans advice asks every loan for 3 starts a month in place of the match-points sum, says when staying is better, and the Loan record shows its rows with and without stalled months.

**Architecture:** `LoanOut` keeps who is considered and the tiers by ability; the league test, the running check and the Loan fit tab read one bar, `LoanOutRules.startsAMonth`. The points arithmetic and everything that only fed it are removed. The save's sentences are the engine's, behind ages held in `LoanOutRules.save`. `LoanRecord` marks a month stalled from the readings before it and each row carries a second figure without those months.

**Tech Stack:** Swift 6, Swift Testing; `LineupEngine`, then `LineupAppCore` and `LineupAppUI` for the Loans tab's row and the Loan record's lines.

**Spec:** `docs/superpowers/specs/2026-12-14-fm27-loans-on-starts-design.md`

## Global Constraints

- The bar is 3 starts a month for every offered league and every running loan, whatever his established level.
- The established level only limits the leagues offered to a player likely to keep developing (growth over the next season of `developingGrowthFrom` or more), and is raised by `establishedAppearances` (11) appearances in a season at home or at a loan club whose league is set; never lowered.
- A player of 17 or under in the U18 squad is listed under "Better staying".
- A stalled month: at its start he is below his potential and his ability has not risen for `stallDays` (183) or more by his readings up to then.
- Every tunable number in `EngineParameters` (through `LoanOutRules`) with an evidence label and a source; `EngineParameters` under 1 KB. Every rule a test where it changes an outcome and one where it does not. No build warnings.
- The engine writes every sentence; Core holds labels; views hold layout, every measure from `Theme`; no lazy stack; the scroll check passes; pictures of a changed screen are looked at.
- A saved `loans.json` that still holds `fullGames` is read, the figure dropped.
- Another session's uncommitted one-line edits in `Reporting/AdvisorText.swift` and `AdvisorTextTests.swift` are never staged.
- Nothing in a test, a picture run or a sample-data run touches `~/Library/Application Support`.

## Review Focus

- A running loan whose league is not set: still measured, at the same bar of 3, with the line that says the league is assumed.
- A player of 17 in the U18s who is already out on loan: his running check is unchanged; "Better staying" is advice for players here.
- A loanee with 11 appearances whose loan league is not set, or is not in the table: his established league is not touched.
- A league whose regular starter gets fewer than 3 starts a month (a short season): not offered, and the stay reason says so.
- A player whose first reading is under 183 days old: never a stalled month; a row with no stalled months has no second line.

---

## Part 1: the Loans advice

### Task 1: One bar of starts

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift`, `Advisors/MatchPoints.swift`, `Parameters/LoanOutRules.swift`, `Reporting/AdvisorText+Loans.swift`, `Advisors/LoanFit.swift` and `Removal.swift` where they call the changed functions, `lineup-cli` where it prints the advice
- Test: `LoanOutTests.swift`, `MatchPointsTests.swift`, `LoanOutEntriesTests.swift`, `LoanOutRemovalTests.swift`, `LoanOutTextTests.swift`, `LoanFitTests.swift`, the loan rules' parameter tests

**Interfaces (produced):**
- `LoanOutRules.startsAMonth: Parameter<Double>` (3, `.fm27Measured`, source D1 section 2); `LoanOutRules.establishedAppearances: Parameter<Int>` (11, carried over); `LoanOutRules.save: Parameter<LoanSaveRules>` with `stayInTheU18sToAge: Int` (17), `fewStartsWorseToAge: Int` (18), `firstTeamStartsFromAge: Int` (19), `firstTeamStartsToAge: Int` (23), `.fm27Measured`, source D1 section 5. Removed: `matchPoints`, `youthFloor`, `youthGamePoints`, `stayingFullGames`, and in `LoanTierRules` the two typical tables.
- `LoanJudgement`: `.developing(growth:)`, `.playingTime(growth:)`.
- `LeagueOption(league:startsNeeded: Double, expectedStarts: Double)`.
- `StayReason`: `.inTheU18s(age: Int)`, `.belowEstablished`, `.noLeagueListed`, `.tooFewStarts` (no league where he would start gives a regular starter the bar).
- `LoanOutAdvice` without `staying`; `LoanOutEntry` without `fullGames` (its decoder ignores the old key).
- `LoanOut.startsAsked(rules:) -> Double`; `MatchPoints` keeps `tier`, `comfortableTier`, `expectedStarts` and is renamed `LoanTiers`.
- `LoanCheck.needed` is the bar; `belowEstablished` as now for a developing player.

- [ ] **Step 1: Write the failing tests** (replace the points tests): every offered league asks 3 (`startsNeeded == 3`) for a player with no established level and for one established at the league's own level; a league is offered when a regular starter gets 3 or more and not when he gets fewer (a league of 20 games in 10 months); a developing player is not offered a league below his established level and a player under the growth line is; the running check is on course at `ceil(3 × months)` starts and behind one short, for a developing and a playing-time loanee, with and without a league set; a 17-year-old in the U18 squad is better staying with `.inTheU18s(age: 17)`, and an 18-year-old there, and a 17-year-old in the U21s, are not; `updatedEntries` raises the established league from 11 appearances at a loan club whose league is set and above his own, not from 10, not with no loan league, not with a league the table lacks, and never lowers it; an entry JSON with `"fullGames": 12` decodes to an entry without it; the parameters' evidence and sources; `FitnessModel.problems` refuses a bar of 0 or less or not a number, and ages out of order.
- [ ] **Step 2: Run to see them fail** (`swift build --build-tests`: does not compile).
- [ ] **Step 3: Implement** as the interfaces say. In `placement`: leagues of the two tiers; for `.developing`, drop those below his established level; keep those whose `expectedStarts >= startsAMonth`; the U18 rule before the leagues; stay reason by what removed the leagues (below established, then too few starts, then none listed). `check`: `needed = startsAMonth`. Text: the starts line with the bar, the judgement line for `.developing` ("Likely to keep developing: his growth over the next season is estimated at 5.7, 5 or more, so no league below the level he is established at is offered."), the stay reasons, no points lines, no foot note.
- [ ] **Step 4: Run** `swift test --filter "LoanOut|LoanTiers|LoanFit|EngineParametersTests"`: pass, no warnings.
- [ ] **Step 5: Commit.**

### Task 2: The save's sentences

**Files:**
- Modify: `Advisors/LoanOut.swift` (`LoanOutProspect.isStalled`, `LoanOutAdvice.isStalled`), `Removal.swift` (hands the stall from his outlook's estimate), `Reporting/AdvisorText+Loans.swift`
- Test: `LoanOutTextTests.swift`, `LoanOutRemovalTests.swift`

- [ ] **Step 1: Failing tests:** the behind line of a loanee of 18 ends with "In your save a player of 18 or under with fewer than 3 starts a month grew less on loan than at home." and that of one of 19 does not, nor an on-course loan's; loan-out lines of a player of 19 and of 23 hold "In your save one or two first-team starts a month here grew a player of his age as much as a loan with regular starts." and those of 18 and 24 do not; a stalled player's loan-out lines hold "His growth has stalled: in your save a new loan club restarted one of six such players." and a growing player's do not; `Removal.report` hands the stall through.
- [ ] **Step 2: Run to see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the two suites: pass.
- [ ] **Step 5: Commit.**

### Task 3: The Loans tab's row

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/LoansPresentation.swift`, `AppModel+Loans.swift`, `LoansState.swift`, `LineupAppUI/Advice/LoansScreen.swift`, `SampleData` where it sets full games
- Test: `LoansPresentationTests.swift`, `LoansTests.swift`

- [ ] **Step 1: Failing tests:** a row has no full-games text or placeholder; its controls are the established league and the loan league; a saved file with `fullGames` loads and saves without it; the foot note is gone.
- [ ] **Step 2: Run to see them fail** (`tools/test_app.sh --filter Loans`).
- [ ] **Step 3: Implement:** remove the field from the row, the model's action and the view.
- [ ] **Step 4: Run both full suites;** follow any moved expectation by the rule (a figure that follows the rule is corrected; a scenario that no longer sets up what its name says is set up again).
- [ ] **Step 5: Draw the pictures and run the scroll check;** look at the Loans tab's pictures (default, small, dark).
- [ ] **Step 6: Commit.**

## Part 2: the Loan record

### Task 4: Stalled months in the engine

**Files:**
- Modify: `Advisors/LoanRecord.swift` (`LoanRecordMonth.isStalled`), `Advisors/LoanRecordReport.swift` (`LoanRecordRow.abilityWithoutStalled`, `attributesWithoutStalled: LoanRecordFigure?`, `stalledMonths: Int`), `Reporting/AdvisorText+LoanRecord.swift`
- Test: `LoanRecordMonthsTests.swift`, `LoanRecordReportTests.swift`, `LoanRecordTextTests.swift`

**Interfaces (produced):** `LoanRecord.months(from:stallDays:)`; `LoanRecordMonth.isStalled: Bool`; a row's two optional figures and its count; `AdvisorText.loanRecordWithoutStalled(_ row:measure:) -> String?` ("Without 39 stalled months: 30 months, +0.7 ability a month, 0.4 under home."; "level with home"; no comparison when no month has a baseline); the month line ends " · stalled"; the player's panel line counts them.

- [ ] **Step 1: Failing tests:** a month is stalled when his readings show no rise for 183 days to its start and he is below his potential; not at 182 days, not at his potential, not when his ability rose within the span, not in his first 182 days of readings; a rise ends the stall for the months after; a row's second figure leaves out exactly the stalled months and is nil with none; the sentences.
- [ ] **Step 2: Run to see them fail.**
- [ ] **Step 3: Implement.** The stall is read from the player's own readings in time order: the latest day on or before the month's start on which his ability was lower than at the start, else his first reading; stalled when the start is `stallDays` or more after it (after his first reading when it never was lower) and `potential > ability`.
- [ ] **Step 4: Run** `swift test --filter LoanRecord`: pass.
- [ ] **Step 5: Commit.**

### Task 5: The Loan record tab

**Files:**
- Modify: `LineupAppCore/LoanRecordPresentation.swift`, `AppModel+LoanRecord.swift` (hands `stallDays`), `LineupAppUI/Advice/LoanRecordScreen.swift` only if a row needs a second line it cannot already show, `SampleData+LoanRecord.swift` (a stalled player in the sample)
- Test: `LoanRecordPresentationTests.swift`

- [ ] **Step 1: Failing tests:** a row with stalled months carries the engine's second line under each measure and one without does not; a player's month line says stalled; the sample has a stalled player.
- [ ] **Step 2: Run to see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run both full suites; draw the pictures; run the scroll check;** look at the Loan record's pictures.
- [ ] **Step 5: Commit.**

### Task 6: Notes

- [ ] `docs/notes/engine.md` (Loans, Loan record, the parameter count), `docs/notes/app.md` (Loans tab, Loan record, pictures checked), `docs/notes/history.md`, `docs/notes/plans.md`, `docs/notes/proposed-changes-from-research.md` (P44, P46, P47, P48, P49 built; P45 not taken), `CLAUDE.md` (test counts). Commit.
