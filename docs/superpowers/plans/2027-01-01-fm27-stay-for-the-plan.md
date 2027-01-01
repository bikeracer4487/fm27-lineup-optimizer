# Stay and play for the squad plan: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A player in the squad plan's first eleven one season on is kept at home by the Loans advice, developed for the team by Player Removal and favoured for starts by Match Selection.

**Architecture:** The plan's first eleven a season on is worked out inside `Advisors` between two passes of Player Removal, and carried as `plannedNextSeason: [PlayerID: SlotID]`. `Development.outlooks` marks each such player's `Outlook.plannedFirstAt`, and `Removal.isWorthDeveloping` answers yes for a marked outlook, so every reader of that function follows. Loans and the planner read the mark for their own sentences and for the medium-fixture favour.

**Tech stack:** Swift 6, Swift Testing, Foundation only (`LineupEngine`); SwiftUI app core (`LineupAppCore`) for the wiring.

**Spec:** `docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md`

## Global constraints

- `CLAUDE.md`'s rules for the engine and the app hold: no silent defaults, every tunable number in `EngineParameters` or a rules struct with an evidence label and source, every rule a test where it changes an outcome and one where it does not, every sentence in `Reporting/`, exhaustive switches with no `default`, clean test output.
- `EngineParameters` stays under 1 KB: new numbers go inside `LoanSaveRules`, which is already behind a `Parameter`.
- One commit at the end, after the optimized app tests pass and the pictures have been looked at (the owner's rule of 5 December 2026), not one a task.
- The map is named `plannedNextSeason` everywhere; the mark on an outlook is `plannedFirstAt`.
- The horizon is 1 season (`SquadPlan.seasonsOffered.first`). The two-season plan decides nothing.

## Review focus

1. A planned player who cannot yet play his planned slot (familiarity under 10, no retraining): he stays and gets the floor, but no medium favour. Test in Task 6.
2. A fixture whose tactic lacks the planned slot: no medium favour, no crash. Test in Task 6.
3. Turning a plan step down must move the Loans advice at once. Test in Task 7.
4. A player marked to sell or advised to leave is never in `plannedNextSeason`. Test in Task 5.
5. The second pass of Player Removal leaves `advisedToLeave` as the first had it. Test in Task 5.

---

### Task 1: The plan's first eleven alone

**Files:** Modify `LineupEngine/Sources/LineupEngine/Advisors/SquadPlan.swift`; test `LineupEngine/Tests/LineupEngineTests/SquadPlanTests.swift` (or the suite that holds the report's tests).

**Produces:**

```swift
extension SquadPlan {
    /// The first eleven of the squad `seasons` seasons on, by the solve `report` uses: each placed player and his slot.
    public static func firstEleven(tactic: Tactic, players: [Player], ownClub: String?, seasons: Int, going: [Going],
                                   accepted: [Retraining], turnedDown: Set<SquadPlanChoice>, growth: GrowthContext,
                                   catalog: RoleCatalog, profile: RatingProfile,
                                   parameters: EngineParameters) throws -> [PlayerID: SlotID]
}
```

- [ ] Test `theFirstElevenAloneIsTheReports`: on the captured squad and the sample tactic, for 1 and 2 seasons, `firstEleven(...)` equals `Dictionary(report.first.map { ($0.player, $0.slot) })`, with a retraining in `accepted` and a choice in `turnedDown`.
- [ ] Test `aPlayerGoingIsNotInTheFirstEleven`: a first-eleven player put in `going` is absent.
- [ ] Run, see them fail (no such function).
- [ ] Move `report`'s preparation and solve (everything down to `let solved = solve(values)`) into one private function both call; `report` keeps the steps. No behaviour of `report` changes.
- [ ] `cd LineupEngine && swift test --filter SquadPlan`: all pass.

### Task 2: The mark on the outlook

**Files:** Modify `Advisors/Development.swift`, `Advisors/Removal.swift`; tests in `DevelopmentTests` and `RemovalTests` (the suites that test `outlooks` and `isWorthDeveloping`).

**Produces:**

```swift
public struct Outlook { /* … */ public var plannedFirstAt: SlotID? = nil }
// Development
public static func outlooks(players:ownClub:assignments:tiers:retraining:parameters:growth:
                            plannedNextSeason: [PlayerID: SlotID] = [:]) throws -> [PlayerID: Outlook]
static func outlooksOnLoan(… plannedNextSeason: [PlayerID: SlotID] = [:])   // unchanged result: loanees are not marked
// Removal
static func isWorthDevelopingByReach(_ outlook: Outlook) -> Bool   // today's body of isWorthDeveloping
static func isWorthDeveloping(_ outlook: Outlook) -> Bool          // plannedFirstAt != nil || isWorthDevelopingByReach
```

- [ ] Tests: an outlook at level `.couldBeCover` with next-season growth of 5 or more is not worth developing and is growing to sell; the same outlook with `plannedFirstAt` set is worth developing and not growing to sell. `outlooks` sets the mark for a player in the map and leaves it nil for one who is not; a loanee in the map is not marked.
- [ ] Implement. `Scouting`'s calls pass nothing.
- [ ] `swift test --filter Development` and `--filter Removal` pass.

### Task 3: Loans keeps him

**Files:** Modify `Advisors/LoanOut.swift`, `Parameters/LoanOutRules.swift`, `Parameters/EngineParameters*.swift` (where `LoanSaveRules` is built), `Reporting/AdvisorText+Loans.swift`, `Reporting/AdvisorText+Development.swift`; tests `LoanOutTests`, `LoanOutTextTests`.

**Produces:**

```swift
public enum StayReason { case inTheU18s(age: Int), tooFewStarts, inThePlan(slot: SlotID) }
public struct LoanOutProspect { /* … */ public var plannedFirstAt: SlotID? = nil }   // set from outlook.plannedFirstAt in init(outlook:rules:)
public struct LoanSaveRules { /* … */ public var planStartsYoungToAge: Int   // 18
                                       public var planStartsYoung: Int }      // 3
extension AdvisorText {
    /// "In your first eleven a season on at left striker (Squad plan)"
    public static func plannedFirstEleven(at slot: SlotID) -> String
    public static func loanPlanStarts(age: Int, rules: LoanOutRules) -> String?
}
```

- `LoanOut.placement`: after the `notConsidered` checks, a prospect with `plannedFirstAt` gets advice with `loanHimOut` false, no aim or fallback, and `stayReason: .inThePlan(slot:)`. It is checked before the U18s' reason.
- `loanStayReason(.inThePlan(slot))` is `plannedFirstEleven(at:)` + ": keep him and play him."
- `loanPlanStarts`: at `planStartsYoungToAge` or under, "In your save 3 or more first-team starts a month grew a player of 18 more than a loan with regular starts, and 1 or 2 grew him less: give him 3." (numbers from the rules); from `firstTeamStartsFromAge` to `firstTeamStartsToAge`, `loanFirstTeamStarts`; else nil. `loanLines` adds it after the stay reason for `.inThePlan`.
- The two new numbers: `.fm27Measured`, source `docs/Research/fm27-development-in-the-save.md`, section 5 (age 18: 3 or more home starts +1.50, 1 or 2 +0.60, a loan with 3 or more +0.95).

- [ ] Tests: a planned player not first choice is advice to stay with `.inThePlan`; the same player unplanned is loaned out; a planned first choice stays `.notConsidered(.firstChoice)`; a planned player at his potential stays `.atPotential`; the lines at 18 and at 20 read as above; the parameter count and size tests still hold.
- [ ] Implement; fix every exhaustive switch over `StayReason`.
- [ ] `swift test --filter LoanOut` passes.

### Task 4: Player Removal keeps him to develop

**Files:** Modify `Advisors/Removal.swift`, `Reporting/AdvisorText+Development.swift` (the keep-reason sentences); tests `LoanOutRemovalTests`, `RemovalTests`, the text tests for keep reasons.

**Produces:**

```swift
public enum KeepReason { case stayingBetter, youthContract, shortContract, onLoan, inThePlan }
public struct RemovalReport { /* … */ public var plannedNextSeason: [PlayerID: SlotID] = [:] }
// Removal.report(… plannedNextSeason: [PlayerID: SlotID] = [:])  — handed to Development.outlooks, and to the report
```

- `youngAction`: after the youth-contract rule and before the loan rule, a player whose outlook has `plannedFirstAt` is `(.develop, .inThePlan)`.
- `advice`: when `plannedFirstAt` is set and `!isWorthDevelopingByReach(outlook)`, add the 0-point reason `plannedFirstEleven(at:)` + ", so he is developed for the team."
- The keep-reason sentence for `.inThePlan`: `plannedFirstEleven(at:)` + ": keep him and play him." in each place `.stayingBetter` has a sentence.

- [ ] Tests: a cover-at-best player with growth of 5 or more, in neither eleven, is `.loanForMatches` and growing to sell unplanned, and `.develop` with `.inThePlan`, not growing to sell, with the reason line, when planned; a planned player getting his matches is still `.play`; a planned player needed for cover is still watched for cover; an unplanned player's advice is unchanged by a map that names others.
- [ ] Implement; fix every exhaustive switch over `KeepReason`.
- [ ] `swift test --filter Removal` passes.

### Task 5: The two passes

**Files:** Modify `Advisors/Advisors.swift`; tests `AdvisorsTests` (or the suite that tests `Advisors.report`).

**Produces:**

```swift
public struct AdvisorsRequest { /* … */
    public var planTurnedDown: Set<SquadPlanChoice> = []
    public var contractsDismissed: Set<PlayerID> = []
    /// The game's day for Contracts; nil reads `asOf`.
    public var today: Day? = nil
}
```

- `Advisors.removal` (private): pass 1 `Removal.report` with no map; `Contracts.report` from it (dismissed `contractsDismissed`, wanted `renewing`, today `today ?? asOf`) for `notBeingRenewed`; `SquadPlan.going`; `SquadPlan.firstEleven(seasons: 1, …, accepted: request.accepted, turnedDown: request.planTurnedDown)`; pass 2 `Removal.report` with the map. `LoanOut.recalls` is worked out once and handed to both. An empty map returns pass 1 as it is.
- When `Contracts.report` or `firstEleven` throws, the map is empty and the advice is pass 1 (the design: "When the plan cannot be worked out, the advice is as it is today"); say so in the comment.

- [ ] Tests on the captured squad: `report.removal.plannedNextSeason` equals `SquadPlan.firstEleven` worked out by hand from the report's own `advisedToLeave`; `advisedToLeave` equals that of `Removal.report` with no map (Review focus 5); a player marked to sell is not in the map (Review focus 4); a choice in `planTurnedDown` that removes a player from the plan removes his `.inThePlan` advice.
- [ ] Implement.
- [ ] `swift test --filter Advisors` passes.

### Task 6: Match Selection favours him

**Files:** Modify `Planner/Planner.swift`, `Planner/ImportanceRules.swift`, `Reporting/AdvisorText+Development.swift`; tests in the suites for the development floor and the successor's favour.

**Produces:**

```swift
public struct PlanRequest { /* … */ public var plannedNextSeason: [PlayerID: SlotID] = [:] }
extension AdvisorText {
    /// "In your first eleven a season on at left striker (Squad plan): favoured for matches there (×1.05)"
    public static func plannedSuccessor(at position: String, factor: Double) -> String
}
```

- `Planner.developmentOutlooks` hands `request.plannedNextSeason` to `Development.outlooks`, so the floor follows from `isWorthDeveloping`.
- `successorSlots`: a player whose outlook has `plannedFirstAt` is also a successor at that slot when the fixture's tactic has it, his outlook has the slot and he is not first choice there, whatever his band and level; the adjustment's reason is `plannedSuccessor`. Where the ordinary rule already makes him a successor at the slot, the ordinary reason stands.
- `successors` (the medium cap): players with `plannedFirstAt` are ranked ahead of the rest, then by closeness, then by key.

- [ ] Tests: a cover-at-best planned player gets the floor in a low fixture and the successor's factor at his planned slot in a medium one, and neither when unplanned; nothing in a high fixture; nothing once he has had `developmentStartsPerMonth` starts; no medium favour when the tactic lacks the slot (Review focus 2) or his outlook lacks it (Review focus 1); with three candidates and a cap of two, the planned one is favoured ahead of a closer unplanned one.
- [ ] Implement.
- [ ] `swift test` (the whole engine, about three and a half minutes): all pass, no warnings.

### Task 7: The app's wiring and the command line

**Files:** Modify `LineupApp/Sources/LineupAppCore/AppModel+Advice.swift` (`advisorsRequest`), `AppModel+Plan.swift` (the `PlanRequest`), `AppModel+SquadPlan.swift` (`squadPlanChanged`), `LineupEngine/Sources/lineup-cli/main.swift` if `advise` builds its request by hand; tests `LoansTests`, `SampleSquadPlanTests` or `SquadPlanSheetTests`.

- `advisorsRequest()` sets `planTurnedDown: training.planTurnedDown`, `contractsDismissed: Set(contracts.dismissed.keys)`, `today: settings.currentDate`.
- The `PlanRequest` gets `plannedNextSeason: planRemoval?.part.removal.plannedNextSeason ?? [:]`.
- Turning a plan step down or showing it again has the advice worked out again (as any change to the request does) and the fixtures planned again.

- [ ] Tests: on the sample with young players, every player of `squadPlan(seasons: 1)`'s first eleven whom the Loans sheet lists is under Better staying, never under Loan out; turning his step down moves the advice (Review focus 3); the advice still uses the plan's Player Removal (`timesAdviceUsedThePlansRemoval`).
- [ ] Implement.
- [ ] `tools/test_app.sh`: all pass.

### Task 8: On the owner's data, the pictures, the notes

- [ ] Run the probe (`ZZProbeTests.swift`, kept in the scratchpad, copied into the test folder for the run and removed after) on a fresh copy of the owner's data: Hub, Olivares and Deen are under Better staying with their lines, Deen is not growing to sell, the plan's first eleven is what it was, and the time the advice takes is noted beside the time before.
- [ ] Draw the pictures and look at the Loans, Player Removal and Match Selection pictures, light and dark; run the scroll check.
- [ ] Notes: `docs/notes/engine.md` (Loans, the squad plan, Player Removal's young-player rule, the planner's favours), `docs/notes/app.md` (pictures checked), `docs/notes/history.md`, a line in `docs/notes/plans.md`, and the test counts in `CLAUDE.md`.
- [ ] Offer to install (`tools/build_app.sh`), then commit, push and move `main` forward.

---

## Decisions that changed during the build

- **One body, not an extracted solve (Task 1).** `SquadPlan.firstEleven` and `report` share a private `work(elevens:)`; with no elevens it stops before a step is worked out. The report's closures made pulling the solve out invasive.
- **The outlooks of players out on loan take no plan (Task 2).** They are never marked, so the parameter the plan gave `outlooksOnLoan` was dropped.
- **A planned player's reach is not counted against him (Task 4).** The design said he is developed for the team; a markedly lower reach would otherwise have sold him. His reach line ends ": not counted against him, as the squad plan has him in your first eleven".
- **The favour's sentence (Task 6)** reads "In your first eleven a season on at left striker (Squad plan): favoured for matches there (×1.05)", as the other favours end, where the design had the factor alone.
- **The app's wiring was written before its tests (Task 7).** The test of the advice being worked out again was then shown to fail with the old `squadPlanChanged` and pass with the new.
- **The picture run (Task 8).** `contracts-wanted` is gone and `loans-tall` is new: see `docs/notes/app.md`, "Loans" and "Pictures checked".
- **One commit at the end**, by the owner's rule of 5 December 2026, not one a task.

## What the review found (1 January 2027)

A fresh reviewer read the whole change. Three findings were fixed, each with a test that failed first:

- **The cap at medium ranked a planned player who is close or on course at his planned slot as unplanned.** He is now ranked as planned whatever the basis (`aPlannedPlayerWhoIsCloseComesFirstUnderTheCapToo`).
- **A change of today's date left the advice and the match plan stale**, since who is in his last year decides who the plan's eleven leaves out. The date change now goes through `squadPlanChanged()`, which plans again only when whom Player Removal advises to leave or the plan's eleven has changed (`aChangeOfTodayWorksTheAdviceOutAgain`, `aDayThatMovesNothingPlansNothingAgain`). A day step takes 0.3 s on the owner's squad.
- **The second pass could sell a player of the eleven for his wage** when the first had spared him for a last loan or for shown growth. A marked player is not sold for his wage (`aPlannedPlayerIsNotSoldForHisWage`).

Left as they are: a failure of Contracts drops the plan from the advice while the Squad plan tab still shows one (no input was found that reaches it); "1 or 2" in the starts sentence is right only while `planStartsYoung` is 3, and neither new number is checked by `FitnessModel.problems`; no test has `contractsDismissed` or `today` change the eleven at the engine's level, or a Contracts action move the advice in the app; the plan's eleven is tested against a player marked to sell only, not one advised to leave or not renewed.

## Limits and small faults left

- A player out on loan who is in the plan's first eleven is not recalled for it.
- The command line's `plan` is handed no eleven; its `advise` is.
- Setting players aside on Contracts takes them out of the plan, which can bring another player in; the tool then recommends renewing him itself.
- A planned player whose planned slot he cannot yet play, or which the fixture's tactic lacks, has the development floor alone.
- When Contracts or the plan cannot be worked out, the advice is made without the plan and says nothing of it; the Contracts and Squad plan tabs say what stopped them.
- Not seen in a picture: a planned player's row on Player Removal and the favour's reason on a pick. The running app was not looked at.
