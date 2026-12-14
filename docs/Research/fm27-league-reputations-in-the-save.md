# FM27 league reputations, read in the owner's save

Read on 9 December 2026 (real time) in the owner's FM27 save, at game date July 2031. **Since 14 December 2026** the app's table keeps only the eight English leagues by name; every other league is chosen as one of the game's ten reputation bands, each 20 points wide (Superb 180 to 200, Excellent 160 to 179, Impressive 140 to 159, Good 120 to 139, Fairly Good 100 to 119, Decent 80 to 99, Average 60 to 79, Below Average 40 to 59, Poor 20 to 39, No Rating under 20: the owner's reading of the game that day), and the English figures can be brought up to date in the app's Settings. The figures below are as read in July 2031. Labels: **(s)**, read in the owner's own save; **(d)**, derived here from those readings. The game's names and numbers are in-game data, not the owner's; no player appears here. The app's league table for loans (`LineupEngine/Sources/LineupEngine/Resources/loan_leagues.json`) takes its names and reputations from this document; the change is designed in `docs/superpowers/specs/2026-12-09-fm27-leagues-as-the-game-names-them-design.md`.

## Where the figures came from

- **The ranking.** The owner sorted the game's list of competitions by reputation and took nine screenshots of it, 21 rows each, ranks 1 to 189: the top 189 European leagues, as he describes the list. Each row shows the rank, the league's name, its nation and a reputation band; the game shows the band, not the number. The screenshots were read with `tools/read_screenshot.swift` and every row checked by eye against the images; the nine files are kept in his study folder, outside this repository. (s)
- **The numbers.** The owner read the reputation of every league the app's table needs in FMRTE, which shows the number the game keeps behind the band, on the 0 to 200 scale the match-points formula uses. (s)
- **Names.** The table below writes each name and nation exactly as the game does ("N.Ireland", "Türkiye", "Bosnia & Herzegovina", "Div. Lower", "TOPLYGA"). Many names repeat across nations ("First Division", "Premier League", "Second League"); the app adds the nation in brackets to a repeated name, as the owner writes it: "Second League (Portugal)".

## The measured reputations

Every league the app's table holds, with its rank on the game's list, the reputation the owner read, and the level (reputation ÷ 10, rounded down) and loan tier the app gives it. (s) for the rank and reputation; level and tier are the app's rules.

| The app's name | Rank | Reputation | Level | Tier |
|---|---|---|---|---|
| Premier League | 1 | 190 | 19 | 1 |
| First Division (Spain) | 2 | 182 | 18 | 1 |
| Serie A | 3 | 181 | 18 | 1 |
| Bundesliga | 4 | 178 | 17 | 1 |
| Ligue 1 McDonald's | 5 | 173 | 17 | 1 |
| Premier League (Portugal) | 6 | 168 | 16 | 2 |
| Eredivisie | 7 | 162 | 16 | 2 |
| Jupiler Pro League | 8 | 160 | 16 | 2 |
| Super League (Türkiye) | 9 | 159 | 15 | 2 |
| William Hill Premiership | 12 | 150 | 15 | 2 |
| PKO BP Ekstraklasa | 13 | 149 | 14 | 3 |
| Premier Division (Austria) | 14 | 147 | 14 | 3 |
| Super League (Switzerland) | 15 | 145 | 14 | 3 |
| Premier Division (Norway) | 16 | 145 | 14 | 3 |
| 3F Superliga | 18 | 141 | 14 | 3 |
| Sky Bet Championship | 19 | 136 | 13 | 3 |
| Second Division (Spain) | 25 | 131 | 13 | 3 |
| Premier Division (Sweden) | 26 | 130 | 13 | 3 |
| First League (Croatia) | 31 | 126 | 12 | 4 |
| Ligue 2 BKT | 32 | 126 | 12 | 4 |
| Second League (Portugal) | 43 | 112 | 11 | 5 |
| Sky Bet League One | 45 | 110 | 11 | 5 |
| William Hill Championship | 55 | 100 | 10 | 5 |
| 3. Liga | 60 | 97 | 9 | 5 |
| Division 3 | 67 | 93 | 9 | 5 |
| Spanish Federation 1 | 69 | 92 | 9 | 5 |
| Sky Bet League Two | 76 | 89 | 8 | 6 |
| Enterprise National | 91 | 79 | 7 | 6 |
| William Hill League 1 | 99 | 76 | 7 | 6 |
| National | 112 | 70 | 7 | 6 |
| Enterprise North | 123 | 63 | 6 | 7 |
| Enterprise South | 123 | 63 | 6 | 7 |
| William Hill League 2 | 136 | 58 | 5 | 7 |
| Below Enterprise North/South | (155) | 49 | 4 | 7 |

