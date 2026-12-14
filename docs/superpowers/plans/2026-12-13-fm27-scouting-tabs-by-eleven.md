# Scouting Tabs By Eleven Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Scouting's Candidates tab becomes four tabs (First XI, Second XI, Future Starter, Others), each listing pasted players under collapsible position groups with Collapse all and Expand all.

**Architecture:** The engine decides which lists a pasted player is on and the slot he is listed under on each, merges slots of the same two positions into one group, and writes every heading and sentence. Core turns a list's groups into rows and holds which groups are closed. The view lays them out in plain stacks.

**Tech Stack:** Swift 6, Swift Testing, SwiftUI and Observation; packages `LineupEngine` and `LineupApp`.

**Spec:** `docs/superpowers/specs/2026-12-13-fm27-scouting-tabs-by-eleven-design.md`

## Global Constraints

- The engine decides and writes every word about advice; Core holds plain labels; views hold layout only; every colour, typeface and measure comes from `Theme`.
- No lazy stack holds a screen's rows; the scroll check passes.
- Every rule has a test where it changes an outcome and one where it does not.
- Test output is clean: no build warnings.
- Nothing unused is left behind: `CandidatePart`, `CandidateOrder`, `CandidateGroup`, `Candidate.headline`, `headlineAnswer` and `part`, `NeedAnswer` and `CandidateSlot.answers`, `Scouting.headline`, `CandidatesReport.groups(orderedBy:)`, `AdvisorText.name(_: CandidatePart)`, `name(_: CandidateOrder)` and `groupHeading(slot:answer:)`, `ScoutingPresentation.shownInGroup`, `orderLabel` and `orderChoices`, `Navigation.scoutingOrder`, `scoutingRestOpen` and `scoutingMoreOpen` go when nothing reads them.
- No change to `Scouting.level`, `slotsToday`, the cautions, hiding, the wage lines or the Needs tab.
- Never stage `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText.swift` or `LineupEngine/Tests/LineupEngineTests/AdvisorTextTests.swift`: another session's uncommitted edits.
- Nothing in a test, a picture run or a sample-data run touches `~/Library/Application Support` or the real clipboard.

## Review Focus

- A pasted player who can play no slot of the tactic: he is on Others, in a last group of his own, and on no other list.
- A tactic whose slots share an in-possession position and differ out of possession (two groups of one name): each heading adds its out-of-possession position.
- A second-eleven place that is open with the candidate under `depthCoverShare` of the first choice: he is not on Second XI.
- A new paste while groups are closed, and a tactic change: what is closed is kept by group id and a group that no longer exists is ignored.
- A list with nobody while others have players: the engine's sentence shows, with the paste row and the hidden list still there.

---

### Task 1: The engine's four lists and position groups

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/ScoutingLists.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/ScoutingCandidates.swift`, `LineupEngine/Sources/LineupEngine/Advisors/WageRange.swift` (only if it reads a removed member), `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Scouting.swift`, `LineupEngine/Sources/lineup-cli/Report.swift`
- Test: create `LineupEngine/Tests/LineupEngineTests/ScoutingListsTests.swift`; modify `ScoutingCandidatesTests.swift`, `ScoutingTextTests.swift`, `EndToEndTests.swift` where they read removed members

**Interfaces:**
- Produces:

```swift
public enum CandidateList: String, CaseIterable, Sendable { case firstEleven, secondEleven, futureStarter, others }

public struct ListedCandidate: Equatable, Sendable, Identifiable {
    public var id: PlayerID { candidate.id }
    public let candidate: Candidate
    /// The slot he is listed under; nil when he can play no slot of the tactic.
    public let slot: CandidateSlot?
}

public struct CandidatePositionGroup: Equatable, Sendable, Identifiable {
    /// "\(ip.rawValue)-\(oop.rawValue)"; "none" for the players who can play no slot.
    public let id: String
    /// The group's slots in the tactic's order; empty for "none".
    public let slots: [SlotID]
    public let ipPosition: Position?
    public let oopPosition: Position?
    /// Another group of the tactic has the same in-possession position.
    public let namesOutOfPossession: Bool
    public let needsBetterPlayer: Bool
    public let needsMoreDepth: Bool
    public let candidates: [ListedCandidate]
}

extension CandidatesReport {
    /// The slot he is listed under on `list`; nil when he is not on it. `.some(nil)` only on `.others`, for a player
    /// who can play no slot.
    public func listing(of candidate: Candidate, on list: CandidateList) -> CandidateSlot??
    public func groups(for list: CandidateList) -> [CandidatePositionGroup]
    public func count(on list: CandidateList) -> Int
}

