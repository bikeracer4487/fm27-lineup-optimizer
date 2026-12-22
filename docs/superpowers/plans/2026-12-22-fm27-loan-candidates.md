# Loan Candidates Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show every loan bid on the owner's players with games left, likely starts a month and league, and name the best one for each player.

**Architecture:** A read-only FM27 plugin (Loan Scout) writes `bids.json`. The engine decodes it and holds every rule, reusing `LoanFit.read` for who the club would pick. The app reads the file, fetches squads from FMRTE, saves both, and shows one tab in Loan fit's place.

**Tech Stack:** Swift 6, macOS 26, SwiftUI, Swift Testing; C# on .NET 6, BepInEx IL2CPP.

**Spec:** `docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md`

## Global Constraints

- The repository is public. No bids file, squad or app state from the save goes in it; test and sample data are invented.
- The plugin lives in `<game>/FM27-BepInEx/source/LoanScout/`, never in this repository. It only reads.
- The engine decides, the app shows. Every sentence is the engine's, in `Reporting/`. No view computes anything.
- No silent defaults: a value the game did not give is absent in the file and optional in Swift, never 0.
- Tunable numbers live in `EngineParameters` with evidence `.derived` and a source. Every estimate shown ends "(this tool's estimate)".
- Every rule has a test where it changes the outcome and one where it does not. No build warnings.
- No lazy stacks and no system menus in rows. Colours and measures come from `Theme`.
- Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Nothing is pushed before the owner has been offered the install.

## Review Focus

- A club relegated into a league that is not running had league games last season: it must read as not running, not "from last season". (Task 2)
- A gathering made on an earlier game date than the app's: shown, with the dates said, and Fetch all still works. (Task 5)
- Two clubs with one name in different countries: kept apart by the game's club id, never by name. (Tasks 1, 5)
- A bid on a player the app does not hold (sold, or squads not refreshed): listed by name with "Refresh your squads to judge this bid", never dropped. (Task 5)
- Fetch all stopped or failing halfway: squads already copied are kept and saved. (Task 5)

## The file: `BepInEx/LoanScout/bids.json`

Fixed here; Tasks 1 and 7 both follow it. Dates are `YYYY-MM-DD`. Keys marked ? are left out when the game gives nothing.

```json
{"version": 1, "gameDate": "2034-01-03", "ownClub": "Oxford City",
 "bids": [{"player": 2002100001, "playerName": "A. Smith", "club": 677, "length": "End of season", "ends?": "2034-06-30",
           "status?": "Star Player", "canPlayInCups?": true, "fee?": "$5.25K p/m", "wageShare?": 90}],
 "players": [{"id": 2002100001, "playedIn?": [419431064]}],
 "clubs": [{"id": 677, "name": "Luton",
   "league?": {"id": 419430409, "name": "Sky Bet League One", "nation?": "England", "reputation?": 110,
               "scheduled?": true, "ends?": "2034-05-21"},
   "leagueGamesPlayed?": 27,
   "inPossession": [{"name": "4-2-3-1 DM AM Wide", "share": 97.3, "positions": ["GK", "D (L)", "..."]}],
   "outOfPossession": [],
   "fixtures": [{"date": "2034-01-10", "competition": 419431104, "name": "EFL Trophy", "kind": "cup"}],
   "lastSeason": ["2032-08-13"],
   "starts": [{"id": 2002100002, "name": "B. Jones", "league": 13}]}]}
```

`kind` is `league`, `cup` or `friendly`: friendly by the game's own flag; league when the fixture's competition is the
club's division, or its parent competition is; otherwise cup. State championships in Brazil therefore count as cups.
`lastSeason` holds the dates of last season's league games. `positions` are the raw values of the engine's `Position`.

---

