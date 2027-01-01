# Growth at home and on loan in the owner's save, January 2030 to July 2035

Measured on 1 January 2027 (real time) from the squad imports the app keeps of the owner's FM27 save at Oxford City. Label: **(s)**, measured in the owner's own save. The owner asked how the players loaned out in 2034/35 grew against what was expected, and then how the players who stayed grew, allowing for as much as the record holds. The aims he gave: predict growth on loan and at home more accurately, loan to the right leagues, decide correctly between a loan and staying given the playing time each offers, and build a picture of the growth curve good enough to time a sale.

It follows `fm27-development-in-the-save.md` (D1), `fm27-loans-by-league-in-the-save.md` (D2), `fm27-loans-below-his-own-league-in-the-save.md` (D3) and `fm27-loans-below-enterprise-north-south-in-the-save.md` (D4). "His own league" is, as there, the league whose line his ability had reached (128 Premier League, 116 Championship, 105 League One, 95 League Two, 84 National League).

## The answer in brief

- **Last season's loans grew three quarters of what the app expected.** The 46 full-season loans gained 11.2 ability each against 14.7 expected. Playing time was not the cause: they averaged 4.0 starts a month.
- **The app counts too much room.** A month's growth rises with room below potential up to about 40 points and hardly at all beyond. Last season's loanees had far more room than any earlier group, so the fault showed.
- **Professionalism counts and the loan estimate leaves it out.** Each point is worth about 0.06 ability a month, at home and on loan alike.
- **With those and two smaller changes the estimate is out by 2.9 ability a season instead of 3.5,** tested on seasons it was not fitted on, and by 3.1 instead of 4.5 on last season's loans.
- **Where a player is matters in this order.** To 17, the U18s beat every loan. At 17 the U21s are about level with a loan at his own league. From 18 the U21s are the worst place: any loan with starts beats them. A place in the first-team squad is worth about as much as a loan a league below even with no starts.
- **The league matters as before.** At equal starts a league above his own is worth 0.25 a month more, one below 0.14 less, two or more below 0.27 less. Only 7 of last season's 71 loans went a league above; 27 went below.
- **Lower leagues give more starts, but not enough to make up for it.** Loans two below gave 4.4 starts a month against 3.2 at his own league, and still grew players less.
- **The growth curve is simple.** To 23 a player closes about 27% of his remaining room each season, whatever his age. At 24 to 26 it is about 15%. From 27 nothing.
- **A flat spell is the best warning.** After two months without a rise in season, the chance of one in the next month falls from 76% to 19%.
- **A first answer on selling.** From 102 transfer values the owner read off the game (section 10): a point of ability adds about 3% to a player's value and a year of age takes 18% off at 18, 11% at 22 and 7% at 24. To hold his value through a season a player must gain about 4 to 5 points at 18 to 20, 3 at 22 and 2 at 24, and more to pay for his wage. From 24 the average player no longer does.

## What was measured

- **The record:** 1,471 snapshot files, 26 January 2030 to 14 July 2035: 38,413 daily readings of 252 players of the club's own. Players loaned in are left out.
- **A month** is the app's Loan record month: from a player's last reading in one calendar month to his last in the next, in one place throughout. 4,776 months: 2,116 on loan and 2,660 at home.
- **In season** is August to April for fits that hold loans, and August to May for home alone, since May grows players at home (+0.75) and not on loan (+0.43). June gives almost nothing anywhere.
- **Starts** are FMRTE's senior starts, so a U18 or U21 player shows none for youth matches. Youth matches are not in the record at all.
- **Exact age:** FMRTE gives age in whole years. A birthday shows as the day the age rises between two imports, and was found for 190 of the 252 players, usually to within four days. Fits marked "exact age" use it.
- **Standing** is a player's ability less the mean of the eleven best abilities in the first-team squad that day (110 in early 2030, 160 in 2034/35).
- **Allowed for at home:** age, room, Professionalism, Ambition, Determination, Natural Fitness, squad, starts, substitute appearances, injury, goalkeeper or not, morale, jadedness, sharpness, standing, whether he had gone six months without a rise, position familiarity gained in the month, calendar month and season.
- **Fits** are least squares on a month's growth, with standard errors (se) that allow for one player's months moving together.
- **Scratch tools, not kept:** Python reading the snapshots directly, as for D2 and D3.

## 1. The loans of 2034/35 against what the app expected

71 loans of 68 players. Two estimates are the app's: the loan estimate Loan candidates uses (D3), given here the starts each player went on to get, and the season estimate behind a young player's reach.

| Loans | Number | Grew | Loan estimate | Season estimate |
|---|---|---|---|---|
| Full season (8 months or more) | 46 | +11.2 | +14.7 | +15.6 |
| Part season (3 to 8 months) | 20 | +5.9 | +5.9 | not comparable |

