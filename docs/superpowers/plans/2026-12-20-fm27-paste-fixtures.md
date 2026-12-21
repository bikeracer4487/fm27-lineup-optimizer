# Paste a Season's Fixtures Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A button in FM27 copies the displayed season's fixtures as CSV, and the lineup app's Fixtures screen pastes them behind a review.

**Architecture:** The engine reads the CSV and names the competitions. Core compares the sheet with the saved fixtures in one pure function; the review is worked out from the sheet and the fixtures each time it is read, so it cannot go stale, and Apply does what it shows. The plugin is separate and joined only by the text.

**Tech Stack:** Swift 6, SwiftUI, Swift Testing; C# on .NET 6 with BepInEx 6 IL2CPP for the plugin.

**Spec:** `docs/superpowers/specs/2026-12-20-fm27-paste-fixtures-design.md`

## Global Constraints

- Heading line, exactly: `Date,Opposition,Venue,Competition`. Dates as `Sat 20 Aug 2033`; venues `Home`, `Away`, `Neutral`.
- Season: 1 June up to, not including, the next 1 June.
- A fixture with a confirmed lineup is never changed or removed. Nothing dated before today in the game (`settings.currentDate`) is added or removed.
- Sentences are the engine's; Core holds plain labels; views hold layout only and take every measure from `Theme`. No lazy stacks.
- No real player data or app state in the repository. Tests touch neither the real clipboard nor `~/Library/Application Support`.
- Work in a separate worktree on a branch from `fm27-native`: the main tree holds someone's uncommitted work on Fetch next opponents. Do not touch, stage or build over it.
- The plugin lives in `FM27-BepInEx/source/FixtureCopy/`, under the game's Steam folder, not in this repository. It is not under git, so its tasks have no commit step.

## Review Focus

- The same opponent twice in one competition and venue (friendlies, or home ties in both domestic cups): dates pair nearest first and no fixture is used twice. Task 2.
- A fixture saved by hand with no venue or competition: it matches and is filled in, not removed and added again. Task 2.
- A pasted match on the day of a confirmed match against someone else: reported, not added, since a club plays once a day. Task 2.
- Paste pressed with FMRTE rows on the clipboard: one plain sentence, nothing changed. Tasks 1 and 3.
- The copy button pressed while the list is scrolled part-way, or the screen left mid-copy: every row is still copied, or nothing is. Task 5.

---

### Task 1: The engine reads the sheet

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Import/CSVText.swift` (move `ClubLeagueSheet.parse` here unchanged as `enum CSVText { static func records(_ text: String) -> [[String]] }`, and call it from there)
- Create: `LineupEngine/Sources/LineupEngine/Import/FixtureSheet.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Import/ClubLeagueSheet.swift`, `Reporting/ErrorDescriptions.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/FixtureSheetTests.swift`

**Interfaces — Produces:**

```swift
public struct FixtureSheet: Equatable, Sendable {
    public struct Row: Equatable, Sendable {
        public let date: Day, opponent: String, venue: Venue?, competitionName: String   // venue nil: neutral
    }
    public let rows: [Row]            // date order
    public let seasonStart: Day       // 1 June
    public let seasonEnd: Day         // the next 1 June, not in the season
    public static func read(_ text: String) throws -> FixtureSheet
    public static func competition(named name: String, league: String?) -> Competition?
}
public enum FixtureSheetError: Error, Equatable, Sendable {
    case empty, wrongHeading
    case badDate(row: Int, text: String), badVenue(row: Int, text: String), blank(row: Int, column: String)
    case twoSeasons, twoMatches(on: Day)
}
```

Rows count the heading as row 1. Month names are read from a fixed English list, not the Mac's locale.

- [ ] **Step 1: Write the failing tests**
  - `readsTheGamesRows`: heading plus `Sat 20 Aug 2033,Southampton,Away,Premier League` and `Sun 8 Aug 2033,Spurs,Neutral,English Community Shield` gives two rows in date order, venues nil then `.away`, `seasonStart` 2033-06-01, `seasonEnd` 2034-06-01.
  - `aSeasonRunsFromJuneToMay`: 1 Jun 2033 and 31 May 2034 read as one season; 31 May 2033 with 1 Jun 2033 throws `.twoSeasons`.
  - `aQuotedNameWithACommaReads`; `windowsLineEndingsRead`; `aBlankLastLineIsSkipped`.
  - `refusals`: `""` and heading alone `.empty`; FMRTE-like tabbed text `.wrongHeading`; `Sat 31 Feb 2033` `.badDate(row: 2, …)`; venue `X` `.badVenue`; empty opposition `.blank(row: 2, column: "Opposition")`; two rows on one day `.twoMatches`.
  - `namesCompetitions`, with league `"Premier League"`: Premier League `.league`; UEFA Champions League League Phase and UEFA Champions League Final `.championsLeague`; UEFA Europa League League Phase `.europaLeague`; UEFA Conference League League Phase `.conferenceLeague`; Carabao Cup Quarter Final, English FA Cup Third Round, English FA Cup Final and English Community Shield `.cup`; Friendly `.friendly`; UEFA Super Cup nil. With league nil or `"Sky Bet Championship"`, Premier League is nil.
  - `everyRefusalHasASentence`: each case's sentence names its row or day where it has one and ends "Nothing was changed."
- [ ] **Step 2:** `cd LineupEngine && swift test --filter FixtureSheetTests`. Expected: does not compile, `FixtureSheet` unknown.
- [ ] **Step 3: Implement** the two files and the `ErrorDescriptions` case. The wrong heading's sentence: "The clipboard does not hold a fixture list from the game: press Copy as CSV on FM's Fixture Schedule first. Nothing was changed."
- [ ] **Step 4:** Run the filter again, then `swift test --filter ClubLeagueSheetTests`. Expected: both pass with no warnings.
- [ ] **Step 5: Commit** "Read a season's fixtures from the game's CSV".

### Task 2: Compare the sheet with the saved fixtures

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/FixtureChanges.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/FixtureChangesTests.swift`

