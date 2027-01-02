# Growth and Sale Estimates Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the app's growth estimates match what the owner's record shows, mark a loan that has gone flat, keep what Loan candidates expected of each loan, and show whether another season pays for a player who is not in the team.

**Architecture:** Six changes to the engine's advisors, each a number, a case or a value added to a type that exists, with its sentence in `Reporting/`. The app stores two new maps in the loans file and shows the engine's new lines on three screens. Nothing reads the sale sum to decide anything.

**Tech Stack:** Swift 6, Swift Testing, Foundation only (engine); SwiftUI and Observation (app). No new dependency.

**Spec:** `docs/superpowers/specs/2027-01-01-fm27-growth-and-sale-estimates-design.md`. Evidence: `docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md` (D5), sections 6, 8 and 10.

## Global Constraints

- Every new number sits inside `growthRules` or `loanOutRules`, with an evidence label and a source naming D5 and its section. `MemoryLayout<EngineParameters>.size <= 1024` still holds.
- No silent defaults: a player without Professionalism is `RatingError.missingAttribute`; a missing optional column gives a sentence.
- Every rule has a test where it changes an outcome and one where it does not.
- Every sentence is the engine's, in `Reporting/`. Views hold layout only. Every `switch` over a changed enum stays exhaustive, with no `default`.
- Money is shown in US dollars only, written by the function the wage limit's lines use.
- Test output is clean: no build warnings.
- Engine tests: `cd LineupEngine && swift test --filter <Suite>`. App tests, from the repository root: `tools/test_app.sh --filter <Suite>`.
- Work on branch `fm27-native`. One commit a task, saying why. Nothing from the owner's save is committed.
- The sale sum is never shown for a player in the first or second eleven, one getting his matches here, or one needed as cover, and it changes no advice.

## Review Focus

1. **A player on a bid has no Professionalism.** His bids show the error's sentence naming him; every other player's bids are still rated. Test in Task 3.
2. **A loans file saved before this change.** It opens with no expectations and loses nothing; one saved after opens the same again. Test in Task 7.
3. **A net-cost player who is in the second eleven or needed as cover.** He gets no sale sum. Test in Task 8.
4. **Ability at or above potential, or a reputation that is blank or 0.** Growth is 0 and never negative or not-a-number; the sale sum says the reputation is missing. Tests in Tasks 1, 3 and 8.
5. **A flat spell that runs through June and July, or a loanee with one reading.** The close season's days are not counted; one reading marks nothing. Tests in Task 4.

---

### Task 1: Season growth counts room to 50 (P58)

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Planner/GrowthRules.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (the `growthRules` entry, near line 1629)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Reach.swift` (the `growth(atAge:from:)` closure)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Development.swift` (`reachWorking`)
- Test: `LineupEngine/Tests/LineupEngineTests/ReachTests.swift`, `AdvisorTextTests.swift`

**Interfaces:**
- Produces: `GrowthRules.roomCounted: Int` (50). Later tasks add further fields to `GrowthRules`; each extends the same `init`.

- [ ] **Step 1: Write the failing tests** in `ReachTests`, with the suite's own player builder, Professionalism 20 (factor 1), Ambition 20, Determination 20, facilities 20:

```swift
@Test func seasonGrowthCountsRoomToFifty() throws {
    // 18, ability 100 of 180: 0.46 of 50, not of 80.
    #expect(abs(try estimate(age: 18, ability: 100, potential: 180).seasonGrowth - 23.0) < 1e-9)
}
@Test func seasonGrowthUnderFiftyIsUnchanged() throws {
    #expect(abs(try estimate(age: 18, ability: 100, potential: 140).seasonGrowth - 18.4) < 1e-9)
}
@Test func laterSeasonsCountTheRoomLeftToFifty() throws {
    let e = try estimate(age: 16, ability: 60, potential: 180)
    #expect(abs(e.bySeason[1] - 87.5) < 1e-9)    // 0.55 x 50
    #expect(abs(e.bySeason[2] - 115.0) < 1e-9)   // 0.55 x 50 at 17
    #expect(abs(e.bySeason[3] - 138.0) < 1e-9)   // 0.46 x 50 at 18
}
@Test func noGrowthAtOrAbovePotential() throws {
    #expect(try estimate(age: 18, ability: 150, potential: 140).seasonGrowth == 0)
}
```

In `AdvisorTextTests`: `reachWorking` for room 80 contains `"Only 50 points of his room are counted: in your save more room than that did not add to a season."`; for room 50 it does not.

- [ ] **Step 2: Run** `swift test --filter ReachTests` — the first and third fail (36.8 and 126.0).
- [ ] **Step 3: Implement.** Add `roomCounted` to `GrowthRules` and its `init`; `GrowthRules.problems` refuses a value under 1. In `Reach.estimate` the room in `growth(atAge:from:)` becomes `min(max(0, potential - ability), Double(rules.roomCounted))`. Set 50 in `EngineParameters`, and add to the entry's source: "room counted to 50: docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md section 8 (FM27 measured)". Add the sentence to `reachWorking` when `potential - current > roomCounted`.
- [ ] **Step 4: Run** `swift test --filter "ReachTests|AdvisorTextTests|GrowthTests|DevelopmentTests|SquadPlanForecastTests|RenewalWorthTests"`. Fix expectations in other suites only where they assert a growth computed on more than 50 points of room; each changed number gets a comment with its arithmetic.
- [ ] **Step 5: Commit** — "Count a young player's room to 50 in his season's growth".

