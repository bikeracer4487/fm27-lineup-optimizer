# Loans by league in the owner's save, with 2031/32 complete

Measured on 15 December 2026 (real time) from the squad imports the app keeps of the owner's FM27 save at Oxford City. Label: **(s)**, measured in the owner's own save. The owner finished the 2031/32 season, with all but three loanees back, and asked whether the larger record says more about how players develop in different leagues on loan, and whether it justifies changes to whom the app recommends loaning out and where. The players are fictional or public professionals, and the owner cleared their names for this repository on 9 December 2026.

It follows `fm27-development-in-the-save.md` (D1), which used the record up to 7 January 2032. That review's methods are kept, so only what is new or changed is set out here.

**The yardstick.** A loan is placed against **the league the game itself names for the player**. The coach report gives that line under the Current Ability stars, for example "Good Sky Bet Championship player". The owner read it for 59 players at the end of 2031/32 (section 2). FMRTE has no column for it.

A first draft of this document instead measured a league by its reputation less the player's ability. The owner pointed out that the two are different scales: a league's reputation is not the ability of its players, and the rule would have kept a player out of the Premier League until he was among its best. That draft was replaced before it was pushed.

## The answer in brief

- **The new data is the second half of 2031/32:** 360 more months, 139 of them on loan (31 loanees, 8 of them on loans that began in January). The record now holds 724 loan months.
- **The game's lines are about 11 ability points apart.** It first calls a player a National League player at about 84, a League Two player at 95, a League One player at 105, a Championship player at 116 and a Premier League player at 128. Each line is blurred by 2 or 3 points. Below 84 the game calls everyone a North/South player, down to 61 at least. It names no league below that, which it does not simulate in this save.
- **From 84 up, a loan one league above the game's league for him grew him more.** Those loans grew 0.32 ability a month more than loans to his own league (se 0.15; 24 loans, against 17), with starts holding (3.35 a month against 3.20). At 19 to 23 the gain is 0.35 (se 0.16). Over a season that is about 3 ability. Two leagues above was tried once from 84 up, so it is not measured.
- **Under 84, North/South and the leagues below it grew players alike** (+1.28 and +1.55 a month, with about 4 starts). Young players who start grow wherever they are.
- **The app's tiers aim at his own league or lower from 84 up.** It offers League One to a player of 116 to 127, whom the game calls a Championship player. A player of 128 or more, whom the game calls a Premier League player, gets League One, or nothing English. Most of the owner's loans already went a league above the app's choice.
- **At the same ability, each English league higher added about 0.28 ability a month** at the same starts, age and room (se 0.12). This agrees with the result above.
- **The established level adds nothing once the league and his ability are allowed for.** Liam Bromley, established in the Championship, grew +10 in ten months at Harrogate in League Two. The app's floor would have told him to stay.
- **Starts: the bar of 3 stands, and it matters most from 19.** At 19 to 23 growth rose with starts up to 4 a month. At 18 and under, from August to April, months with 1 or 2 starts grew nearly as fast as months with more. D1's figure for the young was partly May: the lower leagues finish then, so loanees stop starting and stop growing at once.
- **Confirmed, no change:** at 17 the U18s beat every loan, and at 19 to 23 one or two first-team starts a month at home beat a loan.
- **Stalls:** one more stalled player went to a new loan club without growing again: Matthew Gillies, at York. A new club has now restarted one of seven stalled players.

## What was measured

