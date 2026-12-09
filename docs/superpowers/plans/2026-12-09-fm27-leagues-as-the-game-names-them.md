# Leagues As the Game Names Them Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The league table uses the game's names and the owner's measured reputations, the Tier 4/5 line moves up one level, and every stored league name moves to its new name once.

**Architecture:** The table is data (`Resources/loan_leagues.json`); the old → new names are a fixed map in the engine beside it, so the app's one-time move and any tool share it. The app moves stored names where it already moves loan leagues at load (`LoansState`), saving only when something changed.

**Tech Stack:** Swift 6, Swift Testing; `LineupEngine` and `LineupApp`.

**Spec:** `docs/superpowers/specs/2026-12-09-fm27-leagues-as-the-game-names-them-design.md` (its table is the source of every name and number).

## Global Constraints

- Names exactly as the spec's table: "Enterprise National", "Enterprise North", "Enterprise South", "Below Enterprise North/South", "Second League (Portugal)", "Premier League (Portugal)", "First Division (Spain)", "Second Division (Spain)", "Super League (Türkiye)", "Super League (Switzerland)", "Premier Division (Austria)", "Premier Division (Norway)", "Premier Division (Sweden)", "First League (Croatia)", "Jupiler Pro League", "Ligue 1 McDonald's", "Ligue 2 BKT", "PKO BP Ekstraklasa", "3F Superliga", "Spanish Federation 1", "National", "Division 3", "William Hill Premiership", "William Hill Championship", "William Hill League 1", "William Hill League 2".
- Reputation evidence `.fm27Measured`, source: "read in FMRTE from the owner's save, game date July 2031, by the owner on 9 December 2026 (docs/Research/fm27-league-reputations-in-the-save.md)"; "Below Enterprise North/South" adds "Regional Premier Divs' 49, the higher of the two unsimulated regional levels".
- `tierMinimumLevel` [17, 15, 13, 12, 9, 7, 0], source naming the owner's choice of 9 December 2026 (option B: every English league keeps its tier).
- Repository is public: the ranking and figures are in-game data, allowed in research (CLAUDE.md, Data and privacy); no player data.
- Exhaustive switches, no default; no build warnings; sentences in the engine.

## Review Focus

- **A stored name that is already new, or unknown,** is left as it is and nothing is saved for it (Task 2).
- **Two old names mapping into one** cannot happen (the map is one-to-one); a test holds it (Task 1).
- **"Enterprise National League North" in a stored value** must become "Enterprise North", not "Enterprise National" (longest-match bugs if the map is applied by prefix) — the map is applied to whole names only (Task 1).
- **The Loans advice's English options per tier** are unchanged for every ability band (Task 1).

---

