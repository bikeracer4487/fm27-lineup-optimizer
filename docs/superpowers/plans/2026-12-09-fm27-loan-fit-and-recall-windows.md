# Loan Fit, Shared Loan Clubs and Recall Windows Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Loan fit tab in place of Offers that says how often one of the owner's players would start for a pasted loan club, plus two lines on running loans: another loanee sharing his club and position (P39), and when he can be recalled (P40).

**Architecture:** The engine gains `LoanFit` (a depth chart by current ability at the positions a pasted squad's formation plays, solved with `AssignmentSolver`), the recall windows and shared places on `LoanCheck`, with every number in `LoanOutRules` and every sentence in `Reporting/`. The engine's and the app's Offers code goes. The app holds the pasted squad in memory, saves each club's formation and league in a new store file, and draws the tab under Transfers.

**Tech Stack:** Swift 6, SwiftUI, Observation, Swift Testing; `LineupEngine` (Foundation only) and `LineupApp`.

**Spec:** `docs/superpowers/specs/2026-12-09-fm27-loan-fit-and-recall-windows-design.md`

## Global Constraints

- The engine decides, the app shows: every sentence in the engine's `Reporting/` (errors in `ErrorDescriptions.swift`), shown as written; Core holds plain labels; views hold layout only; no lazy stacks; every colour, font and measure from `Theme`.
- Every tunable number in a `Parameter` with evidence and source. The new rules sit inside `LoanOutRules` (`recall: Parameter<RecallRules>`, `fit: Parameter<LoanFitRules>`), so `EngineParameters` gains no top-level parameter; its size test (under 1 KB) still passes.
- No silent defaults: a missing familiarity is `RatingError.missingFamiliarity` naming the player and position; no league set means no starts figure and a sentence asking for one.
- Same inputs, same answer: candidates are ordered by current ability (descending), then name (`PlayerID.normalise`), then paste row order before solving.
- Exhaustive switches, no `default`. Build and test output has no warnings.
- "Comfortable" at a position: `player.familiarity[position] >= parameters.outOfPositionBelow.value` (10).
- Every starts figure is followed by "(this tool's estimate)".
- Nothing in a test, picture or sample run touches `~/Library/Application Support` or the real clipboard. No player data from the owner's save is committed; sample data comes from the engine's captures.
- The old `offers.json` on disk is never read, moved or deleted.

## Review Focus

- **A stronger player comfortable at his position who starts elsewhere in the eleven** (a centre-back who also plays defensive midfield): the verdict follows the solve; that player shows in the chart marked "starts at DM" and is not counted as ahead (Task 3).
- **A position with two places** (two D C, two ST): second choice is place `k + 1 = 3`, and the gap is to the weaker holder (Task 3).
- **The chosen player is already in the paste** (on loan there now): he is counted once, with the owner's figures, not the row's (Task 3).
- **A recall check on the window's own days** (1 January, 1 February, 14 June, 30 June, 1 September): open is inclusive of both ends; a window closing after 30 June never counts (Task 1).
- **Two loanees at the same club spelt differently** ("Crawley" and "Crawley Town" are different clubs; "crawley" and "Crawley" are the same, by `PlayerID.normalise`) (Task 2).

---

### Task 1: Recall windows on a running loan (P40)

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/LoanOutRules.swift` (add `RecallRules`, `RecallWindow`, `recall: Parameter<RecallRules>` and its value in `fm27`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (`RecallTiming`, `LoanOut.recallTiming(on:rules:)`, `LoanCheck.recall`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift` (`loanCheckLine`'s behind case)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanRecallTests.swift` (new); update any test that lists `LoanOutRules`' parameters (`RemovalTests`' relabelling helper) and any test that builds a `LoanCheck` or expects the old behind sentence.

**Interfaces:**
- Produces:
  - `public struct RecallWindow: Equatable, Codable, Sendable { public let opensMonth, opensDay, closesMonth, closesDay: Int }` (a window that closes in an earlier month than it opens closes the next year)
  - `public struct RecallRules: Equatable, Codable, Sendable { public var windows: [RecallWindow]; public var loanEndsMonth: Int; public var loanEndsDay: Int }`
  - `LoanOutRules.recall: Parameter<RecallRules>`; `fm27`: windows 1 Jan–1 Feb and 14 Jun–1 Sep, loan ends 30 Jun; evidence `.derived`, source: "the winter window's opening on 1 January is the owner's FM27 observation of 9 December 2026; its close and the summer window are the real English windows, to be checked in the game; every 2030/31 loan ended on 30 June (docs/Research/fm27-loan-playing-time-in-the-save.md) and the imports carry no loan's end"
  - `public enum RecallTiming: Equatable, Sendable { case openUntil(Day), opensOn(Day), noWindowBeforeLoanEnds }`
  - `public static func recallTiming(on day: Day, rules: RecallRules) -> RecallTiming` in `LoanOut`: the loan ends on the season's (`Season(containing: day)`) `loanEnds` day; a window instance counts only if it closes on or before that day; open when `opens <= day <= closes`; otherwise the earliest counted instance opening after `day`; otherwise `.noWindowBeforeLoanEnds`.
  - `LoanCheck.recall: RecallTiming?`, set only when `state == .behind`.

- [ ] **Step 1: Write the failing tests** (`LoanRecallTests`):

```swift
let rules = LoanOutRules.fm27.recall.value
func day(_ y: Int, _ m: Int, _ d: Int) -> Day { Day(year: y, month: m, day: d)! }
@Test func theWinterWindowIsNamedBeforeItOpens() {
    #expect(LoanOut.recallTiming(on: day(2030, 10, 5), rules: rules) == .opensOn(day(2031, 1, 1)))
    #expect(LoanOut.recallTiming(on: day(2030, 9, 2), rules: rules) == .opensOn(day(2031, 1, 1)))
}
@Test func anOpenWindowIsOpenOnBothItsEndDays() {
    #expect(LoanOut.recallTiming(on: day(2031, 1, 1), rules: rules) == .openUntil(day(2031, 2, 1)))
    #expect(LoanOut.recallTiming(on: day(2031, 2, 1), rules: rules) == .openUntil(day(2031, 2, 1)))
    #expect(LoanOut.recallTiming(on: day(2030, 8, 20), rules: rules) == .openUntil(day(2030, 9, 1)))
    #expect(LoanOut.recallTiming(on: day(2030, 7, 10), rules: rules) == .openUntil(day(2030, 9, 1)))
}
@Test func noWindowAfterFebruaryHelpsALoanEndingInJune() {
    #expect(LoanOut.recallTiming(on: day(2031, 2, 2), rules: rules) == .noWindowBeforeLoanEnds)
    #expect(LoanOut.recallTiming(on: day(2031, 6, 20), rules: rules) == .noWindowBeforeLoanEnds)
}
@Test func aBehindLoanNamesTheWindow() {
    // Build a behind check (as the existing LoanOut check tests do) on 5 Oct 2030; expect
    // check.recall == .opensOn(1 Jan 2031) and the line to end
    // "Raise his playing time with their manager, or recall him when the window opens on 1 Jan 2031, if the loan allows it."
    // On 10 Jan 2031: "... or recall him now, while the window is open until 1 Feb 2031, if the loan allows it."
    // On 10 Mar 2031: "... Raise his playing time with their manager. No window opens before his loan ends, so he can be recalled only at the end of the season."
}
@Test func onlyABehindLoanCarriesARecall() { /* an on-course check has recall == nil */ }
```

- [ ] **Step 2:** `cd LineupEngine && swift test --filter LoanRecallTests` — fails to build.
- [ ] **Step 3:** Implement. Dates in sentences by `AdvisorText.fullDay`. The behind sentence starts as today ("By now he needed about X starts at C and has Y.") and then one of the three endings above; `loanCheckLine` switches over `check.recall` exhaustively (nil cannot occur for `.behind`; build the check so it is never nil there, and treat nil as the no-window wording only if the type forces a case).
- [ ] **Step 4:** `swift test --filter "LoanRecall|LoanOut|Removal|Loans"` — pass; then the full engine suite — pass, no warnings.
- [ ] **Step 5:** Commit `"Name the window in which a loan behind its starts can be recalled (P40)"`.

---

### Task 2: Another loanee at the same club and position (P39)

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (`SharedLoanPlace`, `LoanOut.sharedPlaces`, `LoanCheck.sharedWith`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift` (pass every loaned-out player to each check)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift` (`loanSharedPlace`, in `loanCheckLines` straight after the check line)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanSharedPlaceTests.swift` (new)

**Interfaces:**
- Consumes: Task 1's `LoanCheck`.
- Produces:
  - `public struct SharedLoanPlace: Equatable, Sendable { public let name: String; public let positions: [Position] }` (positions in `Position.allCases` order)
  - `public static func sharedPlaces(for player: Player, among loanees: [Player], parameters: EngineParameters) throws -> [SharedLoanPlace]`: the other loanees (not `player.id`) whose `loanedTo` equals his by `PlayerID.normalise`, sharing at least one position both are comfortable at; ordered by name. Throws `RatingError.missingFamiliarity` for a missing familiarity.
  - `LoanCheck.sharedWith: [SharedLoanPlace]`; `LoanOut.check(...)` gains `among loanees: [Player]` and `parameters: EngineParameters` (or Removal sets the field after; implementer's choice, one path).
  - `AdvisorText.loanSharedPlace(_ shared: SharedLoanPlace, club: String) -> String`: "Martin Howes is also on loan at Crawley and plays striker too: one of them may lose the place."; several positions "striker and central attacking midfield", three or more "a, b and c" (`PositionText.plain`).

- [ ] **Step 1: Write the failing tests:**

```swift
@Test func twoForwardsAtOneClubShareTheStrikerPlace() throws {
    // howes and agholor: loanedTo "Crawley" / "crawley", striker familiarity 20 and 15, every other position 1.
    let shared = try LoanOut.sharedPlaces(for: agholor, among: [howes, agholor, other], parameters: .fm27)
    #expect(shared == [SharedLoanPlace(name: "Martin Howes", positions: [.striker])])
    #expect(AdvisorText.loanSharedPlace(shared[0], club: "Crawley")
        == "Martin Howes is also on loan at Crawley and plays striker too: one of them may lose the place.")
}
@Test func aSharedClubWithoutASharedPositionGivesNoLine() throws { /* a D C and a ST at one club: [] */ }
@Test func aPositionUnder10DoesNotCount() throws { /* one at striker 9: [] ; at 10: shared */ }
@Test func anotherClubGivesNoLine() throws { /* "Crawley Town" vs "Crawley": [] */ }
@Test func theLineFollowsTheCheckLine() { /* loanCheckLines(check)[1] is the shared line */ }
```

- [ ] **Step 2:** `swift test --filter LoanSharedPlaceTests` — fails to build.
- [ ] **Step 3:** Implement; Removal passes `loanedOut` to each check.
- [ ] **Step 4:** Engine suite — pass. The app's `LoansPresentation` shows the line through `loanCheckLines` unchanged; run `tools/test_app.sh --filter Loans` — pass.
- [ ] **Step 5:** Commit `"Say when another loanee shares a loan club and a position (P39)"`.

---

### Task 3: The Loan fit reading in the engine

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/LoanFit.swift`
- Create: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+LoanFit.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/LoanOutRules.swift` (`LoanFitRules`, `LoanFitFormation`, `LoanFitShares`, `fit: Parameter<LoanFitRules>`)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (extract `startsAsked`, used by `check`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/ErrorDescriptions.swift` (`LoanFitError` sentences)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanFitTests.swift` (new)

**Interfaces:**
- Produces (exact names; Tasks 5–6 use them):
  - `public struct LoanFitFormation: Equatable, Codable, Sendable { public let name: String; public let positions: [Position] }` — 11 positions, the first `.goalkeeper`.
  - `public struct LoanFitShares: Equatable, Codable, Sendable { public var firstClear, firstClose, secondClose, secondBehind, lower: Double }`
  - `public struct LoanFitRules: Equatable, Codable, Sendable { public var closeMargin: Int; public var shares: LoanFitShares; public var formations: [LoanFitFormation] }`
  - `LoanOutRules.fit` in `fm27`: `closeMargin` 5; shares 0.8 / 0.65 / 0.35 / 0.15 / 0.05; formations in this order: 4-4-2, 4-4-1-1, 4-2-3-1, 4-3-3, 4-1-4-1, 4-5-1, 4-3-1-2, 3-5-2, 3-4-3, 5-3-2 (the implementer writes each eleven; 4-4-2 is GK, D L, D C, D C, D R, M L, M C, M C, M R, ST, ST). Evidence `.derived`; source: "this tool's estimate: the two close shares are anchored on the one measured pair, Howes and Agholor at Crawley in 2030/31 (first choice by 2 started 30 of about 46; second by 2, 14; docs/Research/fm27-loan-playing-time-in-the-save.md); the first choice's share is regularStarterShare's; the formations are the common shapes in FM's tactics screen".
  - `public struct LoanAsked: Equatable, Sendable { public let needed: Double; public let judgement: LoanJudgement }`
  - `public static func startsAsked(in league: LoanLeague, established: Int?, judgement: LoanJudgement, rules: LoanOutRules) -> Double` in `LoanOut` (match points: `startsNeeded(perMatch: perFullMatch(..., belowLevelAtFloor: true), points: target)`; playing time: `expectedStarts`). `check` calls it.
  - `public enum LoanFitError: Error, Equatable, Sendable { case noClubName, ownSquadPasted, tooFewPlayers(Int), notElevenPositions(Int), noGoalkeeperFirst }`
  - `public enum LoanFitPlace: Equatable, Sendable { case first(Position, margin: Int?), second(Position, behind: Int), lower(Position, place: Int, behind: Int), notComfortable }` (`margin` nil: nobody comes into the eleven without him)
  - `public struct LoanFitRow: Equatable, Sendable { public let name: String; public let ability: Int; public let isHim: Bool; public let isYours: Bool; public let holdsAPlace: Bool; public let startsAt: Position? }` (`startsAt`: where he starts in the eleven when that is another position)
  - `public struct LoanFitChart: Equatable, Sendable { public let position: Position; public let places: Int; public let rows: [LoanFitRow] }`
  - `public struct LoanFitSlot: Equatable, Sendable { public let position: Position; public let name: String?; public let ability: Int?; public let outOfPosition: Bool }`
  - `public struct LoanFitReport: Equatable, Sendable { public let club: String; public let player: PlayerID; public let place: LoanFitPlace; public let share: Double?; public let startsAMonth: Double?; public let league: LoanLeague?; public let asked: LoanAsked?; public let charts: [LoanFitChart]; public let eleven: [LoanFitSlot]; public let counted: Int; public let awayOnLoan: Int }`
  - `public static func read(_ player: Player, theirs: [Player], named: String, own: [Player], ownClub: String?, positions: [Position], league: LoanLeague?, asked: LoanAsked?, parameters: EngineParameters) throws -> LoanFitReport` in `public enum LoanFit`.
  - Sentences in `AdvisorText`: `loanFitPlace(_ place: LoanFitPlace) -> String` ("Likely first choice at striker, 7 ahead of the next.", "Likely first choice at striker, 2 ahead of the next.", "Likely first choice at striker; nobody else can take his place.", "Likely second choice at striker, 1 behind.", "Likely third choice at striker, 12 behind." — ordinals in words to "fifth", then "6th"; "He is not comfortable at any position this formation plays."), `loanFitStarts(_ starts: Double) -> String` ("About 1.3 starts a month (this tool's estimate)." one decimal), `loanFitAsked(_ asked: LoanAsked, league: String) -> String` ("The Loans tab asks about 3.4 a month of him in Sky Bet League Two."), `loanFitNoLeague` ("Choose the club's league to see his starts a month."), `loanFitPasteHint` ("Copy the loan club's squad in FMRTE, then press Paste squad."), `loanFitYours` ("yours, on loan here"), `loanFitStartsAt(_ position: Position) -> String` ("starts at defensive midfield"), `loanFitOutOfPosition` ("out of position"), `loanFitNotPlayed(_ position: Position) -> String` is not needed (charts only for formation positions).

**The algorithm** (the design's Part 1 steps 1–9, with one refinement recorded here): the margin for a first choice is his ability less that of the player who comes into the eleven when it is solved again without him (nil when nobody comes in). Counted players: `theirs` minus rows `LoanStatus.of(row, ownClub: club)` shows loaned out, minus the chosen player's own row (matched as `Scouting.isHeld(row, among: [player], ownClub: nil)`), plus the chosen player from `own`. A pasted row held by the owner (`Scouting.isHeld(row, among: own, ownClub: ownClub)`) is `isYours`. Refusals, in order: positions not 11 → `.notElevenPositions`; first not GK → `.noGoalkeeperFirst`; more than half the rows held by the owner, or the rows' common club (`SquadBook.commonClub`) is the owner's → `.ownSquadPasted`; no common club and `named` blank → `.noClubName`; fewer than 11 counted besides him → `.tooFewPlayers(n)`. Eleven: `AssignmentSolver.maximise` over `Double(ability)` where comfortable, nil otherwise, candidates in the Global Constraints order; slots left unfilled take the best remaining players by that order, marked out of position. Starts a month = share × `league.gamesPerSeason / monthsPerSeason`, nil without a league or when not comfortable.

- [ ] **Step 1: Write the failing tests** (squads built with a test helper making players with a name, ability and familiarity map, every other position 1):

```swift
@Test func aClearFirstChoiceStartsMostGames() throws {
    // 4-4-2; him ST 20, ability 100; their strikers 90 and 80 (ST 18); league Sky Bet League Two (46 games, 10 months).
    let r = try LoanFit.read(him, theirs: squad, named: "Crawley", own: [him], ownClub: "Oxford City",
                             positions: fourFourTwo, league: leagueTwo, asked: nil, parameters: .fm27)
    #expect(r.place == .first(.striker, margin: 20))   // 80 comes in without him
    #expect(r.share == 0.8 && abs(r.startsAMonth! - 3.68) < 1e-9)
}
@Test func theCrawleyPairGivesSecondChoiceOneBehind() throws {
    // Howes 92 (yours, on loan there), Smith 91, him 90, Bloggs 78 at ST; 4-4-2.
    #expect(r.place == .second(.striker, behind: 1) && r.share == 0.35)
    #expect(r.charts[0].rows.map(\.name) == ["Martin Howes", "Tom Smith", "Sam Agholor", "Joe Bloggs"])
    #expect(r.charts[0].rows[0].isYours)
}
@Test func aPlayerStartingElsewhereIsNotAheadOfHim() throws {
    // a 120 D C who is also DM 15 starts at DM in 4-2-3-1 ... him at D C, ability 95, behind only the D C holders.
    // Expect the 120 row's startsAt == .defensiveMidfielder and holdsAPlace == false at D C, and his place counts only holders.
}
@Test func twoPlacesMakeThirdTheSecondChoice() throws { /* two D C places; him third best: .second(.defenderCentral, behind: gap to the weaker holder) */ }
@Test func notComfortableAnywhereGivesNoFigure() throws { /* him GK only in an outfield-only chart: .notComfortable, share nil, starts nil */ }
@Test func noLeagueGivesNoStartsFigure() throws { /* league nil: share set, startsAMonth nil */ }
@Test func hisOwnRowInThePasteIsReplacedByHisRecord() throws { /* paste carries him at 70; own says 90; chart shows 90 once */ }
@Test func aLoanedOutRowIsLeftOut() throws { /* a row loanedTo another club: not counted, awayOnLoan == 1 */ }
@Test func refusals() throws { /* each LoanFitError case, and its ErrorDescriptions sentence */ }
@Test func sameInputsSameAnswerWithTies() throws { /* two 90s at ST: order by name, read twice equal */ }
@Test func theSentences() { /* each AdvisorText line above, exactly */ }
@Test func startsAskedMatchesTheLoanCheck() { /* LoanOut.startsAsked equals a check's needed for the same league and entry */ }
```

- [ ] **Step 2:** `swift test --filter LoanFitTests` — fails to build.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Engine suite — pass, no warnings; update the relabelling helper for `fit`.
- [ ] **Step 5:** Commit `"Read how often a player would start for a pasted loan club (Loan fit)"`.

---

### Task 4: Remove Offers, app and engine

**Files:**
- Delete (app): `LineupAppCore/OffersState.swift`, `AppModel+Offers.swift`, `OffersPresentation.swift`, `LineupAppUI/Advice/OffersScreen.swift`, `OfferPlayerBlock.swift`, `OfferRoundEditor.swift`, `Tests/LineupAppCoreTests/OffersKindTests.swift` and every other Offers test file.
- Modify (app): `Screen.swift` (drop `.offers`), `Area.swift` (drop `AreaTab.offers`), `Store.swift` (drop `.offers`), `AppModel.swift` (state, load, notices, save, `offersStart`), `AppModel+Marks.swift` (the offer-kind clearing), `SampleData.swift`, `ScreenPictures.swift`, `RootView.swift`, `Theme.swift` (`Theme.Offers`), `main.swift`, and every file the grep below finds.
- Delete (engine): `Advisors/Offers.swift`, `OfferMeasures.swift`, `OfferTypes.swift`, `Reporting/AdvisorText+Offers.swift`, their tests; their parameters in `EngineParameters` and their `ErrorDescriptions` cases — only after `grep -rn "Offer" LineupEngine/Sources` shows no other user. Keep anything another advisor reads (check `IndividualTraining.swift` and `FitnessModel.swift`, which mention the word).

**Interfaces:**
- Produces: no `Screen.offers`, `AreaTab.offers` or `StoreFile.offers`; Transfers' tabs are `[.scouting, .removal, .loans, .loanRecord, .contracts]` until Task 5 adds `.loanFit`.

- [ ] **Step 1:** List every use: `grep -rn -i "offer" LineupApp/Sources LineupApp/Tests LineupEngine/Sources LineupEngine/Tests` into the task report, each marked delete, change or keep (with why).
- [ ] **Step 2:** Remove; mark clearing keeps working without an offers file (a test: setting a mark saves only `marks.json`).
- [ ] **Step 3:** Test that an app directory with an `offers.json` in it opens with no notice and leaves the file untouched (bytes equal before and after), in a temporary directory.
- [ ] **Step 4:** Engine suite and `tools/test_app.sh` — pass, no warnings. Note the new test counts in the report.
- [ ] **Step 5:** Commit `"Remove Offers: the owner found it of little use (9 December 2026)"`.

---

### Task 5: Loan fit in the app's Core

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/LoanFitState.swift`, `AppModel+LoanFit.swift`, `LoanFitPresentation.swift`
- Modify: `Screen.swift` (`.loanFit`, title "Loan fit"), `Area.swift` (`AreaTab.loanFit` last in Transfers), `Store.swift` (`case loanFit`, description "your loan fit settings", fresh start "each club starts on 4-4-2", not required), `AppModel.swift` (load, notice, save)
- Test: `LineupApp/Tests/LineupAppCoreTests/LoanFitTests.swift` (new)

**Interfaces:**
- Consumes: Task 3's `LoanFit.read`, `LoanFitReport`, `LoanAsked`, `LoanOut.startsAsked`, `LoanOutRules.fit`; `LoansPresentation.leagueNames`; `readClipboardAndConfig()`; `Importer.importPlayers`; the Loans tab's club leagues (`loans.clubLeagues`) and entries.
- Produces:
  - `public struct LoanFitClub: Equatable, Codable, Sendable { public var formation: String?; public var positions: [Position]; public var league: String? }` and `public struct LoanFitState: Equatable, Codable, Sendable { public var clubs: [String: LoanFitClub] }` (key: `PlayerID.normalise(club)`), saved as `loanFit.json` by the store's naming.
  - On `AppModel`: `public internal(set) var loanFit: LoanFitState`; transient `loanFitPlayer: PlayerID?`, `loanFitClubName: String`, `loanFitPaste: [Player]?`, `loanFitProblem: String?`.
  - Actions: `choosePlayerForLoanFit(_ id: PlayerID)`, `setLoanFitClubName(_ name: String)`, `pasteLoanFitSquad()` (ignored while refreshing, like `pasteCandidates`), `clearLoanFitSquad()`, `chooseLoanFitFormation(_ name: String)`, `setLoanFitPosition(_ position: Position, at index: Int)` (index 0 stays GK), `chooseLoanFitLeague(_ name: String)` ("Not set" clears). Each change of formation, position or league saves `loanFit` under the shown club's key; nothing plans.
  - The shown club: the rows' common club when the paste has one, else `loanFitClubName`. A club with no saved settings shows 4-4-2 and the league from `loans.clubLeagues` for (club, `Season(containing: settings.currentDate)`), else none.
  - `public struct LoanFitSheet` from `LoanFitPresentation.sheet(model:)`: `playerMenu: (selected: PlayerID?, choices: [(id: PlayerID, label: String)])` with label "Sam Agholor · CA 90 · ST" sorted by `localizedStandardCompare` of the name, every own player in every squad except those loaned in; `formationMenu: LoansMenu`; `tokens: [String]` ("GK", "D L", … from `Position.rawValue` without parentheses); `positionChoices: [String]` (the fourteen, same text); `leagueMenu: LoansMenu` ("Not set" + `leagueNames`); `hint: String?` (the paste hint before a paste); `problem: String?`; `verdict: [String]` (place, starts or no-league line, asked line); `charts: [LoanFitChartRows]` (heading "Striker (2 places)", rows "1  Martin Howes  CA 92  yours, on loan here", the chosen player's row flagged for emphasis); `eleven: [String]` ("ST  Tom Smith  CA 91", out of position noted).
  - `asked` is worked out as the Loans tab does: his entry (or `LoanOutEntry()`), `LoanOut.judgement(growth:)` from his outlook's or `Reach.estimate`'s `nextSeasonGrowth`, `LoanOut.startsAsked` in the chosen league.

- [ ] **Step 1: Write the failing tests** (on a temporary store and the engine's captures, as the Loans tests do; the clipboard through the model's test clipboard):
  - the player menu is alphabetical and leaves out a loaned-in player;
  - a paste of a captured opponent squad gives a sheet with a verdict, charts and an eleven; the club name comes from the rows;
  - a paste with no club on its rows and a blank name gives the engine's `noClubName` sentence and keeps what was held;
  - choosing 4-3-3, then a position, then a league saves `loanFit.json` under the club and survives a reload; another club starts on 4-4-2;
  - a club in the Loans tab's club leagues for this season starts on that league;
  - `clearLoanFitSquad` lets the paste go and shows the hint;
  - an unreadable `loanFit.json` gives the store's notice and a fresh start, the file kept aside.
- [ ] **Step 2:** `tools/test_app.sh --filter LoanFitTests` — fails to build.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `tools/test_app.sh` — pass, no warnings.
- [ ] **Step 5:** Commit `"Hold a pasted loan club and its formation for Loan fit"`.

---

### Task 6: The Loan fit tab, pictures and the notes

**Files:**
- Create: `LineupApp/Sources/LineupAppUI/Advice/LoanFitScreen.swift`
- Modify: `RootView.swift` (show it), `Theme.swift` (`Theme.LoanFit` measures), `ScreenPictures.swift` and `SampleData.swift` (variants), the screen tests that count tabs or screens
- Modify docs: `docs/notes/app.md` (a Loan fit section; the Offers section becomes a dated line: removed 9 December 2026, "it hasn't proved to be very useful"; Loans gains the P39 and P40 lines; pictures checked), `docs/notes/engine.md` (Loan fit; Loans' recall and shared lines; Offers removed), `docs/notes/history.md`, `docs/notes/plans.md`, `docs/notes/proposed-changes-from-research.md` (P39 and P40 built, 9 December 2026), `CLAUDE.md` (test counts)

**Interfaces:**
- Consumes: Task 5's `LoanFitSheet` and actions.

- [ ] **Step 1:** Build the view: the top row of controls, the eleven tokens (each a menu of `positionChoices`, the first fixed), then the verdict lines, the charts (the chosen player's row emphasised in `Theme`'s marker style) and the eleven; a plain `VStack` in a `ScrollView`.
- [ ] **Step 2:** Sample data: a loan club made from a captured opponent squad under the engine's fixtures, and picture variants: nothing pasted (hint); a first choice; a second choice with one of the owner's loanees in the squad; no league set; not comfortable; a refusal. Also a Loans picture with a running loan behind (recall line) and two loanees sharing a club and position.
- [ ] **Step 3:** Run the pictures (the command in `CLAUDE.md`) and look at every new picture, light and dark, and the Transfers tab row (five tabs plus Loan fit fit on the default window's width). Fix what looks wrong. Run the scroll check.
- [ ] **Step 4:** `tools/test_app.sh` and the engine suite — pass. Update the notes and counts.
- [ ] **Step 5:** Commit `"Show Loan fit under Transfers, in place of Offers"`.

---

## After the tasks

Install (`tools/build_app.sh`) on the owner's word, run the unoptimized app tests in the background (a large change), then push, move `main`, and record in memory that P39 and P40 are built.
