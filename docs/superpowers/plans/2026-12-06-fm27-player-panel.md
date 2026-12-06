# A player's advice in a panel on the Players tab: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Clicking a player on the Players tab opens a read-only panel beside the table with everything the app advises about him, and a new engine line saying what the record of his ability shows.

**Architecture:** The engine gains `Growth.abilityRecord` (on the same baseline as `Growth.trend`) and its sentence. Core gains `PlayerPanel`, built in `AppModel.playerPanel(for:)` from the very rows each screen already builds (Removal, Loans, Offers, Contracts, Training, Mentoring, Elevens, Depth, Rest), filtered to one player, so the panel cannot drift from its screens. The view stands the panel beside the whole Squad screen and narrows the table to five columns while it is open.

**Tech Stack:** Swift 6, macOS 26, SwiftUI and Observation, Swift Testing; no third-party code.

**Spec:** `docs/superpowers/specs/2026-12-06-fm27-player-panel-design.md` (approved 6 December 2026). Read it before any task.

## Global Constraints

- `CLAUDE.md`'s rules hold throughout; the ones that bite here:
- The engine decides; the app shows. Every sentence about advice is the engine's (`AdvisorText`), shown as written; Core holds only plain labels and headings; a view holds no `if` about data.
- No lazy stack (`LazyVStack`, `LazyHStack`, `List`) for rows; a plain stack in a scroll view; the scroll check passes.
- Every colour, typeface and measure from `Theme`; no literal in a view.
- Nothing the owner reads is an id or a code: slots in sentences are words ("left back").
- Every rule gets a test where it changes an outcome and one where it does not. Test output clean: no build warnings.
- Engine tests: `cd LineupEngine && swift test` (about three minutes). App tests while working: `tools/test_app.sh` from the repository root, or `tools/test_app.sh --filter <Suite>`.
- Branch `fm27-native`. Commit after each task, saying why. Do not push until Task 7 says so.
- Days in sentences: `AdvisorText.fullDay` ("4 Jun 2029").
- The six months and two points are `growthRules.stallDays` (183) and `growthRules.stallWithinPoints` (2); no new parameter.

## Review Focus

1. **A player who leaves the squad book while selected** (sold, released, a re-import without him): the panel closes, nothing crashes. Test in Task 4.
2. **A player on loan at the club** (no `RemovalRow`, a `LoanBlock` instead): the Selling section shows his loan review, not nothing. Test in Task 3.
3. **A player in two squads' readings or with readings before abilities were kept** (`currentAbility` nil): those readings are ignored, the record is still judged. Test in Task 1.
4. **Advice not ready** (no tactic saved): head and development still show; each advice section shows its source's sentence. Test in Task 3.
5. **Selected player hidden by the squad filter or search**: the panel stays open on him. Test in Task 4.

---

