# A young player's growth from his room and his age: design

14 December 2026. The owner chose proposal P43 of `docs/notes/proposed-changes-from-research.md` after the review of his save's development record (`docs/Research/fm27-development-in-the-save.md`, called D1 here).

## Why

The app's estimate of a young player's growth decides his reach, and his reach decides his verdict on Development and Player Removal, his renewal on Contracts, his place on Scouting's Future Starter tab and Reach order, and how his loan is judged. Over 2030/31 that estimate explained a quarter of the differences between 70 of the owner's players (mean error 5.9 points of ability). It expected +10 for the 16-year-olds, who gained +20, and +7 for players of 24 and 25, who gained +3. How much room a player has below his potential, which the estimate ignores, predicted his season better than anything else.

## Goal

A season's growth that follows what the save measured: a share of his room, by age, moved by Professionalism.

**Not goals:** the ceiling (where growth stops) and the stall are unchanged. No screen changes. Playing time is not part of the estimate: the shares are the average of how the owner's players were used.

**Would be a failure:** an estimate that fits 2030/31 and nothing else. It is checked on the half season after it.

## Approaches

1. **A share of his room by age, times the Professionalism curve the app already has (chosen).** Each player predicted from the other 69, it explains 80% of the differences in 2030/31 (mean error 2.9); on the first half of 2031/32, which it was not fitted on, 65% (mean error 2.8, against the app's 3.6). The Professionalism curve is the one the app carries over (`growthProfessionalismRates`), and it fits as well as a slope fitted afresh.
2. **A plain share of his room by age, no personality.** Simpler, and 72% in 2030/31 (mean error 3.3). It drops Professionalism, which showed clearly in the monthly figures (+0.08 ability a month for each point, se 0.016).
3. **Keep the age steps and change their sizes.** The smallest change, but it leaves out room, the strongest predictor.

Ambition and Determination are dropped from the growth in every approach: neither showed in the save (D1, section 9), and adding them to approach 1 makes its fit slightly worse (78%). They stay in the score that sets the ceiling.

## The rule

- **A season's growth** = the share for his age × his Professionalism factor × his room, where room is his potential less his ability at that season's start.
- **The shares, at Professionalism 20:** 0.55 to age 17, 0.46 from 18 to 23, 0.20 from 24 to 26, and none after. At the squad's typical Professionalism of 12 or 13 those are about a third, a quarter and an eighth of his room.
- **The Professionalism factor** is unchanged: his rate over the rate at 20, read off the lines through 2.4 at 1, 8.2 at 10 and 17 at 20.
- **Season by season:** each coming season takes its share of the room that is left, so growth slows as he nears his potential. His ability never passes his ceiling, as now, and a stalled player does not grow.
- **The sentence** keeps its form: "At 16 with Professionalism 15 this tool expects about 26 points a season now, fewer later: could reach about 118." Ambition and Determination are no longer named in it.

## What changes in the engine

- `GrowthStep` holds a share where it held points. `growthPerSeason` becomes the three shares, labelled FM27 measured, with D1 as its source.
- `Reach.estimate` uses the rule above for `seasonGrowth` and `bySeason`.
- `growthAmbitionAtOne`, `growthDeterminationAtOne` and `growthPersonalityFullFrom` go, with `ReachEstimate.ambitionSlows` and `determinationSlows`, their checks in `FitnessModel.problems` and their places in the evidence lists.
- `growthFallsLater`, `professionalismHoldsBack`, the ceiling, the stall and every threshold that reads the growth (`developingGrowthFrom` among them) stay as they are.

## What the owner will see

- **The youngest with the most room** are expected to grow faster: a 16-year-old at 53 with a potential of 114 and Professionalism 13 goes from about 11 points a season to about 21.
- **Players of 20 to 26** are expected to grow less, and their reach comes down to match: a 24-year-old at 105 with a potential of 145 goes from about 8 points a season to about 5, and his reach from his ceiling of 128 to about 118.
- **Loans:** fewer players are judged on match points. On the squad of 7 January 2032, 44 of the 76 players of 26 and under are expected to grow 5 or more in a season, where 75 were.

## Limits

- One full season at one club, with one level of training facilities and the owner's own choices of who played.
- A pasted candidate at another club is taken to grow as the owner's players did.
- The shares are fitted from July to June and are used on any day as the growth of the coming year.
- The Professionalism curve is still carried over; the save agrees with it but did not set it.

## Tests

Each rule gets a test where it changes an outcome and one where it does not: the share by age at each edge (17 and 18, 23 and 24, 26 and 27), room (twice the room, twice the growth), Professionalism moving the growth, Ambition and Determination not moving it, each season taking its share of what is left, the ceiling still stopping it, a stalled player not growing, and the parameter checks refusing a share outside 0 to 1.
