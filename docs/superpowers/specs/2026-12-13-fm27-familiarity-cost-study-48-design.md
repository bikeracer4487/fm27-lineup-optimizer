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

## Second part: the two phases and related positions (the same day)

### What the owner asked

"The second part of study 48 finished and I'd like you to analyze it to see if it warrants further adjustment of the
app", and, of the third run, "did you read in the related positions study results?"

### What the two runs found

- **The current tactic's run** (16 saved matches, 29,915 replays). Eight starters have two positions. With one rating
  low beside a natural one: 0.15 attribute points with the in-possession rating low, 0.42 with the out-of-possession
  rating low (SE 0.10), the same at 10 as at 1. The two add up to both low. The striker slot's larger cost shows in
  both phases, so the in-possession position is the right way to pick the size.
- **The related-positions run** (10,789 replays, ten starters at once). Natural in a position the game relates to the
  slot: 0.70 at a slot rating of 1 and 0.48 at 5, against 0.78 and 0.69 unrelated (0.15 less over the two, t 4.2).
  Study 47 found no gain at 10 and 14.

### Approaches, and what he chose

For the two phases, one question:

1. **Shares and floor** (the Lab's suggestion): 0.4 of the cost on the in-possession rating and 0.6 on the
   out-of-possession rating; a rating beside one of 15 or more read as no lower than 10. **Chosen.**
2. The floor only.
3. No change until the study's last runs finish.

For related positions, one question:

1. **Count as 10:** a slot rating under 10 is read as 10 for a player natural (15 or more) in a related position.
   **Chosen.** It fits the data about as well as the Lab's form and never charges a 9 less than a 10.
2. The Lab's form: 0.8 times the cost under 10.
3. Count as 10, and 0.7 times under 10 for a player natural in two or more other positions (one arm of one run).
4. Leave it out, as he chose that morning on Study 47's one measurement.

### The change

- `FamiliarityCost` gains `inPossessionShare` (0.4), `naturalFrom` (15), `floor` (10) and `related` (the game's
  pairs), and `shared(inPossession:outOfPossession:relatedNatural:)`, which `RatingEngine.sharedFamiliarityCost` reads.
- A rule built without them charges the mean with no floor, as before.
- The related pairs: full back and centre back; defensive and central midfield; central midfield with wide midfield
  and with attacking midfield centre; a wide attacker with the wide midfielder on his side and with attacking midfield
  centre; wide midfield with the wing back on his side. A striker has none.

### Calls that are the owner's to change

- Natural from 15 is the Lab's reading; the run measured the other rating at 20. The floor makes a step there.
- Wing back and attacking midfield centre were read only as the other position, so a wing back and the full back on
  his side are not a pair.
- A stranger costing less on the current tactic than on the older one (2.5 SE at a rating of 1) is left alone on 16
  matches.

### What it showed on the captured squad

The picks are the same. Ludwig Francillette, a centre back, is 3.6% under the first choice at left back where he was
6.4%, so left back's depth need is now the smallest of the three outfield ones.

## Third part: attacking midfield centre (the same day)

### What the owner asked

"Please check in on the latest results from the FM Lab repo and determine if any updates to the app are called for."

### What the fourth run found

The earlier tactic's 10 saved matches (23,909 replays): one striker, an attacking midfielder centre, two wide
attackers, two defensive midfielders and a back four, each starter natural, at 10 or at 1.

| Slot | At 10 | At 1 | Times the tactic's average |
|---|---|---|---|
| Attacking midfield centre | 1.19 | 2.06 | 2.13 (SE 0.25) |
| Wide attacker | 0.64 | 1.57 | 1.49 (SE 0.18) |
| Striker | 0.59 | 1.10 | 1.11 (SE 0.25) |
| The six behind them | 0.47 | 0.54 | about 0.6 |

Attribute points for one starter. The study went final with this run. Study 49 was still running; Studies 50 and 51
had no page.

### Approaches, and what he chose

1. **The striker's size for attacking midfield centre** (the Lab's suggestion). **Chosen.**
2. That, and a third size of 1.0 for wide attackers with 0.8 for the remaining slots (the Lab's optional row; the two
   tactics disagree, 0.92 and 1.49).
3. No change.

### The change

`FamiliarityCost.largerSizeAt` holds the in-possession positions whose slots pay `atStriker`: the striker and the
attacking midfielder centre. The sizes stay 1.6 and 0.85: with him counted in, the two tactics give 1.58 and 0.86.

### Limits, the owner's to weigh

- One slot in ten matches, at ratings of 10 and 1.
- No fixed set of sizes fits both tactics. The Lab cannot say whether the number of strikers, the roles or the
  instructions set a slot's size.
- Two of his four saved tactics have an attacking midfielder centre in possession.
