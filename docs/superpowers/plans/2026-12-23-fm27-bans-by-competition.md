# Bans by Competition Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The owner says in which competitions, and for how many matches, each banned player is suspended, and the planner leaves him out of exactly those matches.

**Architecture:** The engine works out who is banned in each planned fixture from FMRTE's mark and the counts it is handed, and passes the selector a set of players in place of one yes or no for the fixture. The app keeps the counts by player in a new file, counts a match off when it is confirmed, and shows a line for each banned player with a popover of checkboxes and counts.

**Tech Stack:** Swift 6, SwiftUI, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-23-fm27-bans-by-competition-design.md`

## Global Constraints

- Sentences come from the engine (`AdvisorText`); Core holds labels only; views hold layout only, with every measure from `Theme`.
- No `default` in a `switch` over competitions. No build warnings.
- No system menu in a row. No test or picture run touches real data.
- Only synthetic or sample players in tests; nothing from the owner's save is committed.
- FA Cup and Carabao Cup matches keep the Cup's importance, `cupBase` (60).

## Review Focus

1. Saved files from before: `fixtures.json` with `bansApply` and `"cup"` still loads, and no `bans.json` gives no notice (Tasks 1 and 3).
2. The owner picks a banned player anyway: his ban is not used up, in the plan or on confirming (Tasks 2 and 3).
3. A match confirmed late, dated before the ban was entered: it takes nothing off (Task 3).
4. A match whose competition is not set, or is only "Cup": the line says the ban does not reach it (Task 4).
5. The popover closed with nothing changed: nothing is saved and the plan is not made again (Task 4).

---

### Task 1: The FA Cup and the Carabao Cup

**Files:** Modify `Planner/PlanInputs.swift`, `Reporting/AdvisorText.swift`, `Advisors/ImportanceSuggestion.swift`, `Import/FixtureSheet.swift`, `lineup-cli/main.swift` (usage) in the engine; `FixtureChanges.swift` in the app. Tests: `LeagueEuropeTests`, `FixtureSheetTests`, `ImportanceSuggestionTests`, `FixtureChangesTests`.

**Produces:** `Competition.faCup`, `Competition.carabaoCup`, declared after `conferenceLeague` and before `cup`; `Competition: CodingKeyRepresentable`.

- [ ] Write failing tests: names "FA Cup" and "Carabao Cup"; "English FA Cup Third Round" reads `.faCup`, "Carabao Cup Quarter Final" `.carabaoCup`, "English Community Shield" `.cup`; first reasons "FA Cup match: 60" and "Carabao Cup match: 60"; raw value "cup" still decodes to `.cup`.
- [ ] Write failing `FixtureChanges` tests: an upcoming `.cup` fixture pasted as the FA Cup is an update to `.faCup` with its id and overrides kept; a `.minorCup` one stays `.minorCup`; a confirmed `.cup` one is not listed as differing; an `.faCup` fixture is not paired with a Carabao Cup row on another day.
- [ ] Run both filters (`swift test --filter`, `tools/test_app.sh --filter FixtureChangesTests`): they fail. Implement. In `sameCompetition`, a pasted FA Cup, Carabao Cup or Cup agrees with a saved `.cup` or `.minorCup`; `between` takes the pasted competition over a saved `.cup`.
- [ ] Run again: they pass. Commit.

### Task 2: The engine places each ban

**Files:** Create `Planner/Bans.swift`, `Tests/LineupEngineTests/BansTests.swift`. Modify `PlanInputs.swift`, `Planner.swift`, `RiskRules.swift`, `LineupSelector.swift`, `Depth.swift`, `SavingPlayers.swift`, `lineup-cli/main.swift`, and the tests that name `isNextFixture` or `bansApply`.

**Produces:**
- `public typealias BanCounts = [Competition: Int]`: matches left in each competition; empty means none of the club's.
- `public enum Bans { static func takesBans(_ competition: Competition?) -> Bool; static func missed(by players: [Player], counts: [PlayerID: BanCounts], in fixtures: [Fixture]) -> [FixtureID: Set<PlayerID>] }`; `fixtures` in date order.
- `PlanRequest.bans: [PlayerID: BanCounts]`, default `[:]`.
- `RiskRules.exclusion(..., isBannedHere: Bool, ...)` and `SelectionRequest.banned: Set<PlayerID>` in place of `isNextFixture`. `Fixture.bansApply` is removed.

Rules for `missed`: a player FMRTE does not show banned misses nothing. With no entry he misses the first fixture that is not a friendly. With an entry he misses each fixture whose competition has a count left, taking one off, except that a fixture in whose `overrides` he appears lists him and takes nothing off.

- [ ] Write failing `BansTests`, one per rule: league 2 over league, FA Cup, league, league misses the first and third; league 1 with FA Cup 1 misses one of each; an empty entry misses none; no entry misses the first match after a friendly; not banned with an entry misses none; no competition set is missed only with no entry; an override keeps the count for the next league match.
- [ ] Write failing `PlannerTests`: `.excluded(.banned)` in exactly the fixtures `missed` gives; a player banned from a later high-importance match gets no `.savedForLater` cost for it, and one not banned does.
- [ ] Run: they fail. Implement. For each player the planner drops the later fixtures he is banned from before the saving and rest rules. The command line's `select` passes every player marked banned.
- [ ] Run the whole engine suite: it passes, with no warnings. Commit.

### Task 3: The app keeps the bans

**Files:** Create `AppModel+Bans.swift`, `Tests/LineupAppCoreTests/BanTests.swift`. Modify `StoredTypes.swift`, `Store.swift`, `AppModel.swift`, `AppModel+Plan.swift`, `AppModel+Squad.swift`.

**Produces:**
- `StoredBan: Codable, Equatable, Sendable { var matches: BanCounts; var servedIn: [Competition: Set<FixtureID>]; var enteredOn: Day; var left: BanCounts }`; `left` holds only counts above 0.
- `StoreFile.bans` ("your players' bans", starts empty, not noticed when missing); `AppModel.bans: [PlayerID: StoredBan]`.
- `AppModel.setBan(_ matches: BanCounts?, for: PlayerID)`: what is given is what is left from now on, so it clears `servedIn` and dates the entry today; nil means not said; no change saves nothing and does not plan.
- `StoredFixture.bansApply` and `bansApplyHere` are removed; an old file's key is ignored.

- [ ] Write failing tests: saved and read back; an old fixtures file with `bansApply` loads; confirming a league match takes one off league only, and unlocking puts it back; nothing comes off when he started it, or when it is dated before `enteredOn`; `confirmMissed` counts as `confirm` does; an import showing him not banned clears the entry; one dated after the last served match and still showing him banned clears an entry with nothing left; one on that match's day keeps it; one of another squad keeps it.
- [ ] Run: they fail. Implement: `record` and `unlock` change `servedIn` before planning, and the import clears entries beside `dropSpentMarks`.
- [ ] Run: they pass. Commit.

### Task 4: The lines on Match Selection

**Files:** Create `BanPresentation.swift` (Core), `Match/BanLines.swift` (UI). Modify `AdvisorText.swift`, `MatchPresentation.swift` (`BanNote` removed), `LeftOutList.swift`, `Theme.swift`, `SampleData.swift`, `ScreenPictures.swift`, `LineupApp/main.swift`. Tests: `BanTests`, `AdvisorTextTests`, `MatchPresentationTests` (`BanNoteTests` replaced).

**Produces:**
- `AdvisorText.banStanding(_ standing: BanStanding) -> String`, with these cases and sentences:
  - `.askingMissesThis`: "Left out of this match until you say where he is banned."
  - `.askingFree`: "Can play here. Say where he is banned."
  - `.missesThis`: "Banned from this match."
  - `.free`: "Can play in this match."
  - `.friendly`: "Can play: bans do not count in a friendly."
  - `.competitionUnclear`: "Can play as far as the app knows: this match does not say which competition it is in."
- `AppModel.banRows(in: FixturePlan) -> [BanRow]`: a planned fixture's players marked banned, not injured and not out on loan, by name; each has `player`, `name`, `field` ("Which competition?", "Premier League (3), FA Cup (1)", "None of these", "Served") and `standing`.
- `BanDraft`: a choice for each competition (`isTicked`, `matches` from 1 to 20, starting at 1) and `isNone`; `result: BanCounts?`. Ticking a competition unticks None and the reverse; nothing ticked is nil.

The order is the league, by the name in Settings or "League", then the Champions, Europa and Conference Leagues, the FA Cup, the Carabao Cup, then Cup and Minor cup only while a match not yet confirmed has it or it is ticked.

- [ ] Write failing tests for every sentence, every field text, the order with and without an upcoming Cup match, the draft's rules, and no save or plan when the draft is unchanged. On the sample: three banned with nothing said miss the first match; Marsh ticked for the FA Cup alone is available in the first league match, in the lineup and the candidate picker.
- [ ] Run: they fail. Implement. The row is the name, a field drawn as `LeagueMenu` draws one, and the sentence; the popover has checkboxes with a stepper beside each ticked one, and calls `setBan` once when it closes.
- [ ] Pictures: "bans" with nothing said, "bans-said" with one of each field text, and the popover's content drawn on its own, as the candidate picker is. Look at each, light and dark.
- [ ] Run: they pass. Commit.

### Task 5: Finish

- [ ] Update `docs/notes/engine.md`, `app.md`, `history.md`, `plans.md`, and the test counts in `CLAUDE.md`.
- [ ] Run the engine suite, the optimized app suite and the scroll check.
- [ ] One fresh reviewer reads the whole diff; fix what is real.
- [ ] Offer to install the app; then the unoptimized app run in the background, since this changes stored data; then check every unpushed commit, push, and move `main` forward.
