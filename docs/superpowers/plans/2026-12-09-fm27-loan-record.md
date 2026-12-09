# Loan Record Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Loan record tab under Transfers that shows, from the app's saved imports, how players developed on loan by league and by playing time against players at home in the same group, with club leagues kept per club and season.

**Architecture:** The engine turns snapshots into compact per-player readings, then into player-months, home baselines and tables (`Advisors/LoanRecord*.swift`), and reads the owner's club-league sheet; every sentence is in `Reporting/AdvisorText+LoanRecord.swift` and `ErrorDescriptions.swift`. The app reads the snapshot folder off the main actor, caches the readings until the next import, keeps club leagues in `LoansState` (shared with the Loans tab), and shows the report on a new screen.

**Tech Stack:** Swift 6, SwiftUI, Observation, Swift Testing; `LineupEngine` (Foundation only) and `LineupApp`.

**Spec:** `docs/superpowers/specs/2026-12-09-fm27-loan-record-design.md`

## Global Constraints

- The engine reads no files; the app reads `snapshots/` only (never `snapshots-set-aside/`), never thins, moves or deletes a snapshot. Tests, pictures and sample-data runs never read `~/Library/Application Support`.
- No club, player or league from the owner's save is committed. Sample data is made from the engine's captures.
- No silent defaults: a loan month whose club has no league for its season is "league not set" and out of the league figures; a snapshot that cannot be decoded is skipped and named once in a notice.
- Every number lives in a `Parameter` with evidence and source: the record's rules sit inside `LoanOutRules` (`record: Parameter<LoanRecordRules>`), so `EngineParameters` keeps 128 parameters and stays under 1 KB.
- A season starts on 1 August; a day in July belongs to the season starting that August. It is written "2030/31".
- Of several imports of one squad on one day, the highest `order` is that day's reading.
- Every sentence is the engine's; Core holds plain labels; views hold layout only; no lazy stacks; colours and measures from `Theme`.
- Every figure on the screen has its count of player-months beside it.
- Exhaustive switches, no `default`. Test output has no warnings.

## Review Focus