**Interfaces — Consumes:** Task 1's `FixtureSheet`. **Produces:**

```swift
public struct FixtureChanges: Equatable, Sendable {
    public struct Update: Equatable, Sendable { public let before: StoredFixture, after: StoredFixture }
    public struct Addition: Equatable, Sendable { public let row: FixtureSheet.Row, competition: Competition? }
    public let added: [Addition], updated: [Update], removed: [StoredFixture]
    public let confirmedDiffers: [StoredFixture]      // confirmed, today or later, and the paste says otherwise
    public let unknownCompetitions: [String]          // once each, in the order met, from rows from today on
    public var isEmpty: Bool { get }                  // nothing added, updated or removed
    public static func between(_ sheet: FixtureSheet, and fixtures: [StoredFixture], confirmed: Set<FixtureID>,
                               today: Day, league: String?) -> FixtureChanges
}
```

The algorithm, which the tests alone do not fix:

1. Pool: saved fixtures in the sheet's season. Names compare by `PlayerID.normalise`.
2. "Agrees" means the same opponent, competition and venue, where a nil on either side agrees with anything. Pair in three passes, each row and fixture used once:
   a. every row with a fixture on the same date that agrees;
   b. each remaining row from today on with a fixture that agrees on another date, leaving out confirmed ones before today, in order of fewest nils, then fewest days apart, then date, then id;
   c. every remaining row with a fixture on the same date with the same opponent.
3. A row and a fixture left over are unpaired.
4. A pair whose row is before today changes nothing. A confirmed fixture in a pair that differs goes to `confirmedDiffers`. Otherwise `after` takes the row's date, venue and competition (an unknown competition keeps the saved one) and keeps everything else; it is an update when it differs from `before`.
5. An unpaired row from today on is added, unless a confirmed fixture is on that day: then that fixture goes to `confirmedDiffers`.
6. An unpaired fixture from today on is removed, or goes to `confirmedDiffers` when confirmed.

- [ ] **Step 1: Write the failing tests.** Today is 2033-08-20 unless said; each asserts the whole `FixtureChanges`.
  - `aNewMatchIsAdded`; `aMatchingListChangesNothing` (`isEmpty`).
  - `aRescheduledMatchKeepsTheOwnersChoices`: Man Utd away, League, 3 Sep to 4 Sep; id, importance, tactic, strength, reading, `bansApply`, overrides and rejected are unchanged.
  - `aCancelledFriendlyIsRemoved`; `aMissingLeagueMatchIsRemovedToo`.
  - `aConfirmedMatchIsNeverChanged`: a confirmed match tomorrow, missing from or moved in the paste, is only in `confirmedDiffers`.
  - `matchesBeforeTodayAreLeftAlone`: a past row is not added; a past unconfirmed fixture missing from the paste stays.
  - `aPostponedMatchMovesFromThePast`: unconfirmed 10 Aug, pasted 1 Oct, is updated.
  - `otherSeasonsAreNotTouched`: fixtures on 31 May 2033 and 1 Jun 2034 stay.
  - `twoFriendliesWithOneSidePairByNearestDate`.
  - `aFixtureWithNoVenueOrCompetitionIsFilledIn`.
  - `aMatchOnAConfirmedMatchsDayIsNotAdded`.
  - `anUnknownCompetitionIsNamedAndTheSavedOneKept`; `aNeutralMatchHasNoVenue`.
  - `homeAndAwayAgainstOneSideAreTwoMatches`: with their dates swapped in the paste, each moves and neither changes venue.
  - `aChangedVenueOnOneDayIsAChange`: the same date and opponent, home to away, is one update.