### Task 2: Stalled only with 20 points of room or less (P60)

**Files:**
- Modify: `Planner/GrowthRules.swift`, `Parameters/EngineParameters.swift`
- Modify: `Advisors/Growth.swift` (`GrowthTrend`, `Growth.trend`)
- Modify: `Advisors/Reach.swift` (`ReachEstimate`, `ceiling(of:…)`)
- Modify: `Reporting/AdvisorText+Development.swift`
- Modify: every file the compiler names for a `switch` over `GrowthTrend`
- Test: `GrowthTests.swift`, `ReachTests.swift`, `AdvisorTextTests.swift`

**Interfaces:**
- Produces: `GrowthRules.stallRoomAtMost: Int` (20); `GrowthTrend.paused(since: Day)`; `ReachEstimate.pausedSince: Day?` (in its `==`); `AdvisorText.pausedLine(since: Day) -> String`.

- [ ] **Step 1: Write the failing tests** in `GrowthTests`, a player of 20 at ability 100 whose readings show 100 for 200 counted days (baseline day `d`):

```swift
#expect(trend(potential: 125) == .paused(since: d))        // room 25
#expect(isStalled(trend(potential: 120)))                   // room 20: stalled, as before
#expect(isStalled(trend(potential: 118)))                   // room 18
#expect(trend(potential: 125, age: 25) == .unknown)         // over stallUpToAge: unchanged
```

In `ReachTests`, with that paused trend in the context: `estimate.stall == nil`, `estimate.pausedSince == d`, `estimate.ceiling > 100`, `estimate.nextSeasonGrowth > 0`. In `AdvisorTextTests`: `pausedLine(since: Day(2035, 5, 7))` is exactly

    His growth has paused: no rise in his readings since 7 May 2035. In your save three in four such players with more than 20 points of room rose again within a year.

and `reachWorking` for a paused player ends with it and keeps its sentences of expected growth and likely caps.

- [ ] **Step 2: Run** `swift test --filter GrowthTests` — fails to compile (`paused`).
- [ ] **Step 3: Implement.** In `Growth.trend`, after the cap is found: room above `stallRoomAtMost` returns `.paused(since: baseline.day)`, otherwise `.stalled` as now. `Reach.ceiling` treats `.paused` as any unstalled player and returns its day; `ReachEstimate` carries it. Every other reader of `.stalled` is left alone; add the `.paused` case to each exhaustive switch with the behaviour of `.unknown`. The Loan record's `isStalled` months are not touched. Source: D5 section 8, label derived.
- [ ] **Step 4: Run** `swift test --filter "GrowthTests|ReachTests|AdvisorTextTests|StallCloseSeasonTests|AbilityRecordTests|LoanOutTests|DevelopmentTests"` — pass.
- [ ] **Step 5: Commit** — "Call a player stalled only when he has 20 points of room or less".

### Task 3: The loan and staying estimate (P57)

**Files:**
- Modify: `Advisors/LoanGrowth.swift`
- Modify: `Parameters/LoanOutRules.swift` (the `growth` entry, near line 355)
- Modify: `Advisors/LoanCandidatesReport.swift` (near line 247)
- Modify: `Reporting/AdvisorText+LoanCandidates.swift` (`loanGrowth`, `loanStaying`)
- Test: create `LineupEngine/Tests/LineupEngineTests/LoanGrowthTests.swift`; modify `LoanCandidatesReportTests.swift`

**Interfaces:**
- Produces:

```swift
LoanGrowthRules(perStart: 0.19, perStartALevel: 0.067, mostStarts: 4, youngToAge: 18,
                youngBase: -0.39, olderBase: -0.64, perRoom: 0.036, roomCounted: 40,
                perProfessionalism: 0.056, professionalismFrom: 13,
                atHomeFirstTeam: 0.18, atHomeU21: 0.02, atHomeU21Young: 0.63, atHomeU18: 1.01)

// Internal, so the tests reach it. `room` is potential less ability at the start.
static func grown(age: Int, room: Double, professionalism: Int, added: Double, perStart: Double,
                  startsAMonth: Double, months: Double, rules: LoanGrowthRules) -> Double

public static func growth(age: Int, ability: Int, potential: Int, professionalism: Int, tier: Int,
                          startsAMonth: Double, months: Double, rules: LoanOutRules) -> LoanGrowth
public static func staying(_ player: Player, bid: LoanBid, asOf: Day, rules: LoanOutRules) throws -> LoanStaying
```

- `atHomeU21Young` and `atHomeU18` apply up to `rules.save.value.stayInTheU18sToAge` (17). An older player in the U18 squad takes `atHomeU21`, as now.

- [ ] **Step 1: Write the failing tests** in `LoanGrowthTests` (`r` is `EngineParameters.standard.loanOutRules.value.growth.value`; `near` allows 0.02):

