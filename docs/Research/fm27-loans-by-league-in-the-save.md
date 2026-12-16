# Loans by league in the owner's save, with 2031/32 complete

Measured on 15 December 2026 (real time) from the squad imports the app keeps of the owner's FM27 save at Oxford City. Label: **(s)**, measured in the owner's own save. The owner finished the 2031/32 season, with all but three loanees back, and asked whether the larger record says more about how players develop in different leagues on loan, and whether it justifies changes to whom the app recommends loaning out and where. The players are fictional or public professionals, and the owner cleared their names for this repository on 9 December 2026.

It follows `fm27-development-in-the-save.md` (D1), which used the record up to 7 January 2032. That review's methods are kept, so only what is new or changed is set out here.

## The answer in brief

- **The new data is the second half of 2031/32:** 360 more months, 139 of them on loan (31 loanees, 8 of them on loans that began in January). The record now holds 724 loan months.
- **On loan, the league counts when it is measured against the player. D1 missed this.** At the same starts, age and room, each 10 points a league's reputation stood higher **against his own ability** added about 0.24 ability a month (se 0.07). Each player compared only with himself across his loans gives 0.33 (se 0.11). On the months since January alone, which D1 never saw, it is 0.19 (se 0.09). D1 measured the league's reputation alone, and the effect was hidden because the stronger players went to the stronger leagues.
- **Starts held up to a league about 10 points above his ability.** From 15 below to 10 above, loanees averaged 3.2 to 4.0 starts a month, and 69% to 88% of their months reached 3. From 11 to 15 above they averaged 2.5, and only 46% of months reached 3.
- **So growth was best in a league from about 10 below his ability to 10 above it.** A loan that began 10 to 19 points below him grew about 0.24 a month less (se 0.16) than one 0 to 9 below. One that began 1 to 10 above grew 0.23 more (se 0.17). Over a nine-month loan that is about 2 ability either way. More than 10 above, the lost starts took the gain away.
- **The app's tiers often place a player 10 to 30 points below his ability.** A player of 85 is offered only the leagues below the National League, about 25 points under him, when League Two (+4) and the National League (−6) are within the window. A player of 105 is offered League Two (−16) and the National League (−26), with League One (+5) only as the stretch. A player of 125 is offered League One (−15), and never the Championship (+11).
- **The owner's own loans already went a tier higher than the app's.** 227 loan months, from August to April, were one tier above the tier the app calls comfortable. Those players started 3.35 times a month against 3.67, and grew as much at the same age and room (0.03 a month less, se 0.18).
- **The established level adds nothing once the league is measured against the player.** Loans below it and at it grew alike (−0.28, se 0.32, and −0.31, se 0.14, against players with none). Liam Bromley, established in the Championship, grew +10 in ten months at Harrogate in League Two. The app's floor would have told him to stay.
- **Starts: the bar of 3 stands, and it matters most from 19.** At 19 to 23 growth rose with starts up to 4 a month. At 18 and under, from August to April, months with 1 or 2 starts grew nearly as fast as months with more. D1's figure for the young was partly May: the lower leagues finish then, so loanees stop starting and also stop growing.
- **Confirmed, no change:** at 17 the U18s beat every loan. At 19 to 23, one or two first-team starts a month at home beat a loan.
- **Stalls:** one more stalled player went to a new loan club without growing again: Matthew Gillies, at York. A new club has now restarted one of seven stalled players.
- **Loans abroad: six began in January 2032.** Three players grew +6 to +9 in four months and two did not grow. That is too few to judge, and three of the six leagues were only starting their seasons.

## What was measured