- [ ] **Step 2:** `tools/test_app.sh --filter FixtureChangesTests`. Expected: does not compile.
- [ ] **Step 3: Implement** `between` as above.
- [ ] **Step 4:** Run the filter. Expected: pass.
- [ ] **Step 5: Commit** "Compare a pasted season with the saved fixtures".

### Task 3: Paste, review and apply in the model

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/AppModel+FixturePaste.swift`, `LineupApp/Sources/LineupAppCore/FixturePastePresentation.swift`, `LineupEngine/Sources/LineupEngine/Reporting/FixturePasteText.swift`
- Modify: `LineupApp/Sources/LineupAppCore/AppModel.swift` (the two stored properties)
- Test: `LineupApp/Tests/LineupAppCoreTests/FixturePasteTests.swift`, `LineupEngine/Tests/LineupEngineTests/FixturePasteTextTests.swift`

**Interfaces — Consumes:** Tasks 1 and 2, `environment.clipboard`, `suggestions`, `adviceCache`, `save(.fixtures)`, `replan()`. **Produces:**

```swift
extension AppModel {
    // stored in AppModel, in memory only: pastedFixtures: FixtureSheet?, fixturePasteProblem: String?
    public func pasteFixtures()                       // reads the clipboard; sets one of the two
    public var fixtureReview: FixtureReview? { get }  // worked out from pastedFixtures and the state now
    public func applyPastedFixtures()
    public func cancelPastedFixtures()                // clears both
}
public struct FixtureReview: Equatable, Sendable {
    public struct Group: Equatable, Identifiable, Sendable { public let id: String, title: String, lines: [String] }
    public let heading: String      // "Season 2033/34, from the game"
    public let groups: [Group]      // "2 added", "1 moved", "1 changed", "1 removed"; empty ones left out
    public let notes: [String]      // confirmed matches that differ; unknown competitions; nothing to change
    public let canApply: Bool
}
```

An update whose date differs is "moved"; one with the same date is "changed". The league's name is `settings.fmrteLeagueTab`. `FixturePasteText` holds every sentence; `DayText` stays in Core, so dates are passed in as text. Lines read: "Tue 6 Sep: Benfica (away), Champions League"; "Man Utd (away), League: Sat 3 Sep to Sun 4 Sep"; "Sat 24 Sep: Liverpool (home), Friendly". A nil venue reads "(neutral)" on an added match.

- [ ] **Step 1: Write the failing tests**
  - `aPasteChangesNothingUntilApplied`: `fixtures` and the saved file are unchanged after `pasteFixtures()`; the review lists each group in the words above.
  - `applyMakesEveryChangeInOneReplan`: fixtures as the review said, in date order, saved, both properties cleared, the replan count up by one.
  - `aNewMatchTakesTheSuggestedImportance`: equals the model's `suggestions[id]?.importance` after Apply; `aNewMatchIsMediumWithNoSquad`.
  - `cancelLeavesEverything`; `anEmptyClipboardIsRefused`; `fmrteRowsAreRefused` (the wrong-heading sentence); a refusal clears an earlier review.
  - `theReviewFollowsTheFixtures`: a lineup confirmed after the paste moves that match from removed to the notes.
  - `aListThatChangesNothingCannotBeApplied`: `canApply` false, note "The app's fixtures already match the game's."
  - `nothingHappensDuringARefresh`: paste and Apply both return while `isRefreshing`.
- [ ] **Step 2:** `tools/test_app.sh --filter FixturePasteTests`. Expected: does not compile.
- [ ] **Step 3: Implement.** In `applyPastedFixtures`, set `fixtures` once, clear `adviceCache?.suggestions`, read `suggestions` for the new ids' importance (`.medium` where there is none), then sort, `save(.fixtures)` and `replan()` once.
- [ ] **Step 4:** Run the filter, and in `LineupEngine` `swift test --filter FixturePasteTextTests`. Expected: pass.
- [ ] **Step 5: Commit** "Paste a season's fixtures behind a review".

### Task 4: The Fixtures screen, its pictures and the notes

**Files:**
- Create: `LineupApp/Sources/LineupAppUI/Fixtures/FixtureReviewCard.swift`
- Modify: `Fixtures/FixturesScreen.swift`, `LineupApp/Sources/LineupApp/main.swift` (pictures), `docs/notes/app.md`, `engine.md`, `history.md`, `plans.md`, the test counts in `CLAUDE.md`
- Test: the model's tests above cover the logic

**Interfaces — Consumes:** Task 3's `pasteFixtures`, `fixtureReview`, `fixturePasteProblem`, `applyPastedFixtures`, `cancelPastedFixtures`.

- [ ] **Step 1:** Add "Paste fixtures" beside "Add fixture" as a secondary button, and on the empty screen. Both buttons hide while the editor is open or a review shows. A refusal shows under the buttons in the style League's paste refusal uses.
- [ ] **Step 2:** Draw `FixtureReviewCard` above the table: heading, groups, notes, Apply (primary, disabled unless `canApply`) and Cancel. Opening a row's editor hides the card until the editor closes. The card scrolls inside a height from `Theme` so a first paste of a whole season leaves Apply and the table in sight.
- [ ] **Step 3:** Add pictures `fixtures-paste`, `fixtures-paste-small` (smallest window, about 40 added) and `fixtures-paste-refused`, from made-up opponents. Run the pictures command in `CLAUDE.md` and look at each, light and dark.
- [ ] **Step 4:** Run the scroll check. Expected: exit 0.
- [ ] **Step 5:** `cd LineupEngine && swift test`, then `tools/test_app.sh`. Expected: all pass with no warnings. Write the notes and counts.
- [ ] **Step 6:** Offer the owner the install (`tools/build_app.sh`). This change adds one card to one screen, so there is no unoptimized run. Commit "Paste fixtures: the review on the Fixtures screen, pictures and notes" after the offer, then push and move `main` as `CLAUDE.md` says, checking every unpushed commit first.

### Task 5: The plugin, Fixture Copy

**Files:** in `FM27-BepInEx/source/FixtureCopy/`, laid out as `source/LoanOffers/`: `build.sh`, `README.md`, `src/FixtureCopy.csproj`, `src/Plugin.cs`, `src/Finder.cs` (the paced walk over open screens), `src/Copier.cs` (button and reading), `src/Sheet.cs` (pure), `tests/`.

**Interfaces — Produces:** the CSV in Global Constraints, and in `Sheet.cs`:

```csharp
internal sealed record Match(string Date, string Opposition, string Venue, string Competition);
internal static class Sheet {
    internal static Match? Read(IReadOnlyList<string> texts);  // one drawn row's texts, left to right; null for a month heading
    internal static string? Csv(IReadOnlyDictionary<int, IReadOnlyList<string>> rows, int count, out string? problem);
}
```

**Order of the two ways of reading:** scrolling first, the data second, the reverse of the spec. The drawn rows give the words as displayed with nothing left to discover, while the data's field numbers can only be learnt in the game. The copy also logs one row's data item, so the data can replace the scrolling later without another round of guessing.

- [ ] **Step 1: Write the failing tests** in `tests/Tests.cs`: a row's texts `["Sat 20 Aug 2033","15:00","Southampton","(7359)","A","Premier League"]` gives Southampton, Away, Premier League; the opposition and number in one text `"Southampton (7359)"` gives the same; a result `"4 - 2"` is ignored; `N` gives Neutral; `["August 2033"]` is null; a name with a comma is quoted; rows 0 to 4 of a count of 6 give no text and a problem naming row 5; a row with a date but no venue gives a problem.
- [ ] **Step 2:** `tests/run.sh`. Expected: does not compile.
- [ ] **Step 3: Implement `Sheet.cs`.** Run again. Expected: pass on the game's runtime.
- [ ] **Step 4: Implement the button and the reading.** Find the drawn `StreamedTable` whose rows read as matches; put "Copy as CSV" beside FM's Arrange Friendly in the same way `LoanOffers/src/Filler.cs` mounts its button. On press: remember `ListElement.ScrollOffset`; for each index not yet read, `ListElement.ScrollTo(index)`, wait for the view to settle, and read every entry of `ListElement.ActiveElements` by its index; stop at `ListItemCount` rows or after 10 seconds; put the offset back. Copy through `GUIUtility.systemCopyBuffer` only when `Csv` gives text. The caption then reads "Copied 48 matches" or "Not copied" for 4 seconds; the log gives the reason. If the table or its row count changes, or the screen closes, it stops without copying.
- [ ] **Step 5:** `build.sh --install`. A running game keeps what it loaded; ask the owner to restart FM when it suits them. Do not close the game.
- [ ] **Step 6: Check in the game with the owner:** season 2033/34 copied from the top and again scrolled part-way gives the same text; 2032/33 gives the Community Shield as Neutral; with the Filter on, note whether the plugin can see it. If it can, refuse to copy while it is on; if not, say so in the README. Then paste into the app and read the review together.
- [ ] **Step 7:** Record in the README and in Claude Code's memory what was and was not seen working.

## Self-review

- Each spec section has a task: text (1, 5), plugin (5), season, matching, protected, moved, added and removed (2), competitions and refusals (1), review and Apply (3), screen and checking (4).
- One change from the spec, the order of the two ways of reading, is given in Task 5 with its reason.
- Tasks 1 to 4 run in order. Task 5 depends only on the text's format and can be done at any point.