### Task 1: The engine reads the file

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Import/LoanBids.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/ErrorDescriptions.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/LoanBidsTests.swift`, `Fixtures/loan-bids/invented.json`

**Interfaces:**
- Produces: `struct LoanBids: Equatable, Codable, Sendable` (`gameDate: Day`, `ownClub: String`, `bids: [LoanBid]`, `players: [LoanBidPlayer]`, `clubs: [LoanBidClub]`) with `static func decode(_ data: Data) throws -> LoanBids`; `LoanBid` (`player: Int`, `playerName`, `club: Int`, `length`, `ends: Day?`, `status: String?`, `canPlayInCups: Bool?`, `fee: String?`, `wageShare: Int?`); `LoanBidPlayer` (`id: Int`, `playedIn: [Int]?`); `LoanBidClub` (`id: Int`, `name`, `league: LoanBidLeague?`, `leagueGamesPlayed: Int?`, `inPossession`, `outOfPossession: [LoanBidFormation]`, `fixtures: [LoanBidFixture]`, `lastSeason: [Day]`, `starts: [LoanBidStarter]`), and those four with the file's fields.
- Produces: `enum LoanBidsError: Error, Equatable, Sendable { case unreadable(String), newerVersion(Int), badValue(club: String, field: String), clubMissing(Int), duplicateClub(Int) }`.

- [ ] **Step 1: Write the failing tests**, on an invented file with 3 players and 5 clubs, two of them both named "Rovers" with ids 10 and 11:
  - `readsEveryField`: the first bid's `wageShare == 90`; club 677's `league?.reputation == 110`; its first formation has 11 positions, the first `.goalkeeper`.
  - `absentStaysAbsent`: with `canPlayInCups` and `reputation` removed, both are `nil`.
  - `twoClubsOfOneNameStayApart`: clubs 10 and 11 are both there with their own leagues.
  - `refuses`: version 2 throws `.newerVersion(2)`; ten positions throws `.badValue(club: "Luton", field: "positions")`, as do an unknown position and a reputation of 201 (field `reputation`); a bid naming club 99 throws `.clubMissing(99)`; a repeated club id throws `.duplicateClub`.
  - `everyErrorHasASentence`: `newerVersion` reads "The bids file was written by a newer Loan Scout than this app knows. Update the app."
- [ ] **Step 2:** Run `cd LineupEngine && swift test --filter LoanBidsTests`. Expected: does not compile, `LoanBids` unknown.
- [ ] **Step 3: Implement.** `Day` in the file is ISO text, so decode through `Day(iso:)`; `share` outside 0 to 100 is a `badValue`.
- [ ] **Step 4:** Run it again. Expected: PASS.
- [ ] **Step 5:** Commit "Read the bids the game gathers".

### Task 2: Games left, and who is not suitable

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/LoanGames.swift`
- Create: `LineupEngine/Sources/LineupEngine/Parameters/LoanCandidateRules.swift`
- Modify: `Parameters/LoanOutRules.swift` (add `candidates: Parameter<LoanCandidateRules>` and its line in `all`)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanGamesTests.swift`

**Interfaces:**
- Consumes: Task 1's types; `LoanTiers.spans`, `ownTier`, `aimAndFallback`; `LoanOut.startsAsked`.
- Produces: `struct LoanCandidateRules` with `regularShare = 0.7`, `irregularShare = 0.4`, `leastLeagueGames = 10`, `newArrivalDays = 90`, `stageGapDays = 30`, `leastFormationShare = 10.0`, `leastMonths = 1.0`.
- Produces: `struct LoanGames: Equatable, Sendable` (`scheduled: Int`, `likely: Int`, `fromLastSeason: Bool`, `months: Double`, `byCompetition: [(name, count)]` as an Equatable struct, `notCounted: [LoanCupNotCounted]`) and `static func read(bid: LoanBid, player: LoanBidPlayer?, club: LoanBidClub, asOf: Day, rules: LoanCandidateRules) -> LoanGames?` (nil: league not running). `enum LoanCupNotCounted { case cupTied(String), notAllowed(String), notKnown(String) }`.
- Produces: `enum LoanUnsuitable: Equatable, Sendable { case leagueNotRunning, tooFewGames(most: Double), leagueTooWeak, englandOnly }` and `LoanCandidates.unsuitable(bid:club:games:ability:englandOnly:leagues:rules:) throws -> LoanUnsuitable?`, plus `LoanCandidates.tier(of: LoanBidLeague, leagues:rules:) throws -> Int?`.

Decisions: months are days ÷ 30.4375. The last day is the earliest of the bid's end, the league's end (or the last counted fixture when it has none) and the next 30 June. A league named in the catalogue takes its tier by name, any other by the span its reputation falls in.

- [ ] **Step 1: Write the failing tests** (as of 3 January 2034 unless said):
  - `countsLeagueAndDrawnCups`: 19 league, 1 cup, 1 friendly gives `scheduled == 20`.
  - `cupTiedIsNotCounted`: the same with that cup in `playedIn` gives 19 and `.cupTied("EFL Trophy")`; a different cup in `playedIn` gives 20.
  - `cupPermission`: `canPlayInCups` false gives 19 and `.notAllowed`; nil gives 19 and `.notKnown`.
  - `secondStageIsLikely`: last league fixture 29 January, league ends 14 May, 14 games last season between 30 January and 14 May: `scheduled == 2`, `likely == 14`. With the league ending 20 February: `likely == 0`.
  - `stopsAt30June`: a calendar-year league with 38 fixtures, 16 of them after 30 June: 22.
  - `bidEndingSooner`: `ends` 1 March drops later fixtures and shortens `months`.
  - `notStartedUsesLastSeason`: as of 1 July, no fixtures, 46 games last season from 13 August to 6 May: `scheduled == 46`, `fromLastSeason`, `months` between 8.7 and 8.8.
  - `relegatedIntoALeagueNotRunning`: as of 3 January, no league fixtures, `scheduled: false`, 34 games last season: nil. The same as of 1 July: not nil. (From 1 September to 31 May an unscheduled league is not running.)
  - `noLeague`: `league` absent gives nil.
  - `tooFewGames`: 12 games over 4.3 months gives `.tooFewGames(most:)` near 2.2; 20 over 4.5 gives nil.
  - `tooWeak`: ability 88, reputation 60 gives `.leagueTooWeak`; reputation 84 gives nil; reputation absent gives nil.
  - `englandOnly`: nation "Portugal" with `englandOnly` true gives `.englandOnly`; false gives nil; an English club gives nil.
- [ ] **Step 2:** Run `swift test --filter LoanGamesTests`. Expected: does not compile.
- [ ] **Step 3: Implement**, checking the reasons in the enum's order.
- [ ] **Step 4:** Run `swift test --filter 'LoanGamesTests|LoanOut'`. Expected: PASS.
- [ ] **Step 5:** Commit "Count the games a loan has left and rule clubs out".

### Task 3: His share of starts at a club

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanFit.swift` (`LoanFitReport` gains `rival: PlayerID?`)
- Create: `LineupEngine/Sources/LineupEngine/Advisors/LoanCandidates.swift`
- Test: `LoanFitTests.swift`, `LoanCandidatesTests.swift`

