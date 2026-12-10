# What an agreed loan status delivered in the owner's save, 2030/31

Measured on 9 December 2026 (real time) from the 45 loans out in the 2030/31 season of the owner's FM27 save, at Oxford City. Label: **(s)**, measured in the owner's own save. The owner took a screenshot of each loan's report (club, start and end dates, salary contribution, agreed and actual playing time, clauses, appearances, goals, assists). The app's kept squad imports supplied each loanee's starts and substitute appearances at the loan club (`StatsContainer.OverallClub.*`, the highest reading before the stats reset on 29 June 2031) and his ability and age. The owner cleared the players' names for this public repository on 9 December 2026; the players are fictional or public professionals. Copies of the screenshots, shrunk to JPEG at 1,200 pixels, are in `docs/new-research/loan-screens/`.

**Added the same day, once the owner had named every loan club's league** (his sheet of club leagues by season, read into the app's Loan record): each loan club's league in 2030/31, each loanee's ability when his loan began (the last import on or before its start), a comparison of that ability with his league, and his match points a month by the engine's rules. Those parts are labelled **(s, derived)**: the leagues and abilities are the save's, the comparison lines and the points arithmetic are this project's, carried over from FM24 (`fm27-league-level-minutes-and-development.md`).

The question it answers is the one `fm27-loan-playing-time.md` found no one had measured: how many games each agreed status actually gives.

## The answer in brief

- **Important Player gave no more starts than Regular Starter.** The median was 4.0 starts a month over 9 Important Player loans and 4.1 over 25 Regular Starter loans. Here a loan's months run from 1 August (or its later start) to 3 May 2031, near the end of the English league seasons.
- **About one loan in eight at a starting status fell below 3 starts a month:** 4 of 34 (1 of 9 Important Player, 3 of 25 Regular Starter). That is the line below which a youth-established player's month falls short of about 125 match points in most English leagues (`fm27-league-level-minutes-and-development.md`, carried over from FM24).
- **Fringe Player mostly meant few starts:** 4 of 6 loans gave under one start a month. The exceptions were players the loan club plainly needed, one a 25-year-old who started 43 of his 45 games.
- **The loan report's "Actual Playing Time" repeats the agreed status.** It matched the agreed status on all 45 screens, including a loan at 1.5 starts a month (still "Important Player") and a Fringe Player who started 43 games (still "Fringe Player"). It is not a reading of playing time. The starts are.
- **Two of the shortfalls point at the parent club's own choices.** At Crawley, two of the owner's forwards were both loaned as Important Player for the whole season: the stronger got 30 starts and the weaker 14. At Belper, two of the owner's 17- and 18-year-old wingers were loaned in the same week: the Regular Starter started all 29 games he played and the Fringe Player 3. Both ended the season at 66, but at the start the Regular Starter was the stronger, 57 to 51, so ability may explain Belper on its own. Each is a single case.
- **League One was the hardest league to start in** (s, derived). Its 6 loans at a starting status gave a median of 3.2 starts a month and 2 fell under 3; the 15 loans in the leagues below the National League gave medians of 4.1 to 4.4 a league and none fell under 3. Every League One loanee was below the ability the app takes for a comfortable starter there (110).
- **Of the four shortfalls, only one was plainly too weak for his league.** Westbrooke was 95 at League One, 15 under its line. Crowley was 5 under the National League's line (90), Eales 2 under League One's, and Agholor at League Two's line. Loans below the line fell short 3 times in 14, those at or above it once in 21, but how far below did not sort them: Fapetu and Gillies were 16 and 11 under League One's line and started 3.3 and 3.1 a month.
- **21 of the 35 loans at a starting status reached 125 match points a month, and 13 reached 150** (s, derived), counting starts as full matches. Five of the 14 misses had too few starts (Agholor, Crowley and Eales, and narrowly Jenkins and Joe Sheminant at 119 and 123). The other nine were loanees with an established level: 13 loanees already had a season of 11 or more appearances in senior football, and the 5 of them loaned below that level scored 18 or 19 points a match, half a youth-only player's, so Riley Owen's 5.2 starts a month made 99 points and Sammy Bagan's 5.2 made 93. No loanee with an established level reached 150.

