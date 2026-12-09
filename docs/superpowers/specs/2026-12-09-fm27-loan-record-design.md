# Loan record: development on loan against development at home

9 December 2026. Design for a new screen and the engine work behind it.

## Intent

The Loans advice rests on FM24 research carried over to FM27: the match-points code, its 125-point step, the youth credit and the cut for playing below a player's established level. None of it has been measured in FM27. The owner wants to know, from his own save, how a player's development on loan relates to the loan's league and his playing time, compared with what it would have been at home. He cares about development, not about match points as such (9 December 2026).

The app has kept every import of a squad since 26 January 2030 (`SquadSnapshot`, 381 files by 2 July 2031), and those hold each player's ability, potential, 62 attributes, loan club and season statistics. The Loan record reads them and shows the comparison, month by month, in the app, where the owner makes loan decisions.

## Goals

- For every player-month, record where he was (on loan at a club in a league, or at home in a squad), his playing time, and his development: the change in current ability and in his attributes.
- Compare loan months with home months of players in the same circumstances (the **home baseline**), and show the difference by loan league and by playing time, with how many player-months and players sit behind each figure.
- Show each player's own months, so a figure can be traced to the players behind it.
- Keep a league for every loan club in every season, so promotions and relegations are right, and let the owner set it: once for the past from his sheet, and from now on from the Loans tab.
- Show the engine's reach estimate beside the home baseline, as the model's figure, for reference.

## Non-goals

- Estimating match points or testing the 125-point step directly. The owner set this aside.
- Changing the Loans advice from the results. That is a later decision, once there is enough data.
- Separating training's share of growth (training schedules are not in the snapshots).
- Youth matches: FMRTE's appearance counts are senior matches only, so a player at home in a youth squad shows no playing time.

## Anti-goals

- A figure shown without the number of player-months and players behind it.
- A verdict ("confirmed", "contradicted") the data cannot carry. The screen shows differences and counts; the owner and I read them.
- A comparison that mixes a loanee's months with months at another club (a loan that ended mid-season, a loan to the owner's own club) or counts a loaned-in player as a loanee.

## Constraints

- **The engine decides, the app shows.** The grouping, the baseline, the differences and every sentence are the engine's (a new advisor, `Advisors/LoanRecord.swift` or similar, and `Reporting/AdvisorText+LoanRecord.swift`). The engine reads no files: the app reads the snapshots and hands them over.
- **The app reads the snapshots** in its `snapshots` folder only (the save study moves duplicates and mis-dated imports to `snapshots-set-aside`, a sibling folder, so the folder read holds the good ones). Of several imports of one squad on one day, the highest order is the day's reading. Until now "the app never reads, thins or deletes a snapshot" (`docs/notes/app.md`). This design changes that to "reads, never thins or deletes". A snapshot that cannot be read is skipped and named once in a notice; it is never moved or deleted (the save study's set-aside folder is the study's, not the app's). Nothing in a test, a picture run or a sample-data run reads `~/Library/Application Support`: they read the snapshots the sample run writes to its temporary folder.
- **Speed.** 381 snapshots are about 50 MB of JSON. Reading them must not hold the main actor; the screen shows "Reading N imports…" until done, and the result is kept until the next import.
- **Privacy.** The repository is public. No club, player or league from the owner's save goes into it; the sample data's snapshots are made from the engine's captures.
- **No silent defaults.** A loan month whose club has no league for that season is shown as "league not set" and kept out of the league figures, not given a guessed league. A snapshot missing a required field is skipped with its name, not read as zero.
- The usual rules: every number in `EngineParameters` with evidence and source; each rule tested where it changes the outcome and where it does not; no lazy stacks; the scroll check passes; pictures looked at.

## The measures

