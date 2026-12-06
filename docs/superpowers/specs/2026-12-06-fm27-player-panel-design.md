# FM27 Lineup Optimizer: a player's advice in a panel on the Players tab

Date: 6 December 2026
Status: approved by the owner on 6 December 2026, with his answer on the table's width (7) and the calls marked "my call". A project: a plan follows.

## 1. Intent

The advice about any one player is spread over a dozen tabs: whether he is still developing and where he is expected to top out (Player Removal's young players), whether to sell or loan him (Player Removal, Loans, Offers), whether to renew him (Contracts), what to train (Retraining, Individual, Mentoring), and where he stands for the next match (Elevens, Depth, Rest). The owner wants to click a player on the Players tab and see all of it for that one player, in one place.

He chose (6 December 2026):

- **Read-only, with a link to each screen.** The panel shows the advice; acting on it (accepting a retraining, pressing Set, marking for sale) stays on each screen, which a link beside each section opens.
- **A panel beside the table** (approach A, section 8), so he can click down the squad one player at a time with the table still in view.
- **Fewer columns while the panel is open** (asked after the builder check): the table shows only Name, Squad, Age, Position and CA, and the panel's head carries the rest.
- **For players of 24 and over, what the record shows of his ability.** The engine estimates a reach and a ceiling only for players of 23 and under. For the rest he wants to know whether the app has a record of the player still improving, or that he has shown no improvement in some time.

## 2. Goals

- Clicking a row of the Players table opens a panel beside the table with that player's advice; clicking another row shows his; ✕ or Esc closes it.
- Every advisor that says something about a player says it here, in the same words as on its own screen.
- A new line, for every player whatever his age, saying what his recorded abilities show: still rising, flat for some months, or falling from his best.
- Each section links to the screen it comes from.

## 3. Non-goals

- No actions in the panel: no marks, no Accept, no Set, no fields. (The owner's choice.)
- No estimate of where a player of 24 or over will top out or when he will decline. The ability record says what happened, not what will.
- Scouting is left out: it is about candidates from other clubs, not his own players.
- No new advice. The panel gathers what the advisors already say, plus the one new line.
- The panel is on the Players tab only.

## 4. Anti-goals

- **A second source of truth.** The panel must never say something different from the screen it links to. It is built from the same presentation rows those screens use (section 6), never from its own reading of the reports.
- **A view that computes.** As everywhere in the app, every sentence is the engine's and every `if` about data is in Core.
- **Breaking the table.** The table keeps its sort, filter, search, pinned headings and sideways scroll; the scroll check still passes.

## 5. The engine: what the record of his ability shows

### 5.1 The readings

Each import keeps a reading of every player with his current and potential ability (`FitnessReading.currentAbility`, `potentialAbility`), held by the app in `fitness.json`. Readings within 120 days (`keptDays`) are all kept; older ones, to 400 days (`growthRules.abilityKeptDays`), only the earliest of each calendar month. Readings taken before abilities were kept have none. So the record goes back at most about 13 months of game time, and less for a save imported only lately.

### 5.2 The rule

A new function beside `Growth.trend` (`Advisors/Growth.swift`), say `Growth.abilityRecord(of:readings:asOf:parameters:)`. It reads the same readings as `Growth.trend` (those holding both abilities, dated on or before `asOf`; his ability today is his own, not the latest reading's) and **uses the trend's own baseline**: the latest reading at or before his latest reading's day minus `stallDays` (183), else the earliest. So the record can never contradict the trend, and the Contracts line "He is growing (2 points since …)" in the same panel always agrees with it (my call, after the builder check found that a rule built on his best could say Flat where the trend says growing). It gives one of, checked in this order:

- **Unknown:** no reading holds his abilities (the trend's `.unknown` for want of readings).
- **At his potential:** his ability today is at or above his potential.
- **Rising:** his ability today is above the baseline's (the trend's `.growing`). It carries the points and the baseline's day, and the last day his ability rose (the latest reading, or today, that is above the one before it).
- **Too short to say:** not rising, and the baseline is under `stallDays` before his latest reading. It carries the record's length.
- **Falling:** not rising, and today he is more than `stallWithinPoints` (2) below his best (the highest ability in the readings from the baseline on, and today). It carries his best, the day he first reached it, and the points below it.
- **Flat:** anything else: no rise over at least six months, within 2 of his best. It carries his ability and the baseline's day.

Every case is covered, and an ability that never moved is never Rising. The six months and two points are the stall's (`stallDays`, `stallWithinPoints`, this tool's estimate), so "no longer improving" means the same at 30 as at 20.

**A stalled player.** Where `Growth.trend` is `.stalled` (which can be so up to `stallUpToAge`, 24, a year past the young block's 23), the panel shows the stall line (`AdvisorText`'s, built from `GrowthStall`, with its cap) in place of the record's Flat or Falling line, since it says the same with more. A stalled player is never Rising, so the two cannot disagree (my call).

### 5.3 The words

A sentence in `AdvisorText` for each case, with the day written by `fullDay` and the evidence note after a judgement:

- Rising: "His ability has risen 3 since 12 Sep 2029, last on 4 Feb 2030."
- Flat: "No rise in his ability since 4 Jun 2029: 121 then and now (this tool's line is six months without a rise)."
- Falling: "His ability is 4 below his best, 125 on 4 Jun 2029."
- At his potential: "He is at his potential ability, 121: there is no room to rise."
- Too short: "His readings cover only 3 months, too short to say whether he is still improving."
- Unknown: "No readings of his ability are kept yet."

Exact wording is the builder's, in the house style.

### 5.4 Tests

Each case with a test where it applies and one where it just misses: rising by 1 and level with the baseline; a record of 182 days too short and 183 judged; flat within 2 of his best and falling at 3 below; an ability that never moved is Flat or Too short, never Rising; at his potential over any record; no readings; readings after `asOf` ignored; and for a run of sample histories, that Rising holds exactly when `Growth.trend` is `.growing`.

## 6. Core: the panel's content

`PlayerPanelPresentation.swift` in `LineupAppCore`, with `AppModel.playerPanel(for: PlayerID) -> PlayerPanel?` (nil when the player is no longer in the squad book, which closes the panel). The panel is worked out each time it is read, from the same states and rows the screens build, filtered to the one player:

| Section | From | Shown when |
|---|---|---|
| Head: name, age, squad, positions, CA of a possible PA, condition, sharpness, jadedness, stamps (the columns the narrowed table drops, section 7) | his `SquadRow`, and `PlayerFacts` (salary, contract end) | always |
| **Development**: the ability record line (5.3), or the stall line for a stalled player; for 23 and under, Player Removal's young-player block (action, reach, ceiling, likely caps, stall line) | `Growth.abilityRecord`; `YoungRow` | always (the record); the young block when he has an outlook |
| **Selling and loans**: Player Removal's level, action, score, reasons, costs, why and the owner's mark; the Loans section he is in and its lines (as text: none of its fields or menus); if he is marked, his kind of terms and Offers' lines for his general ask and each open deal, as text (my call: the record's controls stay on Offers) | `RemovalRow`; the `LoansSheet` section and `LoansRow`; Offers' block for him | always (Removal covers every player of the club's own); a player on loan at the club shows Removal's loan review instead |
| **Contract**: his Contracts entry (recommendation, wage range, "Renew anyway", dismissed) | `ContractsSheet` | when he is listed or dismissed |
| **Training**: retraining under way (progress, caution) or recommended (the card's reasons); his figures from the Every player table, with the column titles; his individual training row | `trainingParts`; `RetrainingTableRow`; `IndividualTrainingRow` | each part when it has him |
| **Mentoring**: his level, and his recorded or suggested group as its arrows | `MentoringSheet` for his squad | when his squad's mentoring advice is ready and he is in it |
| **Match day**, for the primary tactic, named in the heading: his slot and rating in the First XI and Second XI; his place in Depth at the slots he covers; Rest's block if he is listed; the holiday line if he is on it | `ElevenSheet`, `DepthDetail` (from `elevens(for:)` with the primary tactic), `RestRow`, the holiday advice by player (below) | each when it has him |

**The primary tactic throughout** (my call). Player Removal, Loans, Contracts and Training all advise for the primary tactic, so Match day does too, whatever tactic the Elevens screen was last showing; its heading names the tactic. Its link shows the Elevens screen on the primary.

**The holiday line by player.** `holidayNote.lines` are plain strings; Core keeps the player with each line (a small change in `HolidayPresentation.swift`) so the panel can pick his.

**Each section has its own state** (my call, after the builder check). The advice, `retrainingOptions`, `individualTraining`, `contractsSheet` and each squad's mentoring advice are each ready, not ready or failed on their own. A section whose source is not ready or failed shows that source's own sentence in place of its content, with its link; a section whose source is ready but has nothing for him is left out. The head and the ability record need only the squad book and the readings and always show.

**Links land on him** (my call). Each section carries the `AreaTab` its link opens, and the link goes through `Navigation.show(_:)` (not `showScreen`, which takes only a `Screen`), setting what Navigation already holds so the screen opens on him: his squad on Mentoring, the Second XI view when that is where he is, his first slot on Depth, and on Player Removal a filter that includes him with his row open. Scrolling the screen to him is not required.

**When a section has nothing for him** (he is not in either eleven, not listed by Rest, not up for a contract): the section is left out, so the panel is as short as his advice. My call: no "nothing to say" lines, which would need a dozen new sentences and say little. The order of sections is fixed, so the owner learns where to look.

## 7. The view

`Squad/PlayerPanel.swift` in `LineupAppUI`.

```
┌ Players ─────────────────────────────────┬─ Jack Smith ───────────── ✕ ┐
│ Name         Squad  Age  Pos   CA        │ 24 · First team · D C, DM    │
│ Adams        First   29  D C   121 …     │ CA 118 of a possible 130     │
│▶Smith        First   24  D C   118 …     │                              │
│ Taylor       U21     19  M C    96 …     │ DEVELOPMENT                  │
│ …                                        │ His ability has risen 3 …    │
│                                          │                              │
│                                          │ SELLING AND LOANS   Removal ›│
│                                          │ Keep · score 12 …            │
│                                          │                              │
│                                          │ TRAINING          Training › │
│                                          │ Individual: Defending …      │
└──────────────────────────────────────────┴──────────────────────────────┘
```

- **Selection** lives in `Navigation` (`squadSelection: PlayerID?`), not saved, nil at launch. Clicking a row selects it; clicking the selected row again closes the panel, as ✕ and Esc do. The selected row is marked as the boards mark a chosen thing (from `Theme`).
- **Width and the table** (the owner's choice, 6 December 2026). The table needs about 1,056 points (`PlayerTable.leastWidth`); at the default window the screen has about 1,104, so a panel of about 360 leaves about 740. While the panel is open the table shows only Name, Squad, Age, Position and CA (about 580 points, a narrow `leastWidth` of its own), with its headings pinned as now; condition, sharpness, jadedness and the stamps are in the panel's head. Where even that does not fit (the smallest window), the table scrolls sideways as it does today. Closing the panel brings every column back.
- **Where the panel stands** (my call). The Squad screen is one vertical scroll view (import cards, notes, filter row, table). The panel stands outside it, beside the whole screen from the top, so it scrolls on its own and stays in view while the table scrolls; the import cards and notes take the narrower width too. The panel is a plain stack in a scroll view (no lazy stack), and its scroll goes back to the top when another player is chosen.
- **Filter and search.** A selected player hidden by the filter or search keeps his panel open; the panel closes only by ✕, Esc, a second click, or his leaving the squad book.
- **Look.** Section headings and text in the Tactics board's style; stamps as the screens draw them; every colour, font and measure from `Theme`.
- **Links.** "Player Removal ›" and so on, each calling `Navigation.show(_:)` as in section 6.
- **VoiceOver.** The panel is a labelled region; each section reads as its heading then its lines, using the rows' `spokenText` where they have one.

## 8. Approaches considered

- **A. A panel beside the table** (chosen by the owner). The table stays in view, so players can be compared one click after another. The table must narrow: the owner chose fewer columns while the panel is open over a full table scrolling sideways (headings unpinned) and over a panel laid across the right-hand columns.
- B. A sheet over the screen. The simplest, closed with ✕ or Esc, but it hides the table, so comparing players means opening and closing it each time.
- C. A page of his own in place of the table. The most room, but a click back to the squad each time.

Inside A, building the panel from the screens' own rows (section 6) was chosen over reading the engine's reports afresh: it costs a filter per section, and the panel cannot drift from its screens.

## 9. Evidence labels

The ability record is fact (FMRTE's readings); its six-month and two-point lines are this tool's estimate, as for the stall, and the Flat sentence says so. Everything else keeps its screen's labels.

## 10. Left to the builder

- The record's exact sentences, in the house style of `AdvisorText` (plain, British, no ids).
- The panel's width and spacing, set from the pictures in `Theme`.
- How much of the retraining table to show: all his figures with their column titles, or only those above his rating now. My lean is all, in two columns.
- Whether up and down arrow keys move the selection. Nice, not required.
- Picture variants: the panel for a young player, an older flat one, one with no advice ready, and the narrow window, light and dark. The scroll check gains the Squad screen with the panel open.

## 11. Checks before it is called done

- Engine: `swift test` clean, with the tests of 5.4.
- App: `tools/test_app.sh` passes, with tests that the panel's content matches each screen's row for the same player, that it is nil for a player who has left, and that the gate replaces the advice sections.
- Pictures drawn and looked at; the scroll check passes.
- This is a large change to the app: offer the install after the optimized run, then the unoptimized run in the background before commit and push.
- Notes: `docs/notes/engine.md` (Growth: the ability record), `docs/notes/app.md` (the panel, its pictures), `docs/notes/history.md`, `docs/notes/plans.md`.
