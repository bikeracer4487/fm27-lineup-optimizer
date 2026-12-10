# Loan fit, shared loan clubs and recall windows: design

9 December 2026. The owner asked for three things in one message: build P39 and P40 (`docs/notes/proposed-changes-from-research.md`), and replace the Offers tab with a calculator that says how often one of his players would start for a club he might be loaned to.

## Why

The owner loans young players out for matches, and the 2030/31 season showed the agreed status does not decide them: 4 of 35 loans at a starting status gave under 3 starts a month (`docs/Research/fm27-loan-playing-time-in-the-save.md`). Two of those were his own players blocking each other (Howes and Agholor at Crawley). In his words, the purpose is "to see if a player will ACTUALLY get the playing time they're supposed to. I don't want to loan one of my players to a team that's already loaded at that player's position."

The research behind it (`docs/Research/fm27-loans-playing-time-development-value.md`, Q1): no evidence that the borrowing club's manager reads the agreed status; "the best predictor of minutes is whether your player would win the spot on ability, at a position the borrowing club's formation actually uses."

## Goals

1. **Loan fit** (a new tab where Offers was): pick one of his players, paste a prospective loan club's squad from FMRTE, set the positions that club plays, and see who stands ahead of him at each of his positions, where he would be in their order, and about how many starts a month that means against what the Loans tab asks of him.
2. **P39:** a running loan's lines say when another of his loanees is at the same club and shares a position with him.
3. **P40:** a running loan behind its starts says when he can be recalled: the next transfer window, or that none opens before the loan ends.
4. Offers goes: the tab, its state, its saved file's reading, and the engine's Offers advisor.

## Non-goals

- No season simulation (injuries, rotation, form): how the game's managers rotate is not known, so its precision would be invented (approach 2 below, turned down).
- No role ratings for the loan club: the owner chose to judge by current ability at positions, not by the app's role ratings (his answer of 9 December 2026).
- No fetching the squad from FMRTE's tab by Accessibility: paste only, as he asked. (The machinery exists in Fetch next opponents; a later change could add it.)
- No saving of pasted squads between launches.
- No change to how the Loans tab picks leagues or judges a running loan's starts.

## Anti-goals

- A starts figure that reads as measured. It is this tool's estimate and says so every time it is shown.
- A "first choice" verdict when a better player at his position is only out of the eleven because the solver placed him elsewhere and nobody plays his own position. The order at his positions must be shown, not only the eleven.
- Losing the owner's other data: removing Offers must not touch marks, Player Removal or any other saved file. The old `offers.json` is left on disk, unread.

## Approaches

