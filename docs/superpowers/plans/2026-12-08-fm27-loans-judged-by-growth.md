# Loans Judged by Growth Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Loans advice judges a player on match points only when his reach estimate gives 5 or more ability over the next season; otherwise on playing time in the highest tier where he would start, ignoring match points and his established level.

**Architecture:** Player Removal already makes each Loans placement and holds each young player's reach estimate (in his outlook) and the growth context. It hands the next season's growth to `LoanOut.placement` (through `LoanOutProspect`) and to `LoanOut.check`; both branch on one threshold in `LoanOutRules`. The words are the engine's (`AdvisorText+Loans.swift`); the app shows `loanLines` and `loanCheckLines` as written, so its code does not change beyond the sample data.

**Tech Stack:** Swift 6, Swift Testing, the `LineupEngine` and `LineupApp` packages.

**Spec:** `docs/superpowers/specs/2026-12-08-fm27-loans-judged-by-growth-design.md`

## Global Constraints

- The threshold is `LoanOutRules.developingGrowthFrom`, a `Parameter<Double>` of 5, evidence `.derived`, source naming the owner's decision of 8 December 2026 and the design's path. It is inside `LoanOutRules`, so `EngineParameters` keeps its 128 parameters and stays under 1 KB.
- "Likely to keep developing" is `growth >= developingGrowthFrom`, where growth is `ReachEstimate.nextSeasonGrowth` (`bySeason[1] − bySeason[0]`, 0 when `bySeason` has one entry).
- No silent defaults: a considered player without Professionalism, Ambition or Determination is `RatingError.missingAttribute` naming him.
- Every `switch` over `StayReason` and `LoanJudgement` is exhaustive, with no `default`.
- Every rule gets a test where it changes the outcome and one where it does not. Test output has no build warnings.
- `LoanOutPurpose` ("to develop him" / "to raise his value"), `considerToAge` and every not-considered reason are unchanged.
- Nothing the owner reads is an id or a code.

## Review Focus

- **Growth exactly 5.0** is judged on match points; 4.9 on playing time (Task 1).
- **A stalled young player** (growth context with a stall for him) is judged on playing time even at 19 (Task 3).
- **A considered player missing Ambition** gives the error naming him and the attribute, not a silent judgement (Task 3).
- **An England-only player on the playing-time path** is still offered England's leagues only (Task 1).
- **A running loan with no league set on the playing-time path** is measured against the Tier 7 league at a regular starter's starts, and still shows the "league is not set" line (Task 2).

---