## By agreed status

Starts a month = starts ÷ months from the later of the loan's start and 1 August 2030, to 3 May 2031. Every loan ended on 30 June 2031. Appearances match the loan report on all 45 screens.

| Agreed status | Loans | Median starts a month | Range | Under 3 a month |
|---|---|---|---|---|
| Important Player | 9 | 4.0 | 1.5–5.2 | 1 |
| Regular Starter | 25 | 4.1 | 1.8–6.4 | 3 |
| First-Choice Goalkeeper | 1 | 4.5 | — | 0 |
| Squad Player | 4 | 4.6 | 2.4–4.7 | 2 |
| Fringe Player | 6 | 0.9 | 0.0–5.4 | 4 |

A full season in a 46-game English league, with cup games, gives about 5 to 5.5 matches a month, so 4 starts a month is close to a full-time starter.

## Every loan

CA at start is current ability at the last import on or before the loan's start; CA at end, the last reading before the stats reset. Age at the loan report. League is the loan club's in 2030/31, from the owner's sheet; "Below Enterprise North/South" is the owner's name for the regional leagues under them, whose clubs the game shows with no league name. Points a month are those of "Match points a month" below.

| Player | Age | CA at start | CA at end | Loan club | League | Started | Agreed status | Apps | Starts | Sub apps | Starts a month | Points a month |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Sammy Bagan | 20 | 78 | 78 | Tamworth | Enterprise North | 5 Aug | Important Player | 47 | 46 | 1 | 5.2 | 93 |
| Cavaghn Jeacock | 18 | 85 | 85 | Wealdstone | Enterprise South | 2 Dec | Important Player | 25 | 24 | 1 | 4.8 | 173 |
| Dannen Daft | 18 | 69 | 69 | Solihull Moors | Enterprise North | 11 Jul | Important Player | 46 | 40 | 6 | 4.4 | 159 |
| Logan Hartill | 18 | 66 | 68 | Dover | Below Enterprise North/South | 8 Aug | Important Player | 44 | 36 | 8 | 4.1 | 147 |
| Jayson Sheminant | 19 | 74 | 74 | Accrington | Enterprise North | 2 Jan | Important Player | 16 | 16 | 0 | 4.0 | 80 |
| Giovanni Parker | 20 | 84 | 84 | Aldershot Town | Enterprise National | 10 Jul | Important Player | 46 | 36 | 10 | 4.0 | 71 |
| Charlie Dreher | 18 | 82 | 83 | Kidderminster | Enterprise National | 4 Jul | Important Player | 50 | 33 | 17 | 3.7 | 120 |
| Martin Howes | 19 | 92 | 107 | Crawley | League Two | 10 Jul | Important Player | 40 | 30 | 10 | 3.3 | 126 |
| Sam Agholor | 19 | 90 | 103 | Crawley | League Two | 18 Jul | Important Player | 37 | 14 | 23 | 1.5 | 58 |
| Richardson Joseph | 18 | 57 | 66 | Belper | Below Enterprise North/South | 16 Dec | Regular Starter | 29 | 29 | 0 | 6.4 | 230 |
| Riley Owen | 25 | 99 | 99 | Crawley | League Two | 1 Jan | Regular Starter | 21 | 21 | 0 | 5.2 | 99 |
| David McCabe | 20 | 88 | 88 | Barrow | League Two | 16 Jul | Regular Starter | 47 | 44 | 3 | 4.9 | 185 |
| Simon Schäfer | 19 | 90 | 111 | Colchester | League Two | 24 Jul | Regular Starter | 43 | 43 | 0 | 4.8 | 180 |
| Rob House | 18 | 75 | 82 | Wealdstone | Enterprise South | 11 Jul | Regular Starter | 47 | 43 | 4 | 4.8 | 171 |
| Dan Hobbs | 17 | 62 | 84 | Worksop | Enterprise North | 28 Sep | Regular Starter | 36 | 32 | 4 | 4.5 | 161 |
| Mario Simmons | 18 | 57 | 67 | Frome | Below Enterprise North/South | 20 Nov | Regular Starter | 24 | 24 | 0 | 4.5 | 160 |
| Nathan Lyne | 18 | 52 | 64 | Altrincham | Below Enterprise North/South | 17 Aug | Regular Starter | 46 | 37 | 9 | 4.3 | 156 |
| Alan Locke | 19 | 101 | 115 | Cambridge | League One | 16 Aug | Regular Starter | 39 | 37 | 2 | 4.3 | 199 |
| Tyler Selley | 18 | 62 | 74 | Weston-super-Mare | Below Enterprise North/South | 23 Aug | Regular Starter | 38 | 36 | 2 | 4.3 | 155 |
| Rhys Morrish | 24 | 105 | 108 | Swindon | League One | 28 Aug | Regular Starter | 37 | 35 | 2 | 4.3 | 111 |
| Donte Steede-Jackson | 19 | 84 | 94 | Southend | Enterprise National | 11 Jul | Regular Starter | 41 | 38 | 3 | 4.2 | 155 |
| Dan Baxter | 18 | 67 | 91 | Eastbourne Borough | Enterprise South | 10 Jul | Regular Starter | 42 | 37 | 5 | 4.1 | 147 |
| Chris Harper | 19 | 81 | 85 | Woking | League Two | 11 Aug | Regular Starter | 38 | 35 | 3 | 4.0 | 132 |
| Tyler Brooking | 20 | 85 | 98 | Bromley | League Two | 9 Jul | Regular Starter | 44 | 36 | 8 | 4.0 | 151 |
| Josh Lewis | 25 | 89 | 89 | Barrow | League Two | 6 Aug | Regular Starter | 41 | 35 | 6 | 3.9 | 130 |
| Alex Smith | 17 | 73 | 80 | Eastbourne Borough | Enterprise South | 10 Dec | Regular Starter | 18 | 18 | 0 | 3.8 | 136 |
| Charlie Trinkwon | 20 | 101 | 107 | Rotherham | League Two | 11 Jul | Regular Starter | 42 | 32 | 10 | 3.5 | 67 |
| Joe Sheminant | 18 | 66 | 80 | Truro | Enterprise South | 9 Aug | Regular Starter | 36 | 30 | 6 | 3.4 | 123 |
| Adebayo Fapetu | 26 | 94 | 99 | Oldham | League One | 24 Jul | Regular Starter | 35 | 30 | 5 | 3.3 | 86 |
| Simon Jenkins | 17 | 65 | 89 | Chelmsford | Enterprise North | 16 Dec | Regular Starter | 18 | 15 | 3 | 3.3 | 119 |
| Matthew Gillies | 24 | 99 | 102 | Grimsby | League One | 29 Aug | Regular Starter | 35 | 25 | 10 | 3.1 | 141 |
| Bailey Westbrooke | 17 | 95 | 100 | Swindon | League One | 12 Jan | Regular Starter | 11 | 10 | 1 | 2.7 | 126 |
| Rafferty Eales | 19 | 108 | 113 | Salford | League One | 13 Jan | Regular Starter | 10 | 9 | 1 | 2.5 | 114 |
| David Crowley | 19 | 85 | 86 | Tranmere | Enterprise National | 11 Jul | Regular Starter | 31 | 16 | 15 | 1.8 | 65 |
| Toby Bell | 22 | 96 | 99 | Doncaster | League Two | 7 Jan | First-Choice Goalkeeper | 17 | 17 | 0 | 4.5 | 84 |
| Aleks Lillis | 18 | 42 | 55 | Beaconsfield | Below Enterprise North/South | 10 Dec | Squad Player | 29 | 22 | 7 | 4.7 | 167 |
| Edson DeJonge-Seiros | 21 | 101 | 105 | Grimsby | League One | 10 Jan | Squad Player | 17 | 17 | 0 | 4.6 | 210 |
| Ethan Wheatley | 25 | 96 | 97 | Barnet | League One | 2 Sep | Squad Player | 33 | 22 | 11 | 2.8 | 71 |
| Abdoulaye Agne Bâ | 26 | 97 | 101 | Blackpool | League One | 17 Jul | Squad Player | 41 | 22 | 19 | 2.4 | 63 |
| Aimar Govea | 25 | 87 | 90 | Forest Green | League Two | 2 Sep | Fringe Player | 45 | 43 | 2 | 5.4 | 204 |
| Noah Harrison | 17 | 54 | 62 | Solihull Moors | Enterprise North | 19 Dec | Fringe Player | 17 | 17 | 0 | 3.8 | 137 |
| Leon Davis | 17 | 54 | 60 | Brackley | Enterprise North | 15 Dec | Fringe Player | 19 | 4 | 15 | 0.9 | 31 |
| Lucas Boatswain | 17 | 51 | 66 | Belper | Below Enterprise North/South | 15 Dec | Fringe Player | 6 | 3 | 3 | 0.7 | 23 |
| Mekhai McBeam | 17 | 66 | 69 | Hornchurch | Enterprise South | 1 Mar | Fringe Player | 7 | 1 | 6 | 0.5 | 17 |
| Solly Bieber | 17 | 62 | 63 | King's Lynn | Enterprise North | 12 Mar | Fringe Player | 0 | 0 | 0 | 0.0 | 0 |