**Interfaces:**
- Consumes: `LoanFit.read(...)`, `LoanFit.share`, Task 2's rules.
- Produces: `LoanCandidates.share(player: Player, theirs: [Player], club: LoanBidClub, own: [Player], ownClub: String?, asOf: Day, parameters: EngineParameters) throws -> LoanShare?` (nil: no formation used this season).
- Produces: `struct LoanShare: Equatable, Sendable { share: Double; readings: [LoanFormationReading]; rivalStartsKnown: Bool }`; `LoanFormationReading` (`formation: String`, `inPossession: Bool`, `weight: Double`, `report: LoanFitReport`, `share: Double?`, `step: LoanStep`, `rivalStarts: Int?`); `enum LoanStep { case up, down, none }`.

Decisions: `rival` is the player who would take his place when he is first choice, else the weakest holder at the position of his verdict. A step moves along `[0.8, 0.65, 0.35, 0.15, 0.05]` taken from `LoanFitShares`, never past its ends, and is applied to each formation before averaging. The rival's starts are found by `PlayerID.fmrteID`, then by `PlayerID.normalise` of the name when exactly one matches.

- [ ] **Step 1: Write the failing tests:**
  - `rivalIsNamed` (in `LoanFitTests`): first choice gives the replacement's id; second choice gives the weakest holder's; nobody to replace him gives nil.
  - `regularRivalLowersFirstChoice`: 10 ahead, rival started 20 of 27: 0.65. Rival started 15 of 27: 0.8.
  - `irregularRivalRaisesSecondChoice`: 8 behind, rival started 8 of 27: 0.35. Rival started 15: 0.15.
  - `noRaiseWhenStartsSayNothing`: 0.15 stays when the rival is injured, joined 40 days ago, or has no `JoinedClubDate`; and when the club has played 9 league games.
  - `unmatchedRivalChangesNothing`: `rivalStartsKnown == false`, share unchanged.
  - `averagesByUse`: in possession 0.8 at weight 75 and 0 (not comfortable) at 25, out of possession 0.8: `(0.6 + 0.8) / 2 == 0.7`.
  - `outOfPossessionNotComfortable`: left out when another is comfortable; when none is, the in-possession share is one step down (0.8 to 0.65).
  - `smallFormationsIgnored`: one with a 9% share is not read. `noFormations`: nil.