extension AdvisorText {
    public static func name(_ list: CandidateList) -> String        // "First XI", "Second XI", "Future Starter", "Others"
    public static func heading(_ group: CandidatePositionGroup) -> String
    public static func nobody(on list: CandidateList, pasted: Int) -> String
    public static func againstSecondChoice(_ slot: CandidateSlot) -> String
    public static func todayLines(_ slot: CandidateSlot, on list: CandidateList) -> [String]
    public static func laterLines(_ candidate: Candidate, at slot: CandidateSlot?) -> [String]
    public static let todayLabel: String   // "Today"
    public static let laterLabel: String   // "Later"
}
```

- `CandidatesReport` keeps `candidates`, `leftOut`, `hidden`, `basis`, and holds what the groups need (the tactic's slots in order with each slot's two positions, the better-player slots, the depth slots). `Candidate` keeps `player`, `slots`, `outlook`, `isAgeNamed`, `cautions`, `basis`; `outlook.best` is the later of the slot with the best level today, then the greatest margin (the present rule for the rest), so `standing` reads as before for a player listed there.

- [ ] **Step 1: Write the failing tests** in `ScoutingListsTests.swift`, on hand-built `CandidateSlot`s through a small helper that makes a `CandidatesReport` (add an internal initialiser if none fits):
  - `aPlayerWhoWouldStartIsOnFirstElevenOnly`: slots `wouldStart` at D_L and `wouldMakeSecond` at D_R → `listing(on: .firstEleven)` is D_L; nil on the other three.
  - `heIsListedWhereHeBeatsTheFirstChoiceByMost`: `wouldStart` at D_L margin 0.02 and D_R margin 0.08 → D_R; equal margins → the earlier slot; a slot with no first choice wins over any margin.
  - `aSecondElevenPlaceWithinTheCoverShareListsHim` and `aSecondElevenPlaceUnderTheCoverShareDoesNot`: rating 80 and 70 against a first choice of 100 with `depthCoverShare` 0.80 → on `.secondEleven` at 80 (boundary included), on `.others` at 70.
  - `secondElevenListsHimFurthestOverTheSecondChoice`: two `wouldMakeSecond` slots, second choices rated 60 and 70, his rating 75 at both → the slot with 60; a slot with `secondChoice == nil` wins.
  - `aYoungPlayerIsOnSecondElevenAndFutureStarter`: `wouldMakeSecond` at M_C with `later.level == .couldPassFirst` at AM_C → `.secondEleven` under M_C and `.futureStarter` under AM_C.
  - `futureStarterLeavesOutThoseWhoWouldStart`.
  - `othersTakesWhoeverIsOnNoOtherList` and `aPlayerWithNoSlotIsInTheLastGroupOfOthers` (group id "none", `slots` empty, last).
  - `everyCandidateIsOnAtLeastOneList`: over a mixed report, the union of the four lists' players equals `candidates`.
  - `slotsOfTheSamePositionsAreOneGroup`: a tactic with ST_L, ST_C, ST_R all striker in both phases → one group with three slots; `groupsFollowTheTacticsOrder`; `anEmptyGroupIsNotListed`.
  - `aGroupCarriesItsSlotsNeeds`: a better-player need at one of the group's slots → `needsBetterPlayer`; a depth need → `needsMoreDepth`; neither → both false.
  - `twoGroupsOfOneInPossessionPositionNameTheOther`: `namesOutOfPossession` true for both, false otherwise.
  - Order in a group: `firstElevenOrdersByMarginOverTheFirstChoice`, `secondElevenOrdersByMarginOverTheSecondChoice`, `futureStarterOrdersByReachMargin`, `othersOrdersByLevelThenMargin`, `thoseWithNoRivalComeFirstByRating`, `ratingThenKeyBreaksATie`.
  - Text, in `ScoutingTextTests.swift`: names of the four lists; headings "Left back", "Left back · needs a better player", "Goalkeeper · needs more depth", "Centre-back · needs a better player and more depth", "Striker (attacking midfield out of possession)", "No position in this tactic"; `nobody(on:pasted:)`: "None of the 7 pasted players would start today.", "None of the 7 pasted players would make your second eleven without starting.", "None of the 7 pasted players is a young player whose reach could pass a first choice.", "Every one of the 7 pasted players is on another tab.", and the singular "The pasted player would not start today." family for 1; `againstSecondChoice`: "Rates 4.2% above Tom Jones, your second choice there.", "Rates 1.0% under …", "Rates level with …", "Nobody is second choice there."; `todayLines(_:on: .secondEleven)` has that sentence second and the other lists do not have it.

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter 'ScoutingListsTests|ScoutingTextTests'`
Expected: does not build (`CandidateList` not found).