### Task 1: The engine's ability record

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Growth.swift`
- Create: `LineupEngine/Tests/LineupEngineTests/AbilityRecordTests.swift`

**Interfaces:**
- Produces:

```swift
/// What his kept readings show of his ability, on the same baseline as `Growth.trend`.
public enum AbilityRecord: Equatable, Sendable {
    case unknown
    case atPotential(ability: Int)
    /// Above the baseline's ability: the points, the baseline's day, the last day it rose.
    case rising(points: Int, since: Day, lastRise: Day)
    /// Not rising, and the baseline is under `stallDays` before his latest reading.
    case tooShort(days: Int)
    /// Not rising, more than `stallWithinPoints` below his best since the baseline.
    case falling(best: Int, bestDay: Day, below: Int)
    /// Not rising over at least `stallDays`, within `stallWithinPoints` of his best.
    case flat(ability: Int, since: Day)
}
extension Growth {
    public static func abilityRecord(of player: Player, readings: [FitnessReading], asOf: Day,
                                     parameters: EngineParameters) -> AbilityRecord
}
```

The rule, in this order (spec 5.2). `known` and `baseline` exactly as in `Growth.trend` (factor the shared lines into a private helper both call, so they cannot drift). The sequence of abilities is `known`'s in day order with the player's own ability standing at the latest reading's day.
1. No `known` → `.unknown`.
2. `player.currentAbility >= player.potentialAbility` (and potential > 0) → `.atPotential`.
3. Ability > baseline's → `.rising(points:since: baseline.day, lastRise:)`, `lastRise` the day of the latest element of the sequence above the element before it.
4. `baseline.day.days(to: latest.day) < stallDays` → `.tooShort(days: earliest.day.days(to: latest.day))`.
5. `best` = highest of the sequence from the baseline on; if `best - ability > stallWithinPoints` → `.falling(best:, bestDay: first day best was reached, below: best - ability)`.
6. Else `.flat(ability:, since: baseline.day)`.

- [ ] **Step 1: Write the failing tests** in `AbilityRecordTests.swift`, with `GrowthTests`' helpers (`player`, `reading`, `today` = 1 Dec 2026, `EngineParameters.fm27`), age 30, potential 140 unless named:
  - `risingByOne`: readings 1 May 2026 at 120, today at 120; player 121 → `.rising(points: 1, since: may, lastRise: today)`.
  - `levelWithTheBaselineIsNotRising`: same readings, player 120 → `.flat(ability: 120, since: may)`.
  - `lastRiseIsTheLatestStepUp`: 1 May 118, 1 Aug 121, 1 Oct 120, today 121; player 121 → `.rising(points: 3, since: may, lastRise: today)`; with player 120 and today's reading 120 → `.rising(points: 2, since: may, lastRise: day(2026, 8, 1))`.
  - `oneHundredEightyTwoDaysIsTooShort` / `oneHundredEightyThreeIsJudged`: one earlier reading 182 (and 183) days before today, both 120, player 120 → `.tooShort(days: 182)` and `.flat(ability: 120, since: today.adding(days: -183))`.
  - `twoBelowHisBestIsFlat` / `threeBelowIsFalling`: 1 May 125, 1 Jul 127, today; player 125 → `.flat`; player 124 → `.falling(best: 127, bestDay: day(2026, 7, 1), below: 3)`.
  - `anAbilityThatNeverMovedIsNeverRising`: 120 throughout, records of 90 and 200 days → `.tooShort` and `.flat`.
  - `atHisPotential`: player 140 of 140, any readings → `.atPotential(ability: 140)`, rising readings included.
  - `noReadings` and `readingsWithoutAbilitiesAreIgnored` (`currentAbility: nil`) → `.unknown`; a nil reading among good ones changes nothing.
  - `readingsAfterAsOfAreIgnored`: a reading dated after `today` at 130 does not make him rising.
  - `risingExactlyWhenTheTrendIsGrowing`: for ten small histories (mixed rises, dips, lengths, ages 19 to 33, none at his potential, which `.atPotential` takes first), `abilityRecord` is `.rising` exactly when `Growth.trend` is `.growing`, with the same points and `since`.
- [ ] **Step 2:** `cd LineupEngine && swift test --filter AbilityRecordTests` → fails to compile (`abilityRecord` not defined).
- [ ] **Step 3:** Implement `AbilityRecord` and `Growth.abilityRecord` in `Growth.swift` as above, with doc comments in the file's style and the evidence (FMRTE's readings are fact; the six months and two points this tool's estimate).
- [ ] **Step 4:** `swift test --filter "AbilityRecordTests|GrowthTests"` → all pass.
- [ ] **Step 5:** Commit: "Read what a player's kept abilities show, at any age".

### Task 2: The record's sentence

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Development.swift`
- Create: `LineupEngine/Tests/LineupEngineTests/AbilityRecordTextTests.swift`

**Interfaces:**
- Consumes: `AbilityRecord` (Task 1); `AdvisorText.stallLine(_ stall: GrowthStall) -> String` (exists).
- Produces: `AdvisorText.abilityRecordLine(_ record: AbilityRecord) -> String`; `AdvisorText.abilityRecordNote(_ record: AbilityRecord) -> String?` ("(this tool's estimate)" for `.flat`, `.falling` and `.tooShort`, nil otherwise; use the existing evidence-note helper the other notes use).