Of the 46, 19 landed within 3 points of the loan estimate, 22 fell further short and 5 beat it by more. They averaged 4.0 starts a month; four fell under 3, none under 2.7.

| Full-season loans | Number | Grew | Loan estimate | Season estimate |
|---|---|---|---|---|
| Aged 17 | 15 | +10.5 | +18.2 | +18.3 |
| Aged 18 | 18 | +12.7 | +16.1 | +16.9 |
| Aged 19 and over | 13 | +10.0 | +8.9 | +10.7 |
| Room of 40 or less | 16 | +7.8 | +8.6 | +8.7 |
| Room of 41 to 60 | 15 | +13.1 | +15.5 | +15.8 |
| Room over 60 | 15 | +13.0 | +20.4 | +22.7 |
| Professionalism 9 or less | 9 | +7.2 | +15.4 | +11.5 |
| Professionalism 10 to 12 | 11 | +9.5 | +13.8 | +11.9 |
| Professionalism 13 or 14 | 9 | +12.6 | +15.2 | +17.0 |
| Professionalism 15 or more | 17 | +13.7 | +14.8 | +19.4 |

The furthest from the loan estimate:

| Short | Club | Grew | Expected | Ahead | Club | Grew | Expected |
|---|---|---|---|---|---|---|---|
| Nicky Loizou | Wycombe | +2 | +18 | Ashley Archer | Horsham (half season) | +18 | +5 |
| Lukas Ulrich | Bedford | +1 | +16 | Èric Forns | Espanyol | +17 | +9 |
| Xavier Hurel | Chester | +4 | +18 | Martin Horner | Sampdoria | +11 | +3 |
| Nathan Wright | Alfreton | +4 | +17 | Matt MacDonald | Crewe | +21 | +15 |
| Marcão | Hartlepool | +8 | +21 | Berk Altınay | Lausanne | +20 | +14 |

- **Eleven of the 47 loans with enough monthly readings went four months or more without a rise** while starting 3 or more a month. Loizou rose 2 points in September and never again in 30 starts; Ulrich rose once in 42. Earlier seasons had 33 such loans in 77.
- **Rafe Robesten gained 15 at Wycombe** in the season Loizou gained 2 there.
- **Ismael Ceballos** gained 1 in half a season without a game at Thun, then 8 at Daegu in 16 starts.
- **Where they went,** by ability at the loan's first reading: 7 loans a league above his own, 24 at it, 22 one below, 5 two or more below and 10 of players under 84. Three clubs have no league entered: Carshalton, JUV and Derry City.

## 2. Growth at home, with everything allowed for

### Plain figures

Months at home, August to May:

| Where | Age | Months | Players | Mean ability | Mean room | Ability a month |
|---|---|---|---|---|---|---|
| U18s | 16 and under | 334 | 81 | 59 | 49 | +1.66 |
| U18s | 17 | 47 | 13 | 72 | 28 | +1.96 |
| U21s | 16 and under | 236 | 55 | 80 | 60 | +1.64 |
| U21s | 17 | 85 | 33 | 79 | 47 | +1.09 |
| U21s | 18 | 52 | 14 | 89 | 30 | +0.56 |
| U21s | 19 to 20 | 51 | 12 | 93 | 29 | +0.22 |
| First team | 18 | 45 | 11 | 123 | 33 | +1.09 |
| First team | 19 to 20 | 282 | 29 | 130 | 22 | +0.85 |
| First team | 21 to 23 | 477 | 48 | 130 | 16 | +0.52 |
| First team | 24 to 26 | 405 | 36 | 121 | 12 | +0.23 |
| First team | 27 to 29 | 138 | 10 | 113 | 14 | −0.03 |

### Room: it stops counting at about 40

Ability a month at home by age and room (months in brackets; groups under 8 months left out):

| Age | Room 1 to 10 | 11 to 20 | 21 to 30 | 31 to 40 | 41 to 50 | 51 to 60 | 61 to 80 | 81 and over |
|---|---|---|---|---|---|---|---|---|
| 16 and under | 0.67 (12) | 0.87 (23) | 1.46 (28) | 1.54 (69) | 1.62 (107) | 1.70 (89) | 1.86 (202) | 1.68 (40) |
| 17 | 0.30 (10) | 2.10 (10) | 1.59 (22) | 1.79 (33) | 1.12 (34) | 1.54 (13) | 1.33 (15) | |
| 19 to 20 | 0.36 (76) | 0.76 (84) | 0.89 (70) | 0.98 (61) | 1.17 (29) | 0.31 (13) | | |
| 21 to 23 | 0.21 (146) | 0.60 (161) | 0.85 (82) | 0.77 (43) | 1.00 (23) | | | |
| 24 to 26 | 0.21 (164) | 0.30 (116) | 0.39 (64) | | | | | |

