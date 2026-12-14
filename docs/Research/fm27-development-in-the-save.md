# How the owner's players developed at home and on loan, January 2030 to January 2032

Measured on 13 December 2026 (real time) from the squad imports the app keeps of the owner's FM27 save at Oxford City. Label: **(s)**, measured in the owner's own save. The owner asked for a review of what the app has gathered on his players' development, at home and on loan, by the league they were loaned to and the league they were established in. The players are fictional or public professionals, and the owner cleared their names for this repository on 9 December 2026.

It follows `fm27-loan-playing-time-in-the-save.md`, which measured the starts a loan gave. This one measures what the starts, the league and the place did to ability.

## The answer in brief

- **Starts are what a loan is for.** A month with 3 or 4 starts grew a player about 0.7 ability more than a month with none, at home and on loan alike. Each start added about 0.16 ability a month, up to about 4 starts; a substitute appearance counted about half.
- **A loan with fewer than 3 starts a month was worse than staying** for a player of 17 or 18, and no better than the U21s for one of 19 to 23.
- **The U18s are a good place for a 17-year-old; the U21s are a poor place from 18.** At 17 the U18s grew +2.1 a month, as much as a loan with regular starts (+1.9). At 18 to 23 a month in the U21s with no senior start grew +0.2 to +0.5, against +0.7 to +1.0 on a loan with 3 or more starts.
- **First-team starts at home beat every loan** for players of 19 to 23: +0.9 a month, and even 1 or 2 starts a month gave +0.8. A first-team player who did not start grew +0.2.
- **The league's level matters, but less than starts.** A division higher was worth about +0.15 ability a month at the same starts, a little less than one more start a month. Every level grew players of 18 and under who started (+0.9 to +2.6 a month).
- **At the same level and the same starts, a loan grew a player as much as home did.** No loan penalty shows.
- **Eleven players did not grow for over 400 days whatever they played.** Ten of them spent more than half of that time on loan, several starting 40 games a season. Eight sit within about 2 points of one of the game's hidden caps (70, 75, 85 or 95% of potential, `fm27-progression-tier-ca-cap.md`). They account for a fifth of all loan months and most of what looks like a bad league or a bad loan.
- **The established level shows no clear effect.** Loans at a player's established level grew as home months of his age and room did. Loans below it grew less, but on seven players, three of them stalled. The data neither confirms nor refutes the match-points rule that such loans are worth half.
- **Room below potential and age predict a season's growth far better than the app's estimate does.** In 2030/31 players of 17 and under gained about a third of their room, those of 18 to 23 about a quarter, those of 24 and over about an eighth. The app expected +10 for the 16-year-olds, who gained +20, and +7 for the 24- and 25-year-olds, who gained +3.
- **Professionalism showed in growth; Ambition and Determination did not.**
- **Growth has a calendar.** It was fastest from August to December, slower from January to April, and nil in June. On loan it stopped in May, when the lower leagues finish.

## What was measured

- **The record.** 499 imports on 159 game days, from 26 January 2030 to 7 January 2032: the second half of 2029/30, all of 2030/31 and the first half of 2031/32. 127 players of the club's own, 12,260 daily readings. Players loaned in are left out.
- **A month** is the app's Loan record month (`LoanRecord.months`): from a player's last reading in one calendar month to his last in the next, counted only when he was in one place throughout (one squad at home, or one loan club in one season). 1,723 months: 1,120 at home and 603 on loan, over 124 players, 60 of them with a loan month.
- **Growth** is the change in current ability over the month. The change in the sum of the 62 attributes moves with it, at about one and a half times the size, and is given where it differs.
- **In season** is every month but those ending in June and July, as in the app.
- **Starts** are the rise in his season's starts for his club in the month (FMRTE's figures, senior matches only), so a U18 or U21 player at home shows none. They are known for 493 of the 546 in-season loan months.
- **The leagues** are the owner's sheet of loan clubs by season, read into the app. Four loan club-seasons have no league: Northampton in 2031/32 (3 months) and three loans that began on the last import. Oxford City played in League One in 2029/30, the Championship in 2030/31 and the Premier League in 2031/32.
- **A league's level** is the owner's reading of its reputation in FMRTE (`fm27-league-reputations-in-the-save.md`): Premier League 190, Championship 136, League One 110, League Two 89, National League 79, National League North and South 63, below them 49.
- **Room** is potential less current ability at the month's start.
- **The models** are least-squares fits of a month's growth on age, room, starts and the rest, with standard errors that allow for one player's months moving together. Each is given with its standard error (se). Where a fit and a plain table disagree, both are shown.

## 1. Age and room

Months at home, in season, with at least 10 months in the group:

| Age | Room below potential | Months | Players | Ability a month | Attributes a month |
|---|---|---|---|---|---|
| 18 and under | under 10 | 18 | 4 | +0.50 | +0.78 |
| 18 and under | 10-29 | 89 | 18 | +1.10 | +1.56 |
| 18 and under | 30 or more | 267 | 50 | +1.66 | +2.18 |
| 19-20 | under 10 | 20 | 5 | +0.25 | +0.40 |
| 19-20 | 10-29 | 79 | 15 | +0.86 | +0.78 |
| 19-20 | 30 or more | 53 | 9 | +0.68 | +0.87 |
| 21-23 | under 10 | 36 | 4 | +0.25 | +0.44 |
| 21-23 | 10-29 | 131 | 19 | +0.49 | +0.56 |
| 21-23 | 30 or more | 23 | 4 | +0.48 | +0.83 |
| 24-25 | under 10 | 42 | 7 | +0.14 | +0.14 |
| 24-25 | 10-29 | 87 | 18 | +0.29 | +0.44 |
| 26 and over | under 10 | 16 | 3 | −0.12 | +0.12 |
| 26 and over | 10-29 | 61 | 6 | +0.08 | −0.16 |

Room matters at every age: about +0.3 ability a month for each 10 points of room (se 0.05) once age and starts are allowed for. A 16- or 17-year-old grows about 0.6 to 0.7 a month faster than an 18-year-old with the same room.

## 2. Starts

The tables in section 5 give growth by starts at each age. Over every in-season month at home in the first team or on loan where starts are known (1,013 months, 101 players), allowing for age, room and the league's level:

- **Each start added 0.16 ability a month** (se 0.02). The figure is 0.18 at home and 0.15 on loan, and holds when the eleven stalled players are left out (0.17) and when each player is compared only with himself (0.14).
- **The gain flattens at about 4 starts a month.** Against the average month, a month with no start was 0.42 lower, 1 start 0.22 lower, 2 starts level, 3 starts 0.21 higher, 4 starts 0.32 higher, 5 starts 0.15 higher and 6 starts 0.34 higher (896 months without the long stalls).
- **A substitute appearance counted about half a start:** 0.10 a month (se 0.04) beside 0.20 for a start, over the 731 months that carry appearances and minutes. Each 90 minutes added 0.20 (se 0.03).
- **A month with an injury on any reading** grew about 0.3 less (0.35, se 0.09, for players of 23 and under; 0.6 in the youth squads).

## 3. The league's level

- **Home and loans together:** each 10 points of the league's reputation added 0.06 to 0.07 ability a month at the same age, room and starts (se 0.012; 0.12 when each player is compared with himself). That is about +0.15 a month between National League North or South and League Two, +0.12 between League Two and League One, +0.15 between League One and the Championship and +0.3 between the Championship and the Premier League.
- **Loans alone:** the same fit on the 490 loan months gives 0.05 for each level (se 0.04), not clearly above nothing. Following each loanee across his own loans gives 0.42 for each level (se 0.13). What does show among loans is the league against the player: each 10 points the league's reputation stood above his ability added 0.25 a month (se 0.08).
- **What to take from it:** a division up is worth roughly one more start a month, and only if he still starts. In the loan months, starts a month fell with the level: 3.6 below North and South, 3.5 in North and South, 3.0 in the National League, 3.2 in League Two and 3.0 in League One.
- **A weakness:** the home figures change league and season together. Oxford City's training, staff and squad rose with its division, so part of the Premier League season's faster growth (+1.05 a month for starters against +0.72 in the Championship) may not be the league's.

## 4. The stalls

Eleven players kept one ability for 400 days or more:

| Player | Age at its start | Ability | Potential | Ability as a share of potential | Days | On loan for | Starts in that time |
|---|---|---|---|---|---|---|---|
| David Crowley | 18 | 86 | 124 | 69% | 525 | 68% | 16 |
| Charlie Dreher | 18 | 83 | 111 | 75% | 490 | 93% | 42 |
| Riley Owen | 24 | 99 | 125 | 79% | 481 | 55% | 29 |
| Jayson Sheminant | 18 | 74 | 91 | 81% | 519 | 61% | 41 |
| Josh Lewis | 23 | 89 | 103 | 86% | 519 | 92% | 72 |
| Sammy Bagan | 19 | 78 | 91 | 86% | 412 | 90% | 71 |
| Giovanni Parker | 18 | 84 | 98 | 86% | 519 | 98% | 68 |
| Dannen Daft | 17 | 69 | 79 | 87% | 428 | 86% | 40 |
| David McCabe | 19 | 88 | 95 | 93% | 519 | 62% | 44 |
| Kevin Torres | 17 | 90 | 96 | 94% | 431 | 58% | 32 |
| Walker Shabazz-Edwards | 23 | 102 | 102 | 100% | 514 | 0% | 35 |