- [ ] **Step 2:** Run `swift test --filter 'LoanFitTests|LoanCandidatesTests'`. Expected: does not compile.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** Run it again. Expected: PASS, with every existing `LoanFitTests` case unchanged.
- [ ] **Step 5:** Commit "Judge a place by ability and by who has been starting".

### Task 4: The best bid, the clashes and the words

**Files:**
- Modify: `Advisors/LoanCandidates.swift`
- Create: `Reporting/AdvisorText+LoanCandidates.swift`
- Test: `LoanCandidatesTests.swift`, `LoanCandidatesTextTests.swift`

**Interfaces:**
- Produces: `LoanCandidates.report(bids: LoanBids, squads: [Int: [Player]], own: [Player], ownClub: String?, englandOnly: Set<PlayerID>, leagues: LoanLeagueCatalog, asOf: Day, parameters: EngineParameters) throws -> LoanCandidatesReport`.
- Produces: `LoanCandidatesReport` (`players: [LoanCandidatePlayer]`, `clashes: [LoanClash]`, `clubsToFetch: [Int]`); `LoanCandidatePlayer` (`name`, `player: Player?`, `bids: [LoanCandidate]`, `best: LoanBest`); `LoanCandidate` (`bid`, `club`, `tier: Int?`, `games: LoanGames?`, `unsuitable: LoanUnsuitable?`, `share: LoanShare?`, `startsAMonth: Double?`, `problem: String?`); `enum LoanBest { case recommended(Int), bestSoFar(Int), noneEnough(most: Int), nothingFetched, noneSuitable }` (the Int is a club id); `LoanClash` (`club: Int`, `positions: [Position]`, `players: [String]`, `alreadyThere: [String]`, `nextBest: [String: Int]`).

Decisions: own players match a bid by `fmrteID`, then by name when exactly one matches; no match leaves `player` nil and the bids unjudged. An error from one club's squad becomes that candidate's `problem`; it does not fail the report. `clubsToFetch` holds each club with a suitable bid once, in name order. `nextBest` is filled only when two recommendations name one club. Positions shared are those both are comfortable at (`outOfPositionBelow`), as in `LoanOut.sharedPlaces`.