- **Month.** A calendar month of game time. A player-month runs from his last reading in one month to his last reading in the next; a month with no reading of him at either end is not counted. A month in which he changed situation (a loan began, ended or moved clubs; he changed squad at home) is not counted, so every counted month has one situation.
- **Situation.** On loan: his `loanedTo` is a club other than the owner's (`settings.clubName`), with the club's league for that season. At home: not on loan, in the first team, U21 or U18. Loaned in (on loan to the owner's club): left out.
- **Development.** The change in current ability over the month, and the change in the sum of his 62 attributes. Potential is shown, not used: a change in potential in the month is flagged on his row, since FM moves potential and it changes the room he has.
- **Playing time.** Starts in the month, from the change in `StatsContainer.OverallClub.Starts`; minutes from `…Minutes` where present (from 24 June 2030). A season total that falls (a new season from 1 August, or a new club) starts a new count; the month that holds the fall is not counted for playing time.
- **Playing-time bands** (parameters, derived, to be tuned once data shows its spread): none (0 starts), some (1 to 2), regular (3 or more) a month.
- **Groups for the home baseline** (parameters, derived): age at the month's start, 18 and under, 19 to 20, 21 to 23, 24 to 25; room below potential at the month's start, under 10, 10 to 29, 30 or more; and the part of the season, in season (August to May) or off season (June and July). The baseline for a loan month is the average monthly development of home months in the same group, pooled over every month of the record, not matched to the same calendar month (my call: matched months would leave most groups under the minimum with about 1,100 home months; the season-part key keeps the summer apart). The difference is the loan month's development minus its baseline. A group with fewer than a minimum count of home months (parameter, derived, e.g. 10) gives no baseline, and the month is shown without a difference.
- **The reach estimate.** For each loan month, the engine's `Reach.estimate` of his season's growth at the month's start, divided by 12, shown beside the baseline. Not used in the difference.

## Leagues by club and season

- A new stored table, the **club leagues**: for each (club, season), a league from the league table. A season runs from 1 August (the Loans tab's `seasonStart`); a reading in July belongs to the season that starts in August, so a loan agreed in July counts towards the coming season.
- The Loans tab's "Loan club's league" menu sets the club league for the running loan's club and the current season (and still sets the loan's own league, as now).
- The Loan record lists every (club, season) the snapshots show a loan at, with the same league menu, so the owner can set or correct any of them.
- **The past from the owner's sheet.** The owner has filled in a sheet for the clubs of 2029/30 to 2031/32: a CSV file (comma-separated, a header row, UTF-8) with the columns `season`, `club`, `first seen`, `last seen`, `players`, `league`, written from the snapshots, so its club names are exactly the snapshots' `loanedTo`. The app reads such a sheet by a button on the Loan record ("Read leagues from a sheet…", a file chooser), using only `season`, `club` and `league`; a row naming a league not in the table, or a season not written as "2030/31", refuses the sheet and names the row. A row with an empty league is skipped; set values are replaced only by the sheet's non-empty ones; a club the snapshots never show is kept (harmless, and right if a later import shows it). Clubs match by exact text.
- **One store for a loan's league.** The club leagues replace the Loans entry's own `loanLeague`: a running loan's league is the club league for its club and the current season. The Loans tab's "Loan club's league" menu reads and writes the club league; a new loan at a club whose league is set for the season shows it at once; a correction on the Loan record is the Loans tab's too. Existing `loanLeague` entries become club leagues for the current season when the app first reads them. The Loans advice's rules do not change; only where it reads the league from.
- **New leagues in the league table.** The owner's loans include the National League North and South and leagues below them. The table gains "Enterprise National League North" and "Enterprise National League South", each at reputation 60 (derived: the research found no FM27 or FM26 figure for them, and the Tier 7 entry "below the National League (National League North or South…)" already stands for them at 60), and "below the National League North and South" at reputation 50 (derived, one step below; it is never offered by the advice). All three fall in Tier 7, where the advice still offers only `tiers.belowNationalLeague`, so the Loans advice does not change; they appear in the menus, and a running loan at such a club is measured against its own entry. `belowNationalLeague` is unchanged. Liga Portugal 2 is already in the table. A Scottish league for Kelty Hearts (2029/30), if the owner names one not in the table, is added the same way.

## The screen

A new tab under Transfers, **Loan record**, after Loans. In order:

```
Loan record
From 381 imports, 26 Jan 2030 to 2 Jul 2031. 412 loan months and 1,108 home months counted.

By league                    Months  Players  Ability a month  At home, same group  Difference
Sky Bet League One               48       6        +0.9               +0.4            +0.5
Sky Bet League Two               97      11        +0.8               +0.5            +0.3
Enterprise National League       61       7        +0.6               +0.5            +0.1
…
League not set                   12       2        (not counted)

By playing time on loan      Months  Players  Ability a month  At home, same group  Difference
Regular (3 or more starts)      …
Some (1 to 2)                   …
None                            …

[the same two tables for the sum of attributes, behind a choice: Ability | Attributes]

Club leagues                 [Read leagues from a sheet…]
2030/31 · Barnet             [Sky Bet League One ▾]
…

Players
Name · 19 · on loan 2 spells                         (opens his months)
   Sep 2030  Barnet (League One)  4 starts  +1 ability  +3 attributes  baseline +0.5  reach +0.8
   …
```

Each figure has its count beside it. Headings and labels are Core's plain labels; every sentence (a figure's note, a month left out and why) is the engine's. The player panel (Squad) gains one line for a player with loan months: his average difference on loan and the number of months, linking to his rows here.

## Approaches

1. **(Chosen) The app reads the snapshots it already keeps, the engine builds the record.** 17 months of history from the first day, and nothing new to store but the club leagues.
2. **The app keeps its own monthly record from now on.** No change to the snapshot rule, but nothing before today: the 60 loan spells already seen would be lost.
3. **The save-study tool writes a report and I write it up.** Quickest, but nothing in the app, and the owner judges by what the app shows.

The owner chose the app (9 December 2026), and the home baseline from players who stayed in the same months, grouped by age and room to potential, with the reach estimate beside it.

## What the owner decided

- Development against loan league and playing time, against development at home; match points set aside.
- Shown in the app; the home baseline from home months of players in the same group; the reach estimate beside it.
- Leagues by club and season, filled by him: the past from his sheet, the future from the Loans tab.

## Left to the builder

- The names of types and files, and how the reading is split between Core and the engine, inside the constraints.
- The exact wording of sentences and the screen's layout within the sketch and the Tactics board look.
- How the read result is cached and when it is thrown away (at the latest, at the next import).
- The sample data: snapshots written by the sample run (it imports more than once, or writes a few dated imports from the captures) with at least one loanee in two leagues and home players in the same group, so every section shows; the owner's own data never.
