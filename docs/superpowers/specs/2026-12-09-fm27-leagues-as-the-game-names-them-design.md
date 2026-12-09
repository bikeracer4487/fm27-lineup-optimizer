# Leagues as the game names them: short design

9 December 2026. A change to the league table (`LoanLeagueCatalog`, `Resources/loan_leagues.json`) behind the Loans tab and the Loan record.

## Intent

The owner reads league names in the game and in FMRTE. The table used real-world names ("Liga Portugal 2", "LaLiga", "Enterprise National League"), so his own words ("Second League (Portugal)") were swapped for names he never sees, which confused him. The table's reputations were FM26's starting database; five seasons into his save they have drifted. He sent the game's ranking of the top 189 European leagues by current reputation (in-game names, nations, reputation bands) and read the reputation number of every league the table needs in FMRTE.

## Goals

- Every league is named as the game names it. Where the name is shared by another league in the game's list, the nation follows in brackets, as the owner wrote it: "Second League (Portugal)", "Premier League (Portugal)", "Super League (Türkiye)". English leagues and names unique in the game's list carry no bracket.
- Every league's reputation is the owner's measured figure (read in FMRTE, his save, game date July 2031), labelled FM27 measured with that source.
- The tiers keep every English league where it was: the Tier 4/5 line moves up one level (`tierMinimumLevel` [17, 15, 13, 12, 9, 7, 0]; Tier 5 is levels 9 to 11), the owner's choice of 9 December 2026 (option B), because whether a loanee starts depends on the players' ability there, which a few points of reputation do not change. The measured reputations still set each league's level for the match points.
- Every stored league name (club leagues by season, "Established at", the loan entries) moves to the new name, once, when the app first reads them; a name with no new name stays as it is and shows as no longer listed, as now.

## Non-goals

- Adding leagues the owner's loans and the advice do not use. The full ranking is kept as research for adding more later.
- Changing the CA → tier table or the typical ability and opponent reputation per tier.
- Reading reputations from FMRTE automatically (it cannot copy a table of leagues).

## The table

| Name | Nation | Reputation | Note |
|---|---|---|---|
| Premier League | England | 190 | |
| Sky Bet Championship | England | 136 | |
| Sky Bet League One | England | 110 | |
| Sky Bet League Two | England | 89 | |
| Enterprise National | England | 79 | was "Enterprise National League" |
| Enterprise North | England | 63 | was "Enterprise National League North" |
| Enterprise South | England | 63 | was "Enterprise National League South" |
| Below Enterprise North/South | England | 49 | was "below the National League North and South"; the owner's name. The game names Regional Premier Divs (49) and Regional First Divs (41) but does not simulate them, so their clubs show no league; 49 is the higher of the two |
| First Division (Spain) | Spain | 182 | was "LaLiga" |
| Serie A | Italy | 181 | |
| Bundesliga | Germany | 178 | |
| Ligue 1 McDonald's | France | 173 | was "Ligue 1" |
| Premier League (Portugal) | Portugal | 168 | was "Liga Portugal" |
| Eredivisie | Netherlands | 162 | |
| Jupiler Pro League | Belgium | 160 | was "Belgian Pro League" |
| Super League (Türkiye) | Türkiye | 159 | was "Süper Lig" |
| William Hill Premiership | Scotland | 150 | was "Scottish Premiership" |
| PKO BP Ekstraklasa | Poland | 149 | was "Ekstraklasa" |
| Premier Division (Austria) | Austria | 147 | was "Austrian Bundesliga" |
| Super League (Switzerland) | Switzerland | 145 | was "Swiss Super League" |
| Premier Division (Norway) | Norway | 145 | was "Eliteserien" |
| 3F Superliga | Denmark | 141 | was "Danish Superliga" |
| Second Division (Spain) | Spain | 131 | was "LaLiga 2" |
| Premier Division (Sweden) | Sweden | 130 | was "Allsvenskan" |
| First League (Croatia) | Croatia | 126 | was "Croatian HNL" |
| Ligue 2 BKT | France | 126 | was "Ligue 2" |
| Second League (Portugal) | Portugal | 112 | was "Liga Portugal 2" |
| William Hill Championship | Scotland | 100 | new |
| 3. Liga | Germany | 97 | |
| Division 3 | France | 93 | new (the game's third tier, above National) |
| Spanish Federation 1 | Spain | 92 | was "Primera Federación" |
| William Hill League 1 | Scotland | 76 | was "William Hill League One" |
| National | France | 70 | was "Championnat National" |
| William Hill League 2 | Scotland | 58 | was "William Hill League Two" |

Games and months a season stay as each entry has them; new entries take their league's 2025/26 format (William Hill Championship 36 games, 9 months; Division 3 the builder looks up and cites; Enterprise North and South 46 games, 10 months).

## Approaches

1. **(Chosen) Rename in place, with a one-time move of stored names.** One table, the game's names, the owner's numbers; old names mapped to new ones where they are stored.
2. **Keep the real-world names and show the game's beside them.** Rejected: two names for one league is the confusion the owner asked to end.
3. **Key leagues by an id and show names.** Rejected for now: names are already stored as text in three places, and the table is small; a name with its nation in brackets is unique.

## Left to the builder

- Where the old → new map lives (the engine, beside the table, so the app and any tool share it) and its tests: each old name maps, an unknown name stays, a stored value already new stays.
- Updating the owner's sheet in his `study` folder to the new names is the controller's, not the build's (it is outside the repository).
- A research document `docs/Research/fm27-league-reputations-in-the-save.md`: the game's ranking of the top 189 (rank, in-game name, nation, band, transcribed from the owner's nine screenshots in his `study/league-ranking-screens/`, read with `tools/read_screenshot.swift` and checked against the images) and the measured reputations; the ranking let the owner's five unread figures be estimated within one point from their neighbours, which is how further leagues can be placed. The research document's tier table in `fm27-league-level-minutes-and-development.md` gains a line pointing to it.
- Tests across the engine and the app where a name appears; the Loans and Loan record pictures looked at.