- **A season total that falls inside a month** (a loan ends, a new season starts on 1 August): that month gets no starts or minutes, never a negative count (Task 3).
- **A player seen in two squads on one day** (moved between U21 and the first team): one reading, from the snapshot taken last (Task 3).
- **A loaned-in player** (on loan to the owner's club) never appears as a loanee or a home month (Task 3).
- **A sheet with Windows line endings, quoted fields or a trailing blank line** reads as the CSV it is (Task 2).
- **Club leagues changed while the screen is open** re-make the report from the cached readings without re-reading the folder (Task 6).

---

### Task 1: Seasons, club seasons and the new leagues

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Model/Season.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Resources/loan_leagues.json` (three entries after "Enterprise National League")
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (`seasonStart` uses `Season`)
- Test: `LineupEngine/Tests/LineupEngineTests/SeasonTests.swift`, `LoanLeaguesTests.swift`

**Interfaces:**
- Produces:
  - `public struct Season: Hashable, Comparable, Codable, Sendable { public let startYear: Int; public init(startYear: Int); public init(containing day: Day); public var label: String /* "2030/31" */; public init?(label: String); public var start: Day /* 1 August */ }`
  - `public struct ClubSeason: Hashable, Comparable, Codable, Sendable { public let club: String; public let season: Season }` (ordered by season, then club)
  - `extension Day { public var year: Int; public var month: Int }`
  - Leagues: "Enterprise National League North" (England, reputation 60, 46 games, 10 months), "Enterprise National League South" (same), "below the National League North and South" (England, reputation 50, 46, 10); evidence derived, source: "no FM26 or FM27 figure found (docs/Research/fm27-league-level-minutes-and-development.md); 60 as the Tier 7 entry that stands for them" (50: "one step below the North and South").

- [ ] **Step 1: Write the failing tests**

```swift
@Test func aSeasonStartsOnTheFirstOfAugust() {
    #expect(Season(containing: Day(year: 2030, month: 7, day: 31)!) == Season(startYear: 2030))
    #expect(Season(containing: Day(year: 2030, month: 6, day: 30)!) == Season(startYear: 2029))
    #expect(Season(startYear: 2030).label == "2030/31")
    #expect(Season(label: "2030/31") == Season(startYear: 2030))
    #expect(Season(label: "2030/32") == nil && Season(label: "2030-31") == nil && Season(label: "30/31") == nil)
    #expect(Season(startYear: 2099).label == "2099/00")
}
@Test func theNorthAndSouthAreInTierSeven() throws {
    let table = try LoanLeagueCatalog.bundled()
    let north = try #require(table.league(named: "Enterprise National League North"))
    #expect(north.level == 6 && MatchPoints.tier(ofLevel: north.level, rules: LoanOutRules.fm27.tiers.value) == 7)
    #expect(table.league(named: "below the National League North and South")?.level == 5)
    #expect(table.leagues.count == 30)
}
```

Keep `LoanOut.seasonStart(of:)`'s tests passing: a day in July now gives that year's 1 August (it already does, `month >= 7`).

- [ ] **Step 2:** `cd LineupEngine && swift test --filter "SeasonTests|LoanLeaguesTests"` — fails to build (`Season` undefined).
- [ ] **Step 3:** Implement. `Season(label:)` accepts exactly `YYYY/YY` where `YY` is `(YYYY + 1) % 100`, two digits.
- [ ] **Step 4:** Run `swift test --filter "Season|LoanLeagues|LoanOut"` — pass. Update the count in any other test that counts the table (the app's `theLeagueMenusListEnglandFirst` expects 28 choices; it becomes 31 in Task 5).
- [ ] **Step 5:** Commit `"Add seasons, club seasons and the leagues below the National League to the table"`.

---

### Task 2: Reading the owner's club-league sheet

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Import/ClubLeagueSheet.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/ErrorDescriptions.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/ClubLeagueSheetTests.swift`

**Interfaces:**
- Consumes: `Season`, `ClubSeason`, `LoanLeagueCatalog`.
- Produces:
  - `public enum ClubLeagueSheet { public static func read(_ text: String, leagues: LoanLeagueCatalog) throws -> [ClubSeason: String] }` — rows with an empty league are skipped; other columns ignored.
  - `public enum ClubLeagueSheetError: Error, Equatable, Sendable { case missingColumn(String); case badSeason(row: Int, text: String); case unknownLeague(row: Int, name: String); case empty }` (row numbers count the header as 1).
  - `ErrorDescriptions.describe(_: ClubLeagueSheetError) -> String`, e.g. `"Row 4 of the sheet names the league \"Vanarama North\", which is not in the list of leagues; nothing was read."`, `"Row 4 of the sheet has the season \"2030-31\"; write it as 2030/31. Nothing was read."`, `"The sheet has no \"league\" column; nothing was read."`, `"The sheet has no rows; nothing was read."`

- [ ] **Step 1: Write the failing tests**: `readsTheOwnersColumns` (header `season,club,first seen,last seen,players,league`; rows `2030/31,Barnet,2030-08-17,2031-06-29,2,Sky Bet League One` and `2030/31,"King's Lynn",…,Enterprise National League North` → two entries), `anEmptyLeagueIsSkipped`, `windowsLineEndingsAndABlankLastLineRead` (`\r\n`, trailing `\n\n`), `aQuotedFieldWithACommaReads` (`"Club, The"`), `anUnknownLeagueNamesTheRow` (`#expect(throws: ClubLeagueSheetError.unknownLeague(row: 3, name: "Vanarama North"))`), `aBadSeasonNamesTheRow`, `aMissingColumnIsNamed`, and in `ErrorDescriptionsTests` each case's sentence.
- [ ] **Step 2:** `swift test --filter ClubLeagueSheet` — fails to build.
- [ ] **Step 3:** Implement: a small RFC 4180 reader (quoted fields, `""` escapes, `\n` or `\r\n`); header names matched trimmed and case-insensitively; club text trimmed, kept as written.
- [ ] **Step 4:** Run `swift test --filter "ClubLeagueSheet|ErrorDescriptions"` — pass.
- [ ] **Step 5:** Commit `"Read the owner's sheet of club leagues by season"`.

---

### Task 3: Readings and player-months

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/LoanRecord.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/LoanOutRules.swift` (`record`), `Tests/…/RemovalTests.swift` (`labelled` relabels `record`)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanRecordMonthsTests.swift`

**Interfaces:**
- Consumes: `SquadSnapshot`, `Season`, `LoanStatus.of`, `Reach.estimate`.
- Produces:
  - `public struct LoanRecordRules: Equatable, Sendable { public var someStartsFrom: Int /*1*/; public var regularStartsFrom: Int /*3*/; public var ageBandsUpTo: [Int] /*[18, 20, 23, 25], then 26 and over*/; public var roomBandsFrom: [Int] /*[0, 10, 30]*/; public var offSeasonMonths: [Int] /*[6, 7]*/; public var minimumHomeMonths: Int /*10*/ }`; `LoanOutRules.record: Parameter<LoanRecordRules>`, evidence derived, source "docs/superpowers/specs/2026-12-09-fm27-loan-record-design.md, The measures: this tool's first bands, to tune once the data shows its spread"; listed in `all` as `"record"`.
  - `public struct LoanRecordReading: Equatable, Sendable { public let player: PlayerID; public let name: String; public let day: Day; public let squad: Squad; public let loanedTo: String?; public let age: Int; public let ability: Int; public let potential: Int; public let attributeSum: Int; public let starts: Int?; public let minutes: Int?; public let reachSeasonGrowth: Double }`
  - `LoanRecord.readings(from snapshots: [SquadSnapshot], ownClub: String, parameters: EngineParameters) throws -> [LoanRecordReading]` — one per player per day; loaned-in players dropped; throws `RatingError.missingAttribute` naming the player as `Reach.estimate` does.
  - `public enum LoanRecordSituation: Hashable, Sendable { case onLoan(ClubSeason); case home(Squad) }`
  - `public struct LoanRecordMonth: Equatable, Sendable { public let player: PlayerID; public let name: String; public let year: Int; public let month: Int; public let situation: LoanRecordSituation; public let age: Int; public let room: Int; public let abilityChange: Int; public let attributeChange: Int; public let potentialChanged: Bool; public let starts: Int?; public let minutes: Int?; public let reachPerMonth: Double }`
  - `LoanRecord.months(from readings: [LoanRecordReading]) -> [LoanRecordMonth]`, sorted by player key, then year and month.

Month rules (spec, "The measures"): a player-month runs from his last reading in one calendar month to his last reading in the next; both months must have a reading; every reading from the start reading to the end reading must share one situation; age and room (potential − ability) from the start reading; starts and minutes are end − start when both are present, the two readings are in one season and no reading between them is lower, else nil; `reachPerMonth` is the start reading's `reachSeasonGrowth ÷ 12`.

- [ ] **Step 1: Write the failing tests** with snapshots built in the test from `Player.fixture` (a helper `snapshot(day:squad:order:takenAt:players:)`):
  - `aMonthRunsFromLastReadingToLastReading`: readings 2030-09-03 (CA 100), 2030-09-28 (CA 101), 2030-10-30 (CA 103) → one month, October 2030, `abilityChange == 2`.
  - `aMonthThatChangesSituationIsNotCounted`: home on 30 Sep, on loan at Barnet on 31 Oct → no month; on loan both ends → one month with `.onLoan(ClubSeason(club: "Barnet", season: Season(startYear: 2030)))`.
  - `aSeasonTotalThatFallsGivesNoStarts`: starts 30 on 2030-07-28, 2 on 2030-08-30 → month with `starts == nil`; 10 → 14 → `starts == 4`.
  - `theDaysLastImportIsItsReading`: two snapshots of one squad on one day, orders 1 and 2 → the reading from order 2.
  - `aPlayerInTwoSquadsOnOneDayIsReadOnce`: first team and U21 the same day → one reading, from the later `takenAt`.
  - `aLoanedInPlayerIsLeftOut`: `loanedTo == ownClub` → no readings.
  - `aChangedPotentialIsFlagged`.
- [ ] **Step 2:** `swift test --filter LoanRecordMonths` — fails to build.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `swift test --filter "LoanRecord|MatchPoints|EngineParameters|RemovalTests/aYoungPlayersAdviceRestsOnTheEstimate"` — pass (`MatchPointsTests.everyRuleIsListedWithItsLabel` counts 12).
- [ ] **Step 5:** Commit `"Turn the kept imports into each player's months"`.

---

### Task 4: Baselines, the report and its words

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanRecord.swift`
- Create: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+LoanRecord.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/LoanRecordReportTests.swift`, `LoanRecordTextTests.swift`

**Interfaces:**
- Consumes: Task 3's types; `LoanLeagueCatalog`.
- Produces:
  - `public enum LoanRecordMeasure: Sendable { case ability, attributes }`
  - `public struct LoanRecordFigure: Equatable, Sendable { public let months: Int; public let players: Int; public let change: Double; public let baseline: Double?; public let monthsWithBaseline: Int; public let difference: Double? }` — `change` the mean over `months`; `baseline` and `difference` means over the months that have a baseline.
  - `public struct LoanRecordRow: Equatable, Sendable { public let key: LoanRecordRowKey; public let ability: LoanRecordFigure; public let attributes: LoanRecordFigure }`; `public enum LoanRecordRowKey: Hashable, Sendable { case league(String); case leagueNotSet; case playingTime(LoanRecordBand); case startsNotKnown }`; `public enum LoanRecordBand: Sendable { case none, some, regular }`
  - `public struct LoanRecordReport: Equatable, Sendable { public let imports: Int; public let firstDay: Day?; public let lastDay: Day?; public let loanMonths: Int; public let homeMonths: Int; public let byLeague: [LoanRecordRow]; public let byPlayingTime: [LoanRecordRow]; public let clubSeasons: [ClubSeasonLine]; public let players: [LoanRecordPlayer] }`
  - `public struct ClubSeasonLine: Equatable, Sendable { public let clubSeason: ClubSeason; public let league: String?; public let firstDay: Day; public let lastDay: Day; public let players: Int }`
  - `public struct LoanRecordPlayer: Equatable, Sendable { public let player: PlayerID; public let name: String; public let months: [LoanRecordMonthLine] }`; `public struct LoanRecordMonthLine: Equatable, Sendable { public let month: LoanRecordMonth; public let league: String?; public let abilityBaseline: Double?; public let attributeBaseline: Double? }`
  - `LoanRecord.report(readings: [LoanRecordReading], imports: Int, clubLeagues: [ClubSeason: String], leagues: LoanLeagueCatalog, rules: LoanRecordRules) -> LoanRecordReport`
  - `AdvisorText.loanRecordHeading(_ report: LoanRecordReport) -> String` ("From 381 imports, 26 Jan 2030 to 2 Jul 2031. 412 loan months and 1,108 home months counted."), `loanRecordRowName(_: LoanRecordRowKey) -> String` ("Sky Bet League One", "League not set", "Regular (3 or more starts a month)", "Some (1 to 2)", "None", "Starts not known"), `loanRecordFigure(_: Double) -> String` (signed, one decimal: "+0.9", "−0.2", "0.0"), `loanRecordNoBaseline` ("No home months of his age and room to compare with yet."), `loanRecordLeagueNotSet` ("Set this club's league for the season below to count these months."), `loanRecordMonthLine(_: LoanRecordMonthLine) -> String` ("Sep 2030 · Barnet (Sky Bet League One) · 4 starts · +1 ability · +3 attributes · at home +0.5 · reach +0.8").

Rules (spec): group = (age band, room band, season part from the month); baseline for a group = mean of its home months' change, when it has `minimumHomeMonths` or more; league rows ordered by the league's level, highest first, then name, "League not set" last; a league row only for leagues that have loan months; playing-time rows in the order regular, some, none, starts not known; `players` lists only players with a loan month, by name, each with all his months; `clubSeasons` lists every (club, season) seen on loan, by season then club.

- [ ] **Step 1: Write the failing tests**: `aGroupUnderTheMinimumGivesNoBaseline` (9 home months → `baseline == nil`, `difference == nil`; 10 → set), `theDifferenceIsAgainstTheSameGroup` (home months of 19-year-olds with room 30+ average +1.0, of 24-year-olds +0.1; a 19-year-old's loan month of +2 → difference +1.0), `theOffSeasonIsItsOwnGroup` (a July home month does not count towards an October baseline), `aLoanAtAClubWithNoLeagueIsNotSet` (`byLeague.last?.key == .leagueNotSet`, and not in any league row), `leaguesAreOrderedByLevel`, `playingTimeBandsSplitAtOneAndThree` (0, 1, 2, 3 starts → none, some, some, regular), `eachFigureCountsItsMonthsAndPlayers`, `theClubSeasonsCarryTheirLeague`; text tests with the exact strings above.
- [ ] **Step 2:** `swift test --filter LoanRecord` — fails.
- [ ] **Step 3:** Implement; sums in a fixed order (by player key, then month).
- [ ] **Step 4:** `swift test` whole — pass, no warnings.
- [ ] **Step 5:** Commit `"Compare development on loan with development at home in the same group"`.

---

### Task 5: Club leagues in the app, shared with the Loans tab

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/LoansState.swift`, `AppModel+Loans.swift`, `LoansPresentation.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/LoansTests.swift`, `LoansPresentationTests.swift`, new `ClubLeaguesTests.swift`

**Interfaces:**
- Consumes: `ClubSeason`, `Season`, `ClubLeagueSheet`.
- Produces:
  - `LoansState.clubLeagues: [ClubSeason: String]`; `init(from:)` reads a missing key as empty (as `ContractsState` does); on load, each entry with `loanClub` and `loanLeague` moves to `clubLeagues[ClubSeason(club, Season(containing: settings.currentDate))]` unless already set, and its `loanLeague` is cleared, then saved.
  - `AppModel.setClubLeague(_ name: String?, for: ClubSeason)` (saves, re-makes advice, marks the Loan record's report stale).
  - `AppModel.setLoanLeague(_:for:)` now writes the club league for his `loanClub` and the current season.
  - `loanInputs` hands the engine entries whose `loanLeague` is the club league for (`loanClub`, current season).
  - `AppModel.readClubLeagueSheet(text: String)`: on success merges non-empty rows and shows a notice "Read N club leagues from the sheet."; on failure shows `ErrorDescriptions.describe` as a notice and changes nothing.

- [ ] **Step 1: Write the failing tests**: `theLoanLeagueIsTheClubsForTheSeason` (set via the Loans menu → `clubLeagues[ClubSeason("Wallingford", 2026/27)] == "Sky Bet League Two"`, and the advice's running check measures that league), `aNewLoanAtAKnownClubShowsItsLeague` (club league set, then an import puts another player on loan there → his row's menu shows it), `anOldLoanLeagueMovesToTheClubLeagues` (a stored `loans.json` with `loanLeague` reads into `clubLeagues`), `aSheetIsReadAndMerged`, `aBadSheetChangesNothingAndSaysWhy`, `theLeagueMenusListEnglandFirst` (31 choices).
- [ ] **Step 2:** `tools/test_app.sh --filter "Loans|ClubLeagues"` — fails.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `tools/test_app.sh` — every test passes.
- [ ] **Step 5:** Commit `"Keep each loan club's league by season, shared by the Loans tab"`.

---

### Task 6: Reading the imports and the Loan record's state

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/SnapshotArchive.swift` (`readAll`)
- Create: `LineupApp/Sources/LineupAppCore/AppModel+LoanRecord.swift`, `LoanRecordPresentation.swift`
- Modify: `PlayerPanelPresentation.swift` (one line for a player with loan months)
- Test: `LineupApp/Tests/LineupAppCoreTests/LoanRecordTests.swift`, `LoanRecordPresentationTests.swift`

**Interfaces:**
- Consumes: Tasks 3–5.
- Produces:
  - `SnapshotArchive.readAll() -> (snapshots: [SquadSnapshot], unreadable: [String])` — files named as `SquadSnapshot.fileName` in `snapshots/` only; a file that does not decode is named, never moved.
  - `public enum LoanRecordState: Equatable { case notRead; case reading(imports: Int); case ready(LoanRecordReport); case failed(String) }` (`imports`: the files found, for "Reading 381 imports…", an engine sentence `AdvisorText.loanRecordReading(imports:)`)`; `AppModel.loanRecordState`; `AppModel.readLoanRecord() async` (decodes and builds readings in a detached task, then builds the report on the main actor from cached readings); an import sets the cache and state back to `.notRead`; `setClubLeague` re-makes the report from the cached readings.
  - `public struct LoanRecordSheet` with the heading, two tables (rows of name, months, players, change, baseline, difference as strings, for the chosen measure), the club-season rows with league menus (the Loans tab's `LoansMenu`), the players with their month lines; `AppModel.loanRecordSheet(_: LoanRecordReport, measure: LoanRecordMeasure) -> LoanRecordSheet`.
  - Player panel: `"On loan: 7 months, +0.4 ability a month against home (5 compared)."` from an engine sentence `AdvisorText.loanRecordPanelLine(_: LoanRecordPlayer) -> String?` (nil with no loan months).

- [ ] **Step 1: Write the failing tests**: `aCorruptSnapshotIsNamedAndSkipped` (one file of `{}` in the temporary folder → `unreadable == [name]`, others read, the file still there), `theSetAsideFolderIsNotRead`, `anImportMakesTheRecordStale`, `aClubLeagueChangeRemakesTheReportWithoutReading` (count reads through `ScriptedInput` or a counter on the archive), `theSheetShowsCountsBesideEveryFigure`, `thePanelShowsALoaneesLine`.
- [ ] **Step 2:** `tools/test_app.sh --filter LoanRecord` — fails.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `tools/test_app.sh` — pass.
- [ ] **Step 5:** Commit `"Read the kept imports for the Loan record and keep them until the next import"`.

---

### Task 7: The screen, the sample, pictures and notes

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/Screen.swift`, `Area.swift` (`.loanRecord` after `.loans`, title "Loan record"), `LineupAppUI/RootView.swift`
- Create: `LineupApp/Sources/LineupAppUI/Advice/LoanRecordScreen.swift`
- Create: `LineupApp/Sources/LineupAppCore/SampleData+LoanRecord.swift`
- Modify: `docs/notes/app.md` (the snapshot rule becomes "reads, never thins or deletes"; a Loan record entry; pictures checked), `docs/notes/engine.md` (a Loan record line), `docs/notes/history.md`, `docs/notes/plans.md`, `CLAUDE.md` (test counts)

- [ ] **Step 1: Write the failing test**: `theSampleShowsEverySection` — the sample model's Loan record has a league row for two leagues, a "League not set" row, at least one baseline, a club-season list and a player with months.
- [ ] **Step 2:** Run it; it fails (no sample snapshots).
- [ ] **Step 3:** Sample: write dated snapshots from the captures into the sample's temporary `snapshots/` (monthly from August to November 2026; Max Treml on loan at Wallingford, a second loanee at a second club, one club with no league; enough U21 players at home for one group to reach 10 home months; abilities and starts rising deterministically). Screen: the heading, the Ability | Attributes choice, the two tables (`PinnedHeadingsTable` or plain stacks), the "Read leagues from a sheet…" button (`fileImporter`, `.commaSeparatedText`, read as UTF-8 and handed to `readClubLeagueSheet`), the club-season rows with menus, the players with their month lines; "Reading N imports…" while reading.
- [ ] **Step 4:** `tools/test_app.sh` passes; draw the pictures and look at `loanRecord-light` and the smallest window's; run the scroll check (exit 0).
- [ ] **Step 5:** Write the notes; commit `"Show the Loan record under Transfers"`.
- [ ] **Step 6:** Offer to install (`tools/build_app.sh`). This is one of the largest changes to the app (a new screen, a new store, a rule changed), so run `cd LineupApp && swift test` in the background after the install, and push only after it passes; check every unpushed commit holds no player data; push `fm27-native` and move `main` forward.