## The four starting-status loans under 3 starts a month

- **Sam Agholor (Crawley, League Two, Important Player, 1.5 a month).** He came off the bench 23 times. Crawley also had Martin Howes, another of the owner's forwards loaned as Important Player for the season, who started 30. Howes was the stronger, 92 to 90 when the loans began and 107 to 103 at the end. Both were at League Two's line for a comfortable starter (90), so neither was weak for the league. The loan club kept the promise to one of two players competing for the same place.
- **David Crowley (Tranmere, Enterprise National, Regular Starter, 1.8 a month).** Sixteen starts and fifteen substitute appearances over the full season, at an ability of 85 when the loan began, 5 under the National League's line. Three other loanees as far or further under the same line, at the National League or League Two (Giovanni Parker and Donte Steede-Jackson at 84, Chris Harper at 81), started 4.0 to 4.2 a month, so his ability alone does not explain it.
- **Rafferty Eales (Salford, League One, Regular Starter from 13 January, 2.5 a month).** One start in his first two months, then eight in seven weeks from mid-March. He was 108 when the loan began, 2 under League One's line, and his first-half loan at Mansfield, also in League One (status not captured), had given him 18 starts and 5 substitute appearances by 28 December. He was not too weak for the league; what held him back at Salford until March is not in the data.
- **Bailey Westbrooke (Swindon, League One, Regular Starter from 12 January, 2.7 a month).** Ten starts at 17, at an ability of 95 when the loan began: 15 under League One's line, the furthest under his league's line of the four. He was the only loanee whose minutes the imports kept: 873 minutes over 11 games, so most of his starts were nearly full games.

