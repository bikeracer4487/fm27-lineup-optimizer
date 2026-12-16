# Loans placed by the game's own league: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the Loans advice places a player by the league the game names for his ability, offers the league above it first from 84 up (his own as the fallback), and drops the established level. It also takes two sentence fixes.

**Architecture:**
- Tiers stay, one per English league, each identified by name.
- Their reputation spans are drawn from the catalogue's English reputations (midpoints) and place bands abroad.
- The FM24 ability-to-tier table becomes the game's lines, a new parameter labelled FM27 observation.
- The established level, its recording, and the judgement that only switched it on leave the engine and the app.

**Tech Stack:** Swift 6, Swift Testing, SwiftUI; packages `LineupEngine` and `LineupApp`.

**Spec:** `docs/superpowers/specs/2026-12-15-fm27-loans-by-the-games-lines-design.md` (approved 15 December 2026, with P52 and P53). Evidence: `docs/Research/fm27-loans-by-league-in-the-save.md` (D2).

## Global Constraints

- **No silent defaults.** A tier league missing from the catalogue is an error that names the league.
- **Every tunable number lives in `LoanOutRules`,** with an evidence label and a source. `EngineParameters` stays under 1 KB.
- **Every sentence lives in the engine:**
  - advice words in `Reporting/AdvisorText+Loans.swift`;
  - error sentences in `Reporting/ErrorDescriptions.swift`, whose switches are exhaustive, with no `default`.
- **Every rule gets two tests:** one where it changes an outcome, one where it does not.
- **Test output is clean:** no build warnings.
- **Engine tests:** `cd LineupEngine && swift test --filter <Suite>`. The full suite takes about three minutes.
- **App tests:** `tools/test_app.sh --filter <Suite>` from the repository root. The full run takes about two minutes.
- **A screen is done only when its pictures have been looked at.** Pictures and the scroll check are run as CLAUDE.md gives them.
- **Commit only the files this plan touches** (`git commit -- <paths>`). Another session works on `fm27-native` with uncommitted files of its own. Do not push: the owner's go-ahead and the other session's commits come first.

## Review Focus

- **League reputations set in Settings out of order mid-season** (League Two typed as 78 while the National League is 79). The app should fall back to the bundled table and name both leagues; the tab must not crash or go empty. Test in Task 2 (`settingReputationsRefusesAnOrderTheTiersCannotHold`) and Task 3 (`loansFallBackWhenReputationsAreOutOfOrder`).
- **North and South set to different figures** (63 and 57). They should stay in Tier 6, with spans from their mean and nothing refused. Test in Task 2 (`northAndSouthDifferingUseTheirMean`).
- **A saved loans file that still holds `establishedLeague`.** It should open with every other field kept. Test in Task 1 (`entryWithEstablishedLeagueStillDecodes`).
- **A player exactly on a line** (ability 84, 95, 105, 116 or 128). He belongs to the higher league: "from about" in the spec. Test in Task 2 (`ownTierOnEachLine`).
- **An England-only player whose aim tier holds only bands** (ability 130 and up, England only: aim Premier League). Bands are filtered out. Where no English league passes, he falls to the fallback, as the old minimum did. Test in Task 2 (`englandOnlyDropsBandsFromAimAndFallback`).

---

### Task 1: The established level leaves the engine

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift`:
  - `LoanOutEntry`, `LoanOutInputs`, `LoanJudgement`;
  - `StayReason`, `LoanOutAdvice`, `LoanCheck`, `LoanOutReport`;
  - `placement`, `judgement`, `check`, `updatedEntries`.
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift`: lines about 300 to 312 (the loan report), and the comment about line 716.
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/LoanOutRules.swift`: remove `EstablishedRule`, the `established` parameter and its entry in `all`; reword `developingGrowthFrom`'s doc and source to growing to sell only.
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift`.
- Modify: `LineupEngine/Sources/lineup-cli/main.swift` (the `--club-league` option and its usage lines) and `Report.swift` (line about 372).
- Test: `LineupEngine/Tests/LineupEngineTests/LoanOutEntriesTests.swift`, `LoanOutTests.swift`, `LoanOutTextTests.swift`, `LoanOutRemovalTests.swift`. Remove or rewrite every test of the established level or the judgement.