The same on loan, August to April:

| Age | Room 1 to 10 | 11 to 20 | 21 to 30 | 31 to 40 | 41 to 50 | 51 to 60 | 61 to 80 |
|---|---|---|---|---|---|---|---|
| 17 | 0.23 (13) | 0.67 (18) | 1.00 (76) | 1.60 (87) | 1.62 (74) | 1.35 (55) | 1.63 (46) |
| 18 | 0.00 (16) | 0.31 (42) | 0.73 (132) | 1.34 (80) | 1.59 (71) | 1.63 (68) | 1.65 (65) |
| 19 to 20 | 0.00 (17) | 0.54 (93) | 0.66 (119) | 0.93 (90) | 1.07 (58) | 1.12 (32) | 1.32 (31) |
| 21 to 23 | 0.09 (44) | 0.56 (52) | 0.52 (86) | 0.98 (52) | 1.30 (33) | 1.54 (24) | |

Fitted at home with everything else allowed for: +0.024 ability a month for each point of room up to 30 (se 0.004), +0.013 from 30 to 60 (se 0.005) and nothing above 60 (0.001, se 0.008). Growth tops out at about 1.6 to 1.9 a month.

### What else counted at home

2,143 months of 193 players aged 29 and under:

| | Ability a month | se |
|---|---|---|
| Each point of Professionalism | +0.061 | 0.013 |
| The same, U18s and U21s only | +0.088 | 0.016 |
| The same, first team only | +0.024 | 0.014 |
| Each point of Ambition | +0.018 | 0.009 |
| Each point of Determination | −0.017 | 0.008 |
| Each point of Natural Fitness | +0.001 | 0.009 |
| Each first-team start, up to 4 (first team only) | +0.14 | 0.02 |
| Each substitute appearance | −0.03 | 0.02 |
| Injured on every reading of the month | −0.88 | 0.14 |
| The same, U18s and U21s | −1.81 | 0.15 |
| Goalkeeper | −0.24 | 0.11 |
| Six months without a rise before the month | −0.26 | 0.06 |
| Each point of morale | +0.015 | 0.009 |
| Jadedness, each 100 | +0.003 | 0.025 |
| Standing, each 10 points nearer the first eleven (starts held equal) | +0.02 | 0.04 |
| A point of position familiarity gained | +0.003 | 0.020 |

- **Ambition and Determination cancel out,** as in D1. Natural Fitness, jadedness, standing and learning a position show nothing.
- **A start is worth more to the young:** 0.24 a month at 20 and under (se 0.03), 0.16 at 21 to 23 (se 0.02), 0.13 from 24 (se 0.03).
- **It flattens at three to four starts.** Against a month with none, for players of 23 and under: 1 start +0.25, 2 +0.47, 3 +0.63, 4 +0.67, 5 +0.84, 6 or more +0.80.
- **A substitute appearance added nothing here.** D1 had it at half a start on two seasons; the longer record does not bear that out.
- **The goalkeeper figure is the youth squads'.** In the first team it is 0.01.
- **No season stands out** once the rest is allowed for (between −0.03 and +0.15 against 2029/30, se 0.10), so the club's rise through the divisions did not by itself change how the youth squads grew.
- **U18s against U21s, same age, room and Professionalism:** the U21s grew 0.26 a month less at 16 and under (se 0.12) and 1.0 less at 17 (se 0.17). The likeliest reason is youth matches, which the record does not hold.

## 3. A loan against staying, on equal terms

One fit over home and loan months together, August to April, players of 26 and under with starts known: 3,351 months of 225 players. Each place is set against a loan month with no start, at the same age, room and Professionalism.

| | All players | Each player against himself |
|---|---|---|
| In the first-team squad | +0.35 (se 0.10) | +0.22 (se 0.13) |
| In the U18s (17 and under) | +0.74 (se 0.17) | +0.79 (se 0.19) |
| In the U21s | +0.30 (se 0.11) | +0.46 (se 0.12) |
| Each first-team start at home | +0.11 (se 0.025) | +0.08 (se 0.025) |
| Each start on loan, at his own league | +0.16 (se 0.023) | +0.17 (se 0.026) |
| The same, for each league above or below | ±0.045 (se 0.015) | ±0.07 (se 0.018) |

The U21s' figure hides the ages. With exact age, each against a loan month with no start for a player of 19 or over:

| Age | U18s | U21s | First-team squad | On loan |
|---|---|---|---|---|
| 16 | +0.65 (se 0.47) | +0.43 (se 0.46) | | |
| 17 | +1.36 (se 0.33) | +0.45 (se 0.33) | | +0.18 (se 0.25) |
| 18 | | +0.39 (se 0.17) | +0.44 (se 0.19) | +0.21 (se 0.10) |
| 19 and over | | −0.02 (se 0.13) | +0.36 (se 0.11) | 0 |