- [ ] **Step 1: Write the failing tests:**
  - `aimBeforeStarts`: 3.2 a month in the tier he aims at beats 3.9 in his fallback tier; 2.9 in the aim loses to 3.9 in the fallback.
  - `aboveTheAimIsLast`: 4.0 above the aim loses to 3.1 in the fallback.
  - `tiesAreSettled`: equal starts go to the higher reputation, then the name.
  - `bestSoFar`: with one suitable squad not fetched, `.bestSoFar`; with all fetched, `.recommended`.
  - `noneEnough`: a best of 2.4 gives `.noneEnough`.
  - `clash`: two centre backs with suitable bids from club 5 clash; a centre back and a striker do not; one suitable and one unsuitable do not; a loanee already there counts and is in `alreadyThere`.
  - `nextBestOnlyWhenBothRecommended`.
  - `unknownPlayer`: a bid on an id not held is listed with `player == nil`.
  - `oneBadSquad`: a squad of nine players gives that candidate a `problem`, the others their starts.
  - `sameInputsSameReport`: shuffled clubs and bids give an equal report.
  - Texts, exactly: "Its league is not running in your save."; "Too few games: even as first choice he would start about 2.2 a month (this tool's estimate)."; "Its league is too weak for him."; "The Loans tab says to loan him in England only."; "2 (14 more likely)"; "from last season"; "Not counted: he has already played in the FA Cup."; "Not counted: the bid does not say whether he can play in cups."; "Stevenage could take 2 of your centre backs: A. Smith and B. Jones."; "No bid gives him 3 starts a month. The most is Luton, about 2.4 (this tool's estimate)."; "Refresh your squads to judge this bid."
- [ ] **Step 2:** Run `swift test --filter LoanCandidates`. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** Run the whole engine suite, `swift test`, in the background (about three and a half minutes). Expected: PASS, no warnings.
- [ ] **Step 5:** Commit "Name the best loan bid and the clashes".