**Interfaces:**
- Produces:
  - `LoanOutEntry(loanClub: String? = nil, loanSeen: Day? = nil, loanLeague: String? = nil)`, with `establishedLeague` gone.
  - `LoanOutInputs(entries:leagues:)`, with `clubLeague` gone.
  - `LoanOutReport(loanOut:betterStaying:outOnLoan:notConsidered:)`, with `clubLeague` and `clubLeagueName` gone.
  - `LoanOut.check(for:inputs:asOf:rules:)`, with no growth argument.
  - `LoanCheck` without `judgement` and `belowEstablished`.
  - `StayReason { inTheU18s(age:), tooFewStarts, noLeagueListed }`.
  - `LoanOutAdvice` without `established`, `establishedUnlisted` and `judgement`.
  - `AdvisorText.loanStayReason(_:rules:)`.
  - `LoanOut.updatedEntries(_ entries:players:previous:squadWasHeld:ownClub:today:) -> [PlayerID: LoanOutEntry]`.
- Kept: `LoanOutRules.developingGrowthFrom` and `LoanOut.growthNoise`; "growing to sell" reads them.
- Removed:
  - `LoanJudgement` and `LoanOut.judgement(growth:rules:)`;
  - `AdvisorText.loanJudgementLine`, `loanEstablishedRule`, `loanClubLeagueNotFound` and `loanBelowEstablished`;
  - `LoanOutProspect.nextSeasonGrowth` and `LoanOut.nextSeasonGrowth(for:…)`, if nothing but the judgement reads them. Check Loan fit and Removal first, and keep them if another reader exists.

- [ ] **Step 1: Write the failing tests**

In `LoanOutEntriesTests`:

```swift
@Test func entryWithEstablishedLeagueStillDecodes() throws {
    let json = #"{"establishedLeague":"Sky Bet League One","loanClub":"Bromley","loanLeague":"Sky Bet League Two"}"#
    let entry = try JSONDecoder().decode(LoanOutEntry.self, from: Data(json.utf8))
    #expect(entry == LoanOutEntry(loanClub: "Bromley", loanLeague: "Sky Bet League Two"))
    let written = String(decoding: try JSONEncoder().encode(entry), as: UTF8.self)
    #expect(!written.contains("established"))
}
@Test func elevenStartsAtHomeNoLongerChangeAnEntry() {
    // A player of the club's own with 11 starts: updatedEntries leaves no entry for him (nothing to record).
}
```

In `LoanOutTextTests`, using an existing builder for a behind loan:

```swift
@Test func runningLoanLinesSayNothingOfDevelopingOrEstablished() {
    // loanCheckLines for a behind loan at 17
    #expect(!lines.contains { $0.contains("established") || $0.contains("Likely to keep developing") || $0.contains("Judged on playing time") })
}
@Test func tooFewStartsNamesNoLevel() {
    #expect(AdvisorText.loanStayReason(.tooFewStarts, rules: .fm27)
            == "No league where he would start gives a regular starter about 3 starts a month.")
}
```

- [ ] **Step 2: Run them and see them fail to compile or fail.** Run `cd LineupEngine && swift test --filter "LoanOutEntriesTests|LoanOutTextTests"`. Expected: build errors on the removed parameters, or failures.

- [ ] **Step 3: Remove the established level and the judgement** across the files above, to the Interfaces block.
  - `placement` no longer reads an entry.
  - `check` drops `established`, `belowEstablished` and `judgement`.
  - `updatedEntries` keeps only the loan-club jobs: date a new loan, take a running one from 1 August, start again at another club, clear an ended one.
  - `loanLines` drops the judgement line from loan-out and better-staying rows, and the `establishedUnlisted` line.
  - `loanCheckLines` drops the judgement and below-established lines.
  - Reword `loanLeagueAssumed`: "His loan club's league is not set: his starts are measured against the bar, and the league is kept for the Loan record."
  - `Removal.report` stops estimating growth for loanees just for `check`.
  - The command line drops `--club-league`: its option, its usage lines and the report line.

- [ ] **Step 4: Run the engine suite.** Run `cd LineupEngine && swift test 2>&1 | tail -5`. Expected: every test passes, with no warnings.

- [ ] **Step 5: Commit**

```bash
git commit -m "Loans: the established level and its judgement leave the engine (P51)" -- LineupEngine/
```