In that fit a loan start is worth 0.16 (se 0.025) and a first-team start 0.12 (se 0.027).

- **At 17, the U18s beat a loan.** Over the 480 months of players between their 17th and 18th birthdays, the U18s stood 1.19 a month above a loan with no start (se 0.28), and a loan start was worth 0.17. Four starts at his own league make up 0.68 of that. It rests on 12 players in the U18s at 17.
- **At 17, the U21s are about level with a loan.** They stood 0.30 to 0.45 above a loan with no start, which is two to three loan starts.
- **At 18, the U21s are worth about one loan start** (0.39 less 0.21). A loan with three or more beats them by 0.3 to 0.5 a month.
- **From 19, the U21s are worth nothing beyond a loan without a start.** Every loan start is gain.
- **The first-team squad is worth two to three loan starts before he plays.** The figure is between 0.2 and 0.45 a month, by the fit. Who is kept in the first-team squad is chosen, so some of it may be the players.

## 4. The league, over every season

Loan months of players of 26 and under, 1,627 months of 136 players, at equal age, room, Professionalism and starts, against a loan at his own league:

| Loaned to | All seasons | 2034/35 alone | Starts a month |
|---|---|---|---|
| A league above | +0.25 (se 0.11) | +0.18 (se 0.22) | 3.1 |
| His own league | — | — | 3.2 |
| One below | −0.14 (se 0.08) | −0.16 (se 0.15) | 3.9 |
| Two or more below | −0.27 (se 0.13) | −0.27 (se 0.21) | 4.4 |

- **Last season agreed with the seasons before it.** D3's finding stands: a start is worth about 0.13 at his own league, 0.07 more a league above, 0.045 less one below and 0.08 less two or more below.
- **Abroad against England,** at the same level and starts: +0.10 a month (se 0.08). Not clear.
- **No club effect beyond its league.** Among the 18 clubs that have had three or more of the owner's players, the spread of their results is what chance gives (p 0.49). Chatham's five loans of 2032/33 are still the one that stands out (0.84 a month under the estimate).

## 5. Playing time

### On loan

Starts a month, August to April, by loan (264 loans of three months or more):

| Loaned to | Loans | Starts a month | Under 2 | 3 or more | 4 or more |
|---|---|---|---|---|---|
| A league above | 47 | 3.1 | 15% | 64% | 26% |
| His own league | 70 | 3.2 | 14% | 64% | 26% |
| One below | 62 | 3.9 | 6% | 87% | 53% |
| Two or more below | 22 | 4.4 | 0% | 95% | 77% |
| Under 84 (Enterprise North/South and below) | 61 | 4.0 | 10% | 87% | 64% |

- **England gave more starts than abroad:** 3.8 a month (191 loans) against 3.1 (73), and 83% against 63% reached 3 a month.
- **2034/35 was the best season for playing time:** 4.0 starts a month and 1 loan in 63 under 2 a month, where the four seasons before had 11% to 18% under 2. It was the first summer with Loan candidates.

### At home

Senior starts a month by standing, every home month with starts known:

| Ability against the first eleven | Months | Players | Starts a month | No start | 3 or more |
|---|---|---|---|---|---|
| Above it by more than 5 | 75 | 13 | 3.5 | 4% | 71% |
| Up to 5 above | 171 | 19 | 3.3 | 8% | 70% |
| Up to 5 below | 204 | 30 | 3.1 | 12% | 67% |
| 5 to 10 below | 147 | 36 | 2.6 | 18% | 56% |
| 10 to 20 below | 335 | 56 | 2.1 | 33% | 41% |
| 20 to 30 below | 196 | 39 | 1.0 | 55% | 16% |
| 30 to 40 below | 103 | 24 | 0.8 | 66% | 10% |
| More than 40 below | 625 | 106 | 0.1 | 92% | 1% |

A U21 or U18 player started 0.0 to 0.4 senior matches a month in every season.

## 6. One estimate for both, tested on seasons it had not seen

The fit the comparisons below use, on 2,918 months of 208 players of 23 and under, August to April:

| A month's ability | | se |
|---|---|---|
| A first-team squad player of 19 or over, no room, Professionalism 13, no start | −0.46 | 0.08 |
| On loan instead | −0.18 | 0.10 |
| In the U21s instead | −0.16 | 0.13 |
| In the U21s at 17 or under, added to the line above | +0.61 | 0.16 |
| In the U18s at 17 or under instead | +0.83 | 0.14 |
| Aged 18 or under | +0.25 | 0.07 |
| Each point of room, up to 40 | +0.036 | 0.003 |
| Each point of Professionalism above 13 | +0.056 | 0.011 |
| Each first-team start at home, up to 4 | +0.19 | 0.02 |
| Each start on loan at his own league, up to 4 | +0.19 | 0.03 |
| The same, for each league above (one) or below (to two) | ±0.067 | 0.017 |