- **Enterprise North and Enterprise South are one row on the game's list**, "Enterprise North/South", #123. The owner read 63 for each. (s)
- **England below them.** The game names two levels, Regional Premier Divs (#155, 49) and Regional First Divs (#176, 41), but does not simulate them: their clubs show no league. The app keeps one entry, "Below Enterprise North/South" (the owner's name), at 49, the higher of the two. (s), the choice of one figure the design's.
- **Ties.** Switzerland and Norway both read 145, Croatia and France 126. The list's order within a tie was not looked into.

## The bands

The game's bands, by rank on this list (s), and the measured reputations at each edge:

| Band | Ranks | Highest read | Lowest read |
|---|---|---|---|
| Superb | 1–3 | 190 | 181 |
| Excellent | 4–8 | 178 | 160 |
| Impressive | 9–18 | 159 | 141 |
| Good | 19–37 | 136 | 126 |
| Fairly Good | 38–56 | 112 | 100 |
| Decent | 57–90 | 97 | 89 |
| Average | 91–135 | 79 | 63 |
| Below Average | 136–177 | 58 | 41 |
| Poor | 178–189 | none read | none read |

Every figure read fits bands 20 points wide, Superb from 180, Excellent from 160 and so on down to Below Average from 40 (d). Only the Excellent edge is pinned by the readings (160 Excellent, 159 Impressive); the others lie in the gaps (a Superb league at 181 and an Excellent one at 178, Good at 126 and Fairly Good at 112, for instance). It is a reading of these figures, not a rule seen in the game.

## Placing a league that was not read

The owner read five figures last: William Hill Premiership, William Hill Championship, William Hill League 1, William Hill League 2 and Second League (Portugal). Before he read them, each was estimated from the leagues around it on the list whose figures were already read, in a straight line by rank. Every estimate was within one point (d against (s)):

| League | Rank | Read neighbours | Estimate | Read |
|---|---|---|---|---|
| William Hill Premiership | 12 | #9 159, #13 149 | 151 | 150 |
| William Hill Championship | 55 | #45 110, #60 97 | 101 | 100 |
| William Hill League 1 | 99 | #91 79, #112 70 | 76 | 76 |
| William Hill League 2 | 136 | #123 63, #155 49 | 57 | 58 |
| Second League (Portugal) | 43 | #32 126, #45 110 | 112 | 112 |

So a league not read can be placed from its rank: between its nearest read neighbours, in proportion to its rank between theirs. A league placed so should still be read in FMRTE before the table takes it: an estimate within a point sets its level, and so its points a match, except where it lies within a point of a multiple of 10.

## How the app uses it

- **Names.** Every league in the app's table carries the game's name, with the nation in brackets where the name repeats on the list. The old real-world names ("LaLiga", "Liga Portugal 2", "Enterprise National League") are mapped to the new ones in the engine (`LeagueNames`); the app moves its stored names (club leagues by season, "Established at", the loan entries) once, when it first reads them.
- **Levels.** Each league's level is its reputation ÷ 10, rounded down, as the match-points formula reads it (`docs/Research/fm27-league-level-minutes-and-development.md`, Part 1). The measured figures set every level, and so every league's points a match.
- **Tiers.** The tiers are bands of level: Tier 1 from 17, Tier 2 15 to 16, Tier 3 13 to 14, Tier 4 12, Tier 5 9 to 11, Tier 6 7 to 8, Tier 7 below 7. The Tier 4/5 line sat at level 11; with League One measured at 110 (level 11) it would have moved up to Tier 4. The owner chose on 9 December 2026 to move the line up one level instead (option B), so every English league keeps its tier: whether a loanee starts depends on the players' ability there, which a few points of reputation do not change. One league moves as a result of its measured figure: William Hill League 1 (76, level 7), which the old table placed with Enterprise North and South in Tier 7, is now in Tier 6.
- **The source.** Each entry is labelled FM27 measured, with this document as its source.

## Compared with FM26's starting figures

The research before this reading used FM26's database (`fm27-league-level-minutes-and-development.md`, Part 2). Five seasons into the save most leagues read higher: Premier League 187 → 190, LaLiga 178 → 182 (First Division (Spain)), League One 107 → 110, League Two 86 → 89, National League 72 → 79 (Enterprise National), Liga Portugal 2 104 → 112 (Second League (Portugal)), Ligue 2 117 → 126 (Ligue 2 BKT). From one reading the change cannot be split between FM27's database and five seasons of play. (s against FM26's figures)

## Not seen

- **Most of the list's numbers.** The owner read 35 figures, on 34 rows of the list: Enterprise North and South share #123, and Regional First Divs' 41 is outside the app's table. The other 155 rows have a rank and a band, not a number.
- **Anything below #176.** The lowest figure read is Regional First Divs' 41. The Poor band (#178 to #189) has no figure, so its upper edge is not known, and the list was not read past #189.
- **How reputations drift each season.** This is one reading, at July 2031. How far a league moves in a season, and whether the order on the list changes, was not followed; a league near a multiple of 10 can change level in a season.
- **Division 3's format (France).** The game puts Division 3 above National as France's third level. The app gives it 34 games over 10 months, from the real-world Ligue 3's format from 2026/27 (18 clubs); the game's own format was not checked. National keeps its old 32 games, though with a level above it the game's National may play a different format.
- **The list's heading and filter.** The screenshots show the rows only; that they are Europe's leagues is the owner's description.

## The ranking

The game's list, ranks 1 to 189, as it writes each name and nation, with the reputation where the owner read it. (s)

| Rank | Name | Nation | Band | Reputation |
|---|---|---|---|---|
| 1 | Premier League | England | Superb | 190 |
| 2 | First Division | Spain | Superb | 182 |
| 3 | Serie A | Italy | Superb | 181 |
| 4 | Bundesliga | Germany | Excellent | 178 |
| 5 | Ligue 1 McDonald's | France | Excellent | 173 |
| 6 | Premier League | Portugal | Excellent | 168 |
| 7 | Eredivisie | Netherlands | Excellent | 162 |
| 8 | Jupiler Pro League | Belgium | Excellent | 160 |
| 9 | Super League | Türkiye | Impressive | 159 |
| 10 | Super League 1 | Greece | Impressive |  |
| 11 | First Division | Czechia | Impressive |  |
| 12 | William Hill Premiership | Scotland | Impressive | 150 |
| 13 | PKO BP Ekstraklasa | Poland | Impressive | 149 |
| 14 | Premier Division | Austria | Impressive | 147 |
| 15 | Super League | Switzerland | Impressive | 145 |
| 16 | Premier Division | Norway | Impressive | 145 |
| 17 | First Division | Cyprus | Impressive |  |
| 18 | 3F Superliga | Denmark | Impressive | 141 |
| 19 | Sky Bet Championship | England | Good | 136 |
| 20 | SuperLeague | Serbia | Good |  |
| 21 | First League | Bulgaria | Good |  |
| 22 | Division I | Hungary | Good |  |
| 23 | First League | Romania | Good |  |
| 24 | First Division | Slovakia | Good |  |
| 25 | Second Division | Spain | Good | 131 |
| 26 | Premier Division | Sweden | Good | 130 |
| 27 | Premier League | Azerbaijan | Good |  |
| 28 | Bundesliga 2 | Germany | Good |  |
| 29 | Kazakhstan Premier League | Kazakhstan | Good |  |
| 30 | Premier League | Ukraine | Good |  |
| 31 | First League | Croatia | Good | 126 |
| 32 | Ligue 2 BKT | France | Good | 126 |
| 33 | Serie BKT | Italy | Good |  |
| 34 | First League | Slovenia | Good |  |
| 35 | Premier League | Israel | Good |  |
| 36 | Premier League | Bosnia & Herzegovina | Good |  |
| 37 | Premier League | Russia | Good |  |
| 38 | Premier Division | Iceland | Fairly Good |  |
| 39 | Premier League | Armenia | Fairly Good |  |
| 40 | First Division | Norway | Fairly Good |  |
| 41 | 1. League | Türkiye | Fairly Good |  |
| 42 | Premier League | Finland | Fairly Good |  |
| 43 | Second League | Portugal | Fairly Good | 112 |
| 44 | Keuken Kampioen Divisie | Netherlands | Fairly Good |  |
| 45 | Sky Bet League One | England | Fairly Good | 110 |
| 46 | Super League 2 | Greece | Fairly Good |  |
| 47 | Premier Division | Ireland | Fairly Good |  |
| 48 | Super Liga | Moldova | Fairly Good |  |
| 49 | First Division | Poland | Fairly Good |  |
| 50 | Challenge League | Switzerland | Fairly Good |  |
| 51 | Second Division | Czechia | Fairly Good |  |
| 52 | First League | North Macedonia | Fairly Good |  |
| 53 | Challenger Pro League | Belgium | Fairly Good |  |
| 54 | First Division | Austria | Fairly Good |  |
| 55 | William Hill Championship | Scotland | Fairly Good | 100 |
| 56 | Portuguese Third Division | Portugal | Fairly Good |  |
| 57 | Highest League | Belarus | Decent |  |
| 58 | First Division Elite | Sweden | Decent |  |
| 59 | First Div. Championship | Finland | Decent |  |
| 60 | 3. Liga | Germany | Decent | 97 |
| 61 | Betinia Liga | Denmark | Decent |  |
| 62 | First League | Serbia | Decent |  |
| 63 | 2. League | Türkiye | Decent |  |
| 64 | Tonybet Virsliga | Latvia | Decent |  |
| 65 | Division II | Hungary | Decent |  |
| 66 | Second League | Croatia | Decent |  |
| 67 | Division 3 | France | Decent | 93 |
| 68 | First National Amateur | Belgium | Decent |  |
| 69 | Spanish Federation 1 | Spain | Decent | 92 |
| 70 | PT Championship | Portugal | Decent |  |
| 71 | Superleague | Albania | Decent |  |
| 72 | Second League | Romania | Decent |  |
| 73 | Second League | Slovenia | Decent |  |
| 74 | C Division | Greece | Decent |  |
| 75 | Second Division | Norway | Decent |  |
| 76 | Sky Bet League Two | England | Decent | 89 |
| 77 | Regional Division | Germany | Decent |  |
| 78 | Second League | Bulgaria | Decent |  |
| 79 | First Division | Finland | Decent |  |
| 80 | First League | Montenegro | Decent |  |
| 81 | Georgian National League | Georgia | Decent |  |
| 82 | First League | Bosnia & Herzegovina | Decent |  |
| 83 | National League | Israel | Decent |  |
| 84 | Second Division | Slovakia | Decent |  |
| 85 | First Division | Iceland | Decent |  |
| 86 | Premier League | Faroe Islands | Decent |  |
| 87 | Serie C | Italy | Decent |  |
| 88 | NIFL Premiership | N.Ireland | Decent |  |
| 89 | Gib Football League | Gibraltar | Decent |  |
| 90 | Superleague | Kosovo | Decent |  |
| 91 | Enterprise National | England | Average | 79 |
| 92 | Novira Cymru Premier | Wales | Average |  |
| 93 | First League | Ukraine | Average |  |
| 94 | CampoBet 2. Division | Denmark | Average |  |
| 95 | Second Division | Poland | Average |  |
| 96 | Second Division | Finland | Average |  |
| 97 | TOPLYGA | Lithuania | Average |  |
| 98 | Premier League | Malta | Average |  |
| 99 | William Hill League 1 | Scotland | Average | 76 |
| 100 | Regional Division | Austria | Average |  |
| 101 | 3. League | Türkiye | Average |  |
| 102 | Premier League | Estonia | Average |  |
| 103 | Croatian Fourth League | Croatia | Average |  |
| 104 | National Division | Luxembourg | Average |  |
| 105 | Tweede Divisie | Netherlands | Average |  |
| 106 | Third League | Croatia | Average |  |
| 107 | Promotion League | Switzerland | Average |  |
| 108 | First Division | Andorra | Average |  |
| 109 | First Category | Albania | Average |  |
| 110 | First League | Armenia | Average |  |
| 111 | Amateur First Division | Greece | Average |  |
| 112 | National | France | Average | 70 |
| 113 | Kazakhstan First League | Kazakhstan | Average |  |
| 114 | National League 2 | Georgia | Average |  |
| 115 | First Division | Sweden | Average |  |
| 116 | Third Division | Czechia | Average |  |
| 117 | NIFL Championship | N.Ireland | Average |  |
| 118 | First League | Belarus | Average |  |
| 119 | Second Division | Belgium | Average |  |
| 120 | First Division | Russia | Average |  |
| 121 | Second Division | Iceland | Average |  |
| 122 | Div. Lower | Germany | Average |  |
| 123 | Enterprise North/South | England | Average | 63 each |
| 124 | Second League | Montenegro | Average |  |
| 125 | Second League | Ukraine | Average |  |
| 126 | Austrian Level 4 | Austria | Average |  |
| 127 | CampoBet 3. Division | Denmark | Average |  |
| 128 | Second League | North Macedonia | Average |  |
| 129 | Liga 3 | Romania | Average |  |
| 130 | Division III | Hungary | Average |  |
| 131 | Third Division | Norway | Average |  |
| 132 | First League | Azerbaijan | Average |  |
| 133 | Second League | Serbia | Average |  |
| 134 | Liga 1 | Moldova | Average |  |
| 135 | Transition League | Türkiye | Average |  |
| 136 | William Hill League 2 | Scotland | Below Average | 58 |
| 137 | National 2 | France | Below Average |  |
| 138 | Second Division A | Russia | Below Average |  |
| 139 | Third Division | Poland | Below Average |  |
| 140 | First League | Kosovo | Below Average |  |
| 141 | First League A | Kosovo | Below Average |  |
| 142 | First League B | Kosovo | Below Average |  |
| 143 | NCL Premier | N.Ireland | Below Average |  |
| 144 | NCL League One | N.Ireland | Below Average |  |
| 145 | NCL League Two | N.Ireland | Below Average |  |
| 146 | Third League | Bulgaria | Below Average |  |
| 147 | Highland-Lowland Leagues | Scotland | Below Average |  |
| 148 | Third Division | Iceland | Below Average |  |
| 149 | Serie D | Italy | Below Average |  |
| 150 | Derde Divisie A | Netherlands | Below Average |  |
| 151 | Derde Divisie B | Netherlands | Below Average |  |
| 152 | Regional Division | Portugal | Below Average |  |
| 153 | First Division | Ireland | Below Average |  |
| 154 | Division of Honour | Luxembourg | Below Average |  |
| 155 | Regional Premier Divs | England | Below Average | 49 |
| 156 | San Marino League | San Marino | Below Average |  |
| 157 | Future League | Latvia | Below Average |  |
| 158 | Second Division | Cyprus | Below Average |  |
| 159 | I League | Lithuania | Below Average |  |
| 160 | Second Division | Sweden | Below Average |  |
| 161 | Norwegian Fourth Division | Norway | Below Average |  |
| 162 | First League | Estonia | Below Average |  |
| 163 | Second Division | Kosovo | Below Average |  |
| 164 | Level 5 | Austria | Below Average |  |
| 165 | EoS 1st Div | Scotland | Below Average |  |
| 166 | WoS 1st Div | Scotland | Below Average |  |
| 167 | Third League | Slovenia | Below Average |  |
| 168 | Liga 3 | Georgia | Below Average |  |
| 169 | First League | Switzerland | Below Average |  |
| 170 | Second Division B | Russia | Below Average |  |
| 171 | French Regional 1 | France | Below Average |  |
| 172 | North Caley League | Scotland | Below Average |  |
| 173 | WoS 2nd Div | Scotland | Below Average |  |
| 174 | EoS 2nd Div | Scotland | Below Average |  |
| 175 | Amateur League | Ukraine | Below Average |  |
| 176 | Regional First Divs | England | Below Average | 41 |
| 177 | Fourth Division | Poland | Below Average |  |
| 178 | Novira Cymru North/South | Wales | Poor |  |
| 179 | A League | Israel | Poor |  |
| 180 | Kosovan Third League | Kosovo | Poor |  |
| 181 | Second League | Azerbaijan | Poor |  |
| 182 | Fourth Division | Czechia | Poor |  |
| 183 | Vierde Divisie A | Netherlands | Poor |  |
| 184 | Vierde Divisie B | Netherlands | Poor |  |
| 185 | Vierde Divisie C | Netherlands | Poor |  |
| 186 | Vierde Divisie D | Netherlands | Poor |  |
| 187 | Midlands League | Scotland | Poor |  |
| 188 | Fourth Division | Iceland | Poor |  |
| 189 | WoS 3rd Div | Scotland | Poor |  |
