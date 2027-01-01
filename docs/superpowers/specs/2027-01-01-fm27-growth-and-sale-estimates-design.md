# Growth and sale estimates from the 2034/35 review: design

1 January 2027. The owner's choices on P57 to P62 (`docs/notes/proposed-changes-from-research.md`), made the same day on the evidence of `docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md` (D5 below).

## Why

The owner loans many young players out and sells those who will not make his team. He asked for three things the app does poorly today:

- **Predict growth on loan against staying.** Last season's loans grew three quarters of what the app expected, because it counts room below potential without limit and ignores Professionalism.
- **Loan to the right leagues,** weighing the extra playing time a lower league gives against what a start there is worth.
- **Time a sale.** Keep a player who is not in the plans only while a further season adds more to his value than his wage costs.

## Goals

1. Loan candidates ranks bids, and rules clubs out, by an estimate that is out by about 2.9 ability a season on seasons unseen, against 3.5 now.
2. A young player's reach no longer runs high for players with a lot of room.
3. A player who has stopped rising for six months is judged finished only when he has little room left.
4. The Loans tab shows a loan that has gone flat while it can still be acted on.
5. Player Removal says, for a player who is not in the team, whether another season is likely to pay. It informs; it does not change the advice (the owner's choice).
6. The app starts keeping what it expected of each loan, so next summer its playing-time estimate can be checked.

## Not goals

- No new screen or tab. Every change is a number, a line or a mark on a screen that exists.
- No import of value from FMRTE: it gives none (the owner).
- No change to the Loans advice's aim and fallback, its bar of 3 starts a month, or the rule that a player of 17 or under stays in the U18s.
- No advice to recall a flat loan. It is marked, and the owner decides.
- No fitting inside the app. The numbers are fixed parameters with their evidence, as every other rule's are.

## What would make it a failure

- A figure shown as if measured where it is a fit to other clubs' players. The sale sum says what it rests on every time.
- The sale sum shown for, or read as advice to sell, a player in the first or second eleven or needed as cover. Such a player earns his wage on the pitch (the owner: Bailey Westbrooke is a net cost by the sum and his second-string left-centre midfielder, and must not be put up for sale by it).
- The sale sum changing who is sold. It is shown, and the owner decides: a sale cannot be undone, and the values are not yet checked against his own players.
- The same inputs giving two different lineups or lists: every new sum runs in a fixed order.

## Constraints (the project's)

- Every number lives in `EngineParameters` with an evidence label and a source. `EngineParameters` stays at or under 1 KB, so new numbers go inside rule sets that are already parameters (`loanOutRules`, `growthRules`) rather than as new parameters.
- No silent defaults. A missing attribute is an error naming the player; a missing optional column gives a sentence, never an assumed value.
- Every rule has a test where it changes an outcome and a test where it does not.
- Every sentence is the engine's. Views hold layout only, and every switch over a changed enum stays exhaustive.
- Money is shown in US dollars only.
- A screen is not done until its pictures have been looked at.

## Approaches

- **Chosen: fixed numbers in the engine, built in one pass in the order the parts depend on each other.** The owner chose one design and one plan. The two estimates and the stall come first (P58, P60, P57), since the rest read them; then the Loans mark (P59), the kept expectations (P62) and the sale sum (P61).
- **Two rounds, estimates then screens.** Offered and declined: it would have put the estimates in his hands sooner, at the cost of a second design.
- **The app re-fits its estimates from its own record each season.** Turned down: the engine reads no files and the same inputs must always give the same answer; a fit that moves with every import would make last week's advice impossible to reproduce. The numbers are measured again when a season is complete, as now.

## The six changes

### 1. Season growth counts room to 50 (P58)

- `Reach.estimate`'s growth for a season is the share for his age, times the Professionalism factor, times his room. The room becomes the lower of his room and `GrowthRules.roomCounted`, 50. The shares (0.55, 0.46, 0.20) stay.
- Each later season in `bySeason` counts the room left at its start, limited the same way.
- Label: FM27 measured. Source: D5 section 8 (room past about 50 added nothing to a season; the app ran 1.4 too high on 346 seasons).
- Words: `reachWorking` adds, only for a player with more than 50 points of room, "Only 50 points of his room are counted: in your save more room than that did not add to a season."

### 2. Stalled only with 20 points of room or less (P60)

- `Growth.trend` today calls a player `.stalled` when he is 24 or under, below his potential, has not risen for six months of play and sits at or above a cap. It gains one more condition: his room is `GrowthRules.stallRoomAtMost`, 20, or less.
- A player who meets every other condition with more room is `.paused(since: Day)`, a new case of `GrowthTrend`.
- A paused player keeps his estimate: `Reach.estimate` gives him his ceiling and growth as for any player, and carries `pausedSince`.
- Words (`AdvisorText+Development`): "His growth has paused: no rise in his readings since 7 May 2035. In your save three in four such players with more than 20 points of room rose again within a year." The stalled sentences are unchanged.
- Everything that reads a stall reads it as now, so a paused player is no longer treated as finished by Player Removal, the squad plan, the last-loan rule or the Loans advice's stalled sentence.
- The Loan record's own "stalled" months are a record of what happened and do not change.
- Label: derived from FM27 measured. Source: D5 section 8 (12 of 16 with more than 20 points of room gained 3 or more in the next year; 5 of 17 with 20 or less).

### 3. The loan and staying estimate (P57)

`LoanCandidates.growth` and `LoanCandidates.staying` (`Advisors/LoanGrowth.swift`), which only Loan candidates reads.

A month's ability is the sum of:

| Part | Value |
|---|---|
| On loan, aged 19 or over | −0.64 |
| Aged 18 or under | +0.25 |
| Each point of room, counted to 40 | +0.036 |
| Each point of Professionalism above 13 (below 13 takes it off) | +0.056 |
| Each start, up to 4 a month, at his own league or at home | +0.19 |
| The same on loan, for a league above (one) or below (to two) | ±0.067 |
| At home in the first-team squad | +0.18 |
| At home in the U21s | +0.02 |
| At home in the U21s, aged 17 or under | +0.63 |
| At home in the U18s, aged 17 or under | +1.01 |

- A month is never below nothing or above the room he has left.
- **The season is worked a month at a time.** Each month counts the room left after the months before it. A part month at the end counts in proportion. His age group is the one he is in when the estimate is made.
- A player of 18 or over in the U18 squad is taken as one in the U21s, as now.
- For a player under 84, whose loans showed no league effect, a start is worth 0.19 whatever the league, as now.
- Professionalism is read from the player. One without it is an error naming him (`RatingError.missingAttribute`), shown on his bids as the other errors there are.
- Nothing else about Loan candidates changes: the starts it expects, the months, the rule that a club is ruled out when he would likely grow less there than by staying.
- Label: FM27 measured. Source: D5 section 6 (2,918 months of 208 players; each season predicted from the other five, out by 2.9 against 3.5).
- Words: the sentences that state the two estimates (`loanGrowth`, `loanStaying`) keep their shape. Where they name what a start is worth they use the new figure.

### 4. A flat loan is marked (P59)

- `GrowthContext` gains, for each player with readings, the day since which he has not risen and the days of play since then (June and July not counted, as for a stall). It is the same reckoning the Loan record uses for its months.
- A running loan's `LoanCheck` carries a flat spell when the player is 23 or under, below his potential, and has gone `GrowthRules.flatSpellDays`, 60, or more days of play without a rise. It carries the recall timing with it, whether or not he is behind on starts.
- It is a mark, not a state: "on course" or "behind" is judged on starts as now.
- Words on his row of the Loans tab: "No rise in his ability for 74 days of play, since 12 October. In your save a player who had gone two months without one rose in the following month one time in five." Then the recall line that a loan behind its starts already has.
- The rest of his season: "At that rate he is likely to gain about 1 more by the end of April." The rate is `flatSpellMonthly`: 0.25 a month from 60 days, 0.15 from 150 (D5 section 8), over the months left to 30 April.
- The mark is a caution in the row's colours, as "behind" is. No new colour.
- Label: FM27 measured. Source: D5 section 8.

### 5. What Loan candidates expected is kept (P62)

- Each time Loan candidates rates its bids, the app keeps, for every bid it could give a growth figure, a `LoanExpectation` by player and club: the starts a month expected (when the squad had been fetched), the growth expected over the loan, the growth expected from staying, the months, and the day. A later rating of the same club's bid for the same player replaces it. They wait in the loans file.
- They are kept when the bids are rated, not when the loan shows, because the bids file is read again whenever the app comes to the front: by the refresh that shows the loan, the bid may be gone (this design's call, after the review).
- When a refresh first shows a player at a loan club (the moment his loan entry gets its club and day), the waiting expectation for that club becomes the loan's, with his ability at that first reading, and his other waiting expectations are dropped. The club is matched by its name as the bids file gives it, compared as player and club names are elsewhere.
- A waiting expectation more than 120 days old is dropped.
- A loan's expectation is kept by player and club-season beside the club leagues, and never cleared, so a loan that has ended can still be checked.
- No bid found means nothing is kept and nothing is shown.
- The Loan record shows it on the player's loan: "Loan candidates expected 3.4 starts a month and +9 ability over the loan. He has had 3.9 a month and +7 so far." Past loans read "He had 3.9 a month and +7."
- **What he has had** is counted from his first reading at the club to his last there: the rise in ability between the two, and his starts for the club over the months between them, counted as the Loans tab counts a running loan's months. It is not the Loan record's counted months, which leave out any month with a gap (this design's call).
- The sample data gains an expectation for one of its loans so the picture shows the line.

### 6. Whether another season pays (P61)

A new part of the engine, `SaleOutlook`. It is information: nothing reads it to decide anything (the owner's choice of 1 January 2027, "show it only, for now").

**Who it is shown for.** A player of the club's own, here or out on loan, of 27 or under, who is one of these:

- a young player Player Removal is growing to sell;
- a player of 24 to 27 who is in neither eleven.

**Never** for a player in the first or second eleven, one getting his matches here, one Player Removal records as needed for cover, or a young player worth developing for the team. Player Removal's own reading of each decides, so the two cannot disagree. When a player drops out of the elevens and is not cover, the sum appears for him.

**The value** of a player, in dollars, from the owner's 102 screenshots (D5 section 10):

    ln value = 9.1812 + 0.0326 × ability + 0.0203 × potential
               − 0.1029 × (age − 23) + 0.0103 × (age − 23)²
               + 0.8582 × ln(world reputation ÷ 3000)

- Each point of ability he gains is taken to raise his reputation by 1.03% (the owner's own record, D5 section 10).
- **Given only where it was measured:** the club's league is the Premier League and money is in dollars (the wage limit's own test), his ability is 100 or more, he is 27 or under, his world reputation is in the import (FMRTE's `WorldReputation` column, which the owner's layout has), and the value comes to $160M or less. Anywhere else there is no sum, and where the reason is a missing column a sentence says so.
- Label: FM27 observation.

**The sum** for the coming season:

- **Expected growth:** his estimate for next season (`ReachEstimate.nextSeasonGrowth`, after change 1). A stalled player's is nothing.
- **Points to pay his way:** the growth at which his value a year on, a year older, equals his value now plus a year of his wage.
- **The change in value** at the expected growth, and the same less his wage.

**What it changes.** Nothing in the advice. Who is grown for a sale is decided as now (5 points expected, or 5 gained in the past year: the owner's rule of 30 December 2026). Every reader of that (Contracts, the Loans tab, the planner, the last-loan rule) is untouched.

**Words** on Player Removal, under the player:

- Pays: "Keeping him another season should pay: about 8.5 points expected, 4.3 needed. His value would rise by about $2.0M, $1.6M after his wage (this tool's estimate, from 102 players' values in your save)."
- Does not: "Another season is not likely to pay: about 2.3 points expected, 5.7 needed for a year of age and $1.7M in wages. His value would fall by about $1.5M after his wage (this tool's estimate, from 102 players' values in your save)."
- Not worked out for want of the column: "His world reputation is not in the import, so what another season is worth is not worked out."

The same lines show wherever Player Removal's reasons for him are shown (the player panel among them).

## What stays the builder's to settle

- Where each new number sits inside `loanOutRules` and `growthRules`, and the names of the new fields.
- How a saved loans file without expectations is read (as one with none).
- Whether the flat spell rides on `GrowthContext` or is worked out beside it, provided the Loans advice and the Loan record count days the same way.
- Whether a player out on loan has kept readings to count from. If he has not, the kept snapshots give them, as they give the Loan record its months.
- Which pictures can show the sale sum. The sample squad is not in the Premier League, so the sum does not apply to it; if no picture can show the lines, a test holds each sentence and the closing report says the lines were not seen in a picture.
- The order of tests and commits.

## What is checked at the end

- The engine's suite and the app's optimized suite pass with no warnings, and the counts in `CLAUDE.md` are brought up to date.
- Pictures looked at: Loan candidates, the Loans tab with a flat loan, the Loan record with an expectation, Player Removal.
- On a copy of the owner's data: how many bids change rank on Loan candidates, who is no longer called stalled, which loans would have been marked flat last season, the sale sum for the players of D5's section 10 table against that table, and that no player in either eleven or needed for cover is shown one (Bailey Westbrooke among them).
- The notes for each area, the history and the plans list are brought up to date, and the decisions that changed during the build are listed.

## Still open after this

- The value fit rests on other clubs' players on one day. A dozen of the owner's own players' values from the game would show how far it is out for his squad. Once it is checked, whether the sum should decide who is grown for a sale can be asked again; if so, the owner's rule of 30 December 2026 (last year's growth counts) has to be weighed against it, and every reader of "growing to sell" must take the same test.
- Contract length is not in the fit.
- The room limits (40 a month, 50 a season) were chosen after seeing 2034/35. The loans of 2035/36 are the clean check, and change 5 is what will make the playing-time half of that check possible.