- **The record:** 616 snapshot files from 26 January 2030 to 1 July 2032. Taking one import of each squad a day leaves 569, on 196 game days, which give 15,154 daily readings of 139 of the club's own players. There is no import between 22 May and 1 July 2032, so June 2032 is not counted. June was the month with no growth in D1.
- **Months:** as in D1 and the app's Loan record. There are 2,020 months, 1,296 at home and 724 on loan, over 139 players, 68 of them with a loan month. The reader was rebuilt for this review. It finds 1,660 months up to 7 January 2032, where D1 found 1,723. Every loan in D1's table gets the same months and growth, so the gap is in home months.
- **Loan months August to April.** D1 found growth on loan stopping in May. Most English leagues below the Championship end in late April or early May, and loanees then go on holiday, so a May month on loan has few starts and no growth whatever the league. Sections 1, 3 and 5 use the loan months from August to April, and every fit also allows for the calendar month. Section 6, on staying or going, keeps May, because a loan's lost May is part of what it costs.
- **English loans only** in sections 3 and 4. The game names English leagues, and the leagues abroad have no line. Two clubs are left out because their leagues look mis-set in the app (FC Noah and Karvan FK; see the 2031/32 table).
- **The game's league for him** is the league whose line his ability had reached at the loan's first reading, by the lines of section 2.
- **Fits:** least squares of a month's growth on age band, room, injury and calendar month, with starts where they are named. Standard errors allow for one player's months moving together.
- **Long stalls:** players who kept one ability for 400 days or more below their potential. There are fifteen. Ten are D1's (Walker Shabazz-Edwards, at his potential, is not counted here), and nine of those had left the club by February 2032. The other five are new: Matthew Gillies (102 of 112), Robinho (112 of 118), Andreson Semedo (116 of 122), Tyreik Cully (116 of 127) and Edson DeJonge-Seiros (105 of 124). All five were still stalled on 1 July 2032.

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
- **At 18 and under, beyond the first start or two, starts showed little:** 0.05 a month a start (se 0.07). Only 15 of their months had no start. Without the calendar month and with May kept in, as D1 measured it, the figure looked larger. That is because 38 of the young loanees' 92 in-season months with 0 to 2 starts were Mays.
- **The bar of 3 stands.** It is what the older loanees need. The young grow on loan as long as they play, but a 17-year-old in the U18s grows faster still (section 6).

## 2. The game's league for a player

The coach report's line under Current Ability, read by the owner at the end of 2031/32, beside each player's ability in the import of 1 July 2032. The owner abbreviated some lines, so the grade words are as he gave them:

| The game's line | Players and their abilities |
|---|---|
| Good Premier League | Gallet 144, Wright 141, Douglas 138, Ezenwata 136 |
| Decent Premier League | Hidaka 132, Nibombe 131, Pesquer 130, Iddrissou 128 |
| Leading Championship | McGlinchey 127 |
| Good Championship | Kasujja 129, Locke 126, Westbrooke 124, Eales 124, Dixon 122 |
| Decent Championship | Hamill 122, Nakashima 121, Schäfer 120, Kante 120, Cully 116 |
| Leading League One | Semedo 116 |
| Good League One | Scarlett 111 |
| Decent League One | Jenkins 108, Hobbs 106, Roberts 106, DeJonge-Seiros 105, Gebel 105 |
| Good League Two | Gillies 102, Fuad Smith 101, Duville-Parsemain 100, Baxter 100, Brooking 99 |
| Decent League Two | Bromley 95 |
| Good National League | Jeacock 89 |
| National League standard | Tewkesbury 84 |
| Leading North/South | Boatswain 85, Benyahia 85, Johnston 85, House 84, Joe Sheminant 84, Joseph 77, Davis 70 |
| North/South standard | Downes 83, Clark 77, Edmondson 71, Gilsenan 70, Viana 64, Mawson 63, Emberson 62, Sattler 61 |

The lines, taken where the game first names a league:

| League | From about | Overlap seen |
|---|---|---|
| Premier League | 128 | Iddrissou 128 "Decent Premier League", Kasujja 129 "Good Championship" |
| Championship | 116 | Cully 116 "Decent Championship", Semedo 116 "Leading League One" |
| League One | 105 | none seen |
| League Two | 95 | none seen |
| National League | 84 | Tewkesbury 84 "National League standard", Boatswain, Benyahia and Johnston 85 "Leading North/South" |
| North/South | everyone below | no player was named by a lower league, down to 61 |

