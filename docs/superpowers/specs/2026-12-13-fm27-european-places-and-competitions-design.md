# European places in the league table, and European matches: short design

13 December 2026. A change to the League reading (`LeagueFormat`, `League.read`), the suggested importance (`Competition`, `ImportanceSuggestionRules`) and the screens that show them.

## Intent

The owner's club is in the Premier League. He wrote: "although you can't be promoted from the Premier League, the top 4 places make it into the UEFA Champions League, places 5 and 6 make it into the Europa League, and 7th place makes it into the Conference League, all of which can mean a tremendous amount of money, publicity, and prestige for my club", and that a Champions League match "seems like it should be more important than something like the FA Cup, but I don't know how the importance should be compared". He asked for online research.

Today the league's format has three numbers (promoted, play-offs, relegated). In a top division only the relegation line exists, so a side safe from it reads as mid-table or with nothing to play for, and a league match's suggested importance falls to 60 or 20. A fixture's competition is league, cup, minor cup or friendly: a European match has to be called a cup (60).

## What the research found

`docs/Research/fm27-european-places-and-competition-value.md`. Real-world money, 2025 to 2027: a Champions League league-phase win pays €2.1m and taking part €18.6m, the last 16 €11m rising to €25m for the winner; the Conference League about €3.2m to take part and about €0.4m a win; the Europa League's winner €13m (2024/25); an FA Cup third-round win £121,500 and the whole winning run about £4.3m; each Premier League place about £3.1m to £3.8m. Nothing was found on how FM27 weighs these competitions; one forum thread says the game's prize money stays close to real levels.

## Goals (the owner's two choices of 13 December 2026)

- **Three more competitions for a fixture:** Champions League, Europa League and Conference League, with bases of 90, 70 and 50 beside the league's 80 (in contention) and the cup's 60. The opponent's strength and the other factors scale them as they do every base.
- **Three more numbers in the league's format:** the Champions League, Europa League and Conference League places, each 0 when the division has none. With any of them the division is a top division and first place is a line too, the title.
- **How the lines count.** A close title or Champions League line makes the run-in the top level, as a close promotion, play-off or relegation line does (`leagueTitleRaceBase`, 100). A close or reachable Europa League or Conference League line keeps league matches in contention (`leagueBase`, 80) and never makes the top level.
- The League screen takes the three numbers and says where the club stands against each line; the fixture editor offers the three competitions; the command line's `--league-format` takes three more numbers.

## Non-goals

- The stage of a competition (league phase or knockout, a final). A fixture does not carry it; the owner sets the importance himself for a final.
- Who else takes a European place (cup winners, a place passed down the table). The owner types the numbers as they stand.
- Prize money in the app.

## Approaches

1. **More lines in the format the reading already has (chosen).** `League.read` already reads any list of lines; the new kinds need words and a place in the situation rule. Small, and the play-off and relegation readings are untouched.
2. **Call the Champions League places "promoted".** No code, but the screen would say "automatic promotion", there is no title line, and the Europa and Conference League places cannot be told from the Champions League's.
3. **A separate reading for top divisions.** More code for the same answer.

## This design's calls, the owner's to change

- A division has promotion and play-off places or European places, not both: numbers that give both are refused with a sentence.
- With one Champions League place the title line stands for it; no second line is drawn at the same place.
- The competitions are listed League, Champions League, Europa League, Conference League, Cup, Minor cup, Friendly.
- The bases' evidence is "derived": the owner's choice, reasoned from real-world money, with no FM27 test behind it.
- A saved format from before the three numbers reads them as 0.