- [ ] **Step 3: Implement** `ScoutingLists.swift` and the `AdvisorText` functions; remove what the Global Constraints name; bring `Report.swift` to print each list's name, then each group's heading and its players as now (today lines for the listed slot, later lines, cautions, "Also at" for the other slots).

- [ ] **Step 4: Bring the existing tests to the new members** (`ScoutingCandidatesTests`, `ScoutingTextTests`, `EndToEndTests`): a test of `headline`, `part` or `groups(orderedBy:)` becomes a test of `listing(of:on:)` or `groups(for:)` with the same scenario, or is removed where `ScoutingListsTests` covers it.

- [ ] **Step 5: Run the engine suite**

Run: `cd LineupEngine && swift test`
Expected: every test passes, no warnings.

- [ ] **Step 6: Commit** the engine files and tests.

### Task 2: Core: the tabs, a list's sheet, and which groups are closed

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/AdviceState.swift` (`ScoutingView`), `Navigation.swift`, `ScoutingPresentation.swift`, `AppModel+Scouting.swift`, `SampleData.swift`
- Test: modify `ScoutingPresentationTests.swift`, `ScoutingTests.swift`, `ScoutingWageTests.swift`, `ScoutingHiddenTests.swift`; delete `ScoutingBestFiveTests.swift` (the five-row limit goes); create `ScoutingListsPresentationTests.swift`

**Interfaces:**
- Consumes: Task 1's `CandidateList`, `groups(for:)`, `count(on:)`, the `AdvisorText` functions.
- Produces:

```swift
public enum ScoutingView: CaseIterable, Hashable, Sendable {
    case needs, firstEleven, secondEleven, futureStarter, others
    public var list: CandidateList? { get }          // nil for needs
    public var title: String { get }                 // "Needs", or the engine's name of the list
}

public struct CandidateGroupRows: Identifiable, Equatable, Sendable {
    public let id: String
    public let heading: String
    public let countText: String        // "3"
    public let rows: [ScoutingCandidateRow]
}

public struct CandidatesSheet: Equatable, Sendable {
    public let list: CandidateList
    public let readLine: String
    public let leftOutLine: String?
    public let groups: [CandidateGroupRows]
    public let emptyLine: String?        // the engine's sentence when the list has nobody
    public let isBrief: Bool             // Others: a closed row shows its first line today and its cautions
    public let hidden: [ScoutingHiddenRow]
    public let evidenceNote: String?
    public let wageEvidenceNote: String?
    public var groupIDs: [String] { get }
    public var rowIDs: Set<PlayerID> { get }
}

extension ScoutingPresentation {
    public static let collapseAllButton = "Collapse all"
    public static let expandAllButton = "Expand all"
    public static func candidatesSheet(_ report: CandidatesReport, list: CandidateList, pasted: Int, money: MoneyStyle,
                                       wages: CandidateWageBasis? = nil) -> CandidatesSheet
    /// "First XI 3" while players are held; the plain title otherwise and for Needs.
    public static func tabTitle(_ view: ScoutingView, report: CandidatesReport?) -> String
    public static func groupHelp(_ isOpen: Bool) -> String   // "Hide them" / "Show them"
}

extension AppModel {
    public func candidatesSheet(_ report: CandidatesReport, list: CandidateList, for chosen: UUID? = nil) -> CandidatesSheet?
    public func scoutingTabTitle(_ view: ScoutingView, for chosen: UUID?) -> String
}