## By league

The 35 loans at a starting status (Important Player, Regular Starter, First-Choice Goalkeeper), by the loan club's league in 2030/31. Level is the owner's reading of each league's reputation in FMRTE, divided by 10 and rounded down (`fm27-league-reputations-in-the-save.md`).

| League | Level | Loans | Median starts a month | Range | Under 3 a month |
|---|---|---|---|---|---|
| Sky Bet League One | 11 | 6 | 3.2 | 2.5–4.3 | 2 |
| Sky Bet League Two | 8 | 10 | 4.0 | 1.5–5.2 | 1 |
| Enterprise National | 7 | 4 | 3.8 | 1.8–4.2 | 1 |
| Enterprise North | 6 | 5 | 4.4 | 3.3–5.2 | 0 |
| Enterprise South | 6 | 5 | 4.1 | 3.4–4.8 | 0 |
| Below Enterprise North/South | 4 | 5 | 4.3 | 4.1–6.4 | 0 |

Starts were harder to come by the higher the league, though the National League's four loans are too few to place it.

## Ability against the league

The line is the app's for a comfortable starter (`LoanTierRules.comfortableTierFromAbility`, from `fm27-league-level-minutes-and-development.md` Part 2's CA-to-tier table): 110 for League One (Tier 5), 90 for League Two and the National League (Tier 6), none below them (Tier 7). The ability is the one he had when the loan began.