A month is never below nothing or above his room, and the room shrinks as he grows through the season.

**The test.** Each season was predicted from a fit on the other five, over the 319 stays of four months or more in one place (181 loans, 138 at home), with the starts each player went on to get:

| | All | Loans | At home | Loans of 2034/35 |
|---|---|---|---|---|
| The app's estimate: out by | 3.5 | 3.8 | 3.0 | 4.5 |
| This one: out by | 2.9 | 3.2 | 2.6 | 3.1 |
| The app's: correlation with what was seen | 0.65 | 0.57 | 0.75 | 0.32 |
| This one's | 0.75 | 0.68 | 0.82 | 0.56 |

- **Where the gain comes from:** the room's limit and Professionalism give most of it (3.5 to 3.2), the U21s by age a little more, and letting the room shrink month by month the rest.
- **The limit is about 40.** Limits of 35, 45 and 50 tested worse by 0.02 to 0.06; no limit, as now, by 0.22.
- **Finer ages did not help** on seasons unseen, and nor did one value for a start at home and on loan.
- **What a player did before the season does not help once it has begun afresh.** His growth rate over the six months before the stay, and whether he had stalled, added nothing (2.93 either way).
- **His rate in the season under way does.** Adding his growth over the last six months of play, month by month, took the error from 3.2 to 2.65. That is of use for a review in January, not for a decision in July.
- **Little more is there to find.** A gradient-boosted fit given every variable, recent growth among them, reached 2.5.
- **A season still varies.** With this estimate a tenth of stays fell 4.4 or more short, a quarter 2.3 or more short, and the same over.

## 7. Loan or stay, by that estimate

Ability gained from August to April, Professionalism 13, with the starts section 5 found typical:

| | 17, ability 100 of 150 | 18, 115 of 160 | 19, 125 of 160 | 21, 135 of 155 | 22, 145 of 155 |
|---|---|---|---|---|---|
| U18s | 17.9 | | | | |
| U21s | 14.8 | 9.2 | 4.9 | 0.7 | 0.0 |
| First-team squad, no start | 10.9 | 10.5 | 6.1 | 2.0 | 0.0 |
| First-team squad, 1 start a month | 12.6 | 12.0 | 7.6 | 3.4 | 0.7 |
| First-team squad, 2 | 14.2 | 13.5 | 9.1 | 4.9 | 2.1 |
| First-team squad, 3 | 15.8 | 15.1 | 10.6 | 6.4 | 3.6 |
| Loan a league above, 3.1 starts | 16.1 | 15.4 | 10.9 | 6.7 | 3.9 |
| Loan at his own league, 3.2 starts | 14.5 | 13.8 | 9.4 | 5.2 | 2.4 |
| Loan one below, 3.9 starts | 13.4 | 12.8 | 8.3 | 4.2 | 1.4 |
| Loan two below, 4.4 starts | 11.1 | 10.7 | 6.3 | 2.2 | 0.0 |
| Loan at his own league, 1.5 starts | 11.8 | 11.3 | 6.9 | 2.7 | 0.0 |

Professionalism moves every line: the 18-year-old at his own league gains 12.1 at Professionalism 9 and 15.6 at 17.

- **A league above is worth the fewer starts.** It beats his own league by about 1.5 a season and one below by about 2.6.
- **Two leagues below is worth no more than a first-team squad place with no start,** and about 1.5 more than the U21s from 18.
- **A first-team squad place needs about two starts a month to match a loan at his own league, and three to match a league above.** By section 5 a player within 10 points of the first eleven gets that; one 20 or more below does not.
- **This table takes the smaller figure for the first-team squad** (0.18 a month above a loan). With section 3's larger figure, a squad place with no start matches a loan at his own league.

## 8. The growth curve

### By age

Each player's season, from his first reading of the summer to his first of the next: 362 seasons of 176 players, 2030/31 to 2034/35, wherever he was.

| Age at the start | Seasons | Mean room | Grew | Share of room closed | The app's season estimate | Grew nothing |
|---|---|---|---|---|---|---|
| 15 and under | 8 | 70 | +18.6 | 27% | +24.0 | 0% |
| 16 | 56 | 60 | +18.3 | 30% | +20.4 | 0% |
| 17 | 46 | 45 | +11.8 | 27% | +14.2 | 4% |
| 18 | 62 | 42 | +10.1 | 24% | +12.5 | 5% |
| 19 | 38 | 32 | +9.2 | 28% | +9.2 | 13% |
| 20 | 33 | 28 | +7.3 | 26% | +8.2 | 15% |
| 21 | 29 | 26 | +6.1 | 23% | +7.6 | 21% |
| 22 | 21 | 27 | +7.6 | 28% | +8.0 | 14% |
| 23 | 23 | 17 | +4.7 | 27% | +5.2 | 17% |
| 24 | 17 | 12 | +1.8 | 15% | +1.5 | 53% |
| 25 | 14 | 15 | +2.6 | 17% | +2.0 | 43% |
| 26 | 5 | 14 | +1.2 | 9% | +1.8 | 40% |
| 27 and 28 | 8 | 15 | −0.6 | none | 0 | 88% |