- **The record:** 616 snapshot files from 26 January 2030 to 1 July 2032. Taking one import of each squad a day leaves 569, on 196 game days, which give 15,154 daily readings of 139 of the club's own players. There is no import between 22 May and 1 July 2032, so June 2032 is not counted. June was the month with no growth in D1.
- **Months:** as in D1 and the app's Loan record. There are 2,020 months, 1,296 at home and 724 on loan, over 139 players, 68 of them with a loan month. The reader was rebuilt for this review. It finds 1,660 months up to 7 January 2032, where D1 found 1,723. Every loan in D1's table gets the same months and growth, so the gap is in home months.
- **Loan months August to April.** D1 found growth on loan stopping in May. Most English leagues below the Championship end in late April or early May, and loanees then go on holiday. A May month on loan has few starts and no growth, whatever the league. Sections 1 to 3 use the 578 loan months from August to April, 519 of them with starts known, and every fit also allows for the calendar month. Section 4, on staying or going, keeps May, because a loan's lost May is part of what it costs.
- **A league's reputation:** the app's figures, which are the owner's readings for England (`fm27-league-reputations-in-the-save.md`) and a band's middle for a league abroad.
- **The league against his ability:** the league's reputation less his current ability. "At the loan's start" uses his ability at his first reading at the club.
- **Fits:** least squares of a month's growth on age band, room, starts (capped at 4), injury and calendar month, with standard errors that allow for one player's months moving together.
- **Long stalls:** players who kept one ability for 400 days or more below their potential. There are fifteen. Ten are D1's (Walker Shabazz-Edwards, at his potential, is not counted here), and nine of those had left the club by February 2032. The other five are new: Matthew Gillies (102 of 112), Robinho (112 of 118), Andreson Semedo (116 of 122), Tyreik Cully (116 of 127) and Edson DeJonge-Seiros (105 of 124). All five were still stalled on 1 July 2032. Figures are given with and without their months.

## 1. Starts

Loan months from August to April, by starts in the month:

| Starts in the month | 0 | 1 | 2 | 3 | 4 | 5 | 6 or more |
|---|---|---|---|---|---|---|---|
| Months | 32 | 40 | 51 | 110 | 151 | 78 | 57 |
| Ability a month | +0.50 | +0.50 | +0.80 | +0.95 | +1.08 | +0.92 | +1.26 |
| Without the long stalls | +0.55 | +0.65 | +0.95 | +1.31 | +1.35 | +1.03 | +1.50 |
| Against no start, allowing for age, room and month | — | +0.28 (se 0.16) | +0.64 (se 0.19) | +0.68 (se 0.21) | +0.77 (se 0.20) | +0.56 (se 0.22) | +0.78 (se 0.25) |

By age, against no start, allowing for age, room and month:

| Starts in the month | 1 | 2 | 3 | 4 | 5 or more |
|---|---|---|---|---|---|
| 18 and under | −0.22 | +0.58 | +0.36 | +0.39 | +0.15 |
| 18 and under, months | 13 | 26 | 51 | 87 | 77 |
| 19 to 23 | +0.36 | +0.31 | +0.55 | +0.92 | +0.95 |
| 19 to 23, months | 15 | 15 | 47 | 47 | 41 |

- **At 19 to 23, starts drive growth on loan.** Each start up to 4 added 0.23 a month (se 0.06), and 4 a month was worth about three times 1 or 2.
- **At 18 and under, beyond the first start or two, starts showed little:** 0.05 a month a start (se 0.07). Only 15 of their months had no start. Without the calendar month and with May kept in, as D1 measured it, the figure looked larger, because 38 of the young loanees' 92 in-season months with 0 to 2 starts were Mays.
- **The bar of 3 stands.** It is what the older loanees need. The young grow on loan as long as they play at all, but a 17-year-old in the U18s grows faster still (section 4).

## 2. The league against the player

### The fit

Loan months from August to April with starts known. Growth was fitted on the league's reputation and the player's ability side by side, with age, room, starts, injury and calendar month:

| Fit | Months | League, each 10 points | His ability, each 10 points |
|---|---|---|---|
| Every loan month | 519 | +0.24 (se 0.07) | −0.25 (se 0.09) |
| Without the long stalls | 418 | +0.25 (se 0.08) | −0.30 (se 0.10) |
| England only, without the long stalls | 401 | +0.22 (se 0.07) | −0.28 (se 0.10) |
| 18 and under | 269 | +0.18 (se 0.12) | −0.32 (se 0.15) |
| 19 to 23 | 177 | +0.24 (se 0.07) | −0.15 (se 0.10) |
| Months to 7 January 2032 (D1's) | 418 | +0.26 (se 0.08) | −0.29 (se 0.12) |
| Months since (new) | 101 | +0.19 (se 0.09) | −0.16 (se 0.12) |
| Each player against himself | 519 | +0.33 (se 0.11) | — |
| Each player against himself, 19 to 23 | 177 | +0.47 (se 0.10) | — |
| The league alone, his ability left out (D1's form) | 519 | +0.08 (se 0.05) | — |

- **The two figures are about equal and opposite.** What counts is the league's reputation less his ability, not either one alone: about +0.24 ability a month for each 10 points the league stands higher against him.
- **It held in every check tried.** Leaving out each league in turn gave 0.21 to 0.25. Counting minutes in place of starts gave 0.26, and adding Professionalism 0.26. Measured in the sum of the attributes it was 0.37 (se 0.14), and without the two loans whose league is in doubt (below) 0.25.
- **For 18 and under the figure points the same way but is not firm alone** (0.18, se 0.12). For 19 to 23 it is firm.
- **Why D1 missed it:** the stronger players were loaned to the stronger leagues. With his ability left out, a league's level looks worth little (0.08 here, D1's 0.05). D1 did report the league against the player (+0.25, se 0.08), but it proposed only on the level (P45).
- **At home the pattern is different.** In the first team, higher ability goes with slightly faster growth (+0.09 a month for each 10 points, se 0.04), and each season's league added only 0.03 for each 10 points. So the effect belongs to being loaned to a league near or above one's own level. It is not a rule that stronger leagues grow players faster.

### Starts against the league

Loan months from August to April, by the league's reputation less his ability at the loan's start:

| League against his ability | Months | Players | Starts a month | Months with 3 or more | Months with none | Ability a month |
|---|---|---|---|---|---|---|
| 15 or more below | 38 | 7 | 4.4 | 94% | 3% | +0.05 |
| 10 to 14 below | 82 | 18 | 3.6 | 78% | 8% | +0.73 |
| 5 to 9 below | 103 | 15 | 3.9 | 86% | 3% | +1.17 |
| 0 to 4 below | 142 | 17 | 3.2 | 69% | 9% | +1.11 |
| 1 to 5 above | 83 | 14 | 4.0 | 88% | 1% | +1.14 |
| 6 to 10 above | 57 | 11 | 3.3 | 71% | 4% | +1.33 |
| 11 to 15 above | 46 | 7 | 2.5 | 46% | 17% | +0.43 |
| 16 to 20 above | 17 | 4 | 3.0 | 69% | 0% | +0.76 |
| more than 20 above | 10 | 3 | 2.7 | 67% | 33% | +1.80 |

- **Starts held up to 10 above and fell after.** Most of the loans 11 to 15 above were players of 23 to 26 in League One. The ones further above were mostly January loans abroad, which is why the starts recover there.
- **The months 15 or more below are seven players:** Aidan Francis-Clarke (25), Fuad Smith (24, at Karvan FK), Tyler Tingey (23), Cavaghn Jeacock and Logan Hartill (17 and 18), and the stalled Edson DeJonge-Seiros and Sammy Bagan. They started almost every week and grew almost nothing.

### Growth by where the loan began

Against a loan that began 0 to 9 points below his ability, allowing for age, room, injury and calendar month, but not for starts (so a league that costs starts pays for it here):

| League against his ability at the loan's start | Months | Players | Ability a month | Against 0 to 9 below | Without the long stalls |
|---|---|---|---|---|---|
| 20 or more below | 7 | 2 | +0.00 | −0.35 (se 0.18) | −0.48 (se 0.20) |
| 10 to 19 below | 113 | 23 | +0.55 | −0.24 (se 0.16) | −0.36 (se 0.18) |
| 0 to 9 below | 245 | 29 | +1.13 | — | — |
| 1 to 10 above | 140 | 22 | +1.22 | +0.23 (se 0.17) | +0.17 (se 0.19) |
| more than 10 above | 73 | 13 | +0.70 | −0.04 (se 0.25) | −0.20 (se 0.28) |

- **The best window is from about 10 below his ability to 10 above it.** Below it a loan grew less while still giving starts. Above it the starts fell away.
- **Only two loans began 20 or more below the player,** so the cost there is mostly inferred from the slope: 20 to 30 points below would be about 0.5 to 0.7 a month less at the same starts.
- **Outgrowing a league:** nine loanees grew past 20 points above their league's reputation during a loan (Dan Baxter, Dan Hobbs, Lucas Boatswain, Mekhai McBeam, Sam Agholor, Simon Jenkins, Simon Schäfer, Tyler Selley and Warren Johnston). All nine grew more slowly afterwards, from about 3.4 a month to 0.8, with their starts unchanged. But the crossing always came late in the season, when growth on loan slows anyway. Within each loan, allowing for the calendar month, the drop is 0.5 a month (se 0.55), which is not firm.

### Against the app's tiers

The app offers the tier where his ability makes him a comfortable starter (`comfortableTierFromAbility`: 90 → Tier 6, 110 → Tier 5, 130 → Tier 4, 140 → Tier 3), the tier below as the minimum, and the tier above as "a stretch, if a club there will start him". This table shows each English league with its reputation less his ability in brackets:

| His ability | Comfortable tier | Minimum | Stretch | Within 10 of his ability |
|---|---|---|---|---|
| 70 | below the National League | the same | National League (+9), League Two (+19) | National League (+9), North or South (−7) |
| 80 | below the National League | the same | National League (−1), League Two (+9) | League Two (+9), National League (−1) |
| 85 | below the National League | the same | National League (−6), League Two (+4) | League Two (+4), National League (−6) |
| 90 | League Two (−1), National League (−11) | below the National League | League One (+20) | League Two (−1) |
| 100 | League Two (−11), National League (−21) | below the National League | League One (+10) | League One (+10) |
| 105 | League Two (−16), National League (−26) | below the National League | League One (+5) | League One (+5) |
| 115 | League One (−5) | League Two (−26), National League (−36) | none listed (Tier 4) | League One (−5) |
| 125 | League One (−15) | League Two (−36) | none listed (Tier 4) | none: League One −15, Championship +11 |
| 135 | none listed (Tier 4) | League One (−25) | Championship (+1) | Championship (+1) |

- **The owner's choices already ran a tier higher.** By the app's tiers at each loan's start, from August to April, 327 months were in the comfortable tier, 227 one tier above it, 21 two or more above, and 3 in the tier below. The months one tier above started 3.35 times a month against 3.67, and grew the same at the same age and room (−0.03, se 0.18).
- **The minimum tier was hardly ever used,** so the record cannot test it directly. By the slope it costs about half an ability point a month.
- **The tier table comes from FM24 research and is labelled derived.** These figures are FM27, from the save.

## 3. The established level

Loan months from August to April, by the loan's league against the highest league where the record shows him with 11 starts or 990 minutes in an earlier season. That is the app's rule since 14 December 2026, applied at home and on loan:

| Loan's league against his established level | Months | Players | Ability a month | Allowing for age, room, starts and month | And for the league against his ability |
|---|---|---|---|---|---|
| No established level | 363 | 58 | +1.22 | — | — |
| Above it | 89 | 14 | +0.82 | +0.05 (se 0.19) | −0.04 (se 0.19) |
| At it | 70 | 10 | +0.44 | −0.17 (se 0.16) | −0.31 (se 0.14) |
| Below it | 56 | 11 | +0.25 | −0.43 (se 0.21) | −0.28 (se 0.32) |

- **Below and at the established level look alike** once the league against his ability is allowed for. The established level adds no difference between them. Both sit under the players with no established level, who are younger. The age bands lump 19 with 23, so that difference is likely age.
- **Seven of the eleven players below it were stalled or 24 and over.** Parker, Bagan, Owen, DeJonge-Seiros and Gillies were stalled. Duville-Parsemain and Fuad Smith were 24 and over. Of the other four, Liam Bromley grew +10 in 10 months, and Stephen Bonney and Toby Bell +3 in 4 each. Finn Inglethorpe, on 1.5 starts a month at Watford, did not grow.
- **The floor in the app now only stops leagues being offered.** For a player "likely to keep developing", no league below his established level is offered, and if none at or above it would start him, he is told to stay. The save does not support that.

## 4. Staying or going, by age

In-season months, May included. Against the reference named, allowing for age, room, injury and calendar month:

| Age | Where | Months | Players | Ability a month | Against the reference |
|---|---|---|---|---|---|
| 17 | U18s (reference) | 33 | 12 | +2.24 | — |
| 17 | U21s | 58 | 20 | +1.19 | −1.22 (se 0.27) |
| 17 | Loan, 3 or more starts | 103 | 26 | +1.87 | −0.82 (se 0.34) |
| 17 | Loan, 1 or 2 starts | 25 | 18 | +0.92 | −1.24 (se 0.29) |
| 18 | U21s | 46 | 13 | +0.59 | |
| 18 | Loan, 3 or more starts | 113 | 30 | +0.94 | |
| 18 | Loan, 1 or 2 starts | 40 | 26 | +0.65 | |
| 18 | Loan, no start | 17 | 12 | +0.24 | |
| 19-23 | U21s (reference) | 47 | 12 | +0.21 | — |
| 19-23 | First team, no start | 105 | 23 | +0.14 | +0.14 (se 0.13) |
| 19-23 | First team, 1 or 2 starts | 91 | 27 | +0.73 | +0.66 (se 0.15) |
| 19-23 | First team, 3 or more starts | 145 | 26 | +0.94 | +0.90 (se 0.13) |
| 19-23 | Loan, 1 or 2 starts | 52 | 26 | +0.37 | +0.19 (se 0.11) |
| 19-23 | Loan, 3 or more starts | 140 | 31 | +0.74 | +0.56 (se 0.16) |
| 24 and over | First team, no start | 104 | 21 | +0.01 | |
| 24 and over | First team, 3 or more starts | 76 | 15 | +0.49 | |
| 24 and over | Loan, 3 or more starts | 47 | 12 | +0.28 | |

- **At 17 the U18s are now clearly ahead of a loan with regular starts** once the calendar month is allowed for. D1 found them about level. The app's U18s rule stands.
- **At 18, a loan with 1 or 2 starts a month grew as the U21s did,** not less. The app's sentence for a running loan behind its starts ("…grew less on loan than at home") holds at 17 but is not shown at 18.
- **At 19 to 23, one or two first-team starts at home still beat a loan with regular starts.**
- **At 24 and over, a regular-starting loan gave about +0.3 a month,** against nothing for a first-team player who did not start. The app has not considered players over 23 since 13 December 2026, on the owner's reading that a loan does not raise value. The growth is small, and that decision is not reopened here.

## 5. The stalls

- **No new loan club restarted a stalled player in 2031/32.** Matthew Gillies (91% of potential) went to York in January and stayed at 102. Edson DeJonge-Seiros stayed at 105 through 35 starts at Grimsby, his loan club the season before as well. Riley Owen's rise at Mansfield (+4, from November 2031) is the one restart, as in D1.
- **Counted as D1 counted them, a new loan club restarted one of seven players:** Lewis, Bagan, Parker, Jayson Sheminant, Dreher, Owen and Gillies. The app's sentence says one of six.
- **The one who restarted, Owen, was between caps (79%).** None of those at or near a cap restarted: Lewis, Bagan and Parker at 86%, and Dreher at 75%.

## 6. Loans abroad

Six loans abroad began in January 2032, each with four months counted:

- Elvis Tavares, Västerås: +9
- Alan Locke, Samsunspor: +7
- Martin Howes, Neom: +6
- Donte Steede-Jackson, Dorados: +2
- Leon Scarlett, Tosu: 0
- Tyler Tingey, HJK: 0

The Swedish, Finnish and Japanese seasons run through the calendar year, so their first months were pre-season. A band's reputation is its middle, ±10. The fits above hold with every loan abroad left out (England only: +0.21, se 0.07). Tingey, Steede-Jackson and Tavares are still out.

## Every 2031/32 loan

"Months counted" are in-season months wholly at the club, May included. "League against his ability" is the league's reputation less his ability at his first reading there, with a band abroad placed at its middle.

| Player | Age | Loan club | League | From | Ability at first reading | at last | League against his ability | Months counted | Starts a month | Grew in them | Long stall |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Bailey Westbrooke | 17 | Burton | League One | summer | 102 | 124 | +8 | 10 | 3.6 | 22 |  |
| Mekhai McBeam | 17 | Worthing | National League South | summer | 69 | 91 | −6 | 10 | 3.8 | 22 |  |
| Warren Johnston | 17 | Billericay | National League South | summer | 66 | 85 | −3 | 9 | 3.8 | 19 |  |
| Lucas Boatswain | 17 | Solihull Moors | National League North | summer | 68 | 85 | −5 | 10 | 4.3 | 17 |  |
| Mark Roberts | 17 | Bromley | League Two | summer | 92 | 105 | −3 | 10 | 2.9 | 13 |  |
| Bilel Benyahia | 17 | Taunton | National League South | summer | 70 | 84 | −7 | 10 | 3.9 | 12 |  |
| Dan Hobbs | 17 | Port Vale | League Two | summer | 84 | 97 | +5 | 5 | 2.8 | 11 |  |
| Richardson Joseph | 18 | Tamworth | National League North | summer | 66 | 77 | −3 | 10 | 3.0 | 11 |  |
| Sam Agholor | 19 | Rotherham | League Two | summer | 103 | 113 | −14 | 10 | 3.4 | 10 |  |
| Liam Bromley | 17 | Harrogate | League Two | summer | 84 | 94 | +5 | 10 | 3.9 | 10 |  |
| Leon Davis | 17 | Hemel Hempstead | National League South | summer | 60 | 70 | +3 | 10 | 3.0 | 10 |  |
| Simon Schäfer | 19 | Colchester | League One | summer | 111 | 120 | −1 | 10 | 4.1 | 9 |  |
| Simon Jenkins | 17 | Bromley | League Two | summer | 91 | 101 | −2 | 4 | 3.0 | 8 |  |
| Dan Baxter | 18 | Hartlepool Utd | League Two | summer | 92 | 100 | −3 | 10 | 2.3 | 8 |  |
| Riley Owen | 25 | Mansfield | League One | summer | 99 | 103 | +11 | 10 | 2.6 | 4 | yes |
| Cameron Welch | 17 | Taunton | National League South | summer | 67 | 72 | −4 | 5 | 4.0 | 3 |  |
| Alex Cook | 17 | Taunton | National League South | summer | 65 | 70 | −2 | 5 | 2.2 | 3 |  |
| Joe Sheminant | 18 | Leamington | National League | summer | 81 | 84 | −2 | 9 | 3.3 | 2 |  |
| Adebayo Fapetu | 26 | Blackpool | League One | summer | 99 | 99 | +11 | 5 | 0.5 | 0 |  |
| Edson DeJonge-Seiros | 21 | Grimsby | League Two | summer | 105 | 105 | −16 | 10 | 3.2 | 0 | yes |
| Cavaghn Jeacock | 18 | Northampton | National League | summer | 87 | 89 | −8 | 3 | 0.0 | 0 |  |
| Kevin Torres | 18 | Wimbledon | League Two | summer | 90 | 90 | −1 | 5 | 3.2 | 0 | yes |
| Charlie Dreher | 18 | Bristol Rovers | League Two | summer | 83 | 83 | +6 | 5 | 1.8 | 0 | yes |
| Solly Bieber | 17 | Slough | National League South | summer | 63 | 63 | +0 | 10 | 0.2 | 0 |  |
| Elvis Tavares | 19 | Västerås SK | abroad, Good | January | 95 | 104 | +35 | 4 | 2.0 | 9 |  |
| Charlie Trinkwon | 20 | FC Noah | League One (as set) | January | 109 | 117 | +1 | 4 | 4.2 | 8 |  |
| Alan Locke | 20 | Samsunspor | abroad, Impressive | January | 119 | 126 | +31 | 4 | 2.0 | 7 |  |
| Martin Howes | 19 | Neom S.C. | abroad, Good | January | 110 | 116 | +20 | 4 | 2.8 | 6 |  |
| Rafferty Eales | 19 | Huddersfield | League One | January | 118 | 124 | −8 | 4 | 3.8 | 6 |  |
| Stephen Bonney | 20 | Huddersfield | League One | January | 123 | 126 | −13 | 4 | 3.8 | 3 |  |
| Gakuto Nakashima | 19 | Blackburn | Championship | January | 117 | 120 | +19 | 4 | 1.5 | 3 |  |
| Donte Steede-Jackson | 19 | Dorados | abroad, Decent | January | 98 | 100 | −8 | 4 | 2.3 | 2 |  |
| Alexandre Duville-Parsemain | 28 | York | League Two | January | 100 | 100 | −11 | 4 | 1.5 | 0 |  |
| Matthew Gillies | 24 | York | League Two | January | 102 | 102 | −13 | 4 | 2.0 | 0 | yes |
| Fuad Smith | 24 | Karvan FK | National League North (as set) | January | 100 | 101 | −37 | 4 | 4.2 | 0 |  |
| Tyler Tingey | 23 | HJK | abroad, Fairly Good | January | 125 | 125 | −15 | 4 | 3.0 | 0 |  |
| Finn Inglethorpe | 23 | Watford | League One | January | 123 | 123 | −13 | 4 | 1.5 | 0 |  |
| Leon Scarlett | 22 | Tosu | abroad, Good | January | 110 | 111 | +20 | 3 | 2.7 | 0 |  |
| Charley Kasujja | 20 | Bristol City | Championship | January | 129 | 129 | +7 | 4 | 3.0 | 0 |  |

- **FC Noah and Karvan FK are set in the app as League One and the National League North.** The game's clubs of those names play abroad, so these entries may be mistakes in the club-league sheet. The fits barely change without them (+0.25, se 0.07).
- **Players of 17 to 20 within 10 of their league who started regularly nearly all grew.** The exceptions are Kevin Torres (stalled), Charley Kasujja (129 of 136, at the 95% cap) and Joe Sheminant (+2 in 9 months).

## What this cannot say

- **Who went where was chosen.** The owner, the Better AI plugin's bids and the clubs decided each loan. A club that bid for a player above its level may have meant to start him. The app names a league before any club is found, so the starts measured above a player's level come from the owner's loans, not from any club in the league. The Loan fit tab exists to check the starts at a particular club.
- **Each figure is a fit.** It allows for age, room, starts, injury and calendar month, but not for what the owner saw in a player. Compared only with himself, each player gives a larger figure (0.33), not a smaller one.
- **For 18 and under the league's effect is not firm on its own** (0.18, se 0.12), nor is the effect of starts beyond the first one or two.
- **A league's reputation is one reading,** taken in July 2031, and a band abroad is placed at its middle.
- **Only two loans began 20 or more below the player,** so the cost of the app's minimum tier is inferred, not measured.
- **The slowdown after outgrowing a league** cannot be told apart from the slowdown late in every season.
- **June 2032 is not in the record,** since there was no import between 22 May and 1 July.

## What it suggests for the app

The proposals are P50 to P53 in `docs/notes/proposed-changes-from-research.md`. P50 meets the trigger the owner set for P45 on 14 December 2026: among loans alone, the league's effect is now well over 2 standard errors once it is measured against the player's ability.