### Task 2: Tiers by English league, the game's lines, aim and fallback, P52 and P53

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/LoanOutRules.swift`:
  - `AbilityTier` becomes `GameLeagueLine`;
  - `LoanTierRules`, `LoanSaveRules` and `LoanOutRules`, including `fm27`.
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanTiers.swift`.
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanLeagues.swift`: `LoanLeagueError`, `settingReputations`.
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift`: `TierOption`, `LoanOutAdvice`, `placement`.
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift`: `try LoanOut.placement`.
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift` and `ErrorDescriptions.swift`.
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift`: the tiers check, about line 408.
- Modify: the command line's Loans output, if it names tiers.
- Test: `LoanTiersTests.swift`, `LoanLeaguesTests.swift`, `LoanOutTests.swift`, `LoanOutTextTests.swift`, `FitnessModelTests.swift`, `EngineParametersTests.swift`.

**Interfaces:**
- Produces:
  - `struct GameLeagueLine { minimumAbility: Int; tier: Int; gameName: String }`.
  - `LoanTierRules(tierLeagues: [[String]])`. This is seven groups of English league names, strongest first: `[["Premier League"], ["Sky Bet Championship"], ["Sky Bet League One"], ["Sky Bet League Two"], ["Enterprise National"], ["Enterprise North", "Enterprise South"], ["Below Enterprise North/South"]]`. `tierMinimumLevel`, `comfortableTierFromAbility` and `belowNationalLeague` are gone.
  - `LoanOutRules.gameLeagues: Parameter<[GameLeagueLine]>`, in `all` where `established` was. Its value is `[(128, 1, "Premier League"), (116, 2, "Sky Bet Championship"), (105, 3, "Sky Bet League One"), (95, 4, "Sky Bet League Two"), (84, 5, "Enterprise National"), (0, 6, "Enterprise North/South")]`. Evidence `.fm27Observation`. Source: "the coach report's line under Current Ability, read by the owner for 59 players at the end of 2031/32 against the import of 1 July 2032 (docs/Research/fm27-loans-by-league-in-the-save.md, section 2); each line where the game first names the league, blurred by 2 or 3 points".
  - `LoanSaveRules.fewStartsWorseToAge` = 17 (P53), with the source citing D2 section 6.
  - New `LoanSaveRules.leagueAboveGainPerMonth: Double` = 0.3, with the source citing D2 section 3: "+0.32 a month, se 0.15, 24 loans against 17".
  - `LoanTiers.spans(in: LoanLeagueCatalog, rules: LoanTierRules) throws -> [ClosedRange<Int>]`, seven spans, Tier 1 first.
  - `LoanTiers.tiersOffered(_ league: LoanLeague, spans: [ClosedRange<Int>]) -> [Int]`.
  - `LoanTiers.ownTier(ability: Int, lines: [GameLeagueLine]) -> Int`.
  - `LoanTiers.aimAndFallback(ownTier: Int, lines: [GameLeagueLine], tierCount: Int) -> (aim: Int, fallback: Int)`.
  - `LoanLeagueError.tierLeagueMissing(String)` and `.reputationNotAbove(league: String, value: Double, next: String, nextValue: Double)`.
  - `LoanLeagueCatalog.settingReputations(_ byName: [String: Int], tiers: LoanTierRules) throws -> LoanLeagueCatalog`.
  - `LoanOut.placement(...) throws -> LoanOutPlacement`, with the same arguments.
  - `LoanOutAdvice` gains `ownTier: Int`; `optimal` and `minimum` become `aim: TierOption?` and `fallback: TierOption?`; `stretchTier` is gone.
  - `AdvisorText.loanAimLine(_: TierOption) -> String`, `loanFallbackLine(_: TierOption) -> String` and `loanGameLeagueLine(ownTier: Int, rules: LoanOutRules) -> String`.
- Removed: `LoanTiers.tier(ofLevel:)`, `reputations(ofTier:)`, `comfortableTier`, `AdvisorText.loanTierLine` and `loanStretchLine`.

**How the spans are drawn:**
- A tier's reputation is the mean of its leagues' reputations.
- The boundary between tier k and k+1 is `ceil((rep_k + rep_{k+1}) / 2)`, the lowest reputation in tier k.
- Tier 1 runs to 200 and Tier 7 down from 0.
- Throw `.tierLeagueMissing(name)` for a tier league the catalogue lacks.
- Throw `.reputationNotAbove` when `rep_k <= rep_{k+1}`. A two-league tier is named "Enterprise North and Enterprise South".

**Aim and fallback:**
- `own == 1` → `(1, 2)`.
- `own == lines.last!.tier` (the floor, 6) → `(own, tierCount)`.
- Otherwise → `(own - 1, own)`.

**Placement:**
- Compute the spans at the advice step, after the not-considered checks.
- A tier's leagues are the catalogue's leagues with `tiersOffered(...).contains(tier)`: England's first, then the file's order. Filter England-only and the starts bar as now.
- When the aim has no passing league, the fallback is shown alone. When neither has one, he stays with `.tooFewStarts`, or `.noLeagueListed` when both tiers list no league at all. This keeps today's rules.

- [ ] **Step 1: Write the failing tests.** In `LoanTiersTests`:

```swift
@Test func spansFromTheBundledReputations() throws {
    #expect(try LoanTiers.spans(in: .bundled(), rules: LoanOutRules.fm27.tiers.value)
            == [163...200, 123...162, 100...122, 84...99, 71...83, 56...70, 0...55])
}
@Test func northAndSouthDifferingUseTheirMean() throws {
    let catalog = try LoanLeagueCatalog.bundled().settingReputations(["Enterprise North": 63, "Enterprise South": 57],
                                                                     tiers: LoanOutRules.fm27.tiers.value)
    let spans = try LoanTiers.spans(in: catalog, rules: LoanOutRules.fm27.tiers.value)
    #expect(spans[4] == 70...83 && spans[5] == 55...69 && spans[6] == 0...54)
}
@Test func bandsLandBesideTheirEnglishLeague() throws {
    let spans = try LoanTiers.spans(in: .bundled(), rules: LoanOutRules.fm27.tiers.value)
    let offered = { (b: ReputationBand) in LoanTiers.tiersOffered(b.league, spans: spans) }
    #expect(offered(.superb) == [1] && offered(.excellent) == [1, 2] && offered(.impressive) == [2])
    #expect(offered(.good) == [2, 3] && offered(.fairlyGood) == [3] && offered(.decent) == [4, 5])
    #expect(offered(.average) == [5, 6] && offered(.belowAverage) == [6, 7] && offered(.poor) == [7] && offered(.noRating) == [7])
}
@Test func ownTierOnEachLine() {
    let lines = LoanOutRules.fm27.gameLeagues.value
    #expect([128, 127, 116, 115, 105, 104, 95, 94, 84, 83, 0].map { LoanTiers.ownTier(ability: $0, lines: lines) }
            == [1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6])
}
@Test func aimIsTheLeagueAboveFrom84Up() {
    let lines = LoanOutRules.fm27.gameLeagues.value
    #expect((1...6).map { LoanTiers.aimAndFallback(ownTier: $0, lines: lines, tierCount: 7) }.map { [$0.aim, $0.fallback] }
            == [[1, 2], [1, 2], [2, 3], [3, 4], [4, 5], [6, 7]])
}
@Test func aMissingTierLeagueIsAnError() throws {
    let partial = try LoanLeagueCatalog(leagues: try LoanLeagueCatalog.bundled().leagues.filter { $0.name != "Enterprise National" })
    #expect(throws: LoanLeagueError.tierLeagueMissing("Enterprise National")) {
        try LoanTiers.spans(in: partial, rules: LoanOutRules.fm27.tiers.value)
    }
}
```

In `LoanLeaguesTests`:

```swift
@Test func settingReputationsRefusesAnOrderTheTiersCannotHold() throws {
    #expect(throws: LoanLeagueError.reputationNotAbove(league: "Sky Bet League Two", value: 78, next: "Enterprise National", nextValue: 79)) {
        try LoanLeagueCatalog.bundled().settingReputations(["Sky Bet League Two": 78], tiers: LoanOutRules.fm27.tiers.value)
    }
    #expect(ErrorDescriptions.describe(LoanLeagueError.reputationNotAbove(league: "Sky Bet League Two", value: 78, next: "Enterprise National", nextValue: 79))
            == "Sky Bet League Two's reputation, 78, must be above Enterprise National's, 79.")
}
@Test func settingReputationsInOrderIsKept() throws {
    // League Two 92, National League 80: accepted, figures as set.
}
```

In `LoanOutTests`, with the existing player builders:
- `aPlayerOf100AimsAtLeagueOne`: aim is tier 3, with League One, Good and Fairly Good, in that order. Fallback is tier 4, with League Two and Decent. `ownTier` is 4.
- `aPlayerOf130AimsAtThePremierLeague`: aim tier 1 (Premier League, Superb, Excellent), fallback tier 2.
- `aPlayerOf70AimsAtNorthAndSouth`: aim tier 6 (Enterprise North, Enterprise South, Average, Below Average), fallback tier 7 (Below Enterprise North/South, Below Average, Poor, No Rating).
- `englandOnlyDropsBandsFromAimAndFallback`: a player of 100 who is England-only gets aim League One alone and fallback League Two alone.
- `inTheU18sStillStays`: unchanged behaviour (the no-change test).

In `LoanOutTextTests`:

```swift
@Test func aimAndFallbackLinesFor100() {
    #expect(lines.contains("Aim: Sky Bet League One, or a league abroad of Good or Fairly Good reputation."))
    #expect(lines.contains("Fallback: Sky Bet League Two, or a league abroad of Decent reputation."))
    #expect(!lines.contains { $0.hasPrefix("A stretch") || $0.contains("Tier ") })
}
@Test func gameLeagueLines() {
    #expect(AdvisorText.loanGameLeagueLine(ownTier: 4, rules: .fm27)
            == "The game would call him a Sky Bet League Two player (ability 95 to 104). In your save a loan a league above the game's league grew a player of 84 or more about 0.3 ability a month more than one at it.")
    #expect(AdvisorText.loanGameLeagueLine(ownTier: 6, rules: .fm27)
            == "The game would call him an Enterprise North/South player (ability under 84).")
    #expect(AdvisorText.loanGameLeagueLine(ownTier: 1, rules: .fm27)
            == "The game would call him a Premier League player (ability 128 or more).")
}
@Test func stalledSaysOneOfSeven() {
    #expect(AdvisorText.loanStalled == "His growth has stalled: in your save a new loan club restarted one of seven such players.")
}
@Test func fewStartsSentenceFromSeventeen() {
    #expect(AdvisorText.loanFewStarts(rules: .fm27) == "In your save a player of 17 or under with fewer than 3 starts a month grew less on loan than at home.")
    // and loanCheckLines for a behind loan at 18 does not carry it; at 17 it does
}
```

In `FitnessModelTests`: `tierRulesNeedSevenTiersAndLinesEndingAtZero`. Rules with six tier groups, or with lines not ending at ability 0, give a problem; `.fm27` gives none.

- [ ] **Step 2: Run them and see them fail.** Run `cd LineupEngine && swift test --filter "LoanTiersTests|LoanLeaguesTests|LoanOutTests|LoanOutTextTests|FitnessModelTests"`. Expected: build errors on the new names.

- [ ] **Step 3: Implement to the Interfaces block.**
  - **`loanLines` order for a loan-out row:**
    1. heading;
    2. `loanGameLeagueLine`;
    3. the aim line, then the status line and the starts lines, as now;
    4. the fallback line when it is a different tier, with the status line when there is no aim, then its starts;
    5. the first-team-starts line;
    6. the stalled line;
    7. the England lines;
    8. renew first.
  - **Better-staying rows** show the stay reason alone.
  - **The aim and fallback lines** list the English names joined by ", ", then ", or a league abroad of W1 or W2 reputation." for the bands, in the option order.
  - **Articles:** use "an" before a vowel.
  - **The sentences' figures come from the rules:** the bounds from `gameLeagues`, 84 from the line for Tier 5, and 0.3 from `leagueAboveGainPerMonth`.
  - **ErrorDescriptions:** add the two errors' sentences.
    - `tierLeagueMissing`: "The table of leagues has no \(name), which the loan tiers need."
    - `reputationNotAbove`: as in the test, with whole numbers shown without decimals and a mean shown to one decimal.

- [ ] **Step 4: Run the engine suite.** Run `cd LineupEngine && swift test 2>&1 | tail -5`. Expected: every test passes, with no warnings. Note the test count for CLAUDE.md.

- [ ] **Step 5: Commit**

```bash
git commit -m "Loans: tiers by English league, the game's lines, aim a league above (P50, P52, P53)" -- LineupEngine/
```

### Task 3: The Loans tab

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/LoansPresentation.swift`:
  - `LoansRow` loses `established`;
  - `LoansSheet` loses `clubLeagueLine`, `establishedLine` and `noteLines`;
  - `establishedLabel`, `youthOnly` and `chooseEstablished` go;
  - `leagueNames` orders leagues abroad by reputation, highest first, then the table's order (the same order as by tier, without needing the spans).
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Loans.swift`:
  - `loanInputs` builds `LoanOutInputs(entries:leagues:)`;
  - `setEstablishedLeague` goes;
  - the import calls the new `updatedEntries` and stops building `loanClubLeagues`.
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Settings.swift`: pass `tiers: planParameters.loanOutRules.value.tiers.value` (or `LoanOutRules.fm27`'s) to `settingReputations`.
- Modify: `LineupApp/Sources/LineupAppCore/LoansState.swift`: remove the `establishedLeague` name mapping, about line 50.
- Modify: `LineupApp/Sources/LineupAppCore/SampleData.swift`: the loan entries, about line 1577. Drop established leagues, and make sure the sample shows an aim, a fallback and an England-only player.
- Modify: `LineupApp/Sources/LineupAppUI/Advice/LoansScreen.swift`: remove the "Established at" menu, about lines 64 to 67, and the note lines, about line 30.
- Test: `LineupApp/Tests/.../LoansPresentationTests.swift`, `LoansTests.swift`.

**Interfaces:**
- Consumes: Task 1's `LoanOutInputs(entries:leagues:)`, `updatedEntries(...)` and `LoanOutEntry(...)`; Task 2's `settingReputations(_:tiers:)` and `AdvisorText` lines.
- Produces: `LoansRow(id:player:title:lines:loanLeague:)`.

- [ ] **Step 1: Write the failing tests.** In `LoansPresentationTests`:
  - `rowsHaveNoEstablishedMenu`: `LoansRow` has no `established` field, so this is a compile check. A loan-out row's lines contain an "Aim:" line and no "Established" text.
  - `runningLoanKeepsItsLeagueMenu`: an out-on-loan row has `loanLeague` with `notSet` plus the league names.
  - `abroadOrderedByReputation`: the band names follow the English ones, Superb first and No Rating last.

  In `LoansTests`:
  - `loansFallBackWhenReputationsAreOutOfOrder`: with Settings' English reputations `["Sky Bet League Two": 78]`, `AppModel.loanLeagues(bundled:settings:)` returns the bundled table and the sentence "Sky Bet League Two's reputation, 78, must be above Enterprise National's, 79.".
  - `importNoLongerRecordsAnEstablishedLeague`: an import of a first-team player with 12 starts leaves his entry without one.

- [ ] **Step 2: Run them and see them fail.** Run `tools/test_app.sh --filter "LoansPresentationTests|LoansTests"`. Expected: build errors or failures.

- [ ] **Step 3: Implement to the Interfaces block.**

- [ ] **Step 4: Run the app tests.** Run `tools/test_app.sh 2>&1 | tail -5`. Expected: every test passes, with no warnings. Note the count.

- [ ] **Step 5: Draw the pictures and look at the Loans tab, light and dark.** Use the command in CLAUDE.md. Check four things:
  - an aim line and a fallback line;
  - no "Established at" menu;
  - no tier numbers;
  - the "Loan club's league" menu on a running loan.

- [ ] **Step 6: Run the scroll check.** Use the command in CLAUDE.md. Expected: exit 0.

- [ ] **Step 7: Commit**

```bash
git commit -m "Loans tab: aim and fallback by the game's league; the Established at menu goes" -- LineupApp/
```

### Task 4: Notes and the closing runs

**Files:**
- Modify: `docs/notes/engine.md`, the **Loans** line: a new paragraph at its head, the established-level and judgement passages marked as gone, and the tier description replaced.
- Modify: `docs/notes/app.md`: the Loans entry, and the pictures checked.
- Modify: `docs/notes/history.md`: an entry with what the owner asked, the first draft he rejected, and the calls this design makes.
- Modify: `docs/notes/plans.md`: a line.
- Modify: `docs/notes/proposed-changes-from-research.md`: P50 to P53 marked built.
- Modify: `CLAUDE.md`: the engine and app test counts.

- [ ] **Step 1: Write the notes,** to the spec's "What the owner decided" and its calls (tier identity by name, the mean for North and South, refusing figures out of order).
- [ ] **Step 2: Run the full engine suite and the full optimized app suite once more.** Expected: both pass, with no warnings.
- [ ] **Step 3: Commit the notes.** Run `git commit -m "Notes: loans placed by the game's own league" -- docs/notes CLAUDE.md`.
- [ ] **Step 4: Offer the owner the install** (`tools/build_app.sh`), per CLAUDE.md's closing order. This is a large change to the app, so offer the unoptimized run in the background too. Push only on the owner's word, after checking every unpushed commit, including the other session's.
