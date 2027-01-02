# Stay or Loan Between Seasons Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stop the app advising a loan for a player who got his matches last season, and have the Loans tab and Loan candidates weigh staying at the starts he really had.

**Architecture:** Three rules in the engine, each where its fault is: `Development.matchesHere`, `LoanCandidates.staying` and `LoanOut.placement`. The app hands Loan candidates the confirmed lineups it already holds; everything else reaches the engine through `Removal.report`, which has them.

**Tech Stack:** Swift 6, Swift Testing, Foundation only.

**Spec:** `docs/superpowers/specs/2027-01-01-fm27-stay-or-loan-between-seasons-design.md`

## Global Constraints

- Every new number sits in `loanOutRules` or reuses one that exists, with its evidence label and source.
- No silent defaults: a young player without Professionalism is `RatingError.missingAttribute`.
- Every rule has a test where it changes an outcome and one where it does not.
- Every sentence is the engine's; every `switch` over a changed enum stays exhaustive.
- The share of matches asked stays a third; the bar of 3 starts a month and the aim and fallback leagues do not change.
- Engine tests: `cd LineupEngine && swift test --filter <Suite>`. App tests: `tools/test_app.sh --filter <Suite>`.
- One commit a task on `fm27-native`. Nothing from the owner's save is committed.

## Review Focus

1. **A player who truly is not playing** (5 starts of 67 last season) is still short of matches in July. Test in Task 1.
2. **A player who joined in January** is not judged in July on the matches before he came. Test in Task 1.
3. **A player who was out on loan last season** has no home starts in July, with no error. Test in Task 2.
4. **In May,** with the season's loan months over, the Loans tab compares the coming season, so it does not put everybody under Better staying. Test in Task 3.
5. **A young player without Professionalism** stops the Loans advice with the error that names him. Test in Task 3.

---

### Task 1: The matches test between seasons

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Planner/StartHistory.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Development.swift` (`MatchesHere`, `matchesHere`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Development.swift` (`matchesHere(_:)`)
- Test: `LineupEngine/Tests/LineupEngineTests/DevelopmentTests.swift`, `AdvisorTextTests.swift`

**Interfaces:**
- Produces: `MatchesHere.since: Day?` (in `init`, default nil): the 1 August his starts were counted from when the whole season was read; nil for the 60 days or the last six.
- Produces, on `StartHistory`: `func seasonLineups(endingOn day: Day, countingBack minimum: Int, leavingOut: Set<FixtureID>) -> (lineups: [ConfirmedLineup], since: Day)?`: the earliest of the last `minimum` lineups on or before `day` names a season; every lineup from that season's 1 August to `day` is returned. Nil with no lineup.

- [ ] **Step 1: Write the failing tests** in `DevelopmentTests`, with a history of 67 competitive lineups from August 2034 to 27 May 2035 and a second-eleven player:

```swift
// He started 35 of the 67, but 1 of the last 6. On 18 July 2035 the whole season is read.
#expect(found == MatchesHere(starts: 35, matches: 67, basis: .startedEnough, since: Day(year: 2034, month: 8, day: 1)))
// The same on 10 June 2035, though the last 60 days hold six or more.
// On 10 January 2035, with six or more in 60 days: those 60 days alone, since == nil (as before).
// On 20 August 2035 after two new matches: 2034/35 and the two, since 1 Aug 2034.
// Review Focus 1: he started 5 of the 67 -> .startedTooFew, starts 5, matches 67.
// Review Focus 2: joined 1/5/2035 -> matches counts only those from 5 January; missed is the rest.
// A friendly in July is not counted. With three lineups in all: his place in the elevens decides, as before.
```

`AdvisorTextTests`: `"He has started 35 of your 67 matches since 1 Aug 2034, not counting friendlies."`; with matches left out, `"…of the 40 matches he could play in since 1 Aug 2034, not counting friendlies."`; a count without `since` reads as it does today.

