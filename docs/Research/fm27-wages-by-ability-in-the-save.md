# Wages by ability and age in the owner's save

Measured on 30 December 2026 from three FMRTE exports of the owner's save, on about 28 April 2035 in the game: every player in the Premier League, Serie A and the Spanish First Division, with monthly wages in US dollars. FM27, observation: one save, one day. It measures what players are paid, not what they ask for.

## Who was counted

1,665 players: 498 at Premier League clubs, 676 at Serie A clubs and 491 at Spanish ones, each under the league of the club that holds his contract. Left out: Oxford City's players, at the owner's request, and players whose parent club is in none of the three leagues.

## What was found

- **Ability explains most of a wage.** In the Premier League, ability and age together explain 87% of the variation in the logarithm of the wage. Ten points of ability add about 65%.
- **Position adds nothing** once ability and age are known (Premier League, cross-validated).
- **The other two leagues pay about 27% less** for the same ability and age. Their curves are close to England's, except that Serie A's climbs faster near the top and passes England's at about ability 165 to 170.
- **Players of 32 and over are paid more than their ability says.** Those within 12 points of their potential are paid about the usual rate, and those more than 20 below it about twice that: it looks like pay for ability they have lost.
- **Paid far above the limit is rare in a player's prime.** Of Premier League players aged 27 to 31, 25% are above the limit below, 1% above twice it and none above three times it. From 32 on, 51%, 11% and 7%.

## The limit

The 75th percentile of the wage, by quantile regression on its logarithm. Each league has a level and an ability curve of its own, and the three share the age steps. For the Premier League, with c = (ability − 150) ÷ 10:

    a month = $908,000 × 1.635^c × 0.985^(c²) × age

where age is 0.446 up to 20, 0.642 at 21 to 23, 0.875 at 24 to 26 and 1 from 27. The steps the fit gives from 32 (1.17) and 34 (1.89) are left out of the limit on purpose.

| Ability | 19 | 22 | 25 | 27 and over |
|---|---|---|---|---|
| 110 | $45k | $64k | $88k | $100k |
| 120 | $81k | $117k | $159k | $182k |
| 130 | $143k | $205k | $280k | $320k |
| 140 | $244k | $351k | $479k | $547k |
| 150 | $405k | $583k | $795k | $908k |
| 160 | $652k | $938k | $1.28M | $1.46M |
| 170 | $1.02M | $1.47M | $2.00M | $2.29M |
| 180 | $1.55M | $2.22M | $3.03M | $3.47M |

## How far to trust it

Held out of the fit a tenth at a time, 25% of Premier League players are above the limit, as they should be. By ability it runs from 17% (170 and over) to 31% (150 to 159). Pooling the leagues did not predict English wages better overall than England alone; it narrowed the age steps for the youngest, where England has only 18 players. Resampled, the figure at 27 and over moves by about 15% from end to end between abilities 120 and 160, about 30% at 110 and about 45% at 180. Only 16 Premier League players are under 100, so no limit is given there.

Wages rise from season to season, so the table goes out of date. Measure it again from new exports rather than scaling it.
