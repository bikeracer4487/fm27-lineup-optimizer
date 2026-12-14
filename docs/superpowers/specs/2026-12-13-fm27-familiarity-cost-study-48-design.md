# The familiarity cost after Study 48's main run

13 December 2026. A short design: two numbers and a curve change, nothing else.

## What the owner asked

"Please review the main run of study 48, which has recently finished, and tweak our app settings appropriately."

## What the run found

FM27 Match Lab, Study 48 (`docs/studies/48-position-cost-by-slot.md` and
`docs/app-findings/2026-12-13-position-cost-by-slot-and-phase.md` in the Lab), main run: 79,863 replays of 50 saved
fixtures on FM27 27.2, finished 13 December 2026. Three smaller runs were still going (the two phases of the current
tactic, related positions, the earlier tactic's slots).

| Slot rating | The app before | Study 48 (SE) | Studies 47 and 48 pooled |
|---|---|---|---|
| 15 | 0.28 | 0.25 (0.06) | 0.26 |
| 12 | 0.45 (on the line) | 0.43 (0.06) | 0.42 |
| 10 | 0.57 | 0.59 (0.03) | 0.59 |
| 5 | 0.71 | 0.81 (0.06) | 0.76 |
| 1 | 0.85 | 0.91 (0.03) | 0.90 |

Attribute points for one starter natural in one other, unrelated position, averaged over the ten outfield slots.

- The striker pays 1.82 times the other outfield slots (SE 0.16), the five ratings pooled. Scaled so that two striker
  slots and eight others average 1, that is 1.56 and 0.86. The app had 1.8 and 0.8, a ratio of 2.25, from Study 47's
  one measurement at a rating of 1.
- Defence costs what midfield does. Study 47's "about half" was noise.
- The costs of several players add up.
- The captain out of position costs nothing extra in play.
- The cost in attribute points is the same in the closer and the easier half of the fixtures.

## Approaches

Put to the owner as one question:

1. **Curve and sizes:** the pooled curve (0.26, 0.59, 0.76, 0.90) and the sizes 1.6 and 0.85, the Lab's suggestion.
   Nearest the measurement for every slot. **Chosen.**
2. Sizes only: fixes the striker's ratio and leaves the low end of the curve 1.7 to 2 SE under the new run.
3. Change nothing: the Lab calls it defensible; the other slots stay charged a little low.
4. Wait for the three runs still going.

## The change

- `EngineParameters.fm27.familiarityCost`: points 0.26 at 15, 0.59 at 10, 0.76 at 5 and 0.90 at 1 (0 at 20, straight
  lines between); `atStriker` 1.6; `elsewhere` 0.85. The source names both studies and says what each number rests on.
- No rule changes: the in-possession position still decides the size, a slot's two positions still share the cost
  evenly, and a related natural position is still left out.
- Solid cover stays at a position rating of 12 (the owner's choice of the same day; Study 48 reads 12 at 0.43).
- `ratingAbilityOffset` stays at 90: the fit through the captured squads is unchanged to three figures.

## Calls that are the owner's to change

- The multiple is kept for the striker. A fixed extra amount (0.46 attribute points) fits as well; the two differ
  only at a rating of 15.
- Two sizes, not five. A size for each position group fits a little better and not significantly.
- The main run's strikers are strikers in both phases. The owner's current tactic has strikers who are attacking
  midfielders out of possession; the run that covers them was not finished, and the striker's size may move again.

## What it showed on the captured squad

- Keegan Bloom no longer starts the high fixture at right back; Evan Humphries and Deago Nelson are the full backs,
  and that eleven is the strongest of the five again.
- Scouting's depth needs are at the same four slots. Each next best is a point further under the first choice
  (6.6%, 6.4% and 4.9%), and at left back he is Ludwig Francillette in place of Keegan Bloom.