```swift
// On loan, 18, room 45, Professionalism 13, nine months.
#expect(near(grown(age: 18, room: 45, professionalism: 13, added: 0, perStart: 0.19,  startsAMonth: 3.2, months: 9, rules: r), 14.07))
#expect(near(grown(age: 18, room: 45, professionalism: 13, added: 0, perStart: 0.257, startsAMonth: 3.1, months: 9, rules: r), 15.56)) // a league above
#expect(near(grown(age: 18, room: 45, professionalism: 13, added: 0, perStart: 0.056, startsAMonth: 4.4, months: 9, rules: r), 11.01)) // two below
// Professionalism moves it.
#expect(near(grown(age: 18, room: 45, professionalism: 9,  added: 0, perStart: 0.19, startsAMonth: 3.2, months: 9, rules: r), 12.29))
#expect(near(grown(age: 18, room: 45, professionalism: 17, added: 0, perStart: 0.19, startsAMonth: 3.2, months: 9, rules: r), 15.84))
// Room past 40 adds nothing: 80 and 100 points give the same.
#expect(grown(age: 18, room: 80, …3.2, months: 9…) == grown(age: 18, room: 100, …3.2, months: 9…))
#expect(near(grown(age: 18, room: 80, professionalism: 13, added: 0, perStart: 0.19, startsAMonth: 3.2, months: 9, rules: r), 14.92))
// Worked a month at a time: the room left shrinks. Flat months would give 2.70.
#expect(near(grown(age: 21, room: 5, professionalism: 13, added: 0, perStart: 0.19, startsAMonth: 4, months: 9, rules: r), 2.34))
// A part month counts in proportion.
#expect(near(grown(age: 18, room: 45, professionalism: 13, added: 0, perStart: 0.19, startsAMonth: 3.2, months: 4.5, rules: r), 7.43))
// Never below nothing; nothing with no room.
#expect(grown(age: 22, room: 2, professionalism: 13, added: 0, perStart: 0.19, startsAMonth: 0, months: 9, rules: r) == 0)
#expect(grown(age: 18, room: -3, professionalism: 13, added: 0, perStart: 0.19, startsAMonth: 4, months: 9, rules: r) == 0)
// At home.
#expect(near(grown(age: 18, room: 45, professionalism: 13, added: r.atHomeU21,      perStart: 0.19, startsAMonth: 0, months: 9, rules: r), 9.36))
#expect(near(grown(age: 17, room: 50, professionalism: 13, added: r.atHomeU21Young, perStart: 0.19, startsAMonth: 0, months: 9, rules: r), 14.93))
#expect(near(grown(age: 17, room: 50, professionalism: 13, added: r.atHomeU18,      perStart: 0.19, startsAMonth: 0, months: 9, rules: r), 18.07))
#expect(near(grown(age: 19, room: 35, professionalism: 13, added: r.atHomeFirstTeam, perStart: 0.19, startsAMonth: 2, months: 9, rules: r), 9.21))
```

Also: `growth(…tier:)` for a player under 84 gives `perStart` 0.19 whatever the tier; `staying` for a 17-year-old in the U21 squad uses `atHomeU21Young` and for an 18-year-old in the U18 squad `atHomeU21`.

In `LoanCandidatesReportTests` (Review Focus 1): two players with bids, one with Professionalism removed. His candidates carry `problem` equal to `ErrorDescriptions.describe(RatingError.missingAttribute(player: name, attribute: .professionalism))` and no growth; the other player's candidates have a growth figure.

- [ ] **Step 2: Run** `swift test --filter LoanGrowthTests` — fails to compile.
- [ ] **Step 3: Implement.** A month is

```
base (youngBase at youngToAge or under, else olderBase)
  + perRoom × min(room left, roomCounted)
  + perProfessionalism × (professionalism − professionalismFrom)
  + added + perStart × min(startsAMonth, mostStarts)
```

kept between 0 and the room left. `grown` runs the whole months in order, each on the room left after those before it, then the fraction of a month in proportion. `perStart(_:rules:)` is unchanged in shape. `growth` and `staying` read Professionalism from the player and throw when it is missing; `LoanCandidatesReport` catches it where it already catches the share's error and sets `problem`. Source for the parameter: "the owner's save to 14 July 2035, docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md section 6: 2,918 months of 208 players of 23 and under, August to April; each season predicted from the other five, out by 2.9 ability over 319 stays against 3.5 before", label FM27 measured.
- [ ] **Step 4: Run** `swift test --filter "LoanGrowthTests|LoanCandidatesReportTests|LoanFitTests|AdvisorTextTests"`. Where an existing test asserts an old figure, replace it with the new arithmetic in a comment.
- [ ] **Step 5: Commit** — "Estimate growth on loan and at home with a limit on room and Professionalism".

### Task 4: A flat spell, in the engine (P59)

**Files:**
- Modify: `Planner/GrowthRules.swift`, `Parameters/EngineParameters.swift`
- Modify: `Advisors/Growth.swift` (`GrowthContext`, `Growth.context`, new `Growth.flatSpell`)
- Modify: `Advisors/LoanOut.swift` (`LoanCheck`), `Advisors/Removal.swift` (near line 392, where each check is built)
- Modify: `Reporting/AdvisorText+Loans.swift`
- Test: `GrowthTests.swift`, `LoanOutTests.swift`, `AdvisorTextTests.swift`

**Interfaces:**
- Produces:

```swift
public struct FlatSpellRate: Equatable, Sendable { public var fromDays: Int; public var aMonth: Double }
// GrowthRules gains: flatSpellDays: Int (60), flatSpellToAge: Int (23),
//   flatSpellRates: [FlatSpellRate] ([60: 0.25, 150: 0.15]), flatSpellEndsMonth: Int (4), flatSpellEndsDay: Int (30)

public struct FlatSpell: Equatable, Sendable { public let since: Day; public let days: Int }
public static func flatSpell(of player: Player, readings: [FitnessReading], asOf: Day,
                             parameters: EngineParameters) -> FlatSpell?       // on Growth
// GrowthContext gains: public var flat: [PlayerID: FlatSpell]  (init default [:])

public struct LoanFlatSpell: Equatable, Sendable {
    public let since: Day; public let days: Int
    public let likelyMore: Double          // by the season's end, never above his room
    public let recall: RecallTiming
}
// LoanCheck gains: public var flat: LoanFlatSpell? = nil
public static func flatSpell(for player: Player, spell: FlatSpell?, asOf: Day, rules: LoanOutRules,
                             growth: GrowthRules) -> LoanFlatSpell?            // on LoanOut
public static func loanFlatLines(_ flat: LoanFlatSpell, behind: Bool) -> [String]   // on AdvisorText
```

- [ ] **Step 1: Write the failing tests.**

`GrowthTests`, readings of ability 120 on 1 Sep 2034, 122 on 12 Oct 2034 and 122 on 25 Dec 2034, potential 150:

```swift
#expect(Growth.flatSpell(of: p, readings: r, asOf: d(2034,12,25), parameters: .standard) == FlatSpell(since: d(2034,10,12), days: 74))
// Never lower before: counted from his first reading.
// One reading: nil.  Ability at or above potential: nil.
// Through the close season (122 from 1 May 2034, latest 20 Aug 2034): days == 50, June and July not counted.
```

`LoanOutTests`, with that spell, a player of 19 out on loan, `asOf` 25 Dec 2034:

```swift
let flat = try #require(LoanOut.flatSpell(for: p, spell: spell, asOf: d(2034,12,25), rules: rules, growth: growth))
#expect(flat.days == 74 && flat.since == d(2034,10,12))
#expect(abs(flat.likelyMore - 0.25 * 126 / 30.4375) < 1e-9)      // 126 days to 30 April
#expect(flat.recall == LoanOut.recallTiming(on: d(2034,12,25), rules: rules.recall.value))
// 59 days: nil.  60 days: marked.  150 days: the rate is 0.15.  Aged 24: nil.
// Room of 1 left: likelyMore == 1.  asOf after 30 April: likelyMore == 0.
```

A `Removal.report` test: the loanee's check in `report.loans` carries `flat`, and its `state` is what it was without the readings.

`AdvisorTextTests`, exact copy for 74 days since 12 Oct 2034, window opening 1 Jan 2035, `likelyMore` 1.03, not behind:

    No rise in his ability for 74 days of play, since 12 Oct 2034. In your save a player who had gone two months without one rose in the following month one time in five.
    He can be recalled when the window opens on 1 Jan 2035, if the loan allows it.
    At that rate he is likely to gain about 1 more by the end of April.

With the window open: "He can be recalled now, while the window is open until 31 Jan 2035, if the loan allows it." With none: "No window opens before his loan ends." When `behind` is true the recall line is left out, since the line for a loan behind its starts already says it. `likelyMore` under 0.5 reads "At that rate he is not likely to gain more by the end of April." `loanCheckLines` puts these after the check's own line.

- [ ] **Step 2: Run** `swift test --filter GrowthTests` — fails to compile.
- [ ] **Step 3: Implement.** `Growth.flatSpell` takes the readings holding an ability on or before `asOf`, in day order; needs two; `since` is the day of the first reading after the last one lower than his ability today (his first reading when none is lower); `days` is `rules.stallDaysCounted(from: since, to: latest.day)`. `Growth.context` fills `flat` for every player it has a spell for. `LoanOut.flatSpell` applies the age, the 60 days and below-potential, picks the rate of the highest `fromDays` reached, and multiplies by the days from `asOf` to the season's 30 April over `LoanGames.daysAMonth`. `Removal.report` sets `check.flat` from its `growth` context. Dates in the sentences use `fullDay`. Label FM27 measured, D5 section 8.
- [ ] **Step 4: Run** `swift test --filter "GrowthTests|LoanOutTests|AdvisorTextTests|LoanRecallTests|LoanRecallToSquadTests"` — pass.
- [ ] **Step 5: Commit** — "Mark a loan with no rise in ability for 60 days of play".

