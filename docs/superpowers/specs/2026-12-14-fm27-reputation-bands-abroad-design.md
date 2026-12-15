# Leagues abroad as reputation bands: design

14 December 2026. A short design: the owner set the direction, and two choices were his from a card.

## Why

The Better AI plugin brings loan bids from leagues all over the world, and the owner now loans players to leagues the app's menus do not list. He has been choosing the listed league nearest in reputation. He asked for a better way, and noted that a competition's reputation changes from year to year.

His proposal: keep the English leagues by name, and replace every other league with the ten reputation bands the game itself shows, each 20 points wide:

| Band | The game's word | Reputation |
|---|---|---|
| 10 | Superb | 180 to 200 |
| 9 | Excellent | 160 to 179 |
| 8 | Impressive | 140 to 159 |
| 7 | Good | 120 to 139 |
| 6 | Fairly Good | 100 to 119 |
| 5 | Decent | 80 to 99 |
| 4 | Average | 60 to 79 |
| 3 | Below Average | 40 to 59 |
| 2 | Poor | 20 to 39 |
| 1 | No Rating | under 20 |

The words and edges are the owner's reading of the game on 14 December 2026.

## Is a band precise enough?

Yes, for what the app does with a league.

- **Its tier.** The app's seven tiers cut at reputation 170, 150, 130, 120, 90 and 70 (`tierMinimumLevel`). A band is placed by its middle (190, 170, 150, 130, 110, 90, 70, 50, 30, 10), so it can sit one tier from where the league's true figure would put it. A tier only decides which leagues a suggestion names.
- **Below his established level.** Compared in steps of 10 reputation. A band is wrong by at most one step, and only when it holds his established league's figure. The owner's save showed no clear effect of the established level on growth.
- **The Loan record's rows.** One row a band, in place of one a league: loans abroad are few, so pooled rows hold more months each.

What a band cannot give is the league's games and months a season, which the app uses for "a regular starter there gets about 3.7 starts a month". A loan under way is not affected: it is checked on his starts as FMRTE counts them.

## Goals

- A loan to any league in the world can be given its level in a few seconds, from what the game shows.
- The English leagues' reputations can be brought up to date each season with no new build.
- Nothing the owner has already set is lost.

## Not in this change

- No reputation is kept by season. The English figures in Settings are today's, and the Loan record's past seasons are ordered by them.
- The tiers' edges stay where they are.
- Reading a league's reputation from FMRTE at an import. If FMRTE's column chooser offers a loan club's division or its reputation, that would remove the choosing altogether; it has not been looked at.

## Approaches

1. **Bands for every league outside England (chosen, the owner's proposal).** Ten entries replace 26, cover every league there is, and match what the game shows.
2. **Bands as well as the 26 listed leagues.** Keeps the exact figures and game counts for the leagues already listed, at the price of a menu of 44 and two ways to say the same thing. The exact figures go stale each season, which is the fault being fixed.
3. **A typed reputation for each loan club.** Exact, but the figure is only in FMRTE, not in the game, and the precision buys nothing the app uses.

## The design

**The leagues.** The bundled table keeps the eight English entries (Premier League to Below Enterprise North/South) with their games and months. The ten bands are added to it in code: named "Abroad: Good (120 to 139)" ("Abroad: Superb (180 to 200)", "Abroad: No Rating (under 20)"), nation "Abroad", reputation the band's middle, and no games or months. A league's games and months become optional.

**The menus.** Established at, Loan club's league (the Loans tab and the Loan record) and Loan fit's League list the eight English leagues, then the ten bands, highest first.

**What is already saved.** Each of the 26 foreign league names reads as the band its bundled reputation falls in (`LeagueNames`), so a saved club league, an established league, a Loan fit choice and a pasted sheet of club leagues all carry over. The owner's three: William Hill League 1 (76) to Average, Second League (Portugal) (112) to Fairly Good, Super League (Türkiye) (159) to Impressive.

**Suggestions.** A band in a tier is offered without a starts figure. The tier line names it as the menus do. Where a tier's leagues include a band, a line says what to look for: "Abroad, he gets that as a regular starter in a league of 38 games or more over 10 months." (the games that give the bar at the regular starter's share, over the season's months). A player who must stay in England is offered no band, as he is offered no foreign league today.

**English reputations in Settings (the owner's choice).** A section of eight number fields, each starting at the bundled figure, 0 to 200. A change re-reads the advice. An empty field goes back to the bundled figure; anything else that is not a whole number from 0 to 200 is refused and the earlier figure kept.

**Loan fit (the owner's choice).** When the club's league is a band, two fields appear: the league's games in a season (empty until typed) and its months (10 until changed). With the games typed, the starts-a-month estimate works as for an English league. Until then a line says the games are needed. They are saved with the club.

## Left to the builder

- The exact wording of the new lines, within the engine's style.
- How the Settings section is laid out, within `Theme` and the existing rows.
- Test names and where each test lives.

## Calls this design makes, the owner's to change

- A band is placed by its middle against an established level and in the Loan record's order. In a suggestion it is named under every tier its reputations reach into (the owner's choice of 14 December 2026, after the review found that no band's middle fell in Tier 4).
- The bands are called "Abroad", though Scotland and Wales are among them.
- Months in Loan fit start at 10.