- **To 23 the share is flat at about 27%.** The app takes more at 17 and under (its share is 0.55 against 0.46 from 18), which the room's limit explains: the youngest have the most room, and grow no faster for it.
- **It compounds.** Over two seasons players of 23 and under closed 45% to 48% of their room (165 cases), over three 56% to 67% (76 cases). The app's projection was within 2 points on average over both, except for players of 16 and under over two seasons (31.8 seen, 37.6 expected).
- **By Professionalism,** players of 23 and under closed 21% of their room in a season at 9 or less, 25% at 10 to 12, 27% at 13 or 14, 30% at 15 or 16 and 36% from 17.
- **From 24, starts decide what is left.** At 24 to 26 a season with under 10 starts gave +0.6 (5 seasons), 10 to 25 starts +1.6 (14) and more than 25 +2.8 (17).
- **From 27 the record is thin:** eight seasons, four of them a fall. Decline is still not measured.
- **A season's growth as one line:** 0.32 of his room to 23 and 0.14 at 24 to 26, the room counted to 50, and 0.015 of it more or less for each point of Professionalism from 13. Tested on seasons unseen it was out by 4.0 against the app's 4.3, and 0.2 too high on average against the app's 1.4.

### How sure a season is

| Expected in the season | Seasons | Grew | Grew nothing | Grew under 3 |
|---|---|---|---|---|
| Under 2 | 26 | +1.2 | 62% | 81% |
| 2 to 4 | 35 | +2.3 | 34% | 57% |
| 4 to 7 | 47 | +6.0 | 15% | 23% |
| 7 to 10 | 54 | +7.2 | 6% | 22% |
| 10 to 15 | 108 | +12.3 | 1% | 6% |
| Over 15 | 76 | +17.7 | 0% | 1% |

### Flat spells

Months in season of players of 23 and under with room left, by how long he had gone without a rise when the month began:

| Days without a rise | Months | A rise in the month | Ability a month |
|---|---|---|---|
| Up to 30 | 1,922 | 76% | +1.43 |
| 31 to 60 | 345 | 42% | +0.69 |
| 61 to 90 | 185 | 19% | +0.23 |
| 91 to 150 | 219 | 19% | +0.27 |
| 151 to 240 | 162 | 11% | +0.17 |
| 241 to 400 | 104 | 12% | +0.13 |
| Over 400 | 15 | 0% | 0 |

What followed the first time a player had gone six months of play without a rise, below his potential: 49 players with nine or more of the next twelve months on record.

| | Players | Grew in the next 12 months | Grew nothing | Grew 3 or more |
|---|---|---|---|---|
| All | 49 | +3.5 | 16 | 22 |
| 18 and under | 10 | +7.3 | 0 | 8 |
| 19 or 20 | 11 | +2.7 | 5 | 5 |
| 21 to 23 | 10 | +5.6 | 1 | 7 |
| 24 and over | 18 | +0.7 | 10 | 2 |
| Room of 20 or less | 26 | +1.0 | 14 | 6 |
| Room over 20 | 23 | +6.3 | 2 | 16 |

- **A flat spell of two months is already a warning,** and the growth that follows one is a fifth of the usual.
- **Six months flat does not end a young player with room.** Of those with more than 20 points of room, 16 of 23 gained 3 or more in the following year. With 20 or less, or from 24, it usually is the end.
- **The same by the app's own stall** (24 or under, at or within 2 points above 70% of his potential): 33 players. With more than 20 points of room, 12 of 16 gained 3 or more in the following year and one gained nothing. With 20 or less, 5 of 17 gained 3 or more and 8 nothing.
- **Three first-team players have stopped just under their potential:** Christian Wright (144 of 149, 608 days), Bailey Westbrooke (150 of 154, 438 days) and Rikuu Gbevegnon Hidaka (163 of 172, 304 days), at 95% to 97%.

## 9. What a further season costs

A season's wage over the growth section 8's line expects in it, for players of the club's own on 14 July 2035. It says what a point of ability costs to wait for. It does not say what the point is worth.