- [ ] **Step 1: Write the failing tests**, one per case, exact strings:
  - `.rising(points: 3, since: 12 Sep 2029, lastRise: 4 Feb 2030)` → "His ability has risen 3 since 12 Sep 2029, last on 4 Feb 2030."; `points: 1` → "risen 1".
  - `.flat(ability: 121, since: 4 Jun 2029)` → "No rise in his ability since 4 Jun 2029: 121 then and now."
  - `.falling(best: 125, bestDay: 4 Jun 2029, below: 4)` → "His ability is 4 below his best, 125 on 4 Jun 2029."
  - `.atPotential(ability: 121)` → "He is at his potential ability, 121: there is no room to rise."
  - `.tooShort(days: 95)` → "His readings cover only 3 months, too short to say whether he is still improving."; `days: 20` → "His readings cover less than a month, too short to say whether he is still improving."
  - `.unknown` → "No readings of his ability are kept yet."
  - The note: present for flat, falling, too short; nil for the rest.
- [ ] **Step 2:** `swift test --filter AbilityRecordTextTests` → fails to compile.
- [ ] **Step 3:** Implement with an exhaustive `switch`, no `default`. Months are `days / 30`, whole.
- [ ] **Step 4:** Run the suite, then the whole engine `swift test` → 2,283 + the new tests pass, no warnings.
- [ ] **Step 5:** Commit: "Say what the record of a player's ability shows".

### Task 3: The panel's content in Core

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/PlayerPanelPresentation.swift`
- Modify: `LineupApp/Sources/LineupAppCore/HolidayPresentation.swift` (the player kept with each line)
- Modify: `LineupApp/Sources/LineupAppCore/LoansPresentation.swift` (`LoansSection.heading`, its name without the count)
- Create: `LineupApp/Tests/LineupAppCoreTests/PlayerPanelTests.swift`

**Interfaces:**
- Consumes: `Growth.abilityRecord`, `AdvisorText.abilityRecordLine`, `abilityRecordNote`, `stallLine`; `AppModel`'s `squadRows(in:matching:)`, `removalSheet(_:)`, `loansSheet(_:)`, `offersSheet(clubs:)`, `contractsSheet`, `retrainingOptions`, `trainingParts`, `individualTraining`, `mentoringSheet(for:)`, `elevens(for:)`, `elevenSheet(_:report:depth:)`, `depthDetail(for:in:)`, `restRows(_:)`, `adviceState`, `growthContext`, `fitness.readings`, `planStartDay`, `settings.currentDate`, `planParameters`; `AdvicePresentation.notReady(_:)`.
- Produces:

```swift
public enum PanelSectionKind: CaseIterable, Sendable { case development, selling, contract, training, mentoring, matchDay }
// title: "Development", "Selling and loans", "Contract", "Training", "Mentoring", "Match day"

public struct PanelLink: Equatable, Sendable {
    public let tab: AreaTab
    public let title: String            // the tab's title: "Player Removal"
    public let squad: Squad?            // Mentoring: his squad
    public let eleven: ElevensView?     // .second when he is in the Second XI and not the First
    public let slot: SlotID?            // Depth: his first slot in the tactic's order
    public let opensRemovalRow: Bool    // Player Removal: his row open, filter .all
}

public struct PanelBlock: Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String?           // "Loan him out", "First XI", "Individual training"
    public let stamp: StatusStamp?
    public let lines: [String]          // the rows' sentences, as written, in the screen's order
    public let note: String?            // the evidence note in brackets
    public let link: PanelLink?
}

public struct PanelSection: Equatable, Identifiable, Sendable {
    public var id: PanelSectionKind { kind }
    public let kind: PanelSectionKind
    public let heading: String          // the kind's title; Match day: "Match day · <primary tactic's name>"
    public let blocks: [PanelBlock]
}

public struct PanelHead: Equatable, Sendable {
    public let name: String
    public let detailLine: String       // "24 · First team · D C, DM"
    public let abilityText: String, potentialText: String
    public let conditionMeter: Meter, conditionText: String
    public let sharpnessMeter: Meter, sharpnessText: String
    public let jadednessText: String
    public let stamps: [StatusStamp]
    public let factsLine: String?       // PlayerFacts.line, when Player Removal has him
}

public struct PlayerPanel: Equatable, Sendable {
    public let player: PlayerID
    public let head: PanelHead
    /// Development first, always; then the others in `PanelSectionKind` order, each left out when its source is ready
    /// and has nothing for him.
    public let sections: [PanelSection]
}

