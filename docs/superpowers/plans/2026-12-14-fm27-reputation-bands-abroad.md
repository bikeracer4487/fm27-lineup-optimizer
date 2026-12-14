# Leagues abroad as reputation bands: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every league outside England is chosen as one of the game's ten reputation bands, the English leagues' reputations are set in Settings, and Loan fit asks a band's games and months.

**Architecture:** The engine's league table keeps the eight English leagues in its bundled file and adds the ten bands in code; a league's games and months become optional, so a band carries no starts figure. Old foreign names read as their band through `LeagueNames`. The app builds its table from the bundled one with the Settings' English reputations laid over it.

**Tech Stack:** Swift 6, Swift Testing; `LineupEngine` (Foundation only) and `LineupApp` (`LineupAppCore`, `LineupAppUI`).

**Spec:** `docs/superpowers/specs/2026-12-14-fm27-reputation-bands-abroad-design.md`

## Global Constraints

- The bands, top down: Superb 180 to 200, Excellent 160 to 179, Impressive 140 to 159, Good 120 to 139, Fairly Good 100 to 119, Decent 80 to 99, Average 60 to 79, Below Average 40 to 59, Poor 20 to 39, No Rating under 20.
- A band's name is "Abroad: Good (120 to 139)"; the top is "Abroad: Superb (180 to 200)", the bottom "Abroad: No Rating (under 20)". Its nation is "Abroad". Its reputation is its middle: 190, 170, 150, 130, 110, 90, 70, 50, 30, 10.
- Every sentence is the engine's (`AdvisorText`); Core holds labels; views hold layout, with every measure from `Theme`.
- No silent defaults: a band has no games or months, and nothing assumes them.
- Every rule has a test where it changes an outcome and one where it does not. Test output is clean.
- Nothing in a test touches `~/Library/Application Support`.
- Another session's unstaged edits to `Reporting/AdvisorText.swift` and `AdvisorTextTests.swift` are never staged.

## Review Focus

- A saved foreign league name (in a club league, an established league, a Loan fit choice, a pasted sheet) must read as its band, not as "not in the list".
- A player established at a band, loaned to an English league just under it by figure but in the same step of 10: not below.
- A tier whose only passing option is a band: the suggestion still reads sensibly (no "gets about" figure invented).
- A Settings reputation that moves an English league across a tier edge changes the tier it is named under.
- Loan fit with a band and no games typed: no starts figure, a line asking for the games; with games typed, the same arithmetic as an English league.

---

### Task 1: The engine's table with bands

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanLeagues.swift`, `LeagueNames.swift`, `LoanTiers.swift`, `LoanOut.swift`, `LoanFit.swift`, `Reporting/AdvisorText+Loans.swift`, `Reporting/AdvisorText+LoanFit.swift`, `Resources/loan_leagues.json`
- Test: `LoanLeaguesTests.swift`, `LeagueNamesTests.swift`, `LoanTiersTests.swift`, `LoanOutTests.swift`, `LoanOutTextTests.swift`, `LoanFitTests.swift`, `ClubLeagueSheetTests.swift`, `LoanRecordReportTests.swift`

**Interfaces (produces):**
- `public enum ReputationBand: Int, CaseIterable, Sendable` (`noRating = 1` … `superb = 10`) with `word: String`, `range: ClosedRange<Int>`, `middle: Int`, `leagueName: String`, `static func containing(_ reputation: Int) -> ReputationBand`, `var league: LoanLeague`.
- `LoanLeague.gamesPerSeason: Int?`, `monthsPerSeason: Int?`; `var isBand: Bool`; `func playing(games: Int, months: Int) -> LoanLeague`; `func with(reputation: Int) -> LoanLeague`.
- `LoanLeagueCatalog.bundled()` returns the eight English leagues then the ten bands, highest first; `var english: [LoanLeague]`; `func settingReputations(_ byName: [String: Int]) throws -> LoanLeagueCatalog` (English names only; out of 0...200 throws `reputationOutOfRange`).
- `LoanTiers.expectedStarts(league:rules:) -> Double?`; `LeagueOption.expectedStarts: Double?`.
- `LoanTiers.gamesForTheBar(rules:) -> Int`: the least games over `seasonMonths` that give a regular starter the bar.
- `AdvisorText.loanStartsAbroad(games:months:)`, `AdvisorText.loanFitGamesNeeded`.
- `LeagueNames.current` maps each of the 26 foreign names, old and new, to its band's name.

- [ ] Tests first: the ten bands' names, ranges and middles; `containing` at every edge (0, 19, 20, 179, 180, 200); the bundled table is the eight then the ten, with no foreign league; a band has no games; `settingReputations` moves League One across a tier edge and refuses 201 and a band's name; the 26 names map to the right bands (the owner's three among them); a suggestion's tier names a band with no starts figure and adds the abroad line; an England-only player is offered no band; established at a band against an English league in the same step is not below; Loan fit with a band gives no starts until `playing(games:months:)`.
- [ ] Run them, see them fail for the missing behaviour.
- [ ] Implement.
- [ ] `cd LineupEngine && swift test` passes clean.
- [ ] Commit.

### Task 2: The app

**Files:**
- Modify: `LineupAppCore/AppModel.swift`, `AppModel+Loans.swift`, `AppModel+LoanFit.swift`, `LoanFitState.swift`, `LoanFitPresentation.swift`, `LoansPresentation.swift`, `StoredTypes.swift`, `SettingsPresentation.swift`; `LineupAppUI/Settings/SettingsScreen.swift`, `Advice/LoanFitScreen.swift`, `Theme.swift`
- Test: `LoansPresentationTests.swift`, `ClubLeaguesTests.swift`, `LoanFitTests.swift`, `SettingsTests` (or where the facilities field is tested)

**Interfaces (consumes Task 1; produces):**
- `AppSettings.englishLeagueReputations: [String: Int]?` (nil: the bundled figures); `AppModel.loanLeagues` rebuilt when it changes; `AppModel.setEnglishReputation(_ typed: String, for league: String)` (empty: back to the bundled figure; a whole number 0...200: set; anything else: refused).
- `LoanFitClub.games: Int?`, `months: Int?`; `AppModel.setLoanFitGames(_:)`, `setLoanFitMonths(_:)`; the sheet's `seasonFields` (nil unless the league in use is a band).
- A Loan fit league saved under a foreign name reads as its band.

- [ ] Tests first: the menus list the eight then the ten; a saved foreign club league, established league and Loan fit choice read as their bands after a reopen; a typed reputation changes the advice's tier line and survives a reopen; empty restores; "abc" and 201 are refused; Loan fit shows the two fields only for a band, estimates starts once games are typed, and keeps them across a reopen.
- [ ] Run, see them fail; implement; `tools/test_app.sh` passes.
- [ ] Pictures (`settings-light`, `loans-light`, `loanfit-*`) looked at; scroll check passes.
- [ ] Commit.

### Task 3: Notes

- [ ] `docs/notes/engine.md` (Loans, Loan fit), `docs/notes/app.md` (Loans, Loan fit, Settings, pictures), `docs/notes/history.md`, `docs/notes/plans.md`, `docs/Research/fm27-league-reputations-in-the-save.md` (the bands), `CLAUDE.md` counts.
- [ ] Commit.
