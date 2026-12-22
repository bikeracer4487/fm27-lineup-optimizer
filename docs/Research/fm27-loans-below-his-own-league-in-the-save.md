# Loans below a player's own league in the owner's save, and a growth estimate

Measured on 22 December 2026 (real time) from the squad imports the app keeps of the owner's FM27 save at Oxford City. Label: **(s)**, measured in the owner's own save. The owner asked whether anything shows that leagues too weak for a player hold his growth back, since Loan candidates ruled out many clubs for it and he had been lending players to such leagues for the starts.

It follows `fm27-loans-by-league-in-the-save.md` (D2), whose record ended on 1 July 2032 and held six loans below a player's own league. "His own league" is, as there, the league whose line his ability had reached at the loan's first reading.

## The answer in brief

- **One level below his own league did not hold players back.** 30 such loans grew 0.05 ability a month more than loans at his own league (se 0.13).
- **It was the starts that made up for it.** Loans to leagues the app called too weak gave 3.9 starts a month, against 2.9 at his own league. Per start they grew him less.
- **Two or more below looks worse:** at equal starts 0.3 to 0.4 a month less than his own league (se about 0.2 for two below, 12 loans; 0.4 for three, 4 loans).
- **One level above is still best:** +0.28 a month (se 0.13, 36 loans). Since summer 2032 alone it is +0.14 (se 0.21).
- **What a start is worth moves with the league:** 0.18 ability at his own (se 0.03), and 0.05 more or less for each level (se 0.02), up to 4 starts a month.

## What was measured

- **The record:** 1,056 snapshot files, 26 January 2030 to 3 January 2034, read with the app's own Loan record code: 26,016 daily readings, 3,280 months, 1,347 on loan.
- **Months** as in D2: on loan, August to April. A loan club's league is what the owner entered for that season. Seven clubs of 2032/33 have none and are left out, as are the two that D2 leaves out.
- **Loans abroad are counted this time,** placed by the middle of their reputation band. D2 left them out.
- **Checked against D2:** the same months to July 2032 give D2's table exactly (25, 93, 170 and 9 months; +0.24, +0.56, +1.01, +0.56).
- **Fits:** least squares of a month's growth, allowing for age, room, injury and calendar month; standard errors allow for one player's months moving together.

## 1. By league, players of 84 and up

The groups are the app's rule until this day: "too weak" is below the fallback, which is his own league, or the Championship for a Premier League player. So for a Premier League player "one below" here is League One. Section 2 counts from his own league throughout.

| Loaned to | Loans | Months | Starts a month | Loans averaging 3 or more | Ability a month | Against the fallback | The same, at equal starts |
|---|---|---|---|---|---|---|---|
| The league aimed at (one above) | 36 | 230 | 3.2 | 61% | +1.01 | +0.28 (se 0.13) | +0.21 (se 0.12) |
| The fallback (his own) | 49 | 266 | 2.9 | 51% | +0.66 | — | — |
| Called too weak, all | 46 | 269 | 3.9 | 78% | +0.72 | −0.04 (se 0.11) | −0.13 (se 0.12) |
| — one below | 30 | 180 | 3.6 | | +0.81 | +0.05 (se 0.13) | −0.00 (se 0.13) |
| — two below | 12 | 74 | 4.4 | | +0.59 | −0.24 (se 0.24) | −0.44 (se 0.21) |
| — three or more below | 4 | 15 | 4.1 | | +0.33 | −0.18 (se 0.34) | −0.32 (se 0.43) |

- Of the loans called too weak, those averaging 3 or more starts grew 0.83 a month (36 loans), the others 0.18 (10).
- In England those loans leaned worse (−0.20, se 0.12); abroad they leaned better (+0.30, se 0.23).
- Each player against himself: too weak −0.14 (se 0.15), one above +0.15 (se 0.16).
- Under 84 the league made no clear difference (−0.04 a level at equal starts, se 0.21).

## 2. What a start is worth, and the estimate

A month's growth fitted on starts (up to 4) and on starts times the league's level against his own (from two below to one above; none for players under 84), over 968 months:

| | Ability | se |
|---|---|---|
| Each start at his own league | 0.18 | 0.03 |
| Each start, for each level above or below | 0.05 | 0.02 |

This fitted slightly better than a league effect that is the same whatever he starts. So a start is worth about 0.23 a level above, 0.18 at his own league, 0.13 a level below and 0.08 two or more below. Four starts a level below are worth about the same as three at his own league.

What is left of a month's growth is the player's own: −0.29 up to 18 and −0.66 from 19 (se 0.13 and 0.11), and 0.029 for each point of room below his potential (se 0.004).

**The estimate** for a loan is that month, never below nothing, times the months of the loan's games, and never past his potential.

**Tested on loans it had not seen.** Each player's months were predicted from a fit without him, over the 134 loans of four months or more. The growth expected and seen had a correlation of 0.64, and a loan was out by 3.2 ability on average (4.0 if every loan were given the average growth). In four equal groups:

| Expected a month | Seen a month |
|---|---|
| 0.23 | 0.32 |
| 0.66 | 0.55 |
| 1.07 | 1.13 |
| 1.62 | 1.53 |

## 3. Staying, on the same terms

The owner asked the same day for a club to be ruled out only when a player would likely grow less there than by staying. So the months at home (August to April) were set against the loan estimate for the same age, room and starts, each start at 0.18:

| At home in | Months | More a month than the loan estimate |
|---|---|---|
| The first team, from 19 | 913 | +0.25 (se 0.04) |
| The U21s, to 18 | 219 | +0.23 (se 0.11) |
| The U21s, from 19 | 45 | +0.13 (se 0.10) |
| The U18s (all but 3 months at 17 or under) | 253 | +0.75 (se 0.13) |

- The estimate for staying adds 0.25, 0.2 and 0.75. An 18-year-old in the U18s is taken as one in the U21s.
- May at home grew players as other months did (+0.67, 199 months); June did not (+0.05, 150 months). On loan May gave +0.32, mostly without starts.
- **Tested from a day in the season:** each player who stayed, from his last reading before 10 January to the end of May, at the starts he had had so far that season (92 players' seasons; the numbers above were fitted on these months too, so this is a check of the method and not of new data). Correlation 0.64, out by 1.9 on average. In four equal groups, expected 0.4, 2.0, 3.2 and 6.3; seen 0.4, 2.0, 2.5 and 5.7. From the end of October (81): correlation 0.77, out by 2.7.

## What this cannot say

- **Who went where was chosen,** by the owner and the clubs. A player lent below his league may have been one who was not growing, or one a club had promised a place.
- **The estimate knows the group, not the man.** It does not know that a player has stalled, and it is out by about 3 ability on a loan.
- **Two or more levels above** has four loans, so it is not measured.
- **The playing time agreed** (Important Player, Star Player) was not tested here.
- **Starts are taken as known.** In the app they are themselves an estimate, not yet compared with what a loaned player went on to play.

## What it suggests for the app

P54 in `docs/notes/proposed-changes-from-research.md`, which the owner took up the same day and then took further: growth alone, against staying.