extension AppModel {
    /// Nil when he is in no squad held.
    public func playerPanel(for player: PlayerID) -> PlayerPanel?
}
```

What each section takes (spec section 6; each line is a block's source, its fields copied into `lines` in the order the screen draws them):
- **Development:** block "Ability record": the stall line when `growthContext.trends[id]` is `.stalled`, else `abilityRecordLine` of `Growth.abilityRecord(of:readings: fitness.readings[id] ?? [], asOf: planStartDay ?? settings.currentDate, parameters: planParameters)`, with its note. Block from his `YoungRow` when Player Removal has one (title `actionText`, its stamp, `factsLine` left out since the head has it, `lines`), link `.removal`.
- **Selling and loans:** his `RemovalRow` (stamp, `actionText`, `scoreText`, `whyText`, each reason's text, `costsText`, `markText`, `replaceFirstText`, `noteText`), link `.removal` opening his row; or, for a player on loan here, his `LoanBlock`. His `LoansRow` under the section's `heading` (lines only), or for a player in Not considered, the group row's title; link `.loans`. When he is marked: his `OfferPlayerBlock`'s `general?.lines` and each deal card's `heading`; link `.offers`.
- **Contract:** his `ContractRow` from `rows`, `notRecommended` (title `ContractsPresentation.notRecommendedHeading`) or `dismissed` (title `notRenewingHeading`): `standingLine`, `timingLine`, `worthLine`, `resultsLine`, `tierRollLines`, `reasonLines`, `replaceFirstText`, `wantedLine`, `cautionVerdictLine`, `verdictLines`; link `.contracts`.
- **Training:** his `RetrainingRow` under way, or `RecommendationCard` (`headline`, `coversText`, `familiarityText` after `TrainingPresentation.familiarityLabel`, reasons, cautions); his `RetrainingTableRow`: one line a non-nil cell, "<column title>: <ratingText> (<nowText>)"; link `.retraining`. His `IndividualTrainingRow` (focus, `ipRole`, `oopRole`, `worthMost`, `judgedAt`, `changed`) or hidden row's `settingsText`; link `.individual`.
- **Mentoring:** from `mentoringSheet(for: his squad)`: `notReady` or `failures` as lines; else the hierarchy line naming him, his recorded group's card (`titleText`, `sinceText`, `noticeTexts`, each arrow "title strength: detail", `warnings`) and any suggested group with him (`titleText`, arrows, `cautions`). Link `.mentoring` with his squad.
- **Match day:** from `elevens(for: nil)`: his `ElevenRow` in the First XI and Second XI (title the eleven's name; `placeLine`, "CA <abilityText> · <ratingText>", familiarity, stamps' text), link `.elevens` with that eleven; for each slot of the tactic where `depthDetail` lists him among `options` or `onLoan`, "<title>: <rank> of <count>, <ratingText>" with `belowShare`, `unavailable`, `alsoNeeded`, link `.depth` with his first slot; his `RestRow` (stamp, `jadednessText`, `clearText`, reasons, `planText`, `trendLines`, `trendNoteText`), link `.rest`; his holiday line.

**States.** When a section's source is `notReady(state)`, its one block's lines are `AdvicePresentation.notReady(state)`'s message and problems; when `failed(lines)`, those lines. The ability record and head show in every state.

**Holiday by player.** Add `public var holidayLines: [PlayerID: String]` beside `holidayNote`, built from the same `holidayAdvice`, and make `holidayNote` read it so the two cannot differ.

- [ ] **Step 1: Write the failing tests** in `PlayerPanelTests` (`@MainActor @Suite`), on `SampleData` models (`model(repositoryRoot:)` and the contracts sample with growth readings, `modelWithYoungPlayers`, `modelWithLoanee`, `modelWithJadedPlayers`/`modelWithAHoliday`, `modelWithMentoringGroup`, `modelWithRetrainingUnderWay`), each test picking players by name:
  - `everySectionMatchesItsScreen`: for every player of the sample, each block's lines equal the fields of that screen's row for him, as listed above (build the expected lines from `removalSheet`, `loansSheet`, `contractsSheet`, `trainingParts`, `individualTraining`, `mentoringSheet`, `elevenSheet`, `depthDetail`, `restRows` directly).
  - `developmentAlwaysComesFirst` and `sectionsKeepTheirOrder`.
  - `aYoungPlayerShowsHisReach`: a 19-year-old's Development has his `YoungRow`'s lines; a 29-year-old's has only the record line.
  - `aStalledPlayerShowsTheStallLine`: the contracts sample's stalled player → `stallLine`; the growing one → "His ability has risen 4 since …".
  - `aLoaneeShowsHisLoanReview` (Review Focus 2).
  - `withNoTacticTheAdviceSectionsSayWhy` (Review Focus 4): head and Development as usual; Selling's lines are `AdvicePresentation.notReady(.needsTactic([]))`'s message.
  - `aSectionWithNothingForHimIsLeftOut`: a player in neither eleven, not listed by Rest → no Match day section when Depth does not list him either.
  - `matchDayUsesThePrimaryTactic`: with `navigation`-independent input, a second saved tactic changes nothing; the heading names the primary.
  - `theHolidayLineIsHis`: `holidayLines[id]` equals the note's line for him; `holidayNote.lines` unchanged in order.
  - `nilForAPlayerNotHeld`.
- [ ] **Step 2:** `tools/test_app.sh --filter PlayerPanelTests` → fails to compile.
- [ ] **Step 3:** Implement. Build each section in a small private function per kind; read each state once per `playerPanel(for:)` call.
- [ ] **Step 4:** `tools/test_app.sh --filter "PlayerPanelTests|HolidayNoteTests|LoansPresentationTests"` → pass; then `tools/test_app.sh` → all pass.
- [ ] **Step 5:** Commit: "Gather one player's advice from every screen's rows".

### Task 4: Selection and links in Navigation

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/Navigation.swift`
- Modify: `LineupApp/Sources/LineupAppCore/RemovalPresentation.swift` (`RemovalDisclosure.open(_:)`)
- Create: `LineupApp/Tests/LineupAppCoreTests/PlayerPanelNavigationTests.swift`

