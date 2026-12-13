# What the European places and competitions are worth (real-world money)

13 December 2026. Searched at the owner's request, to set how much a European match and a European place in the league should count in the app. **These are real-world figures, not Football Manager's.** Nothing was found on how FM27 itself weighs the competitions; one forum thread on an earlier version says the game's prize money stays close to real levels and does not grow with the save.

## Findings

| Competition | For a match won | For taking part or going far |
|---|---|---|
| Champions League (2025/26, 2026/27) | €2.1m a league-phase win, €0.7m a draw | €18.62m to take part, with a ranking share on top; €11m for the round of 16, €12.5m, €15m and €18.5m for the rounds after it, €25m reported for the winner |
| Europa League | not found for these seasons; €133,000 a league-phase draw reported for 2024/25 | the winner €13m, the runner-up €7m, a semi-finalist €4.2m (2024/25) |
| Conference League (2025/26, one outlet) | about €0.4m a league-phase win | about €3.17m to take part; €7m for the winner |
| FA Cup (2026/27, the FA's fund) | £121,500 for a third-round win (£79,500 for the second) | £2.12m for winning the final; about £4.29m for the whole winning run (an aggregator's sum) |
| Premier League (2025/26) | | each place higher about £3.1m to £3.76m in merit payments, by source |

## What follows

- One Champions League league-phase win pays about as much as fifteen FA Cup third-round wins, and about half of one Premier League place.
- Finishing fourth and not fifth is worth the Champions League's €18.6m to take part before a ball is kicked, several times the FA Cup's whole winning run.
- The step from the Europa League to the Conference League, and from the Conference League to nothing, is far smaller.

## How the app uses it (the owner's choices of 13 December 2026)

- A fixture's suggested importance has a base of 90 for a Champions League match, 70 for the Europa League and 50 for the Conference League, beside the league's 80 (in contention) and the cup's 60 (`ImportanceSuggestionRules`).
- The league's format takes the Champions League, Europa League and Conference League places. A close title or Champions League line makes the run-in the top level; a Europa League or Conference League line keeps league matches in contention.
- Design: `docs/superpowers/specs/2026-12-13-fm27-european-places-and-competitions-design.md`.

## Limits

- One search of each question; the Champions League and Conference League figures come mostly from one outlet, and the Europa League's league-phase figures for the current seasons were not found.
- The Premier League's per-place figure differs by source and season.
- Prestige, reputation and what a board expects were not measured and are not in the figures.

## Sources

- UEFA, financial distribution for the men's club competitions: https://uefa.com/running-competitions/financial-distribution/mens-competitions
- Vavel, "Champions League prize money per win and round": https://www.vavel.com/en/international-football/2026/12/05/champions-league/1279887-champions-league-prize-money-per-win-and-round-uefa-breakdown.html
- beIN Sports, "UEFA confirms prize distribution for 2025/26 Champions League": https://www.beinsports.com/en-us/soccer/uefa-champions-league/articles/uefa-confirms-prize-distribution-for-2025-26-champions-league-2025-08-27
- TNT Sports, Champions League, Europa League and Conference League prize money (2024/25): https://www.tntsports.co.uk/football/champions-league/2024-2025/champions-league-europa-league-prize-money-conference-league-winners-final-win-draw_sto20037553/story.shtml
- The FA, "The Emirates FA Cup prize fund for 2026-27": https://www.thefa.com/competitions/thefacup/prize-fund
- Vavel, "Premier League prize money per position": https://www.vavel.com/en/football/2026/11/26/premier-league/1279856-premier-league-prize-money-per-position-merit-payments-tv-explained.html
- The Esk, "Premier League central payments 2025/26": https://theesk.org/2026/11/29/the-analysis-series-premier-league-central-payments-2025-26-merit-facility-fees-efl/
- Steam forum thread on Football Manager 2024's prize money: https://steamcommunity.com/app/2252570/discussions/0/4033602028579427879