### Task 5: The flat mark on the Loans tab

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/LoansPresentation.swift` (`checkRow`, near line 70)
- Modify: the Loans tab's row view in `LineupApp/Sources/LineupAppUI/`
- Modify: `LineupApp/Sources/LineupAppCore/SampleData.swift` (one sample loanee's readings)
- Test: `LineupApp/Tests/LineupAppCoreTests/LoansPresentationTests.swift` (or the suite that holds `checkRow`'s tests)

**Interfaces:**
- Consumes: `LoanCheck.flat`, and `AdvisorText.loanCheckLines`, which already carries the new lines.
- Produces: the check row's `isFlat: Bool`.

- [ ] **Step 1: Find out whether a player out on loan has readings.** `grep -n "loanedTo\|loanedOut" LineupApp/Sources/LineupAppCore/AppModel+Fitness.swift LineupApp/Sources/LineupAppCore/FitnessState.swift`. If his readings are kept at each import, nothing more is needed. If they are not, keep an ability-only reading for each player out on loan at each import, in the place home players' are kept, and test it; do not read the snapshot archive on the advice's path.
- [ ] **Step 2: Write the failing test:** a model whose loanee has readings flat for 70 counted days gives a Loans row with `isFlat == true` and lines containing "No rise in his ability for 70 days of play"; without those readings `isFlat == false` and the lines are as before.
- [ ] **Step 3: Implement.** `isFlat = check.flat != nil`. The view gives a flat row the caution treatment a row behind its starts has, from `Theme`. Give one sample loanee readings that make him flat.
- [ ] **Step 4: Run** `tools/test_app.sh --filter LoansPresentation`, then draw the pictures (the command in `CLAUDE.md`) and look at the Loans tab, light and dark, default and smallest. Run the scroll check.
- [ ] **Step 5: Commit** — "Show a flat loan on the Loans tab".

### Task 6: What Loan candidates expected, in the engine (P62)

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/LoanExpectations.swift`
- Modify: `Parameters/LoanOutRules.swift` (`LoanCandidateRules` gains `expectationKeptDays: Int`, 120)
- Modify: `Advisors/LoanRecordReport.swift` (`LoanRecordPlayer`, `LoanRecord.report`)
- Modify: `Reporting/AdvisorText+LoanRecord.swift`
- Test: create `LoanExpectationsTests.swift`; modify `LoanRecordReportTests.swift`, `LoanRecordTextTests.swift`

**Interfaces:**
- Produces:

```swift
public struct LoanExpectation: Equatable, Codable, Sendable {
    public var club: String                 // as the bids file names it
    public var startsAMonth: Double?        // nil when its squad had not been fetched
    public var growth: Double               // over the loan
    public var staying: Double
    public var months: Double
    public var day: Day                     // when it was rated
    public var abilityAtStart: Int?         // set when the loan is first seen
}
public enum LoanExpectations {
    /// One for every bid of a held player that has a growth figure.
    public static func rated(_ report: LoanCandidatesReport, on day: Day) -> [PlayerID: [LoanExpectation]]
    /// `new` replaces a waiting one for the same player and club (names compared by PlayerID.normalise); the rest stay.
    public static func merged(_ waiting: [PlayerID: [LoanExpectation]], with new: [PlayerID: [LoanExpectation]])
        -> [PlayerID: [LoanExpectation]]
    /// `began`: the players first seen at a loan club today. Each one's waiting expectation for that club is kept for
    /// the club-season with his ability; his others are dropped. Waiting ones older than the rule's days are dropped.
    public static func settled(waiting: [PlayerID: [LoanExpectation]], kept: [PlayerID: [ClubSeason: LoanExpectation]],
                               began: [Player], today: Day, rules: LoanCandidateRules)
        -> (waiting: [PlayerID: [LoanExpectation]], kept: [PlayerID: [ClubSeason: LoanExpectation]])
}
public struct LoanExpectationLine: Equatable, Sendable {
    public let clubSeason: ClubSeason
    public let expected: LoanExpectation
    public let startsAMonth: Double?        // nil when starts are not shown or under a month has passed
    public let growth: Int                  // last reading at the club less his ability at the start
    public let isRunning: Bool              // his last reading there is on the record's last day
}
// LoanRecordPlayer gains: public let expectations: [LoanExpectationLine]  (init default [])
// LoanRecord.report gains: expectations: [PlayerID: [ClubSeason: LoanExpectation]] = [:]
public static func loanExpectationLine(_ line: LoanExpectationLine) -> String      // on AdvisorText
```

- [ ] **Step 1: Write the failing tests.**