### Task 5: The app reads bids and fetches squads

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/LoanCandidatesState.swift`, `AppModel+LoanCandidates.swift`
- Modify: `AppModel.swift` (state, `AppEnvironment.loanBids`), `Store.swift`, `RefreshFetcher.swift`, `RefreshText.swift`, `LineupAppUI/LiveEnvironment.swift`
- Delete: `LoanFitState.swift`, `AppModel+LoanFit.swift` (the build stays broken until Task 6, so commit the two together)
- Test: `LineupApp/Tests/LineupAppCoreTests/LoanCandidatesTests.swift`

**Interfaces:**
- Produces: `struct LoanCandidatesState: Equatable, Codable, Sendable { bids: LoanBids?; readFrom: Date?; squads: [Int: LoanCandidateSquad] }`, `LoanCandidateSquad { day: Day; players: [Player] }`, saved as `Store` file `.loanCandidates`.
- Produces on `AppModel`: `readLoanBids()`, `readLoanBidsIfNewer()`, `fetchLoanSquad(club: Int) async`, `fetchAllLoanSquads() async`, `loanCandidatesReport: LoanCandidatesReport?` (worked out when first read after a change), `loanCandidatesProblem: String?`.
- Changes: `OpponentToFetch.date` becomes `Day?`; with nil a missing tab reads "Luton is not open in FMRTE. Open the club's tab, then fetch again."
- `AppEnvironment.loanBids: @Sendable () throws -> (data: Data, modified: Date)?`, nil when there is no file. The live one reads `~/Library/Application Support/Steam/steamapps/common/Football Manager 27/FM27-BepInEx/BepInEx/LoanScout/bids.json`. Tests, pictures and sample runs never touch it.

Decisions: fetching goes through `isRefreshing`, `opponentsProgress` and `finishRefresh`, as Fetch next opponents does, and writes to no fixture. `RefreshFetcher` matches tabs by name, so a second club of the same name is refused by a sentence naming both countries. Each squad passes `LoanFit.check` before it is kept. England-only players come from the Loans advice (`LoanOutAdvice.englandOnly`).

- [ ] **Step 1: Write the failing tests**, on the scripted FMRTE:
  - `readingKeepsSquadsStillBidding`: a new file drops the squad of a club gone and keeps the other.
  - `anotherClubsFileIsRefused` and `anUnreadableFileKeepsWhatWasHeld`: state unchanged, `loanCandidatesProblem` set.
  - `noFile`: "Press Gather bids on Transfer Activity in the game first."
  - `onlyANewerFileIsRead`: `readLoanBidsIfNewer` with the same modified date changes nothing.
  - `earlierGameDateIsSaid`: bids of 3 January with the app on 5 January still give a report and the dated line.
  - `fetchAllAsksEachClubOnce`: a club bidding on 5 players is copied once; an unsuitable club and one fetched on this date are not copied.
  - `oneClubMissingLeavesTheRest`: the club with no tab is in the report's `notFetched`, the others are saved.
  - `windowLostHalfway`: squads copied before it are kept, and read back from the store.
  - `fetchChangesNoFixture`: `fixtures` and the plan are equal before and after.
  - `twoClubsOfOneName`: refused, neither squad kept.
- [ ] **Step 2:** Run `tools/test_app.sh --filter LoanCandidatesTests`. Expected: does not compile.
- [ ] **Step 3: Implement.** The old `loanFit.json` is left on disk and no longer read. `readLoanBidsIfNewer()` is called when the app becomes active.
- [ ] **Step 4:** Go straight on to Task 6; the tests run at its end.

### Task 6: The Loan candidates tab

**Files:**
- Create: `LineupAppCore/LoanCandidatesPresentation.swift`, `LineupAppCore/SampleData+LoanCandidates.swift`, `LineupAppUI/Advice/LoanCandidatesScreen.swift`
- Modify: `Screen.swift`, `Area.swift`, `Navigation.swift`, `RootView.swift`, `ScreenPictures.swift`, `Theme.swift` (`Theme.LoanFit` becomes `Theme.LoanCandidates`), `LineupApp/main.swift` (pictures and the scroll check), `ScreenTests.swift`, `LeaguesAbroadTests.swift`
- Delete: `LoanFitPresentation.swift`, `SampleData+LoanFit.swift`, `Advice/LoanFitScreen.swift`, the app's `LoanFitTests.swift`; the engine's sentences only the old tab used (`loanFitGamesRefused`, `loanFitMonthsRefused`, `loanFitGamesNeeded`, `loanFitNoLeague`, `loanFitPasteHint`, `loanFitChoosePlayer`, `loanFitAsked`) with their tests. Keep any that `LoansScreen` or its sample still uses: check with `grep` first.
- Test: `LoanCandidatesPresentationTests.swift`

**Interfaces:**
- Consumes: Task 5's `AppModel` members and Task 4's report and sentences.
- Produces: `LoanCandidatesPresentation.sheet(model:) -> LoanCandidatesSheet` (`gathered: String?`, `datedLine: String?`, `fetchAllTitle: String?`, `clashes: [String]`, `players: [LoanCandidatesPlayerSection]`), with each section's rows, its folded "Not suitable (3)" rows, and each row's detail lines. `Screen.loanCandidates`, titled "Loan candidates".

- [ ] **Step 1: Write the failing tests:** `fetchAllSaysHowManyAndHowLong` ("Fetch all (64 clubs, about 8 minutes)", at 7 seconds a club, rounded up; "Fetch all (3 clubs, about 1 minute)"; nil when none are left); `bestFirst`; `unsuitableAreFolded`; `notFetchedIsSaid`; `detailShowsFormationsRivalsAndGames`; `emptyStates` (no file; a file with no bids).
- [ ] **Step 2:** Implement the presentation, then the view. Which players and folds are open is held in the view's state. Players start closed and show their best bid; a plain stack holds them.
- [ ] **Step 3:** Build the sample at real size: 20 invented players, 153 bids, 121 clubs, with one clash, one second stage, one league not running, one club from last season and 12 squads fetched. It throws if the engine does not read each as named.
- [ ] **Step 4:** Run `tools/test_app.sh`. Expected: PASS (about two and a half minutes).
- [ ] **Step 5:** Draw the pictures and run the scroll check with CLAUDE.md's two commands, one after the other. Look at every `loanCandidates-*` picture, light and dark, default and smallest window. Expected: the scroll check exits 0.
- [ ] **Step 6:** Commit Tasks 5 and 6 as "Loan candidates takes Loan fit's place".

### Task 7: The plugin, Loan Scout

**Files** (in `<game>/FM27-BepInEx/source/LoanScout/`, not in git):
- Create: `src/Plugin.cs`, `src/Reader.cs` (binding reads, from the probe's `Asker.cs`), `src/Gatherer.cs` (what is asked), `src/BidsFile.cs` (the JSON; no game types), `src/Finder.cs` (the button, from Fixture Copy's `Finder.cs`), `build.sh`, `README.md`, `tests/`

**Interfaces:**
- Produces: `BepInEx/LoanScout/bids.json`, as fixed above.

What to read, all proved in the game on 22 December 2026:
- Bids: `game.GameCurrentManagerClubTeam.Club.TransferActivity` > `TransferActivityPlayerListOut` > `TransferOffers`: `Team`, `TransferOfferType` (3 is a loan), `TransferActivityTableClausesString1` (length), `...String2` (status), `TransferActivityTableOptionsString1/2`, `TransferActivityTableFeeString1`, `WagePercentagePlaying`.
- Club, by `TeamReference` with its internal number: `Name`, `UniqueId`, `Division` (`Name`, `Nation.Name`, `Reputation`, `IsScheduled`, `EndDate` with `Year`), `ExpectedFormations.FormationsUsed.InPossessionFormations` and `OutPossessionFormations` (`FormationType`, `FormationUsedPercentage`, `TacticalPositions`), `FixtureList` with `YearIndex` 0 and 1, `PreviousAmount` 80, `FutureAmount` 80, `FixturePadding` 0.
- Players: `PlayersNoVirtuals` > `SeasonStatsList`; in each row field 1668246896 is the competition and 1380995946 the starts. League starts are the row whose competition is the division. A row with no competition is a total and is skipped.
- Position bits: 0 GK, 2 D L, 3 D R, 4 D C, 5 WB L, 6 WB R, 7 DM, 8 M L, 9 M R, 10 M C, 11 AM L, 12 AM R, 13 AM C, 14 ST; bits 20 and 21 only say left or right of centre.

Decisions: `canPlayInCups` is true when an option reads "Can play in cup matches", false when the options were read without it, absent when none were read. A substitute appearance also cup-ties, so `playedIn` uses starts plus substitute appearances. Each club is read once, 12 clubs at a time. The button refuses a `WrappedObjectList` parent, which crashed the game before.

- [ ] **Step 1: Write failing tests** for `BidsFile` in `tests/`: the file matches the JSON above key for key; an absent value writes no key; a position mask of 2097168 is "D (C)"; an unknown bit fails the run; the file is written whole through a temporary name.
- [ ] **Step 2:** Run `tests/run.sh`. Expected: FAIL. Implement `BidsFile`; run again. Expected: PASS.
- [ ] **Step 3:** Write the reader, gatherer and button. The run stops, writing nothing, when `CurrentGameDate` changes or a bid's club cannot be read. The button reads "Gather bids", then "Gathering 34 of 121", then "Gathered 153 bids from 121 clubs" or "Not gathered".
- [ ] **Step 4:** Run `./build.sh --install` and delete `BepInEx/plugins/LoanScoutProbe`. Ask the owner to restart the game and press Gather bids.
- [ ] **Step 5: Check in the game.** The bid count equals the screen's; the engine decodes the file; the time is in the log. If it is much over a minute, read players only for clubs with league fixtures to come. The owner compares three clubs' formations and fixtures with the game's screens.

### Task 8: Notes, install and the first real use

- [ ] **Step 1:** Update `docs/notes/engine.md` and `docs/notes/app.md` (Loan fit's sections become Loan candidates'), `docs/notes/history.md`, `docs/notes/plans.md`, and CLAUDE.md where it names Loan fit or a test count. Commit with the spec and this plan.
- [ ] **Step 2:** Offer the install, `tools/build_app.sh`.
- [ ] **Step 3:** With the owner: Read bids, Fetch all, then compare one club's eleven and one player's figures by eye.
- [ ] **Step 4:** After the owner has the app, run the unoptimized `cd LineupApp && swift test` in the background (about 25 minutes; this is one of the app's largest changes). Expected: PASS.
- [ ] **Step 5:** Look at every unpushed commit for anything from the save, then push `fm27-native` and move `main` forward as CLAUDE.md says.