The owner chose how the manager picks (by current ability at positions each player is comfortable in, his option 1 of three: ability, the app's role ratings, both side by side). For turning that into an answer, three ways were laid out:

1. **A depth chart for his positions** (chosen, 9 December 2026): fill the club's eleven positions with their best players by current ability, show the order at each of his positions with the gaps, and turn his place into a rough starts a month by a small table of shares. It names who blocks him; the figure is this tool's estimate until the Loan record can check it.
2. **Simulate a season** with injuries and rotation: turned down, the rotation is unknown.
3. **The order alone, no figure:** turned down, it leaves "will he reach 3 a month?" to the owner.

## Part 1: Loan fit

### The tab

- **Name:** "Loan fit" (short, so the top row's tabs fit). It takes Offers' place as the last tab of the Transfers area: Scouting, Player Removal, Loans, Contracts, Loan fit.
- **Layout, top to bottom:**
  1. A row: the player menu, the club field, "Paste squad", "Clear", the league menu, the formation menu.
  2. The eleven positions as tokens on a strip or small pitch ("GK", "D L", "D C", …), each one a menu of the fourteen positions, so a preset can be changed slot by slot.
  3. The verdict for the chosen player, then his positions' depth charts, then the club's eleven as the tool reads it.
  4. Before a paste, a line saying what to paste (the engine's sentence).

```
Loan fit   [Sam Agholor ▾]  Club [Crawley      ]  Paste squad  Clear   League [Sky Bet League Two ▾]  [4-4-2 ▾]
 GK  D L  D C  D C  D R  M L  M C  M C  M R  ST  ST

 Likely second choice at striker.
 About 1.3 starts a month (this tool's estimate). The Loans tab asks about 3.4 a month of him in Sky Bet League Two.

 Striker (2 places)
   1  Martin Howes      CA 92   yours, on loan here
   2  Tom Smith         CA 91
   3  Sam Agholor       CA 90   ← 1 behind the second place
   4  Joe Bloggs        CA 78
 Attacking midfielder (left) — not played by this formation
```

### The player menu

Every player of the club's own in every squad held, sorted by name (alphabetical, ignoring case and accents as `localizedStandardCompare` does), each shown with his CA and positions text so two players of the same name can be told apart. Players on loan here (loaned in) are not listed. Players out on loan now are listed: the owner may be weighing a move for January. The choice is kept while the app is open, not saved.

### The pasted squad

- Read through the squad importer the way Scouting's "Paste players" and a fixture's opponent paste read theirs (`Importer.importPlayers(clipboard:fmrteConfig:squad:.firstTeam:currency:)` after `readClipboardAndConfig()`), so every grid layout those accept is accepted.
- **What a row carries:** FMRTE is an editor, so a pasted row gives every player's exact current ability and his familiarity at all fourteen positions, as the owner's own squads do; the importer already refuses a row without them (a missing familiarity names the player and the position). Nothing is read from stars or ranges.
- **Who counts:** every pasted row except a player the rows show loaned out from that club (as `OpponentAdvisor.read` leaves them out), and the chosen player himself if he is in the paste (he is on loan there already; recognised as Scouting's `isHeld` recognises the owner's players, by FMRTE id, else by name, age and potential). His current ability and familiarity always come from the owner's squads, never from a pasted row. Injured and banned players count: an injury is usually weeks and the loan a season (this design's call).
- **The owner's own players in the paste** (his loanees already there) are counted as the club's players and marked "yours, on loan here". This is where P39's problem shows before a loan is agreed.
- **The club's name:** the most common club on the rows when they carry one, as `OpponentAdvisor` reads it; otherwise the club field as typed. A paste with no club on its rows and an empty club field is refused with a sentence asking for the club's name.
- **Refusals,** each in the engine's sentence: the clipboard or FMRTE's settings cannot be read; the importer refuses the rows; every pasted player is the owner's own (they pasted one of his squads); fewer than eleven players count. On a refusal what was held stays.
- The paste is held in memory while the app is open (like Scouting's candidates) and is let go by "Clear". It is not saved, and the players enter no other advice.

### The formation

- A menu of presets fills the eleven positions; any token can then be set to any of the fourteen positions. The goalkeeper's token is fixed to GK.
- **Presets** (this design's call, the common FM shapes): 4-4-2, 4-4-1-1 (ST and AM C), 4-2-3-1 (two DM, AM L/C/R, ST), 4-3-3 (DM, two M C, AM L, AM R, ST), 4-1-4-1, 4-5-1 (two M C and AM C … builder settles the exact slots of each), 3-5-2 (three D C, WB L, WB R, three M C, two ST), 5-3-2 (three D C, WB L/R, three M C, two ST), 3-4-3, 4-3-1-2 (diamond). The builder writes each preset's eleven positions; they are data, in the engine (`LoanFitRules`), with evidence `.derived` and source "the common shapes in FM's tactics screen".
- **Which tab opens:** the last tab of each area is kept only while the app is open (`Navigation`), so no saved selection names Offers.
- **Remembered per club:** the formation and league last used for a club name are saved (a small file, `loanfit.json`, versioned like every store file, with the read-failure rule: a notice, a fresh start and the bad file kept aside), so returning to a club restores them. A club never set starts on 4-4-2 and on the league in the Loans tab's club leagues for that club and the season of the app's current date, if there is one, else no league.

### The league

The same menu as the Loans tab's league menus (the bundled league table, England's first, plus "Below Enterprise North/South"). It sets the starts a month: a league's games a season over its months, as the Loans tab's `MatchPoints.expectedStarts` uses. With no league set the verdict and the order are shown and the starts line asks for a league (no silent default).

### Who the club would pick (the engine)

A new advisor, `LoanFit` (`Advisors/LoanFit.swift`), a pure function of: the chosen player, the counted pasted players, the eleven positions, the league (optional), the player's Loans judgement inputs (for the comparison line) and the parameters.

1. **Comfortable at a position:** the player's familiarity there is at or above `outOfPositionBelow` (10, the Competent step), the line the app already uses for "out of position". A missing familiarity is an error naming the player and the position (no silent default).
2. **The club's eleven with him in the squad:** assign one player to each of the eleven positions to maximise the total current ability, using only players comfortable at each position, by the engine's existing assignment solver (`AssignmentSolver`), ties broken by a fixed order (name, then the paste's row order) so the same inputs give the same answer. A position no counted player is comfortable at is filled by the best remaining player by ability and marked out of position, said in the club's eleven.
   The verdict follows this solve alone: if it places him, he is first choice there, even when a player of higher ability who is comfortable at that position is placed elsewhere. That player still appears in the depth chart, marked with where he starts ("starts at D L").
3. **His positions:** every position of the eleven he is comfortable at. For each, the depth chart is every counted player comfortable there (him included), ordered by current ability (the same tie order), with the number of places that position has in the formation (two D C, say).
4. **His place.** If the eleven of step 2 includes him, he is **first choice** at the position he was placed at. Otherwise, at each of his positions with `k` places: the players **ahead** of him are the `k` holders of that position's places in the eleven, plus every comfortable player there who is not in the eleven and has a higher current ability than his (or the same, earlier in the tie order). His place is one more than the number ahead: with `k` places, place `k + 1` is **second choice** and anything lower **third choice or lower**. A player who starts at another position of the eleven does not count against him here, which keeps the anti-goal above.
5. **His verdict** is his best position: first choice anywhere beats second choice anywhere, then the smaller gap.
6. **The margin:** as first choice, his current ability less that of the player placed at his position when the eleven is solved again without him; otherwise the weakest holder's current ability at that position less his.
7. **Starts a month** = share × the league's games a season ÷ its months: a rate over the whole season, with no allowance for how much of it is left. The share, from `LoanFitRules.startShares` (this tool's estimate, `.derived`):

| His place | Share of league games started |
|---|---|
| First choice, ahead by more than `closeMargin` | 0.8 (the Loans tab's `regularStarterShare`) |
| First choice, ahead by `closeMargin` or less | 0.65 |
| Second choice, behind by `closeMargin` or less | 0.35 |
| Second choice, behind by more | 0.15 |
| Third choice or lower | 0.05 |

`closeMargin` is 5 CA. Source: the shares are this tool's estimate; the two close cases are anchored on the only measured pair, Howes and Agholor at Crawley in 2030/31 (first choice by 2: 30 of about 46 games; second by 2: 14), and the first-choice share is the Loans tab's own.
8. **The comparison:** what the Loans tab would ask of him in that league, for any player in the menu, worked out as the Loans tab works it out: his Loans entry, or an empty one when he has none (so youth football only, as there); his next season's growth from his outlook or `Reach.estimate`, as `Removal` computes `nextSeasonGrowth`; then on match points, the starts a month whose points reach the target (`MatchPoints.startsNeeded` with his established league from his Loans entry); on playing time, a regular starter's (`expectedStarts`), the same `LoanOut.judgement` the Loans tab uses. Said as one line beside the estimate.
9. **Neither comfortable anywhere:** when the formation has no position he is comfortable at, the verdict says so and gives no figure ("He is not comfortable at any position this formation plays.").

### What the owner reads

All sentences in the engine (`Reporting/AdvisorText+LoanFit.swift`), shown as written; positions as `PositionText` words in sentences and tokens on tokens; the CA as "CA 92"; "yours, on loan here" for his own loanees in the paste; every starts figure followed by "(this tool's estimate)". The Core presentation (`LoanFitPresentation.swift`) builds the rows; the view holds layout only, with `Theme` measures, a plain stack in a scroll view (no lazy stacks), and pictures in light and dark for: nothing pasted, a first choice, a second choice, no league set, no comfortable position, a refusal.

## Part 2: P39, a loanee sharing a loan club and a position

On the Loans tab's running loans (`LoanCheck`), a line for each other running loan of the owner's at the same club (club names compared as `PlayerID.normalise` compares them) with whom he shares a position both are comfortable at (the same `outOfPositionBelow` line as Part 1, over the fourteen positions):

"Martin Howes is also on loan at Crawley and plays striker too: one of them may lose the place."

Several shared positions are listed in `PositionText` order ("striker and attacking midfielder (centre)"). A shared club without a shared position gives no line (the proposal's open question, settled by this design: no line). The engine works it out in `LoanOut` from the squads (`loanedTo` and familiarity); it is a fact, so it carries no evidence label. It does not change the check's state.

## Part 3: P40, when a recall can happen

On a running loan whose state is **behind**, the line "Raise his playing time with their manager, or recall him if the loan allows it." names the window, by the windows that still help: those open now or opening later whose close is before the loan's end (30 June, below). On the day the advice is for:

- a window is open now and closes before the loan ends: "… or recall him now, while the window is open until 1 February, if the loan allows it." (or "until 1 September" in July and August);
- none is open, and one opens later and closes before the loan ends: "… or recall him when the window opens on 1 January, if the loan allows it." (from 2 September to 31 December; in July and August the summer window is open, the case above);
- no such window is left (from 2 February to 30 June, the summer window's June days included, since it closes after the loan ends): "Raise his playing time with their manager. No window opens before his loan ends, so he can be recalled only at the end of the season."

The windows are a parameter (`LoanOutRules.recallWindows`): winter 1 January to 1 February, summer 14 June to 1 September (FM27 observation for the winter opening, the owner's of 9 December 2026; the other dates carried over from the real English windows, to be checked in the game, said in the source). A loan is taken to end on 30 June, the season's end (all 45 of 2030/31's did; the imports do not carry a loan's end), so the June days of the summer window do not help a running loan, while a loan running in July and August meets the summer window's close on 1 September. The day the windows are judged on is the app's current game date, the day the advice already uses; a loan check exists only while the squads show him on loan, so the days between seasons need no rule of their own. Every date is shown as `AdvisorText.fullDay` shows days.

## Part 4: removing Offers

- The app: `Screen.offers`, its `AreaTab`, `OffersState`, `AppModel+Offers`, `OffersPresentation`, the three Offers views, the offers file in `Store` (no longer read or written; the file on disk is left alone), the mark code that clears a saved offer kind, the sample data, pictures and tests for them. Anything that led to Offers (a button or a notice) leads nowhere and goes; the builder lists each one found.
- The engine: the Offers advisor (`Offers.swift`, `OfferMeasures.swift`, `OfferTypes.swift`, `AdvisorText+Offers.swift`), its parameters and error sentences, and their tests, once nothing else uses them (this design's call: dead code otherwise). The builder checks every use first and keeps anything another advisor reads.
- Test counts in `CLAUDE.md` and the notes are updated, and `docs/notes/app.md`'s Offers section becomes a dated line saying it was removed and why (the owner: "it hasn't proved to be very useful", 9 December 2026).

## Constraints (from CLAUDE.md, binding)

- The engine decides, the app shows; every sentence in `Reporting/`; every tunable number in a `Parameter` with evidence and source; no silent defaults; exhaustive switches with no `default`; same inputs, same answer.
- No lazy stacks; every measure from `Theme`; the pictures looked at; the scroll check after a scrolling screen; nothing in a test, picture or sample run touches `~/Library/Application Support` or the real clipboard.
- The order at the end: optimized tests, pictures, offer to install, then (this is a large change to the app) the unoptimized run, then commit and push, then move `main`.
- The repository is public: no player data in it except test fixtures.

## Left to the builder

- The exact eleven positions of each preset.
- Where the code splits between files, following the project's patterns; the test names.
- The sample data for the pictures: a made-up loan club squad built from the engine's captures, under the test fixtures.

## Calls this design makes (the owner's to change)

- Tab name "Loan fit"; injured and banned players counted; the owner's loanees in a paste counted and marked; pasted squads not saved; formation and league remembered per club.
- The share table and the 5 CA close margin.
- A shared club with no shared position gives no P39 line.
- The windows' dates other than 1 January, and a loan ending on 30 June.
- Removing the engine's Offers advisor with the tab.