// Navigation
public var scoutingClosed: [CandidateList: Set<String>]
public func isScoutingGroupOpen(_ id: String, on list: CandidateList) -> Bool
public func toggleScoutingGroup(_ id: String, on list: CandidateList)
public func collapseScoutingGroups(_ ids: [String], on list: CandidateList)
public func expandScoutingGroups(on list: CandidateList)
public func canCollapseScoutingGroups(_ ids: [String], on list: CandidateList) -> Bool   // any of ids open
public func canExpandScoutingGroups(_ ids: [String], on list: CandidateList) -> Bool     // any of ids closed
```

- `ScoutingCandidateRow` is built for the slot he is listed under on the list: `todayLines` from `AdvisorText.todayLines(_:on:)`, `laterLines` from `laterLines(_:at:)`, `otherSlots` every other slot. `linesShown(inRest:isOpen:)` and `opens(inRest:)` keep their behaviour, with `inRest` read from the sheet's `isBrief`.

- [ ] **Step 1: Write the failing tests**
  - `ScoutingListsPresentationTests`: `theTabsAreNeedsAndTheFourLists` (titles "Needs", "First XI", "Second XI", "Future Starter", "Others"); `aTabCarriesItsCountWhilePlayersAreHeld` ("First XI 2"; plain with nothing pasted; "Needs" never); `aSheetListsItsGroupsWithHeadingsAndCounts` on the sample; `anOpenGroupShowsEveryone` (a group of more than five has them all in `rows`); `aListWithNobodySaysSo` (`emptyLine` is the engine's sentence and `groups` is empty); `othersIsBrief` (true for `.others` only); `aRowOnSecondElevenComparesHimWithTheSecondChoice`; `aPlayerOnTwoListsHasARowOnEach` with the slot of each.
  - Navigation, in `ScoutingTests`: `everyGroupIsOpenAtFirst`; `aGroupClosesAndOpens`; `collapseAllClosesTheListsGroupsOnly` (another list's stay open); `expandAllOpensThem`; `collapseAndExpandKnowWhenThereIsNothingToDo` (canCollapse false when all closed, canExpand false when all open); `whatIsClosedOutlivesAPaste` (ids kept; an id no longer listed is ignored by `canExpand`).
  - `everySamplePlayerIsOnATab`: over the sample's report, the four sheets' `rowIDs` together equal the judged candidates.

- [ ] **Step 2: Run them to see them fail**

Run: `tools/test_app.sh --filter 'ScoutingListsPresentationTests|ScoutingTests'`
Expected: does not build.

- [ ] **Step 3: Implement** the interfaces above; remove the order, the rest line, the more line and `shownInGroup`; the sample's scouting paste gains players so that each of the four lists has someone in two positions or more (`SampleData`), with nothing read from outside the repository.

- [ ] **Step 4: Bring the existing Scouting tests to the new sheet**, and delete `ScoutingBestFiveTests.swift`.

- [ ] **Step 5: Run the app's suite**

Run: `tools/test_app.sh`
Expected: every test passes, no warnings. (The views do not build yet if Core changed their inputs: do Task 3's Step 1 before this run if so, and say so in the ledger.)

- [ ] **Step 6: Commit.**

### Task 3: The views, the pictures and the scroll check

**Files:**
- Modify: `LineupApp/Sources/LineupAppUI/Advice/ScoutingScreen.swift`, `ScoutingCandidatesTab.swift`, `LineupApp/Sources/LineupAppUI/Theme.swift`, `LineupApp/Sources/LineupAppUI/RootView.swift` and `ScreenPictures.swift` where they pass `ScoutingStart`, `LineupApp/Sources/LineupApp/main.swift`

**Interfaces:**
- Consumes: Task 2's sheet, titles and Navigation functions.
- Produces: `ScoutingStart(view:allOpen:closed:hiddenOpen:)` where `closed` closes every group of the tab shown.

- [ ] **Step 1: The screen.** `ScoutingScreen` shows the five tabs with `model.scoutingTabTitle`; the four list tabs draw `ScoutingCandidatesTab(list:)`. The paste row has Paste players and Clear, then Collapse all and Expand all at its end (`.secondary`, disabled by the Navigation's `can…` functions; not shown with nothing pasted). Each group is a heading that is a button (the disclosure mark, the heading, the count) over its rows in a plain `VStack`; a closed group shows its heading only. An empty list shows the engine's sentence. The hidden list and the evidence lines stay at the foot.
- [ ] **Step 2: Build.** Run: `cd LineupApp && swift build 2>&1 | grep -E 'error|warning:'` Expected: no output.
- [ ] **Step 3: The pictures.** In `main.swift`: `scouting-first`, `scouting-second`, `scouting-future`, `scouting-others` (tall), `scouting-first-closed`, `scouting-first-open` (every row open), `scouting-first-small`, `scouting-empty` (nothing pasted), `scouting-none` (a list with nobody while others have players), `scouting-refused`, `scouting-hidden`, `scouting-hidden-open`, in place of the `scouting-candidates-…` pictures; the comment block at the top of `main.swift` follows. The scroll check's cases cover each list with every row open.
- [ ] **Step 4: Draw and look.** Run the pictures command from `CLAUDE.md`. Look at the four tabs light, `scouting-first-closed-light`, `scouting-first-small-light`, `scouting-none-light` and one dark.
- [ ] **Step 5: Scroll check.** Run the scroll-check command from `CLAUDE.md`. Expected: exit 0.
- [ ] **Step 6: Run** `tools/test_app.sh`. Expected: every test passes.
- [ ] **Step 7: Commit.**

### Task 4: Notes

**Files:**
- Modify: `docs/notes/engine.md` (Scouting), `docs/notes/app.md` (the Scouting passage and a pictures paragraph), `docs/notes/history.md`, `docs/notes/plans.md`, `docs/notes/commands.md` if `scout`'s output is described there, `CLAUDE.md` (test counts), `README.md` if it describes the Candidates tab.

- [ ] **Step 1:** Write how the four lists and the groups work, the calls that are the owner's to change (from the spec), what was looked at and what was not.
- [ ] **Step 2: Commit.**