### Task 1: The judgement and the playing-time placement

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/LoanOutRules.swift` (the struct, its `init`, `all`, `fm27`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Reach.swift` (an extension on `ReachEstimate`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (`LoanOutProspect`, `LeagueOption`, `StayReason`, `LoanOutAdvice`, `placement`, `leagueOption`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift` (`loanStayReason` only: the new case's sentence)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift:270` (only so it compiles: pass `nextSeasonGrowth: outlook?.estimate.nextSeasonGrowth ?? 0`; Task 3 replaces this)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanOutTests.swift`, `ReachTests.swift`

**Interfaces:**
- Produces:
  - `LoanOutRules.developingGrowthFrom: Parameter<Double>`; `init(...)` gains `developingGrowthFrom:` as its last argument; `all` gains `("developingGrowthFrom", …)` last.
  - `extension ReachEstimate { public var nextSeasonGrowth: Double }`
  - `public enum LoanJudgement: Equatable, Sendable { case matchPoints(growth: Double), playingTime(growth: Double); public var growth: Double }`
  - `LoanOut.judgement(growth: Double, rules: LoanOutRules) -> LoanJudgement`
  - `LoanOutProspect.init(worthDeveloping: Bool, couldPassFirstAt: SlotID?, nextSeasonGrowth: Double)` and `init(outlook: Outlook?, nextSeasonGrowth: Double)`; property `nextSeasonGrowth: Double`.
  - `LeagueOption.perMatch: Int?`, `startsNeeded: Double?`, `monthly: Int?` (nil on the playing-time path); `expectedStarts` stays `Double`.
  - `StayReason.noLeagueListed` (playing time, no listed league in his two tiers).
  - `LoanOutAdvice.judgement: LoanJudgement`.

- [ ] **Step 1: Write the failing tests**

In `LoanOutTests`, change the helper `developing` to `LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil, nextSeasonGrowth: 10)` and every other `LoanOutProspect(...)` in the file and in `LoanOutTextTests.swift` to pass `nextSeasonGrowth: 10`, so the existing tests stay on the points path. Add:

```swift
func growing(_ growth: Double, couldPassFirstAt: SlotID? = nil) -> LoanOutProspect {
    LoanOutProspect(worthDeveloping: true, couldPassFirstAt: couldPassFirstAt, nextSeasonGrowth: growth)
}

@Test func fiveOrMoreIsJudgedOnMatchPoints() throws {
    let player = lad()
    let entries = [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")]
    let advice = try advice(player, prospect: growing(5.0), entries: entries)
    #expect(advice.judgement == .matchPoints(growth: 5.0))
    #expect(!advice.loanHimOut)
    #expect(advice.stayReason == .belowEstablished)
}

@Test func underFiveIsJudgedOnPlayingTime() throws {
    let player = lad()   // CA 104: comfortable tier 6, minimum 7
    let entries = [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")]
    let advice = try advice(player, prospect: growing(4.9), entries: entries)
    #expect(advice.judgement == .playingTime(growth: 4.9))
    #expect(advice.loanHimOut)
    #expect(advice.stayReason == nil)
    #expect(advice.optimal?.tier == 6)
    #expect(advice.optimal?.options.prefix(2).map(\.league.name) == ["Sky Bet League Two", "Enterprise National League"])
    #expect(advice.optimal?.options.first?.perMatch == nil)
    #expect(abs((advice.optimal?.options.first?.expectedStarts ?? 0) - 3.68) < 0.001)
    #expect(advice.minimum?.tier == 7)
}

@Test func playingTimeIgnoresTheEstablishedLevel() throws {
    let player = lad()
    let none = try advice(player, prospect: growing(2))
    let leagueOne = try advice(player, prospect: growing(2),
                               entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
    #expect(none.optimal == leagueOne.optimal)
    #expect(none.minimum == leagueOne.minimum)
}

@Test func playingTimeKeepsEnglandOnly() throws {
    let advice = try advice(lad(), prospect: growing(2, couldPassFirstAt: .D_L))
    #expect(advice.englandOnly)
    #expect(advice.optimal?.options.allSatisfy { $0.league.nation == "England" } == true)
}

@Test func noListedLeagueInHisTiersStays() throws {
    let advice = try advice(lad(ability: 150, potential: 180), prospect: growing(2), leagues: .empty)
    #expect(!advice.loanHimOut)
    #expect(advice.stayReason == .noLeagueListed)
}
```

Build `lad()` once per test, as above, so the entry's id matches the player's. In `ReachTests`, add `nextSeasonGrowthIsTheFirstSeasonsStep`: for a young player the suite already estimates, `#expect(estimate.nextSeasonGrowth == estimate.bySeason[1] - estimate.bySeason[0])`; and for a player past the last age in `growthPerSeason` (27), `#expect(estimate.nextSeasonGrowth == 0)`.

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter "LoanOutTests|ReachTests"`
Expected: build errors (`nextSeasonGrowth`, `judgement`, `noLeagueListed` undefined).

- [ ] **Step 3: Implement**

- `developingGrowthFrom` in `fm27`: `Parameter(5.0, .derived, source: "the owner's decision of 8 December 2026 (docs/superpowers/specs/2026-12-08-fm27-loans-judged-by-growth-design.md): 5 ability over a season usually moves a player's value; 1 or 2 is rounding")`.
- `placement`: after `staying` and `established`, `let judgement = judgement(growth: prospect.nextSeasonGrowth, rules: rules)`. On `.matchPoints`, everything as today. On `.playingTime`, `option(_:)` keeps every league of the tier (England-only and England-first ordering as today), each as `LeagueOption(league:, perMatch: nil, startsNeeded: nil, expectedStarts: MatchPoints.expectedStarts(...), monthly: nil)`; no established-level filter, no points bar. Staying is still worked out (the row's other fields need it). Stay reason when neither tier has a league: `.noLeagueListed` on playing time; the existing order on match points.
- `loanStayReason`'s new case: `"No league in the list is in the tiers where he would start."`

- [ ] **Step 4: Run the tests to see them pass**

Run: `cd LineupEngine && swift test --filter "LoanOut|Reach|MatchPoints|EngineParameters"`
Expected: all pass, no warnings.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine
git commit -m "Judge a loan on playing time when the player is not likely to keep developing"
```

---

### Task 2: The running-loan check follows the same split

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (`LoanCheck`, `check`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift:295` (only so it compiles: `nextSeasonGrowth: 10`, with a `// Task 3` comment; Task 3 replaces it)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanOutTests.swift`, `LoanOutEntriesTests.swift`

**Interfaces:**
- Consumes: `LoanJudgement`, `LoanOut.judgement(growth:rules:)` (Task 1).
- Produces: `LoanOut.check(for: Player, inputs: LoanOutInputs, asOf: Day, rules: LoanOutRules, nextSeasonGrowth: Double) -> LoanCheck`; `LoanCheck.judgement: LoanJudgement`.

- [ ] **Step 1: Write the failing tests**

Update the `check` helper in `LoanOutTests` and the call in `LoanOutEntriesTests` to take `growth: Double = 10`. Add:

```swift
@Test func aRunningLoanNotLikelyToDevelopNeedsARegularStartersStarts() throws {
    // League Two: 0.8 × 46 ÷ 10 = 3.68 a month; 1 August to 1 December is 4 months: 15 by now.
    let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet", loanLeague: "Sky Bet League Two")
    let behind = try check(lad(loanedTo: "Barnet", starts: "14"), entry: entry, growth: 2)
    #expect(behind.judgement == .playingTime(growth: 2))
    #expect(abs(behind.needed - 3.68) < 0.001)
    #expect(behind.neededByNow == 15)
    #expect(behind.state == .behind)
    #expect(!behind.belowEstablished)
    #expect(try check(lad(loanedTo: "Barnet", starts: "15"), entry: entry, growth: 2).state == .onCourse)
}

@Test func aRunningLoanStillGrowingIsMeasuredOnPoints() throws {
    let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet", loanLeague: "Sky Bet League Two")
    let check = try check(lad(loanedTo: "Barnet", starts: "14"), entry: entry, growth: 5)
    #expect(check.judgement == .matchPoints(growth: 5))
    #expect(check.belowEstablished)
}

@Test func aPlayingTimeLoanWithNoLeagueSetIsMeasuredAtTierSeven() throws {
    let check = try check(lad(loanedTo: "Barnet", starts: "15"), entry: LoanOutEntry(loanClub: "Barnet"), growth: 2)
    #expect(check.leagueAssumed)
    #expect(abs(check.needed - 3.68) < 0.001)
}
```

(Match the `loanSeen` the existing helper's tests use so the months counted are 4; adjust the counts if the fixture's `asOf` gives another number, keeping 1 below and at the bar.)

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter LoanOut`
Expected: build errors (`growth:` argument, `judgement`).

- [ ] **Step 3: Implement** in `check`: on `.playingTime`, `needed = MatchPoints.expectedStarts(league: measured, rules: rules)` and `belowEstablished = false`; on `.matchPoints`, as today.

- [ ] **Step 4: Run the tests to see them pass**

Run: `cd LineupEngine && swift test --filter "LoanOut"`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine
git commit -m "Check a running loan on a regular starter's starts when the player is not likely to keep developing"
```

---

### Task 3: Player Removal hands each placement and check its growth

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift` (around lines 255–296)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanOutRemovalTests.swift`

**Interfaces:**
- Consumes: `ReachEstimate.nextSeasonGrowth`, `LoanOutProspect(outlook:nextSeasonGrowth:)`, `LoanOut.check(...nextSeasonGrowth:)`.
- Produces: nothing new; `RemovalReport.loanOut` carries the judgements.

- [ ] **Step 1: Write the failing tests**

```swift
@Test func aPlayerOf24WithLittleRoomIsLoanedForPlayingTime() throws {
    let player = young("Room", age: 24, ability: 100, potential: 102)
    let report = try report([player], entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
    let loan = try #require(report.loanOut.loanOut.first { $0.player == player.id })
    guard case .playingTime = loan.judgement else { Issue.record("judged on points"); return }
}

@Test func aYoungPlayerStillGrowingKeepsThePointsRule() throws {
    let player = young("Growing", age: 19, ability: 100, potential: 170)
    let report = try report([player], entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
    let stays = try #require(report.loanOut.betterStaying.first { $0.player == player.id })
    guard case .matchPoints = stays.judgement else { Issue.record("judged on playing time"); return }
    #expect(stays.stayReason == .belowEstablished)
}

@Test func aStalledYoungPlayerIsLoanedForPlayingTime() throws {
    // Build a stall for him as GrowthTests does, pass it as Removal.report's growth context.
    // #expect his advice's judgement is .playingTime(growth: 0).
}

@Test func aConsideredPlayerWithoutAmbitionNamesHim() throws {
    var player = young("NoAmbition", age: 24, ability: 100, potential: 150)
    player.attributes[.ambition] = nil
    #expect(throws: RatingError.missingAttribute(player: "NoAmbition", attribute: .ambition)) {
        try report([player])
    }
}
```

Extend `playersOutOnLoanAreChecked` to assert the check's judgement matches the loanee's estimate (a 19-year-old with potential 170 on `.matchPoints`). Write the stall test's body from `GrowthTests`' own stall fixture; if `young`'s `ability`/`potential` do not land either side of 5 under `fm27WithoutCeiling`, pick values that do and say so in a comment.

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter LoanOutRemovalTests`
Expected: the stall, Ambition and loanee-judgement tests fail. The 24-year-old's may already pass, since Task 1's stand-in gives 0 to a player without an outlook; it stays as the guard that the real estimate keeps him on playing time.

- [ ] **Step 3: Implement**

In the loop, for a player with `player.age <= considerToAge`: `let estimate = try outlook?.estimate ?? Reach.estimate(for: player, parameters: parameters, growth: growth)`; pass `estimate.nextSeasonGrowth`. For an older player pass 0 (he is returned as too old before it is read; say so in a comment). For each player in `loanedOut`: `try Reach.estimate(for: player, parameters: parameters, growth: growth).nextSeasonGrowth` into `check`.

- [ ] **Step 4: Run every engine test**

Run: `cd LineupEngine && swift test` (about three minutes)
Expected: all pass, no warnings. Fix any test whose fixture lacks Ambition or Determination by giving it them, not by loosening the rule.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine
git commit -m "Give the Loans advice each player's growth from his reach estimate"
```

---

### Task 4: The rows' words

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift` (`loanLines`, `loanCheckLines`, two new functions)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanOutTextTests.swift`, `ShippedLinesTests.swift` if it lists the Loans sentences

**Interfaces:**
- Consumes: `LoanJudgement`, `LoanOutAdvice.judgement`, `LoanCheck.judgement`, `LeagueOption`'s optionals.
- Produces: `AdvisorText.loanJudgementLine(_: LoanJudgement, threshold: Double) -> String`; `AdvisorText.loanRegularStartsLine(_: LeagueOption) -> String`.

Exact copy (growth to one decimal; the threshold without a decimal when whole):

- `.matchPoints(growth: 8)`: `"Judged on match points: his growth over the next season is estimated at 8.0, 5 or more."`
- `.playingTime(growth: 3.2)`: `"Judged on playing time: his growth over the next season is estimated at 3.2, under 5, so match points and the level he is established at do not count."`
- `loanRegularStartsLine`: `"A regular starter there gets about 3.7 starts a month."`

Order of a row's lines:
- Points path: as today, with the judgement line second (after the heading); for better staying, first.
- Playing-time path, loaned out: heading, judgement line, `"Optimal tier: …"`, status line, regular-starts line; the minimum tier and its regular-starts line when another tier; the stretch; England and home-grown lines; a listed league gone; renew first. No staying line and no month's points line.
- Playing-time path, staying (`.noLeagueListed`): judgement line, the stay reason; then a listed league gone and renew first.
- `loanCheckLines`: the judgement line second, after the check line.

- [ ] **Step 1: Write the failing tests** in `LoanOutTextTests`: `aPlayingTimeRowsLines` (a CA 104 lad at growth 3.2 with League One set: `#expect(lines == [heading, judgement, "Optimal tier: Tier 6 · …", status, regular starts, "Minimum tier: Tier 7 · below the National League …", regular starts])` with the strings built from the functions above and the tier names the bundled table gives), `aPointsRowGainsItsJudgementLine` (`lines[1]` is the match-points sentence and the rest are today's lines), `theJudgementLinesWords` (the two exact sentences above), `aCheckShowsItsJudgement`.
- [ ] **Step 2: Run to see them fail.** `cd LineupEngine && swift test --filter LoanOutText` — fail on the missing functions.
- [ ] **Step 3: Implement** the two functions and the line order.
- [ ] **Step 4: Run to see them pass**, then `swift test` whole; expected all pass, no warnings.
- [ ] **Step 5: Commit** `git commit -m "Say on each Loans row whether it is judged on match points or playing time"`

---

### Task 5: The app, the sample, the pictures and the notes

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/SampleData.swift:1895-1905` (the loan entries)
- Modify: `LineupApp/Tests/LineupAppCoreTests/LoansPresentationTests.swift`, `LoansTests.swift` (expected lines)
- Modify: `docs/notes/engine.md` (the Loans line), `docs/notes/app.md` (Loans; Pictures checked), `docs/notes/history.md`, `docs/notes/plans.md`, `CLAUDE.md` (the test counts only)

- [ ] **Step 1:** Run `tools/test_app.sh --filter Loans` and note which tests fail on the new lines.
- [ ] **Step 2:** Make the sample's Loans tab show: one row on each path, the established-League-One player still among "better staying" (if Ewan Clark now falls on the playing-time path, set League One on a sample player who grows 5 or more instead, and name the change in the comment), and the running loan on each path if the sample has two loanees (otherwise the one it has). Update the Loans tests' expected lines to the engine's new sentences, built from `AdvisorText`, not retyped.
- [ ] **Step 3:** Run `tools/test_app.sh`. Expected: every test passes.
- [ ] **Step 4:** Draw the pictures (the command in CLAUDE.md) and look at the Loans tab, light and dark, at both sizes: the judgement line wraps cleanly, a playing-time row has no points lines, the running loans section reads right.
- [ ] **Step 5:** Write the notes: the Loans line in `engine.md` (the split, the threshold and its source, the playing-time path, the check's bar), the Loans entry and "Pictures checked for loans judged by growth (8 December 2026)" in `app.md`, the history entry (what the owner asked, what it showed on the sample, the calls left to him: the 5, the full regular starter's bar for a running loan, the tier below as fallback), a line in `plans.md`, the test counts in `CLAUDE.md`.
- [ ] **Step 6: Commit** `git commit -m "Show loans judged by growth in the sample and record them in the notes"`
- [ ] **Step 7:** Offer to install the app (`tools/build_app.sh`). No unoptimized run (not one of the largest changes). Then, after checking every unpushed commit holds no player data, push `fm27-native` and move `main` forward (`git fetch . fm27-native:main && git push origin main`).