- **The lines are about 11 points apart:** 128, 116, 105, 95, 84.
- **They are blurred by 2 or 3 points.** The game's judgement may be its coach's, or weighted by position, and this list cannot tell which. Six of the eight "North/South standard" players are in the U18s, where a different coach judges.
- **The game does not simulate the leagues below North/South in this save,** and it names no player by them. So it cannot place a player of under 84 any more finely than North/South.
- **This is one reading, at one date.** Whether the lines move with the leagues' reputations each season is not known.

## 3. Loans against the game's league for him

English loan months from August to April, by the loan's league against the game's league for him at the loan's start:

**Players of 84 and up**, where the game's lines tell the leagues apart:

| Loaned to | Loans | Months | Starts a month | Months with 3 or more | Ability a month | Without the long stalls | Against his own league |
|---|---|---|---|---|---|---|---|
| A league below his own | 6 | 25 | 3.7 | 83% | +0.24 | +0.38 | −0.05 (se 0.22) |
| His own league | 17 | 93 | 3.2 | 67% | +0.56 | +0.79 | — |
| One league above | 24 | 170 | 3.35 | 72% | +1.01 | +1.26 | +0.32 (se 0.15) |
| Two leagues above | 1 | 9 | 3.25 | 62% | +0.56 | +0.56 | — |

**Players under 84**, whom the game calls North/South players:

| Loaned to | Loans | Months | Starts a month | Months with 3 or more | Ability a month |
|---|---|---|---|---|---|
| Below North/South | 8 | 44 | 4.0 | 84% | +1.55 |
| North/South | 27 | 158 | 3.9 | 85% | +1.28 |
| The National League | 5 | 26 | 3.8 | 84% | +0.42 |
| League Two or League One | 4 | 22 | 2.75 | 56% | +0.82 |

- **From 84 up, the league above his own was the better loan.** It grew 0.32 a month more after age, room and calendar month, about 3 ability over a season. The two groups were the same age (20.4 and 20.5) and had the same room (30). Starts held: 3.35 a month against 3.20. At 19 to 23 the gain is 0.35 (se 0.16).
- **Two leagues above was tried once from 84 up** (Adebayo Fapetu at Oldham), so it is not measured. Over all ages, loans two leagues above the game's league started less: 2.9 a month, with 58% of months reaching 3.
- **A league below his own** is mostly the January 2032 loans of Championship-rated players to League One, and players already stalled. Six loans say nothing firm.
- **Under 84, North/South and below grew players alike.** The few loans from there to the National League or League Two grew less, but those were 9 loans, four of them by stalled players.
- **At the same ability, each English league higher** added 0.28 ability a month at the same starts, age and room (se 0.12; 0.29 at 19 to 23). Comparing each player only with himself across his loans gives 0.27 (se 0.21). This measures the same thing without the game's lines, and agrees with them.
- **Outgrowing a league during a loan:** thirteen loanees passed the game's line into a higher league than their loan club's during the loan. Most grew more slowly afterwards. But the crossing always came late in the season, and within each loan, allowing for the calendar month, the drop is 0.15 a month (se 0.43). That is not firm.

## 4. Against the app's tiers

The app offers the tier where his ability makes him a comfortable starter (`comfortableTierFromAbility`: 90 → Tier 6, 110 → Tier 5, 130 → Tier 4, 140 → Tier 3; FM24 research, labelled derived). It also offers the tier below as the minimum, and the tier above as "a stretch, if a club there will start him". In the game's terms:

| His ability | The game's league for him | The app's comfortable tier |
|---|---|---|
| under 84 | North/South | below the National League: his own league |
| 84 to 89 | National League | below the National League: a league below |
| 90 to 94 | National League | League Two or the National League: his own league or above |
| 95 to 104 | League Two | League Two or the National League: his own league or below |
| 105 to 109 | League One | League Two or the National League: one or two leagues below |
| 110 to 115 | League One | League One: his own league |
| 116 to 127 | Championship | League One: a league below |
| 128 to 129 | Premier League | League One: two leagues below |
| 130 to 139 | Premier League | no English league; League One as the minimum |