- **Eight sit within about 2 points of a cap:** Crowley at 70%, Dreher at 75%, Lewis, Bagan, Parker and Daft at 85%, McCabe and Torres at 95%. Shabazz-Edwards is at his potential. Owen and Jayson Sheminant are between caps, which the research says happens when a new roll lowers a player's tier below his ability.
- **Playing did not move them.** Lewis, Bagan and Parker each started about 70 games over the stall.
- **A new loan club rarely restarted them.** Six went to a new loan club during the stall (Lewis, Bagan, Parker, Jayson Sheminant, Dreher and Owen). Only Owen grew again, +3 at Mansfield from November 2031.
- **They weigh on every loan figure.** They hold 97 of the 490 loan months with starts and a league (20%), and 70 of the 328 loan months with 3 or more starts. Tables below give each figure with and without them. Leaving them out is a choice made after the fact, so the figures with them in are the safer floor.
- **The app's own Loan record** counts them in its league rows: the National League's row reads 0.57 a month under home on 69 months, and 0.40 under on the 30 months left without them.

## 5. A loan against staying at home

In-season months by where the player was and how often he started. "Without the long stalls" leaves out the months of section 4's eleven.

**Age 16 and under** (no loans at this age):

| Where, and starts in the month | Months | Players | Mean ability | Mean room | Ability a month | Without the long stalls |
|---|---|---|---|---|---|---|
| At home, U18s | 166 | 37 | 53 | 47 | +1.66 | +1.66 |
| At home, U21s, no senior start | 54 | 18 | 66 | 50 | +1.87 | +1.87 |

**Age 17:**

| Where, and starts in the month | Months | Players | Mean ability | Mean room | Ability a month | Without the long stalls |
|---|---|---|---|---|---|---|
| At home, U18s | 28 | 11 | 65 | 36 | +2.14 | +2.14 |
| At home, U21s, no senior start | 46 | 17 | 67 | 39 | +1.15 | +1.18 |
| On loan, no start | 10 | 7 | 66 | 36 | +1.20 | +1.20 |
| On loan, 1 or 2 starts | 24 | 17 | 76 | 34 | +1.00 | +1.00 |
| On loan, 3 or more starts | 99 | 26 | 74 | 33 | +1.87 | +1.93 |
| On loan, starts not known | 31 | 18 | 71 | 38 | +1.77 | +1.83 |

**Age 18:**

| Where, and starts in the month | Months | Players | Mean ability | Mean room | Ability a month | Without the long stalls |
|---|---|---|---|---|---|---|
| At home, U21s, no senior start | 37 | 11 | 82 | 28 | +0.46 | +0.61 |
| At home, first team, 1 or 2 starts | 10 | 5 | 115 | 25 | +0.60 | +0.60 |
| At home, first team, 3 or more starts | 16 | 5 | 117 | 31 | +1.50 | +1.50 |
| On loan, no start | 9 | 6 | 83 | 19 | +0.11 | +0.12 |
| On loan, 1 or 2 starts | 40 | 27 | 86 | 29 | +0.68 | +0.82 |
| On loan, 3 or more starts | 87 | 25 | 83 | 28 | +0.95 | +1.24 |
| On loan, starts not known | 10 | 10 | 88 | 40 | +1.00 | +1.43 |

**Age 19 to 23:**

| Where, and starts in the month | Months | Players | Mean ability | Mean room | Ability a month | Without the long stalls |
|---|---|---|---|---|---|---|
| At home, U21s, no senior start | 38 | 11 | 90 | 28 | +0.21 | +0.28 |
| At home, first team, no start | 93 | 20 | 109 | 19 | +0.16 | +0.16 |
| At home, first team, 1 or 2 starts | 86 | 26 | 113 | 19 | +0.76 | +0.79 |
| At home, first team, 3 or more starts | 110 | 23 | 114 | 19 | +0.89 | +0.94 |
| On loan, no start | 16 | 8 | 96 | 42 | +0.19 | +0.25 |
| On loan, 1 or 2 starts | 35 | 21 | 93 | 25 | +0.29 | +0.32 |
| On loan, 3 or more starts | 101 | 22 | 94 | 23 | +0.69 | +1.01 |
| At home, first team, starts not known | 15 | 7 | 109 | 29 | +0.47 | +0.47 |

**Age 24 and over:**

| Where, and starts in the month | Months | Players | Mean ability | Mean room | Ability a month | Without the long stalls |
|---|---|---|---|---|---|---|
| At home, first team, no start | 88 | 20 | 105 | 15 | −0.01 | −0.01 |
| At home, first team, 1 or 2 starts | 50 | 19 | 108 | 16 | +0.30 | +0.33 |
| At home, first team, 3 or more starts | 59 | 13 | 109 | 17 | +0.36 | +0.36 |
| On loan, 1 or 2 starts | 24 | 11 | 97 | 16 | +0.21 | +0.23 |
| On loan, 3 or more starts | 41 | 9 | 93 | 16 | +0.29 | +0.41 |
| At home, first team, starts not known | 16 | 8 | 98 | 20 | +0.00 | +0.00 |

Allowing for age, room and injuries:

- **18 and under** (684 months, 67 players), against the U18s: a loan with 3 or more starts +0.1 (se 0.3), the U21s −0.2 (se 0.2), a loan with 1 or 2 starts −0.4 (se 0.2), a loan with no start −0.5 (se 0.3). A first-team place with no start was 1.2 lower (se 0.3), on 9 months of 3 players.
- **19 to 23** (502 months, 56 players), against the U21s with no senior start: first team with 3 or more starts +0.9 (se 0.13), with 1 or 2 starts +0.8 (se 0.17), with none +0.2 (se 0.14); a loan with 3 or more starts +0.6 (se 0.19; +0.8 without the long stalls), with 1 or 2 starts +0.15 (se 0.13), with none −0.3 (se 0.11).
- **24 and over** (289 months, 35 players), against a first-team place with no start: 3 or more starts at home +0.35, on loan +0.27 (+0.40 without the long stalls). A loan works as home starts do, on a small scale.
- **Loan or home at the same level and starts:** in the fit of section 2 a loan month is +0.11 against a home month (se 0.09), +0.17 without the long stalls.

## 6. By the league loaned to

Loan months in season with 3 or more starts:

| Age | League | Months | Players | Mean ability | Mean room | Ability a month | Without the long stalls (months) |
|---|---|---|---|---|---|---|---|
| 18 and under | League One | 10 | 3 | 105 | 45 | +2.60 | +2.60 (10) |
| 18 and under | League Two | 29 | 10 | 94 | 32 | +1.34 | +1.58 (24) |
| 18 and under | National League | 23 | 6 | 83 | 30 | +0.87 | +1.27 (15) |
| 18 and under | National League North and South | 89 | 21 | 75 | 31 | +1.49 | +1.71 (78) |
| 18 and under | Below North and South | 35 | 6 | 63 | 26 | +1.43 | +1.43 (35) |
| 19 and over | League One | 40 | 9 | 103 | 19 | +0.88 | +0.89 (38) |
| 19 and over | League Two | 69 | 16 | 95 | 25 | +0.59 | +0.87 (47) |
| 19 and over | National League | 13 | 4 | 85 | 16 | +0.00 | +0.00 (2) |
| 19 and over | National League North and South | 14 | 3 | 78 | 14 | +0.00 | +0.00 (3) |
| 19 and over | Below North and South | 3 | 1 | 64 | 8 | +1.33 | +1.33 (3) |

- **Players of 18 and under grew at every level when they started.** League One's 10 months are three players with a mean room of 45.
- **Players of 19 and over grew in League One and League Two** (+0.9 a month). In the National League and below there are 30 such months, and all but 8 belong to stalled players, so those levels are not measured for this age.
- **No level stands out as wasted.** The low figure for the National League among the young is the stalled players' (Dreher's 10 months at Kidderminster among them).

## 7. By the established level

A player's established level here is the highest league in which the imports show him with 11 or more appearances in an earlier season, at Oxford City or on loan (the engine's `establishedAppearances`, as it was; since 14 December 2026 the engine asks 11 starts or 990 minutes, after substitute appearances established two players in the Premier League on 49 and 335 minutes). Seasons before 2029/30 are not in the imports, so a player who came from another club may have had a higher level than the one used. "Home months" is the app's baseline: the mean of home months of his age band, room band and part of the season.

| Loan's league against his established level | Months | Players | Ability a month | Home months of his age and room | Difference | Without the long stalls: months | Difference |
|---|---|---|---|---|---|---|---|
| No established level | 354 | 53 | +1.10 | +1.11 | 0.00 | 309 | +0.09 |
| Above it | 65 | 9 | +0.71 | +0.97 | −0.26 | 42 | −0.02 |
| At it | 69 | 9 | +0.65 | +0.51 | +0.14 | 60 | +0.26 |
| Below it | 55 | 7 | +0.33 | +0.72 | −0.40 | 28 | −0.17 |

- **Below it:** Charlie Trinkwon (League Two after League One; +6 in 10 months, where home months gave 6.8), Edson DeJonge-Seiros (League Two; 0 in 6), Liam Bromley (League Two after 11 Championship appearances at 17; +6 in 6, where home months gave 10), Toby Bell (+3 in 4), and the stalled Riley Owen, Giovanni Parker and Sammy Bagan. Allowing for age, room, starts and the league's level, these months were 0.5 a month lower (se 0.21), and 0.7 lower (se 0.32) without the stalled three, which leaves 25 months of four players.
- **At it:** nine players, among them four of 23 to 25 at League One. They were 0.11 a month lower in the same fit (se 0.15): no shortfall can be seen, and one of half a start's worth cannot be ruled out.
- **Above it:** nine players, level with the rest (0.00, se 0.21).
- **What it means for the match-points rule.** The engine's arithmetic (carried over from FM24) scores a match at a player's established level at about half a youth-only player's, and one below it at the floor. Growth at the established level does not show that halving. Growth below it is lower, on too few players to say whether the level did it or whether the players sent down a level were the ones already slowing.
- **The app's entries lag.** The app raises a player's established league only from appearances at home. For 19 of its 67 entries the imports show a different level, mostly loanees with 11 or more appearances at a higher level on loan (Dan Baxter, Dan Hobbs and Simon Jenkins at League Two, entered at North or South).

## 8. The calendar