- [ ] **Step 2: Run** `swift test --filter DevelopmentTests` — fails to compile (`since`).
- [ ] **Step 3: Implement.** In `matchesHere`: take the 60 days' lineups; when `asOf.month` is one of `growthRules.stallOffMonths` (June, July) or they number under the minimum, take `seasonLineups` instead and carry its `since`. Everything after (the first-choice case, the share, `couldPlay`, the fall back to his place in the elevens) runs on whichever list was taken.
- [ ] **Step 4: Run** `swift test --filter "DevelopmentTests|AdvisorText|LoanOutRemovalTests|LoanRecall"` — pass; fix older expectations only where a test's day falls in June or July.
- [ ] **Step 5: Commit** — "Between seasons, count a young player's matches over the whole of last season".

### Task 2: Staying, in July

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Planner/StartHistory.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanGrowth.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanCandidatesReport.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+LoanCandidates.swift` (`loanStaying`)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+LoanCandidates.swift` (`judgeLoanCandidates`)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanGrowthTests.swift`, `LoanCandidatesReportTests.swift`; `LineupApp/Tests/LineupAppCoreTests/LoanCandidatesTests.swift`

**Interfaces:**
- Produces:

```swift
// StartHistory
func starts(of player: PlayerID, from first: Day, to last: Day, leavingOut: Set<FixtureID>) -> Int

public struct HomeStarts: Equatable, Sendable { public let aMonth: Double; public let fromLastSeason: Bool }
/// His starts a month for the club: this season's from FMRTE, or before 1 August of a season not yet begun his
/// confirmed competitive starts of the season just ended over the months he was here in it. None when he is on loan.
static func homeStarts(_ player: Player, asOf: Day, history: StartHistory, friendlies: Set<FixtureID>) -> HomeStarts  // on LoanCandidates

// LoanStaying gains: public let startsFromLastSeason: Bool  (init default false)
public static func staying(_ player: Player, bid: LoanBid, asOf: Day, rules: LoanOutRules,
                           history: StartHistory = StartHistory([]), friendlies: Set<FixtureID> = []) throws -> LoanStaying
// LoanCandidates.report gains: history: StartHistory = StartHistory([]), friendlies: Set<FixtureID> = []
```

- [ ] **Step 1: Write the failing tests.** `LoanGrowthTests`, a first-team player with 34 confirmed competitive starts between 1 August 2034 and 31 May 2035 and FMRTE starts of "0":

```swift
let july = LoanCandidates.homeStarts(p, asOf: d(2035, 7, 18), history: history, friendlies: [])
#expect(abs(july.aMonth - 34 / (303 / 30.4375)) < 1e-9 && july.fromLastSeason)   // 1 Aug to 31 May is 303 days
// Joined 1/1/2035 with 15 of those starts after it: 15 over the 150 days from 1 January.
// Review Focus 3: loanedTo "Luton" -> aMonth 0. No lineups -> aMonth 0, fromLastSeason true.
// A July friendly he started is not counted.
// On 10 June 2035, and on 3 January 2035, FMRTE's starts are read as before: fromLastSeason false.
```

`staying` in July with that history equals `grown` at that rate with `atHomeFirstTeam` over the 303 days; without a history it is as today. Words: `"Staying with you: about +11.5 ability over 10.0 months, at 3.4 starts a month for you last season."`. App: `judgeLoanCandidates` on a model with confirmed lineups gives a bid's `staying.startsAMonth` above 0 in July.

- [ ] **Step 2: Run** `swift test --filter LoanGrowthTests` — fails to compile.
- [ ] **Step 3: Implement.** Move the starts reckoning out of `staying` into `homeStarts`; add the July branch. The app passes `StartHistory(history.map(\.lineup))` and the friendlies as `AppModel+Advice.swift` builds them.
- [ ] **Step 4: Run** `swift test --filter "LoanGrowthTests|LoanCandidatesReportTests|AdvisorText"` and `tools/test_app.sh --filter LoanCandidates` — pass.
- [ ] **Step 5: Commit** — "In July, set a loan against staying at the starts he had here last season".

### Task 3: The Loans tab weighs growth

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (`StayReason`, `LoanOutInputs`, `placement`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanGrowth.swift`, `Parameters/LoanOutRules.swift` (`LoanGrowthRules.measuredToMonth` 4, `measuredToDay` 30)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift` (hand its history and friendlies to the loan inputs)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift` (`loanStayReason`)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanOutTests.swift`, `LoanOutTextTests.swift`, `LoanOutRemovalTests.swift`

**Interfaces:**
- Consumes: Task 2's `LoanCandidates.homeStarts`; `LoanCandidates.grown` and `growth`.
- Produces:

```swift
// StayReason gains:
case growsMoreHere(staying: Double, loan: Double, startsHere: Double, lastSeason: Bool, league: String)
// LoanOutInputs gains (init defaults): history: StartHistory = StartHistory([]), friendlies: Set<FixtureID> = []
/// Staying against the better of the aim and fallback leagues, over the season in hand or, from 1 May, the one to come.
static func stayingAgainstLoan(_ player: Player, aim: TierOption?, fallback: TierOption?, asOf: Day,
                               inputs: LoanOutInputs, rules: LoanOutRules) throws
    -> (staying: Double, loan: Double, starts: HomeStarts, league: LoanLeague)?       // on LoanOut; nil with no option