- **From 84 up, the app aims at his own league or below,** and the best loans in the save were a league above it.
- **The owner's loans already went higher.** Of the 48 English loans of players of 84 and up, 24 went a league above the game's league for him, and 17 to it.

## 5. The established level

Loan months from August to April, by the loan's league against the highest league where the record shows him with 11 starts or 990 minutes in an earlier season. That is the app's rule since 14 December 2026, applied at home and on loan:

| Loan's league against his established level | Months | Players | Ability a month | Allowing for age, room, starts and month | And for the league and his ability |
|---|---|---|---|---|---|
| No established level | 363 | 58 | +1.22 | — | — |
| Above it | 89 | 14 | +0.82 | +0.05 (se 0.19) | −0.04 (se 0.19) |
| At it | 70 | 10 | +0.44 | −0.17 (se 0.16) | −0.31 (se 0.14) |
| Below it | 56 | 11 | +0.25 | −0.43 (se 0.21) | −0.28 (se 0.32) |

- **Below and at the established level look alike** once the league and his ability are allowed for. The established level adds no difference between them. Both sit under the players with no established level, who are younger. The age bands lump 19 with 23, so that gap is likely age.
- **Seven of the eleven players below it were stalled or 24 and over.** Parker, Bagan, Owen, DeJonge-Seiros and Gillies were stalled, and Duville-Parsemain and Fuad Smith were 24 and over. Of the other four, Liam Bromley grew +10 in 10 months, and Stephen Bonney and Toby Bell +3 in 4 each. Finn Inglethorpe, on 1.5 starts a month at Watford, did not grow.
- **The floor in the app now only stops leagues being offered.** For a player "likely to keep developing", no league below his established level is offered, and if none at or above it would start him, he is told to stay. The save does not support that.

## 6. Staying or going, by age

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

## 7. The stalls

- **No new loan club restarted a stalled player in 2031/32.** Matthew Gillies (91% of potential) went to York in January and stayed at 102. Edson DeJonge-Seiros stayed at 105 through 35 starts at Grimsby, his loan club the season before as well. Riley Owen's rise at Mansfield (+4, from November 2031) is the one restart, as in D1.
- **Counted as D1 counted them, a new loan club restarted one of seven players:** Lewis, Bagan, Parker, Jayson Sheminant, Dreher, Owen and Gillies. The app's sentence says one of six.
- **The one who restarted, Owen, was between caps (79%).** None of those at or near a cap restarted: Lewis, Bagan and Parker at 86%, and Dreher at 75%.

**Counted again on 20 December 2026, up to 1 July 2033, by the app's own stall rule** (no growth in six months, 24 or under, below potential), taking the ability 120 to 300 days after the move:

- **With June and July left out of the six months, as the app counts since that day: none of 7** gained 3 or more: Kasujja, Gillies, Dreher, Torres, Jayson Sheminant and Jensen 0, Fuad Smith +2. The app's sentence says this.
- **With every month counted: 5 of 15:** Warren Johnston +13, Ellis Errington +10, Aimar Govea, Fuad Smith and Rhys Morrish +3 each. All five moved in July to September, shown flat for less than six months once the close season is left out, so they may not have been stalled at all. For Govea, Smith and Morrish, who moved in 2030, the readings begin on 26 January 2030, so they may have been flat for longer than is shown.

## 8. Loans abroad

Six loans abroad began in January 2032, each with four months counted:

- Elvis Tavares, Västerås: +9
- Alan Locke, Samsunspor: +7
- Martin Howes, Neom: +6
- Donte Steede-Jackson, Dorados: +2
- Leon Scarlett, Tosu: 0
- Tyler Tingey, HJK: 0