`LoanExpectationsTests`:
- `rated`: a report with one held player and three bids (one with starts and growth, one with growth from a first choice's share only and no starts, one ruled out with no growth) gives two expectations; a player not held gives none.
- `merged`: a new rating of "Barnet" replaces the waiting "barnet " and leaves "Crewe".
- `settled`: he is first seen at "Barnet" on 15 Jul 2035 at ability 112 with "Barnet" and "Crewe" waiting: kept under `ClubSeason(club: "Barnet", season: 2035/36)` with `abilityAtStart == 112`, and he has nothing waiting. Seen at a club with no waiting expectation: nothing kept, his waiting dropped. A waiting one rated 121 days before `today` is dropped; one of 120 days stays.

`LoanRecordReportTests`: readings of a player at Barnet on 15 Jul 2035 (ability 112, starts blank), 30 Sep (115, 6 starts) and 31 Dec (119, 19 starts), an expectation with `abilityAtStart` 112 and the record ending 31 Dec: `growth == 7`, `startsAMonth == 19.0 / 4` (the four whole months from 1 August to 31 December, as `LoanOut.check` counts them), `isRunning == true`. The same with the record running on to June at home: `isRunning == false`. No expectation: `expectations.isEmpty`. `abilityAtStart` nil: growth counted from his first reading there.

`LoanRecordTextTests`, exact copy:

    Loan candidates expected 3.4 starts a month and +9 ability over the loan. He has had 4.8 a month and +7 so far.
    Loan candidates expected 3.4 starts a month and +9 ability over the loan. He had 4.8 a month and +7.
    Loan candidates expected +9 ability over the loan. He has gained +7 so far.

The third is for an expectation with no starts, or a loan with none shown. Starts are written to one decimal; growth as the month line writes a change, with a true minus.

- [ ] **Step 2: Run** `swift test --filter LoanExpectationsTests` — fails to compile.
- [ ] **Step 3: Implement** as the interfaces say. The months of "what he has had" are whole months from the later of his first reading at the club and 1 August to his last reading there, at most `seasonMonths`.
- [ ] **Step 4: Run** `swift test --filter "LoanExpectationsTests|LoanRecordReportTests|LoanRecordTextTests|LoanRecordMonthsTests"` — pass.
- [ ] **Step 5: Commit** — "Keep what Loan candidates expected of a loan, and set it against what he got".

### Task 7: Expectations in the app

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/LoansState.swift`
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+LoanCandidates.swift` (`change(_:)`, near line 51)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Loans.swift` (`recordLoans`, near line 105)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+LoanRecord.swift` (`loanRecordReport(_:)`)
- Modify: `LineupApp/Sources/LineupAppCore/LoanRecordPresentation.swift`, `SampleData+LoanRecord.swift`, and the Loan record's player panel view
- Test: the app suites that hold the loans state's coding, the Loan candidates model and the Loan record presentation

**Interfaces:**
- Consumes: Task 6's `LoanExpectations` and `LoanRecord.report(…expectations:)`.
- Produces: `LoansState.waitingExpectations: [PlayerID: [LoanExpectation]]`, `LoansState.expectations: [PlayerID: [ClubSeason: LoanExpectation]]`; `LoanRecordPlayerRow.expectationLines: [String]`.

- [ ] **Step 1: Write the failing tests.**
- Coding (Review Focus 2): a loans file holding only `entries` and `clubLeagues` decodes with both maps empty; a state with both filled encodes and decodes to itself.
- Reading bids that the report can rate fills `waitingExpectations`, and the loans file is saved; reading the same bids again saves nothing.
- The bids are replaced by a file without the player, then a refresh shows him at the club: his expectation is in `expectations` with his ability at that import, and he has nothing waiting.
- A refresh that shows a loan with nothing waiting keeps nothing and shows no line.
- The Loan record's row for the sample's loanee has one line in `expectationLines`, the engine's sentence as written.

- [ ] **Step 2: Run** `tools/test_app.sh --filter Loan` — fails.
- [ ] **Step 3: Implement.** Both maps are coded as the club leagues are, with `decodeIfPresent`. In `change(_:)`, after the state is stored, rate (`loanCandidatesReport`), merge into `waitingExpectations`, and save `.loans` when it changed. In `recordLoans`, the players who began are those whose entry's club differs from before and is not nil; settle, then save when anything changed. The Loan record's report is handed `loans.expectations`. Nothing in a test, a picture run or a sample run touches the real files.
- [ ] **Step 4: Run** `tools/test_app.sh --filter Loan`, draw the pictures and look at the Loan record's player panel; run the scroll check.
- [ ] **Step 5: Commit** — "Store each loan's expectation and show it on the Loan record".

### Task 8: Whether another season pays, in the engine (P61)

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/SaleValue.swift`
- Create: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+SaleValue.swift`
- Modify: `Parameters/LoanOutRules.swift` (`LoanOutRules.sale: Parameter<SaleValueRules>`, in `init` and `all`)
- Modify: `Advisors/Removal.swift` (`RemovalAdvice`, `Removal.report`)
- Test: create `SaleValueTests.swift`; modify `EngineParametersTests.swift` if it counts `loanOutRules.all`

**Interfaces:**
- Produces:

```swift
public struct SaleValueRules: Equatable, Sendable {
    public var intercept: Double            // 9.1812
    public var perAbility: Double           // 0.0326
    public var perPotential: Double         // 0.0203
    public var perYear: Double              // -0.1029
    public var perYearSquared: Double       // 0.0103
    public var ageCentre: Int               // 23
    public var perLogReputation: Double     // 0.8582
    public var reputationBase: Double       // 3000
    public var reputationPerPoint: Double   // 0.0103
    public var fewestAbility: Int           // 100
    public var toAge: Int                   // 27
    public var olderFromAge: Int            // 24
    public var mostValue: Double            // 160_000_000
    public var league: String               // "Premier League"
    public var symbol: String               // "$"
    public var players: Int                 // 102, for the sentence
}
public struct SaleOutlook: Equatable, Sendable {
    public let value: Double                // dollars, by the fit
    public let expectedGrowth: Double
    public let pointsToHoldValue: Double
    public let pointsNeeded: Double         // to hold his value and pay a year of his wage
    public let wageAYear: Double
    public let valueChange: Double          // at the expected growth, a year older
    public var net: Double { valueChange - wageAYear }
    public var pays: Bool { expectedGrowth >= pointsNeeded }
}
public enum SaleReading: Equatable, Sendable { case outlook(SaleOutlook), reputationMissing }
public enum SaleValue {
    static func value(ability: Double, potential: Int, age: Int, reputation: Double, rules: SaleValueRules) -> Double
    /// Nil where it was not measured.
    public static func reading(for player: Player, expectedGrowth: Double, league: String?, money: MoneyStyle,
                               parameters: EngineParameters) -> SaleReading?
}
// RemovalAdvice gains: public var sale: SaleReading? = nil
public static func saleLines(_ reading: SaleReading, money: MoneyStyle, rules: SaleValueRules) -> [String]  // on AdvisorText
```

- [ ] **Step 1: Write the failing tests** in `SaleValueTests` (`rules` the standard's):

```swift
// 24, ability 126 of 142, reputation 2,999, $32,620 a week, 2.3 points expected.
let v = SaleValue.value(ability: 126, potential: 142, age: 24, reputation: 2999, rules: rules)
#expect(abs(v - 9_611_914) < 10_000)
let o = outlook(age: 24, ability: 126, potential: 142, reputation: "2999", wage: 32_620, expected: 2.3)
#expect(abs(o.pointsToHoldValue - 1.74) < 0.01)
#expect(abs(o.pointsNeeded - 5.66) < 0.01)
#expect(abs(o.valueChange - 226_693) < 3_000)
#expect(abs(o.net - (-1_469_547)) < 5_000)
#expect(!o.pays)
// 23, ability 126 of 154, reputation 2,783, $17,942 a week, 9.8 expected.
let p = outlook(age: 23, ability: 126, potential: 154, reputation: "2783", wage: 17_942, expected: 9.8)
#expect(abs(p.pointsNeeded - 3.96) < 0.01 && abs(p.net - 3_712_819) < 40_000 && p.pays)
// FMRTE writes 2,999 with a comma: read as 2999.
```

Where it is not measured, each `nil`: league "Sky Bet Championship"; league nil; symbol "£"; ability 99; age 28; a value over $160M (20, ability 177 of 198, reputation 7,370). Reputation column absent, blank or "0": `.reputationMissing` (Review Focus 4).

`Removal.report` tests, league "Premier League" and dollars:
- a young player growing to sell has `sale` set;
- a player of 25 in neither eleven, not needed for cover, has `sale` set, its expected growth his `Reach.estimate(…).nextSeasonGrowth`;
- (Review Focus 3) a player of 21 in the second eleven whose sum would be a net cost has `sale == nil`; so has one Player Removal records as needed for cover, and a young player worth developing for the team;
- every player's `action`, `level` and `growingToSell` equal those of the same report built without the new code path (compare against the report with `league: nil` for players the wage limit does not touch).

`AdvisorText`, exact copy, amounts written by the function the wage limit's lines use for its limit:

    Keeping him another season should pay: about 9.8 points expected, 4.0 needed. His value would rise by about $4.65M, $3.71M after his wage (this tool's estimate, from 102 players' values in your save).
    Another season is not likely to pay: about 2.3 points expected, 5.7 needed for a year of age and $1.70M in wages. His value would fall by about $1.47M after his wage (this tool's estimate, from 102 players' values in your save).
    His world reputation is not in the import, so what another season is worth is not worked out.

A change in value that is a fall before his wage reads "His value would fall by about $X, $Y after his wage". Build each expected string in the test from the money function's own output, so the test fixes the words and not the rounding.

- [ ] **Step 2: Run** `swift test --filter SaleValueTests` — fails to compile.
- [ ] **Step 3: Implement.**

```
ln value = intercept + perAbility × ability + perPotential × potential
           + perYear × (age − ageCentre) + perYearSquared × (age − ageCentre)²
           + perLogReputation × ln(reputation ÷ reputationBase)
perPoint = perAbility + perLogReputation × reputationPerPoint
ageStep  = perYear + perYearSquared × ((age + 1 − ageCentre)² − (age − ageCentre)²)
pointsToHoldValue = −ageStep ÷ perPoint
pointsNeeded      = (ln(1 + wageAYear ÷ value) − ageStep) ÷ perPoint
valueChange       = value × (exp(perPoint × expectedGrowth + ageStep) − 1)
wageAYear         = wagePerWeek × 52
```

Reputation is `LoanRecord.statistic(player.extras["WorldReputation"])`. In `Removal.report`, after each advice is made, set `sale` for a player of the club's own, here or out on loan, who is growing to sell, or who is `olderFromAge` to `toAge` and in neither eleven, and who in either case is not getting his matches here and not recorded as needed for cover. Read those from what the advice already holds (`tier`, `neededAt`, `matchesHere`, `watchReason`, `growingToSell`), never from a second solve. Nothing else in the report reads `sale`. Label FM27 observation; source "102 players' transfer values read from the owner's screenshots of mid-July 2035, docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md section 10; reputationPerPoint from 349 seasons of the owner's players".
- [ ] **Step 4: Run** `swift test --filter "SaleValueTests|EngineParametersTests|EvidenceTests|ContractsGrowingToSellTests|WageLimitTests"` — pass.
- [ ] **Step 5: Commit** — "Work out whether another season pays for a player who is not in the team".

### Task 9: The sale lines in the app

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/RemovalPresentation.swift`
- Modify: `LineupApp/Sources/LineupAppCore/PlayerPanelPresentation.swift` (beside the wage limit's lines, near line 261)
- Modify: the Player Removal row view and the player panel view
- Test: the suites that hold those two presentations

**Interfaces:**
- Consumes: `RemovalAdvice.sale`, `AdvisorText.saleLines`.
- Produces: the removal row's and the panel's `saleLines: [String]`.

- [ ] **Step 1: Write the failing tests:** a report whose advice carries `.outlook` gives a row with the engine's lines as written, and the panel the same; advice with `sale == nil` gives none; `.reputationMissing` gives the one sentence.
- [ ] **Step 2: Run** `tools/test_app.sh --filter "Removal|PlayerPanel"` — fails.
- [ ] **Step 3: Implement.** The lines sit under the player's reasons, in the style of the wage limit's lines.
- [ ] **Step 4: Run** the filter again, draw the pictures and look at Player Removal and the player panel. The sample club is not in the Premier League, so no picture shows the lines: say so in the closing report, and check them in the running app on the owner's data after the install.
- [ ] **Step 5: Commit** — "Show what another season is worth on Player Removal and the player panel".

### Task 10: The owner's data, the notes and the finish

**Files:**
- Temporary, never committed: `LineupApp/Tests/LineupAppCoreTests/ZZProbeTests.swift`, on a scratchpad copy of the app's `*.json` files
- Modify: `docs/notes/engine.md`, `docs/notes/app.md`, `docs/notes/history.md`, `docs/notes/plans.md`, `docs/notes/proposed-changes-from-research.md`, `CLAUDE.md` (test counts)

- [ ] **Step 1: Probe a copy of the owner's data** (the method in the project memory "Probe the app on a copy of his data"). Write to the scratchpad and report:
  - Loan candidates: how many bids change rank or become ruled out, if bids are held;
  - who was stalled before and is paused now;
  - which running loans are marked flat, and which of last season's would have been on 1 January 2035;
  - the sale reading for each player it is shown for, set against D5 section 10's table;
  - that Bailey Westbrooke, and every player in either eleven or needed for cover, has none.
  Delete the probe and the copy.
- [ ] **Step 2: Run everything.** `cd LineupEngine && swift test` and `tools/test_app.sh`, in one call, side by side. Both pass with no warnings. Draw the pictures and run the scroll check.
- [ ] **Step 3: Write the notes.** How each part works goes in `engine.md` (Advisors: Loans, Loan record, Loan candidates, a stall, the new sale sum) and `app.md` (the Loans tab, the Loan record, Player Removal, the pictures checked). One entry in `history.md` with what the owner asked, what the probe showed and the calls that are his to change. One line in `plans.md`. Mark P57 to P62 built. New test counts in `CLAUDE.md`. Close this plan with the decisions that changed during the build and the limits left.
- [ ] **Step 4: Offer the install** (`tools/build_app.sh`) as a question the owner can select, before any unoptimized run.
- [ ] **Step 5: Commit and push.** Look at every unpushed commit for anything from the owner's save. Push `fm27-native`, then `git fetch . fm27-native:main && git push origin main`.

## What changed during the build

- **Older tests:** the Reach tests moved to 45 points of room and the band tests count all room; the last-loan tests' stalled player moved to 106 of 124, since at 30 points of room he is now paused.
- **Task 3:** the older Loan candidates tests check the engine against a working of the estimate kept in the tests; four fixtures moved because the wider spread between leagues changed which club wins.
- **Task 4:** a player whose ability today is above his latest reading has no flat spell.
- **Task 5:** no `isFlat` and no view change: a row behind its starts has no styling either, and the engine's lines carry the mark. The flat block leaves out the recall window when the row already names it.
- **Task 6:** an expectation is kept only for a bid whose club's squad was read; a player with an expectation and no counted month is listed on the Loan record.
- **Task 7:** a loan takes a waiting expectation only when it is first seen on the day of the import.
- **Task 8:** amounts are whole dollars to three figures; "no growth expected" stands for 0.0 points; who is shown the sum is one function on plain values.
- **Task 9:** the sale outlook carries its own currency and sample size; a new sample and picture (`removal-sale`) show the lines, so they were seen in a picture after all.
- **Task 10:** the bids' ranks against the old estimate, and last season's flat loans, were not run on the owner's data.

## What the whole-change review found

A fresh reviewer read the nine commits. No critical finding; none of the build's rulings judged wrong. Four were fixed, each with a test that failed first:

- **A loanee to recall was shown the sale sum.** A player out on loan has no tier, so one the Loans advice would recall into an eleven was read as outside both. He now counts as in an eleven, as his row's own line does.
- **A loan first seen in June** was filed under the season ending, so its expectation would never meet its readings. June is now the coming season.
- **The flat mark counted days before the loan began.** Only the days since it began count.
- **Reading the bids worked the whole report out** on the main actor each time the app came to the front: about 4 seconds on the owner's data. Expectations are now kept when squads are fetched, and otherwise only from a report already worked out.

## Limits and small faults left

- After April a flat loan reads "he is not likely to gain more by the end of April" (the reviewer's finding).
- A running loan's expectation line can read "He had" when another squad was imported alone on a later day.
- The report has no test of its own for a player needed for cover being denied the sum; the rule is tested on plain values.
- A doc comment in `AdvisorText+LoanRecord.swift` sits above the wrong function.
- A loanee's wage is counted in full in the sale sum, though the loan club may pay part; a player of 27 always reads "no growth expected"; one of 16 or 17 is valued outside the fit's ages.

- A paused player keeps his estimate for as long as he stays flat: nothing turns a long pause into a stall.
- The sale sum rests on 102 players of other clubs on one day and knows nothing of contract length; it is shown and decides nothing.
- The flat mark's sentence says "by the end of April" whatever `flatSpellEndsMonth` is set to.
- The dark pictures and the smallest window were not looked at for the three changed screens, and none was checked in the running app.

## Since then

Fixed later the same day, at the owner's word (`docs/notes/history.md`, "Close calls"): the flat loan's "by the end of April" after April and whatever the rule's day (it names the day, and is left out once it has passed); "He had" on a running loan when another squad was imported later alone; the report's own test that a player needed as cover is not shown the sum (in the fixtures such a player is always in the second eleven, which is how the report keeps it from him); the misplaced comment. The rest of the list above stands.