Every month, by the calendar month it ends in:

| Month ending in | At home: months | ability | On loan: months | ability  |
|---|---|---|---|---|
| August | 98 | +0.84 | 38 | +1.24 |
| September | 94 | +1.03 | 53 | +1.42 |
| October | 95 | +1.18 | 57 | +1.44 |
| November | 94 | +1.00 | 57 | +1.16 |
| December | 84 | +0.77 | 58 | +1.02 |
| January | 70 | +0.53 | 55 | +0.75 |
| February | 88 | +0.75 | 56 | +0.91 |
| March | 86 | +0.59 | 56 | +0.70 |
| April | 110 | +0.87 | 58 | +0.52 |
| May | 110 | +0.71 | 58 | +0.17 |
| June | 108 | +0.05 | 57 | +0.04 |
| July | 83 | +0.48 | — | — |

- **June is dead** at home and on loan, and July at home is a slow start.
- **On loan, growth falls from April and stops in May.** At home it carries on through May.
- **The autumn is the best of the year** in both places.
- A loan cut short in April or May costs nothing in growth. One that starts in January has missed the faster half.

## 9. The app's growth estimate against what happened

The 70 players with a reading within 20 days of both 1 July 2030 and 30 June 2031. "The app expected" is the Loan record's own figure: `Reach.estimate`'s growth for the season, held to the ceiling the app gives him, with no training facilities typed and no stall read (the command line's setting; the ceiling rarely binds within one season, and without it the figures are 0.2 to 1.4 higher).

| Age on 1 July 2030 | Players | Mean room | Grew | The app expected | Growth as a share of room |
|---|---|---|---|---|---|
| 16 and under | 16 | 57 | +20.4 | +10.4 | 36% |
| 17 | 13 | 33 | +10.8 | +8.5 | 33% |
| 18 | 11 | 39 | +11.3 | +10.4 | 29% |
| 19 to 20 | 10 | 28 | +6.4 | +7.3 | 23% |
| 21 to 23 | 10 | 16 | +4.3 | +6.3 | 27% |
| 24 to 25 | 9 | 18 | +2.7 | +7.0 | 14% |
| 26 and over | 1 | 15 | +2.0 | +0.0 | 13% |

- **The app's estimate explains a quarter of the differences between players** (R² 0.25; mean error 5.9 points). It rests on age steps of 18, 14 and 12 points a season, scaled by Professionalism, Ambition and Determination.
- **A share of his room by age explains three quarters** (R² 0.72 with each player predicted from the other 69; mean error 3.3). The shares: 34% of room at 17 and under, 26% at 18 to 23, 13% at 24 and over.
- **It holds outside the season it was fitted on.** For the 73 players read on 1 July 2031 and 7 January 2032, the 2030/31 shares (taking 63% of a season's growth to fall from July to December, as it did in 2030/31) give R² 0.59 and a mean error of 3.0; the app's estimate gives 0.33 and 3.6.
- **Professionalism adds to it.** Each point of Professionalism above 12 raised the share by about 2 points, 34% to 36% for the youngest (in the fit of all 70, R² 0.83; 0.81 with each player predicted from the other 69, mean error 2.9). In the monthly fit for players of 23 and under each point added 0.08 ability a month (se 0.016). Ambition (0.00, se 0.01) and Determination (0.01, se 0.01) added nothing that can be seen.
- **With the app's own Professionalism curve** (its rate at each level over the rate at 20, through 2.4 at 1, 8.2 at 10 and 17 at 20) in place of a slope fitted afresh, the shares at Professionalism 20 are 0.55 at 17 and under, 0.46 at 18 to 23 and 0.20 at 24 and over, and the fit is as good: R² 0.80 with each player predicted from the other 69 (mean error 2.9), and 0.65 on the first half of 2031/32 (mean error 2.8). Adding the app's Ambition and Determination factors makes it slightly worse (0.78). The share for 24 and over rests on ten players, nine of them 24 or 25; the app runs it to 26, its old table's last age, and the monthly figures by single age bear that out: growth over a year was about 17%, 10% and 16% of room at 24, 25 and 26 (149, 77 and 53 months) and 3% at 27 (22 months). This is the form the app took on 14 December 2026 (`docs/superpowers/specs/2026-12-14-fm27-growth-by-room-design.md`).
- **Where the app is furthest out:** the youngest with the most room (Simon Jenkins +36 where it expected +16, Dan Hobbs +29 against +9, Lucas Boatswain +28 against +11) and the players of 24 and 25 (+2.7 against +7.0).

## Every loan with three or more months counted

Months counted are in-season months wholly at the club. "Grew in them" is the ability gained in those months, and "home months of his age and room" what the app's home baseline gives for the same months. "Long stall" marks a loan that falls partly or wholly in one of section 4's stalls.

| Season | Player | Age | Loan club | League | Established before | Ability at first reading | at last | Months counted | Starts a month | Grew in them | Home months of his age and room | Long stall |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 2029/30 | Charlie Dreher | 17 | Tonbridge | National League South | — | 75 | 82 | 4 | 4.0 | 7 | 6.1 |  |
| 2029/30 | Sammy Bagan | 18 | Chelmsford | National League | — | 71 | 78 | 4 | 3.5 | 7 | 4.2 | yes |
| 2029/30 | Chris Harper | 18 | Worthing | National League | — | 75 | 79 | 4 | 3.5 | 4 | 4.4 |  |
| 2029/30 | Kaedyn Sheen | 19 | Yeovil | Below North and South | — | 61 | 65 | 4 | 3.5 | 4 | 1.6 |  |
| 2029/30 | Caelan Avenell | 25 | Barrow | League Two | — | 99 | 101 | 4 | 2.2 | 2 | 1.1 |  |
| 2029/30 | Aidan Francis-Clarke | 25 | Tamworth | National League North | — | 81 | 81 | 4 | 4.5 | 0 | 1.1 |  |
| 2029/30 | Arthur Tsouka | 17 | Basingstoke | National League South | — | 58 | 58 | 4 | 4.0 | 0 | 4.4 |  |
| 2029/30 | Evan Humphries | 24 | Sutton Utd | National League | — | 83 | 83 | 4 | 2.8 | 0 | 1.1 |  |
| 2029/30 | Giovanni Parker | 18 | Woking | League Two | — | 84 | 84 | 4 | 2.2 | 0 | 4.4 | yes |
| 2029/30 | Jayson Sheminant | 18 | King's Lynn | National League North | — | 74 | 74 | 4 | 3.0 | 0 | 4.4 | yes |
| 2029/30 | Josh Lewis | 23 | Boreham Wood | National League | — | 89 | 89 | 4 | 2.8 | 0 | 2.0 | yes |
| 2029/30 | Pearse Carroll | 23 | Kelty Hearts | Scottish League One | — | 81 | 81 | 4 | 2.2 | 0 | 2.0 |  |
| 2029/30 | Stacy Lancashire | 18 | Taunton | National League South | — | 68 | 68 | 4 | 4.2 | 0 | 4.4 |  |
| 2030/31 | Dan Baxter | 17 | Eastbourne Borough | National League South | — | 69 | 91 | 10 | 3.7 | 22 | 16.6 |  |
| 2030/31 | Dan Hobbs | 17 | Worksop | National League North | — | 62 | 84 | 8 | 3.6 | 22 | 13.3 |  |
| 2030/31 | Simon Schäfer | 18 | Colchester | League Two | — | 90 | 111 | 10 | 4.3 | 21 | 9.7 |  |
| 2030/31 | Simon Jenkins | 17 | Chelmsford | National League North | — | 65 | 89 | 5 | 3.2 | 19 | 8.3 |  |
| 2030/31 | Lucas Boatswain | 17 | Belper | Below North and South | — | 51 | 66 | 5 | 0.4 | 15 | 8.3 |  |
| 2030/31 | Alan Locke | 18 | Cambridge | League One | — | 101 | 115 | 9 | 3.7 | 14 | 9.3 |  |
| 2030/31 | Martin Howes | 18 | Crawley | League Two | — | 92 | 107 | 10 | 3.3 | 14 | 13.2 |  |
| 2030/31 | Joe Sheminant | 17 | Truro | National League South | — | 66 | 80 | 9 | 2.9 | 13 | 11.0 |  |
| 2030/31 | Nathan Lyne | 17 | Altrincham | Below North and South | — | 52 | 64 | 9 | 3.8 | 12 | 11.6 |  |
| 2030/31 | Sam Agholor | 18 | Crawley | League Two | — | 90 | 103 | 10 | 1.3 | 12 | 9.7 |  |
| 2030/31 | Tyler Brooking | 19 | Bromley | League Two | — | 85 | 98 | 10 | 3.7 | 12 | 6.8 |  |
| 2030/31 | Tyler Selley | 17 | Weston-super-Mare | Below North and South | — | 62 | 74 | 9 | 3.8 | 12 | 11.0 |  |
| 2030/31 | Aleks Lillis | 17 | Beaconsfield | Below North and South | — | 42 | 55 | 5 | 4.0 | 11 | 8.3 |  |
| 2030/31 | Donte Steede-Jackson | 18 | Southend | National League | — | 84 | 95 | 10 | 3.9 | 10 | 16.6 |  |
| 2030/31 | Mario Simmons | 17 | Frome | Below North and South | — | 57 | 67 | 6 | 3.8 | 10 | 6.6 |  |
| 2030/31 | Kevin Torres | 17 | Wimbledon | League Two | — | 82 | 90 | 5 | 2.0 | 8 | 3.7 | yes |
| 2030/31 | Noah Harrison | 17 | Solihull Moors | National League North | — | 54 | 62 | 5 | 3.0 | 8 | 8.3 |  |
| 2030/31 | Rafferty Eales | 18 | Mansfield | League One | — | 99 | 108 | 5 | 3.5 | 8 | 8.3 |  |
| 2030/31 | Alex Smith | 17 | Eastbourne Borough | National League South | — | 73 | 80 | 5 | 3.4 | 7 | 7.2 |  |
| 2030/31 | Rob House | 17 | Wealdstone | National League South | — | 75 | 82 | 10 | 4.1 | 7 | 12.1 |  |
| 2030/31 | Charlie Trinkwon | 19 | Rotherham | League Two | League One | 101 | 107 | 10 | 3.4 | 6 | 6.8 |  |
| 2030/31 | Liam Bromley | 17 | Barnet | League One | — | 69 | 75 | 4 | — | 6 | 6.6 |  |
| 2030/31 | Adebayo Fapetu | 25 | Oldham | League One | League One | 94 | 99 | 10 | 2.9 | 5 | 2.1 |  |
| 2030/31 | Bailey Westbrooke | 17 | Swindon | League One | — | 95 | 101 | 4 | 3.0 | 5 | 6.6 |  |
| 2030/31 | Leon Davis | 17 | Brackley | National League North | — | 54 | 60 | 5 | 0.5 | 5 | 6.6 |  |
| 2030/31 | Rafferty Eales | 18 | Salford | League One | — | 108 | 113 | 4 | 2.0 | 5 | 6.6 |  |
| 2030/31 | Abdoulaye Agne Bâ | 25 | Blackpool | League One | League One | 97 | 101 | 10 | 2.3 | 4 | 1.0 |  |
| 2030/31 | Chris Harper | 18 | Woking | League Two | National League | 81 | 85 | 9 | 3.4 | 4 | 8.2 |  |
| 2030/31 | Richardson Joseph | 17 | Belper | Below North and South | — | 57 | 66 | 5 | 5.4 | 4 | 8.3 |  |
| 2030/31 | Edson DeJonge-Seiros | 21 | Grimsby | League One | — | 101 | 105 | 4 | 3.0 | 3 | 2.0 |  |
| 2030/31 | Edson DeJonge-Seiros | 20 | Torreense | Portugal, Second League | — | 98 | 101 | 5 | 0.8 | 3 | 3.6 |  |
| 2030/31 | Matthew Gillies | 23 | Grimsby | League One | — | 99 | 102 | 9 | 2.8 | 3 | 3.8 |  |
| 2030/31 | Rhys Morrish | 23 | Swindon | League One | League One | 105 | 108 | 9 | 3.8 | 3 | 4.2 |  |
| 2030/31 | Toby Bell | 21 | Doncaster | League Two | League One | 96 | 99 | 4 | 3.5 | 3 | 2.0 |  |
| 2030/31 | Aimar Govea | 24 | Forest Green | League Two | — | 87 | 90 | 8 | 4.5 | 2 | 1.3 |  |
| 2030/31 | Logan Hartill | 17 | Dover | Below North and South | — | 66 | 68 | 9 | 3.4 | 2 | 7.5 |  |
| 2030/31 | Charlie Dreher | 17 | Kidderminster | National League | National League North/South | 82 | 83 | 10 | 3.0 | 1 | 11.0 | yes |
| 2030/31 | Ethan Wheatley | 24 | Barnet | League One | League One | 96 | 97 | 8 | 2.8 | 1 | 1.1 |  |
| 2030/31 | Fuad Smith | 22 | Wycombe | League Two | — | 97 | 98 | 4 | 2.2 | 1 | 2.0 |  |
| 2030/31 | Cavaghn Jeacock | 17 | Wealdstone | National League South | — | 85 | 85 | 5 | 4.2 | 0 | 5.5 |  |
| 2030/31 | Dannen Daft | 17 | Solihull Moors | National League North | — | 69 | 69 | 10 | 3.9 | 0 | 11.0 | yes |
| 2030/31 | David Crowley | 18 | Tranmere | National League | — | 85 | 86 | 10 | 1.7 | 0 | 8.8 | yes |
| 2030/31 | David McCabe | 20 | Barrow | League Two | — | 88 | 88 | 10 | 4.4 | 0 | 2.5 | yes |
| 2030/31 | Giovanni Parker | 19 | Aldershot Town | National League | League Two | 84 | 84 | 10 | 3.4 | 0 | 8.6 | yes |
| 2030/31 | Jayson Sheminant | 19 | Accrington | National League North | National League North/South | 74 | 74 | 4 | 3.2 | 0 | 3.4 | yes |
| 2030/31 | Josh Lewis | 24 | Barrow | League Two | National League | 89 | 89 | 9 | 3.4 | 0 | 2.6 | yes |
| 2030/31 | Riley Owen | 25 | Crawley | League Two | League One | 99 | 99 | 4 | 4.0 | 0 | 1.1 | yes |
| 2030/31 | Sammy Bagan | 19 | Tamworth | National League North | National League | 78 | 78 | 9 | 4.4 | 0 | 7.7 | yes |
| 2031/32 | Bailey Westbrooke | 17 | Burton | League One | League One | 102 | 118 | 6 | 3.2 | 16 | 10.0 |  |
| 2031/32 | Mekhai McBeam | 17 | Worthing | National League South | — | 69 | 85 | 6 | 3.4 | 16 | 10.0 |  |
| 2031/32 | Lucas Boatswain | 17 | Solihull Moors | National League North | — | 68 | 83 | 6 | 4.8 | 15 | 10.0 |  |
| 2031/32 | Mark Roberts | 17 | Bromley | League Two | — | 92 | 105 | 6 | 3.4 | 13 | 10.0 |  |
| 2031/32 | Warren Johnston | 17 | Billericay | National League South | — | 66 | 79 | 5 | 3.4 | 13 | 8.3 |  |
| 2031/32 | Dan Hobbs | 17 | Port Vale | League Two | National League North/South | 84 | 97 | 5 | 2.8 | 11 | 8.3 |  |
| 2031/32 | Leon Davis | 17 | Hemel Hempstead | National League South | National League North/South | 60 | 70 | 6 | 3.0 | 10 | 6.6 |  |
| 2031/32 | Richardson Joseph | 18 | Tamworth | National League North | below North/South | 66 | 74 | 6 | 3.0 | 8 | 7.7 |  |
| 2031/32 | Simon Jenkins | 17 | Bromley | League Two | National League North/South | 91 | 101 | 4 | 3.0 | 8 | 4.4 |  |
| 2031/32 | Simon Schäfer | 19 | Colchester | League One | League Two | 111 | 119 | 6 | 5.0 | 8 | 4.6 |  |
| 2031/32 | Bilel Benyahia | 17 | Taunton | National League South | — | 70 | 79 | 6 | 4.0 | 7 | 10.0 |  |
| 2031/32 | Liam Bromley | 17 | Harrogate | League Two | Championship | 84 | 90 | 6 | 4.0 | 6 | 10.0 |  |
| 2031/32 | Sam Agholor | 19 | Rotherham | League Two | League Two | 103 | 109 | 6 | 2.4 | 6 | 4.1 |  |
| 2031/32 | Dan Baxter | 18 | Hartlepool Utd | League Two | National League North/South | 92 | 96 | 6 | 2.4 | 4 | 6.0 |  |
| 2031/32 | Alex Cook | 17 | Taunton | National League South | — | 65 | 70 | 6 | 1.8 | 3 | 6.6 |  |
| 2031/32 | Cameron Welch | 17 | Taunton | National League South | — | 67 | 72 | 6 | 3.8 | 3 | 6.6 |  |
| 2031/32 | Riley Owen | 25 | Mansfield | League One | Championship | 99 | 102 | 6 | 3.0 | 3 | 0.7 | yes |
| 2031/32 | Joe Sheminant | 18 | Leamington | National League | National League North/South | 81 | 84 | 5 | 2.8 | 2 | 5.5 |  |
| 2031/32 | Adebayo Fapetu | 26 | Blackpool | League One | League One | 99 | 99 | 5 | 0.5 | 0 | 0.4 |  |
| 2031/32 | Cavaghn Jeacock | 18 | Northampton | not set | National League North/South | 87 | 89 | 3 | 0.0 | 0 | 3.3 |  |
| 2031/32 | Charlie Dreher | 18 | Bristol Rovers | League Two | National League | 83 | 83 | 5 | 1.8 | 0 | 4.5 | yes |
| 2031/32 | Edson DeJonge-Seiros | 21 | Grimsby | League Two | League One | 105 | 105 | 6 | 3.2 | 0 | 2.9 |  |
| 2031/32 | Kevin Torres | 18 | Wimbledon | League Two | League Two | 90 | 90 | 5 | 3.2 | 0 | 2.2 | yes |
| 2031/32 | Solly Bieber | 17 | Slough | National League South | — | 63 | 63 | 6 | 0.0 | 0 | 3.0 |  |

## What this cannot say

- **Who is loaned is not random.** The owner loans the players he does not need now; the strongest young players stay and start for the first team. The fits allow for age, room and starts, not for what the owner saw in a player.
- **The stalls are found after the fact.** A player is called stalled because he did not grow, so leaving him out lifts every figure. Both versions are given. That the stalled players cluster at the game's caps is the reason to think they would not have grown anywhere.
- **Home changed league each season.** League One, the Championship and the Premier League each have one season at home, with the club's facilities and staff changing alongside.
- **Starts at home are senior starts only.** What a U18 or U21 player played in youth matches is not in FMRTE's figures, so the U18s' fast growth cannot be split into matches and training.
- **One full season.** Only 2030/31 runs from July to June. The share-of-room figures come from 70 players and are checked on half of the next season.
- **The established level is known only from January 2030,** and for few players: 7 loaned below it, 9 at it, 9 above it.
- **Ability and potential are FMRTE's readings.** Potential did not change for any player in the record.
- **The league levels are one reading,** taken in July 2031.

## What it suggests for the app

The proposals are P43 to P49 in `docs/notes/proposed-changes-from-research.md`. P43, the growth estimate, was built on 14 December 2026; the rest are not decided.