The Swedish, Finnish and Japanese seasons run through the calendar year, so their first months were pre-season. The game's descriptions name English leagues only, so these loans are outside sections 3 and 4. Tingey, Steede-Jackson and Tavares are still out. Tavares had not played at the club long enough for the coach to describe him.

## Every 2031/32 loan

"Months counted" are in-season months wholly at the club, May included. "The game's league for him" is the one his ability at his first reading there had reached, by the lines of section 2.

| Player | Age | Loan club | League | From | Ability at first reading | at last | The game's league for him | Loaned to | Months counted | Starts a month | Grew in them | Long stall |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Bailey Westbrooke | 17 | Burton | League One | summer | 102 | 124 | League Two | one above | 10 | 3.6 | 22 |  |
| Mekhai McBeam | 17 | Worthing | National League South | summer | 69 | 91 | North/South | his own | 10 | 3.8 | 22 |  |
| Warren Johnston | 17 | Billericay | National League South | summer | 66 | 85 | North/South | his own | 9 | 3.8 | 19 |  |
| Lucas Boatswain | 17 | Solihull Moors | National League North | summer | 68 | 85 | North/South | his own | 10 | 4.3 | 17 |  |
| Mark Roberts | 17 | Bromley | League Two | summer | 92 | 105 | National League | one above | 10 | 2.9 | 13 |  |
| Bilel Benyahia | 17 | Taunton | National League South | summer | 70 | 84 | North/South | his own | 10 | 3.9 | 12 |  |
| Dan Hobbs | 17 | Port Vale | League Two | summer | 84 | 97 | National League | one above | 5 | 2.8 | 11 |  |
| Richardson Joseph | 18 | Tamworth | National League North | summer | 66 | 77 | North/South | his own | 10 | 3.0 | 11 |  |
| Sam Agholor | 19 | Rotherham | League Two | summer | 103 | 113 | League Two | his own | 10 | 3.4 | 10 |  |
| Liam Bromley | 17 | Harrogate | League Two | summer | 84 | 94 | National League | one above | 10 | 3.9 | 10 |  |
| Leon Davis | 17 | Hemel Hempstead | National League South | summer | 60 | 70 | North/South | his own | 10 | 3.0 | 10 |  |
| Simon Schäfer | 19 | Colchester | League One | summer | 111 | 120 | League One | his own | 10 | 4.1 | 9 |  |
| Simon Jenkins | 17 | Bromley | League Two | summer | 91 | 101 | National League | one above | 4 | 3.0 | 8 |  |
| Dan Baxter | 18 | Hartlepool Utd | League Two | summer | 92 | 100 | National League | one above | 10 | 2.3 | 8 |  |
| Riley Owen | 25 | Mansfield | League One | summer | 99 | 103 | League Two | one above | 10 | 2.6 | 4 | yes |
| Cameron Welch | 17 | Taunton | National League South | summer | 67 | 72 | North/South | his own | 5 | 4.0 | 3 |  |
| Alex Cook | 17 | Taunton | National League South | summer | 65 | 70 | North/South | his own | 5 | 2.2 | 3 |  |
| Joe Sheminant | 18 | Leamington | National League | summer | 81 | 84 | North/South | one above | 9 | 3.3 | 2 |  |
| Adebayo Fapetu | 26 | Blackpool | League One | summer | 99 | 99 | League Two | one above | 5 | 0.5 | 0 |  |
| Edson DeJonge-Seiros | 21 | Grimsby | League Two | summer | 105 | 105 | League One | one below | 10 | 3.2 | 0 | yes |
| Cavaghn Jeacock | 18 | Northampton | National League | summer | 87 | 89 | National League | his own | 3 | 0.0 | 0 |  |
| Kevin Torres | 18 | Wimbledon | League Two | summer | 90 | 90 | National League | one above | 5 | 3.2 | 0 | yes |
| Charlie Dreher | 18 | Bristol Rovers | League Two | summer | 83 | 83 | North/South | two above | 5 | 1.8 | 0 | yes |
| Solly Bieber | 17 | Slough | National League South | summer | 63 | 63 | North/South | his own | 10 | 0.2 | 0 |  |
| Elvis Tavares | 19 | Västerås SK | abroad, Good | January | 95 | 104 | League Two | — | 4 | 2.0 | 9 |  |
| Charlie Trinkwon | 20 | FC Noah | League One (as set) | January | 109 | 117 | League One | — | 4 | 4.2 | 8 |  |
| Alan Locke | 20 | Samsunspor | abroad, Impressive | January | 119 | 126 | Championship | — | 4 | 2.0 | 7 |  |
| Martin Howes | 19 | Neom S.C. | abroad, Good | January | 110 | 116 | League One | — | 4 | 2.8 | 6 |  |
| Rafferty Eales | 19 | Huddersfield | League One | January | 118 | 124 | Championship | one below | 4 | 3.8 | 6 |  |
| Stephen Bonney | 20 | Huddersfield | League One | January | 123 | 126 | Championship | one below | 4 | 3.8 | 3 |  |
| Gakuto Nakashima | 19 | Blackburn | Championship | January | 117 | 120 | Championship | his own | 4 | 1.5 | 3 |  |
| Donte Steede-Jackson | 19 | Dorados | abroad, Decent | January | 98 | 100 | League Two | — | 4 | 2.3 | 2 |  |
| Alexandre Duville-Parsemain | 28 | York | League Two | January | 100 | 100 | League Two | his own | 4 | 1.5 | 0 |  |
| Matthew Gillies | 24 | York | League Two | January | 102 | 102 | League Two | his own | 4 | 2.0 | 0 | yes |
| Fuad Smith | 24 | Karvan FK | National League North (as set) | January | 100 | 101 | League Two | — | 4 | 4.2 | 0 |  |
| Tyler Tingey | 23 | HJK | abroad, Fairly Good | January | 125 | 125 | Championship | — | 4 | 3.0 | 0 |  |
| Finn Inglethorpe | 23 | Watford | League One | January | 123 | 123 | Championship | one below | 4 | 1.5 | 0 |  |
| Leon Scarlett | 22 | Tosu | abroad, Good | January | 110 | 111 | League One | — | 3 | 2.7 | 0 |  |
| Charley Kasujja | 20 | Bristol City | Championship | January | 129 | 129 | Premier League | one below | 4 | 3.0 | 0 |  |