**Interfaces:**
- Consumes: `PanelLink` (Task 3).
- Produces:

```swift
// Navigation
public var squadSelection: PlayerID?          // nil at launch; not saved
public func select(_ player: PlayerID)        // the selected player again: closes (nil)
public func closePanel()
public func follow(_ link: PanelLink, rows: [RemovalRow])  // sets the screen's state, then show(link.tab)
// AppModel
public func panelPlayer(_ navigation: Navigation) -> PlayerPanel?  // nil when nobody is selected or he is no longer held; reads only, never clears the selection (a stale one is harmless and replaced at the next click)
// RemovalDisclosure
public mutating func open(_ row: RemovalRow)  // open whatever it was; idempotent
```

`follow` sets, before `show`: `mentoringSquad = link.squad` when given; `elevensView = link.eleven` when given (for `.elevens`); `elevensSlot = link.slot` for `.depth`; for `opensRemovalRow`, `removalFilter = .all` and `removalDisclosure.open(row)` for his row in `rows`.

- [ ] **Step 1: Write the failing tests:** `clickingSelects`, `clickingAgainCloses`, `closePanelClears`; `aPlayerWhoLeavesClosesThePanel` (Review Focus 1: select, re-import the squad without him, `panelPlayer` is nil, so the panel closes); `aFilteredOutPlayerKeepsHisPanel` (Review Focus 5: `squadShown = .u21` with a first-team player selected → `panelPlayer` not nil); `followingMentoringShowsHisSquad`; `followingTheSecondElevenShowsIt`; `followingDepthChoosesHisSlot`; `followingRemovalOpensHisRow` (a medium-level row closed by default is open after, filter `.all`); `openIsIdempotent`.
- [ ] **Step 2:** `tools/test_app.sh --filter PlayerPanelNavigationTests` → fails to compile.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** The filter again → pass; `tools/test_app.sh` → all pass.
- [ ] **Step 5:** Commit: "Hold the chosen player and land each panel link on him".

### Task 5: The panel and the narrowed table