| Player | Age | Ability | Potential | Grew in the last year | Expected next season | Wage a year | A year's wage for each point |
|---|---|---|---|---|---|---|---|
| Malte Ahlert | 24 | 149 | 151 | +6 | 0.3 | $1.75M | $6.1M |
| Dalibor Petrović | 21 | 159 | 168 | +4 | 2.6 | $13.8M | $5.3M |
| Bailey Westbrooke | 21 | 150 | 154 | 0 | 1.5 | $3.52M | $2.4M |
| Alfredo López | 19 | 169 | 183 | +12 | 4.9 | $9.43M | $1.9M |
| Christian Wright | 23 | 144 | 149 | 0 | 1.9 | $2.55M | $1.3M |
| Rikuu Gbevegnon Hidaka | 22 | 163 | 172 | 0 | 3.1 | $3.73M | $1.2M |
| Ellis Errington | 24 | 126 | 142 | +3 | 2.3 | $1.70M | $740k |
| Rob Cann | 24 | 141 | 167 | +4 | 4.5 | $1.25M | $280k |
| Sam Agholor | 23 | 142 | 168 | +10 | 6.4 | $1.54M | $240k |
| Donte Steede-Jackson | 23 | 113 | 130 | +7 | 5.7 | $813k | $140k |
| Elvis Tavares | 22 | 144 | 174 | +11 | 8.7 | $1.18M | $135k |
| Berry Veneboer | 23 | 112 | 156 | +13 | 15.4 | $1.61M | $105k |
| Elliott Stapley | 23 | 126 | 154 | +7 | 9.8 | $933k | $95k |
| Liam Bromley | 21 | 114 | 145 | +2 | 8.5 | $366k | $43k |
| Brendan Clark | 19 | 94 | 114 | +2 | 7.0 | $190k | $27k |
| Jody Tewkesbury | 19 | 101 | 132 | +5 | 9.5 | $201k | $21k |

- **The expectation knows the group, not the man.** Westbrooke, Wright and Hidaka have not risen in 10 to 20 months, so by section 8 their expected growth is nearer nothing than the line's figure. Bromley, Clark and Tewkesbury went flat on loan last season.
- **The cost climbs steeply at 24,** when the share of room closed halves, and for anyone within 10 points of his potential.
- **The other side of the sum** is what a point of ability adds to a sale and what a year of age takes away. The app keeps no sale value, and FMRTE does not give one (the owner, 1 January 2027). Section 10 measures both from values he read off the game.

## 10. Transfer value, from the owner's screenshots

FMRTE gives no value for a player. The game shows one, as a figure or a range, and on 1 January 2027 the owner sent six screenshots of a player search sorted by transfer value (`docs/new-research/value-screens/`), in the game's mid-July 2035. They hold 102 players of other clubs, 17 a screen, in six stretches of the list from $6M to $150M: age, ability, potential, world reputation, asking price, division and transfer value. Every row was read twice, by Vision on the full-size files and by eye, and the two agreed.

- **Who they are:** aged 18 to 28 (half of them 21 to 24), ability 96 to 170, potential 126 to 182, reputation 2,256 to 8,317. 56 at Premier League clubs, 22 in the Championship, 24 elsewhere.
- **Value** is taken as the middle of the range (the square root of its ends multiplied). A quarter show one figure; the usual range runs 18% above its lower end.
- **The fit:** the logarithm of value on ability, potential, age, age squared and the logarithm of reputation. It explains 87% of the spread. Each player predicted from the other 101 was out by a factor of 1.27 on a typical player and 1.84 on one in ten.

| | Value | se |
|---|---|---|
| Each point of ability | +3.3% | 0.5% |
| Each point of potential | +2.0% | 0.4% |
| Reputation doubled | ×1.81 | ×1.13 either way |
| A year of age at 18 | −18% | |
| A year of age at 20 | −14% | |
| A year of age at 22 | −11% | |
| A year of age at 24 | −7% | |
| A year of age at 26 | −3% | |

- **Age by groups,** at the same ability, potential and reputation, against 19 and under: 20 and 21 are worth 28% less, 22 and 23 48% less, 24 and 25 54% less, 26 to 28 62% less. The curve's flattening towards 28 is the end of the sample, not a finding: nobody here is older.
- **Division and position:** a Championship player was worth 11% less than a Premier League one (se 10%), not clear. Three goalkeepers were worth 35% less (se 22%).
- **The asking price follows the value:** its middle is the value's, and half lie between 7% under and 8% over.
- **Reputation rises with ability.** In the owner's own record, over 349 seasons of players of 26 and under, each point of ability gained went with 1.0% more reputation (se 0.1%). With that, a point of ability is worth about 4.2% in value, not 3.3%.

### What a season must add

The points of ability a player must gain in a season for his value not to fall, reputation rising with ability as above:

| Age at the season's start | Points to hold his value | What players of that age gained (section 8) |
|---|---|---|
| 18 | 4.7 | +10.1 |
| 19 | 4.2 | +9.2 |
| 20 | 3.7 | +7.3 |
| 21 | 3.2 | +6.1 |
| 22 | 2.7 | +7.6 |
| 23 | 2.2 | +4.7 |
| 24 | 1.7 | +1.8 |
| 25 | 1.2 | +2.6 |
| 26 | 0.7 | +1.2 |