- **FC Noah and Karvan FK are set in the app as League One and the National League North.** The game's clubs of those names play abroad, so these entries may be mistakes in the club-league sheet, and they are left out of sections 3 and 4.
- **Charley Kasujja** (129 of 136) sits at the 95% cap, and his loan a league below the game's league for him did not grow him.

## What this cannot say

- **Who went where was chosen.** The owner, the Better AI plugin's bids and the clubs decided each loan. A club that bid for a player above its level may have meant to start him. The app names a league before any club is found, so the starts measured a league above come from the owner's loans, not from any club in that league. The Loan fit tab exists to check the starts at a particular club.
- **The league-above result is about two standard errors on 24 loans.** It is the strongest finding here, but it is not settled.
- **The game's lines are one reading, at one date,** blurred by 2 or 3 points, and the description itself is the coach's. Whether they move each season with the leagues' reputations is not known.
- **Under 84 the game names only North/South,** so it cannot say whether a younger player belongs in a lower league.
- **Each figure is a fit.** It allows for age, room, injury and calendar month, but not for what the owner saw in a player.
- **June 2032 is not in the record,** since there was no import between 22 May and 1 July.

## What it suggests for the app

The proposals are P50 to P53 in `docs/notes/proposed-changes-from-research.md`. P50 meets the trigger the owner set for P45 on 14 December 2026: among loans alone, a league higher at the same ability is now about two standard errors above nothing, by two measures.