- **Below the line: 14 loans,** a median of 4.0 starts a month, 3 under 3 (Westbrooke, Eales, Crowley). All 6 League One loanees were below it, at 94 to 108.
- **At or above it: 21 loans,** a median of 4.3, 1 under 3 (Agholor).
- **How far below did not sort them.** The five furthest under were Adebayo Fapetu (16 under League One's line), Westbrooke (15), Matthew Gillies (11), Alan Locke (9) and Chris Harper (9 under League Two's). Locke started 4.3 a month, Harper 4.0, Fapetu 3.3, Gillies 3.1 and Westbrooke 2.7. Fapetu and Gillies were 25 and 24 and had played senior football; Westbrooke was 17.

So a loan below the line fell short more often, 3 in 14 against 1 in 21, but at 35 loans that is a hint, not a measurement. The line itself (Part 2's table) is speculation; these loans neither confirm nor refute it.

## Match points a month

Each loan's points a month are the engine's `MatchPoints` arithmetic (the FM24 code carried over, `fm27-league-level-minutes-and-development.md`), the same the Loans tab uses: the points of a full drawn match in the loan's league, from its level and its tier's typical ability on the pitch and opponents' reputation, times the level ratio, times starts a month. Substitute appearances are not counted. The months are those of the starts a month.

**The established level.** The ratio depends on the highest league in which the loanee already had a season of 11 or more appearances. The imports, which begin on 26 January 2030, show 13 such loanees, all from 2029/30:

- six from loans that season: Sammy Bagan at Chelmsford (Enterprise National), Jayson Sheminant at King's Lynn (Enterprise North), Giovanni Parker at Woking (League Two), Charlie Dreher at Tonbridge (Enterprise South), Chris Harper at Worthing (Enterprise National) and Josh Lewis at Boreham Wood (Enterprise National);
- seven from Oxford City's own 2029/30 season in League One (its league opponents that season were League One's): Riley Owen, Rhys Morrish, Charlie Trinkwon, Adebayo Fapetu, Toby Bell, Ethan Wheatley and Abdoulaye Agne Bâ.

The other 32 are taken to have played youth football only. That is near certain for the academy's 16- to 18-year-olds and uncertain for players who joined from other clubs (Alan Locke in July 2030, Matthew Gillies in 2029, Aimar Govea, David McCabe, Simon Schäfer and Edson DeJonge-Seiros in 2028): their seasons before 2029/30 are not in the imports. Likewise the seven established at League One may have played higher before they joined (Owen, Fapetu, Bell and Agne Bâ in 2029, Wheatley in 2028, Morrish in 2027), which would only lower their points further.

**Points a full match.** A youth-only player scores the ratio's cap of 2.0: 36 points in the leagues below the National League, 37 in the National League, 38 in League Two and 46 in League One. Once established, the same match is worth less:

| Loaned to | Loanees | Points a match | Points a month |
|---|---|---|---|
| A league below his established level | Bagan, Parker, Owen, Trinkwon, Bell | 18–19 | 67–99 |
| His established level | Jayson Sheminant, Morrish, Fapetu, Wheatley, Agne Bâ | 20 (Enterprise North), 26 (League One) | 63–111 |
| One level above it | Dreher, Harper, Lewis | 33 | 120–132 |

At his established level the engine takes him to have one season's league games there already, as the Loans tab does.

**Who reached 125 and 150.**

| Loans | Reached 125 | Reached 150 | If all had been youth-only: 125 | 150 |
|---|---|---|---|---|
| 35 at a starting status | 21 | 13 | 30 | 19 |
| All 45 | 25 | 16 | — | — |

- Of the 14 starting-status loans under 125, five were short of starts (Agholor 58, Crowley 65, Eales 114, Simon Jenkins 119, Joe Sheminant 123), and nine were established loanees. No established loanee reached 150; Harper (132) and Lewis (130), the two moved up a level to League Two, were the only ones past 125.
- Riley Owen started 5.2 a month at Crawley and Sammy Bagan 5.2 at Tamworth, among the most of any loanee, and made 99 and 93: each was loaned below a league where he had already played a season (Owen three levels below League One, Bagan one below the National League).
- **The youth floor.** A player of 18 or under is credited a band each month whether or not he plays (band 3, 80 to 99 points, or band 4, 100 to 124, by his professionalism; every such loanee here was in one of the two). Seven loans scored no more than that floor: Agholor, Crowley and Jenkins at starting statuses, and four Fringe Player loans (Leon Davis, Lucas Boatswain, Mekhai McBeam, Solly Bieber). By the formula those loans added nothing to staying.

**Growth is not this section's question.** Whether the points showed in growth on loan, against growth at home, is what the app's Loan record tab measures. The table's two abilities show only that points alone do not predict it: Agholor gained 13 at 58 points a month (the youth floor would credit him 80 to 99), and Cavaghn Jeacock none at 173.

## What else the screens show

- Every loan ran to 30 June 2031. Salary contribution ran from "N/A" (three non-league loans) to $225K a year. Within the starting statuses no pattern between contribution and starts is visible. The two loans paying the most ($219K and $225K a year) gave 5.2 and 3.1 a month.
- Every loan allowed cup matches. Every loan had "Can be recalled" except Solly Bieber's at King's Lynn, which also gave him no appearance.
- No loan had an option fee ("After 0 matches (0 played)", $0) or a buy-back fee.

## What this measurement cannot say

- **The leagues are the owner's reading.** The game does not export a club's league; the owner named each loan club's 2030/31 league from the game, and the levels are his readings of reputation in FMRTE in July 2031, a season later. A league's reputation drifts from season to season.
- **The match points are the FM24 code's, not the game's.** FM27 shows no match points. The points here are the carried-over arithmetic the Loans tab uses, with each tier's typical ability on the pitch and opponents' reputation in place of the real ones, every start counted as a full drawn match and substitute appearances left out. They say what that arithmetic predicts, not what FM27 credited.
- **The established level is known only from 26 January 2030.** The imports begin then. A loanee who joined from another club, or played 11 or more senior games before 2029/30, may have had a higher established level than the one used here, which would lower his points.
- **The comfortable-starter lines are speculation.** They are the app's, from `fm27-league-level-minutes-and-development.md` Part 2, which no test supports. Ability is the one at the loan's start, not at the moments the loan club picked its team.
- **Starts, not minutes.** The imports carried minutes for only four loanees. A start that ended early counts the same as a full game.
- **One season, one club's loans, one owner's negotiating.** Whether the AI opened at the agreed status or was pushed to it was not recorded. The forum's anecdote that a status won by pushing is not kept cannot be checked here.
- **The status labels are the loan report's.** In FM26 a bug made loan reports show the wrong agreed status (SI bug r24171, `fm27-loans-playing-time-development-value.md`). No other record of the agreements was compared with them.