### Task 1: The table, the tiers and the name map

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Resources/loan_leagues.json` (the spec's 34 leagues, in the spec's order: England first, then by reputation)
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/LoanOutRules.swift` (`tierMinimumLevel`, its source)
- Create: `LineupEngine/Sources/LineupEngine/Advisors/LeagueNames.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift` (Tier 7's sentence: "below Enterprise National (Enterprise North or South, or the like abroad)")
- Modify: every engine test naming an old league (grep the old names; about 15 files)
- Test: `LoanLeaguesTests.swift`, new `LeagueNamesTests.swift`, `LoanOutTests.swift`

**Interfaces:**
- Produces: `public enum LeagueNames { public static let renamed: [String: String]; public static func current(_ name: String) -> String }` — `current` returns the new name for an old one, else the name unchanged. The map holds exactly the spec's "was" column.

- [ ] **Step 1: Write the failing tests**: `theTableHoldsTheGamesNames` (count 34; `league(named: "Second League (Portugal)")?.reputation == 112`; `league(named: "Liga Portugal 2") == nil`; every league's evidence `.fm27Measured`), `everyOldNameMapsToALeagueInTheTable` (for each value of `renamed`, the table holds it), `theMapIsOneToOne` (`Set(renamed.values).count == renamed.count`), `anUnknownOrCurrentNameStays` (`current("Sky Bet League One") == "Sky Bet League One"`, `current("Vanarama North") == "Vanarama North"`, `current("Enterprise National League North") == "Enterprise North"`), `everyEnglishLeagueKeepsItsTier` (Championship 3, League One 5, League Two 6, Enterprise National 6, Enterprise North 7, Below Enterprise North/South 7; Second League (Portugal) 5; William Hill Premiership 2), and in `LoanOutTests` the existing advice tests pass with the new names (League One still offered at CA 110–129).
- [ ] **Step 2:** `cd LineupEngine && swift test --filter "LoanLeagues|LeagueNames|LoanOut|MatchPoints"` — fails.
- [ ] **Step 3:** Implement; update the old names in engine tests (expected figures that change with the new reputations are recomputed from the formula and commented, not copied from the output).
- [ ] **Step 4:** `swift test` whole — pass, no warnings.
- [ ] **Step 5:** Commit `"Name leagues as the game does, with the owner's measured reputations"`.

---

### Task 2: Move the stored names in the app

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/LoansState.swift` (a `renameLeagues() -> Bool` beside `moveLoanLeagues`), `AppModel+Loans.swift` (call it at load with the move, save once if either changed, never when the file was left unread)
- Modify: `LineupApp/Sources/LineupAppCore/SampleData.swift` and any app test naming an old league
- Test: `LineupApp/Tests/LineupAppCoreTests/ClubLeaguesTests.swift`

**Interfaces:**
- Consumes: `LeagueNames.current(_:)`.
- Produces: `LoansState.renameLeagues() -> Bool` — maps `clubLeagues` values and each entry's `establishedLeague` and `loanLeague` through `LeagueNames.current`; true when anything changed.

- [ ] **Step 1: Write the failing tests**: `oldLeagueNamesMoveToTheGamesNames` (a stored `loans.json` with club league "Liga Portugal 2" and established "Enterprise National League" reads back as "Second League (Portugal)" and "Enterprise National", and the file on disk holds the new names), `aFileWithCurrentNamesIsNotWritten` (modification date and bytes unchanged), `anUnknownNameStays`, and the menus' choice count (34 leagues → 35 choices).
- [ ] **Step 2:** `tools/test_app.sh --filter "ClubLeagues|Loans|LoanRecord"` — fails.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `tools/test_app.sh` — pass; draw the pictures and look at `loans-light` and `loanRecord-light` (names in the menus and rows).
- [ ] **Step 5:** Commit `"Move the stored league names to the game's names once"`.

---

### Task 3: The research document and the notes

**Files:**
- Create: `docs/Research/fm27-league-reputations-in-the-save.md`
- Modify: `docs/Research/fm27-league-level-minutes-and-development.md` (one line under Part 2's table pointing to the new document), `docs/notes/engine.md` (Loans line: the table, the tier line), `docs/notes/app.md` (Loans: the move of names), `docs/notes/history.md`, `docs/notes/plans.md`, `CLAUDE.md` (test counts)

- [ ] **Step 1:** Transcribe the owner's nine screenshots (`~/Library/Application Support/FM27 Lineup Optimizer/study/league-ranking-screens/1.png` to `9.png`, ranks 1–189; read each with `tools/read_screenshot.swift` into the scratchpad and check every row against the image) into a table: rank, in-game name, nation, band. Add the measured reputations (the spec's table, plus Regional Premier Divs 49 and Regional First Divs 41, not simulated), the bands' rank edges (Superb 1–3, Excellent 4–8, Impressive 9–18, Good 19–37, Fairly Good 38–56, Decent 57–90, Average 91–135, Below Average 136–177, Poor 178–189), and the check that the five figures the owner read last were estimated from their neighbours within one point (151/150, 101/100, 76/76, 57/58, 112/112), so a league not read can be placed from its rank. Say what was not seen (reputations below #176, and how reputations drift each season).
- [ ] **Step 2:** Write the notes; commit `"Record the game's league ranking and the owner's reputations"`.