**Files:**
- Create: `LineupApp/Sources/LineupAppUI/Squad/PlayerPanel.swift` (view `PlayerPanelView`)
- Modify: `LineupApp/Sources/LineupAppUI/Squad/SquadScreen.swift`, `Squad/PlayerTable.swift`, `Theme.swift`

**Interfaces:**
- Consumes: `PlayerPanel`, `PanelSection`, `PanelBlock`, `PanelHead` (Task 3); `Navigation.squadSelection`, `select`, `closePanel`, `follow`, `AppModel.panelPlayer` (Task 4).
- Produces: `Theme.PlayerPanel.width` (start at 360; set from the pictures), `PlayerTable.narrowWidth` (Name, Squad, Age, Position, CA columns: about 580); `PlayerTable.Headings` and `Rows` take `narrow: Bool`.

Layout (spec 7): `SquadScreen.body` becomes an `HStack(spacing: 0)` of the present screen and, when `panelPlayer` is non-nil, `PlayerPanelView` at `Theme.PlayerPanel.width`, outside the screen's vertical scroll view. With the panel open the table is narrow: the meter, jadedness and status columns are left out, and the fit test uses `narrowWidth`; below it, the sideways form as today. Each `PlayerRow` is a button calling `navigation.select(row.id)`; the selected row has the board's chosen look from `Theme`. Esc (`.onKeyPress(.escape)` or `.onExitCommand`) and ✕ call `closePanel`. The panel: head (name in the display face; detail line; "CA 118 of a possible 130" as the table draws it; condition and sharpness `MeterView`s; jadedness; stamps; facts line), then each section's heading, each block's title, stamp, lines, muted note, and its link as a button "<title> ›" calling `navigation.follow(link, rows:)`. A plain `VStack` in a `ScrollView`, `.id(player)` so it returns to the top on a new player; `accessibilityElement(children: .contain)` with the label "Advice for <name>".

- [ ] **Step 1:** Build: `cd LineupApp && swift build` → no errors, no warnings.
- [ ] **Step 2:** Add picture variants in `LineupApp/Sources/LineupApp/main.swift` (a `drawPlayerPanel(_:to:size:)` beside `drawIndividualTraining`, and a `squadSelection` start passed through `ScreenPictures.write`/`RootView` the way `trainingStart` is): `squad-panel-young` (a 19-year-old with a reach, contracts sample), `squad-panel-stalled`, `squad-panel-older` (a player of 29 or more), `squad-panel-loanee`, `squad-panel-no-tactic`, `squad-panel-small` (minimum window), each light and dark.
- [ ] **Step 3:** Draw: `swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --pictures "$(pwd)/LineupApp/.build/pictures"` → writes them; look at every `squad-panel-*` picture and `squad-light`/`squad-dark` (panel closed, table unchanged). Fix what looks wrong; set `Theme.PlayerPanel.width` from them.
- [ ] **Step 4:** Add `("squad-panel", …)` to the scroll check's cases in `main.swift`; run `swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --scroll-check` → exit 0.
- [ ] **Step 5:** `tools/test_app.sh` → all pass. Commit: "Show a player's advice in a panel beside the squad table".

### Task 6: Notes

**Files:** `docs/notes/engine.md` (Growth: the ability record, under "A stall"), `docs/notes/app.md` (a section for the panel under Squad, and "Pictures checked for the player panel"), `docs/notes/history.md` (the entry: what the owner asked, his three choices, the calls), `docs/notes/plans.md` (a line), `CLAUDE.md` (test counts only: engine and app).

- [ ] **Step 1:** Write them in the notes' style (one line per area, what and why, the owner's calls marked).
- [ ] **Step 2:** Commit: "Record the player panel in the notes".

### Task 7: Finish (CLAUDE.md's order)

- [ ] **Step 1:** `cd LineupEngine && swift test` and `tools/test_app.sh` → all pass, no warnings.
- [ ] **Step 2:** Offer the owner the install (`tools/build_app.sh`), as a multiple-choice question.
- [ ] **Step 3:** This is a large change to the app: run `cd LineupApp && swift test` in the background (about 25 minutes) → passes.
- [ ] **Step 4:** Look at every unpushed commit for player data or app state (none may be committed outside the fixtures); push `fm27-native`, then `git fetch . fm27-native:main && git push origin main`.