His wage comes on top: each 10% of his value paid in wages over the season asks about 2.3 points more.

- **To 23 the average player out-grows the fall.** At 18 to 20 the margin is 4 to 5 points; at 23 it is 2.5.
- **From 24 he no longer does** once a wage is counted: the growth and the fall are level, and half the players of 24 and 25 gained nothing.
- **It is the room that decides, more than the age.** A player of 23 and under closes about 27% to 32% of his room in a season, so with a wage at 5% of his value he needs about 16 points of room at 20, 13 at 22 and 11 at 23.

### The sum for some of the owner's players

Value by the fit, for players it can reach (ability 100 or more, value under $160M), and the season's expected change in value less the season's wage:

| Player | Age | Ability | Potential | Value by the fit | Expected growth | Needed to pay his way | Change in value | Wage | Net |
|---|---|---|---|---|---|---|---|---|---|
| Bailey Westbrooke | 21 | 150 | 154 | $43M | 1.5 | 5.1 | −$3.0M | $3.5M | −$6.6M |
| Malte Ahlert | 24 | 149 | 151 | $28M | 0.3 | 3.2 | −$1.6M | $1.8M | −$3.4M |
| Christian Wright | 23 | 144 | 149 | $26M | 1.9 | 4.5 | −$0.4M | $2.6M | −$2.9M |
| Luke Douglas | 25 | 138 | 138 | $19M | 0 | 3.0 | −$1.0M | $1.5M | −$2.4M |
| Ellis Errington | 24 | 126 | 142 | $10M | 2.3 | 5.7 | +$0.2M | $1.7M | −$1.5M |
| Donte Steede-Jackson | 23 | 113 | 130 | $5M | 5.7 | 5.9 | +$0.8M | $0.8M | $0 |
| Jody Tewkesbury | 19 | 101 | 132 | $5M | 9.5 | 5.1 | +$1.3M | $0.2M | +$1.1M |
| Liam Bromley | 21 | 114 | 145 | $8M | 8.5 | 4.3 | +$2.0M | $0.4M | +$1.6M |
| Rob Cann | 24 | 141 | 167 | $31M | 4.5 | 2.7 | +$3.7M | $1.3M | +$2.4M |
| Elliott Stapley | 23 | 126 | 154 | $13M | 9.8 | 4.0 | +$4.7M | $0.9M | +$3.7M |
| Berry Veneboer | 23 | 112 | 156 | $7M | 15.4 | 7.0 | +$5.4M | $1.6M | +$3.8M |
| Sam Agholor | 23 | 142 | 168 | $31M | 6.4 | 3.4 | +$5.9M | $1.5M | +$4.3M |
| Samuel Danlami | 22 | 124 | 169 | $18M | 15.7 | 3.8 | +$12.8M | $0.8M | +$12.0M |
| Elvis Tavares | 22 | 144 | 174 | $58M | 8.7 | 3.2 | +$16.5M | $1.2M | +$15.3M |

- **It counts only the sale.** A player who is in the team earns his wage on the pitch; the sum is for one who is not in the plans.
- **The expected growth is the group's.** Cann has not risen in seven months and Bromley gained 2 last season, so their figures are likelier high than low.
- **The values are the fit's, not the game's.** None of the owner's players is among the 102. A dozen of his own players' values read off the game would show how far the fit is out for his squad.

### What this part cannot say

- **102 players on one day,** picked in stretches of a list sorted by value, which narrows the spread within each stretch and may flatten the slopes a little.
- **Contract length** is not on the screens, and it moves value.
- **Nobody is over 28 or under $6M,** so decline and the cheapest players are not measured.
- **The ranges** are the game's doubt about players of other clubs; the middle is this note's choice.

## What this cannot say

- **Who went where was chosen,** by the owner and the clubs. Comparing each player with himself (section 3) helps, and agrees in direction, but its figures differ in size.
- **Youth matches are not in the record.** The U18s' and U21s' figures hold whatever those matches did.
- **The U18s at 17 rest on 12 players,** and the first-team squad's worth before a start is between 0.2 and 0.45 a month.
- **The room's limit of 40 was chosen after seeing 2034/35,** although the test fitted each season from the others. Next season's loans are the clean check.
- **A league above** has 47 loans in six seasons and 6 in the last.
- **Decline from 27** has eight seasons behind it.
- **Sale value** rests on 102 players on one day, none of them the owner's, and says nothing of contract length or of ages over 28.
- **Starts are what the players had.** What the app expected each to start before his loan was not kept, so its playing-time estimate is still untested.

## What it suggests for the app

P57 to P62 in `docs/notes/proposed-changes-from-research.md`.