```

- [ ] **Step 1: Write the failing tests** in `LoanOutTests`, with the suite's own `placement` helper:

```swift
// 20, ability 161 of 187, Professionalism 17, first team, 34 starts last season; 18 July 2035.
// -> .advice with loanHimOut == false, aim == nil, fallback == nil, and
//    stayReason == .growsMoreHere(staying: s, loan: l, startsHere: 34 / (303 / 30.4375), lastSeason: true, league: "Premier League")
//    where s == grown(age 20, room 26, prof 17, added atHomeFirstTeam, perStart 0.19, that rate, months 303 / 30.4375)
//    and   l == growth(tier 1, startsAMonth: the Premier League's regular starter's, months 272 / 30.4375).ability, s > l.
// The same player with no starts here and in the U21s: loanHimOut == true, as before (the loan grows him more).
// A league given as a band counts 3 starts a month.
// In the U18s at 17, and in the squad plan's first eleven: their own reasons still come first.
// Review Focus 4: on 10 May 2035 the months are 1 August 2035 to 31 May and to 30 April 2036, not the days left.
// Review Focus 5: no Professionalism -> throws RatingError.missingAttribute naming him.
```

`LoanOutTextTests`, exact copy:

    Staying is likely to grow him more: about +11.5 at 3.4 starts a month here last season, against about +8.5 as a regular starter in the Premier League (this tool's estimate, from your own loans).
    Staying is likely to grow him more: about +9.2 at 2.0 starts a month here, against about +8.5 as a regular starter in the Premier League (this tool's estimate, from your own loans).

With no starts counted: "…about +6.0 with no starts here counted, against…". `LoanOutRemovalTests`: such a player's advice is "Keep and develop" with `.stayingBetter`, and he is in `betterStaying`.

- [ ] **Step 2: Run** `swift test --filter LoanOutTests` — fails to compile.
- [ ] **Step 3: Implement.** The season in hand is the one `asOf` is in, or the next once `asOf` is past its 30 April. Both run from the later of `asOf` and that season's 1 August: staying to its 31 May with `grown` at `homeStarts` and the squad's added figure (as `staying` picks it), the loan to its 30 April with `growth` at the tier and the starts of the option's first league with a figure (3 for a band). In `placement`, after the options and only when he does not already stay: if staying is not less than the loan (allow `startsNoise`), clear the options and give `.growsMoreHere`. `Removal.report` copies its `history` and `friendlies` into the loan inputs it passes on.
- [ ] **Step 4: Run** `swift test --filter "LoanOut|LoanTiers|AdvisorText|LastLoan|SaleOutlook"` then the whole engine suite — pass. Older tests whose young player now stays get the starts or squad that keeps their purpose, each with a comment.
- [ ] **Step 5: Commit** — "Keep a player on the Loans tab when staying is likely to grow him more".

### Task 4: The app, the owner's data, the notes

**Files:**
- Modify: sample data and tests under `LineupApp/` where a sample player moves lists
- Temporary, never committed: `LineupApp/Tests/LineupAppCoreTests/ZZProbeTests.swift`
- Modify: `docs/notes/engine.md`, `docs/notes/app.md`, `docs/notes/history.md`, `docs/notes/plans.md`, `CLAUDE.md` (test counts)

- [ ] **Step 1: Run** `tools/test_app.sh`; where a sample player has moved between the Loans tab's lists, update the test's expectation with a comment saying why.
- [ ] **Step 2: Draw the pictures** and look at the Loans tab and Player Removal; run the scroll check.
- [ ] **Step 3: Probe a copy of the owner's data** against the build before this plan (check out `6ed5914` into a scratch worktree for the "before"): Joe Tivey's advice, and by name every player who moves between "Loan him out", "Better staying" and "Getting his matches here". Delete the probe, the copy and the worktree.
- [ ] **Step 4: Both whole suites**, side by side; notes for each area, the history entry with the list of who moved, the plans line, the counts.
- [ ] **Step 5: Whole-change review** by a fresh reviewer; fix what is important, each with a failing test first.
- [ ] **Step 6: Offer the install**, then commit and push, and move `main` forward.

## What changed during the build

- **The last six still count.** The design replaced the last six matches with the whole season between seasons. The review pointed out that this judged a second-eleven player on the season alone, so one who ended it in the team could be sent out for the months before, which is what the owner chose against on 15 December 2026. A player now has enough on the last six or on the whole season; the season's count is the one said when he is short on both or passes on the season alone.
- **A thin window mid-season reads the season so far**, as the design's "whenever the 60 days hold fewer than six" says, and again only in the player's favour.
- **Staying and the loan are compared over the same months on the Loans tab, both to 30 April.** The design had staying run to 31 May. The extra month at home at the full rate was worth about a point and a half to a young player with room, where the record has May worth under half a point more at home than on loan. Loan candidates still runs staying to 31 May or the bid's end, so the two screens' staying figures differ for the same player.
- **Last season's starts are read until six competitive matches of the new season are confirmed** (`LoanGrowthRules.seasonReadFromMatches`), not only before 1 August. Without it a player's starts here fell to none on 2 August and the Loans tab turned him from staying to a loan in the loan window (the review's finding).
- **From 30 April itself the coming season is compared**, not from the day after: on the day nothing is left of the loan months and everybody tied at nothing.
- **The Loans advice reads Professionalism again**, for the growth estimate, and only for a player it would offer a league. A test of 14 December 2026 said it read none of his attributes; it now says what is read and why.
- **The reason carries the league, not its name**, so the sentence can word a reputation band.
- **The "before" on the owner's data** was first restated inside the probe and then, since the restatement misread one player, run properly from a scratch worktree of the commit before this plan.

## What the whole-change review found

A fresh reviewer read the four commits. Nothing critical. Fixed the same day, each with a failing test first: last season's starts dropped on 2 August; everybody better staying on 30 April; the season's count overriding the last six. Two stale comments were corrected.

## Limits and small faults left

- Beyond 120 days the app keeps one fitness reading a month, so when the whole season is counted a long injury last season is only month-accurate: a player hurt for part of it can be counted short of matches in July. He is less often, now that the last six also count, and the Loans tab still sets his growth here against a loan.
- Last season's rate divides his starts by the calendar months from 1 August, or from the day he joined. A player back from a half-season loan reads low. Lineups never confirmed, as on a holiday run, are starts not counted. Both understate staying.
- With no lineup of last season at all, July says "with no starts for you last season", which is not known.
- A `measuredToMonth` and `measuredToDay` that made no date would compare nothing, with no error; a test pins the bundled 30 April.
- The close season for the matches test is the stall rule's months off (June and July): changing those would move it.
- "Staying is likely to grow him more" is said on a tie.
- On the owner's data on 18 July 2035 nobody is kept by the growth comparison alone: the two players who moved are kept by the matches count. The comparison was seen working only in tests.

## Since then

The owner asked for the small faults above to be dealt with the same day, and chose by cards how (`docs/notes/history.md`, "Close calls"). Fixed: the starts rate (now his share of the matches he could play in, so a half-season loan and months with nothing confirmed no longer lower it); "with no starts for you last season" where nothing of last season is confirmed (now said to be not known); a measured-to day that makes no date (refused); the close season tied to the stall rule's months (its own rule); "more" said on a tie (staying now wins only by more than a point, and within a point the two are called level). Also found then, and not known when this plan closed: in the app the Loans tab's comparison was handed no confirmed lineups, because `Removal.report` copied them only in the overload the app does not call. It ran at no starts between seasons; nobody on the owner's data was moved by it either way. Still standing: a long injury last season is only month-accurate, and lineups never confirmed are starts not counted when the matches around them were confirmed.

