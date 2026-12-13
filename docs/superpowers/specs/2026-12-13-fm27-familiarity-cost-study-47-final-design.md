# The familiarity cost from the finished Study 47: short design

13 December 2026. A correction to the change of 12 December (`docs/superpowers/specs/2026-12-12-fm27-familiarity-cost-from-study-47-design.md`): the curve's values, a size by slot, and Depth's solid line.

## Intent

The owner asked for the finished study to be read and the app adjusted. FM27 Match Lab's Study 47 finished on 13 December 2026 (twelve runs, 147,250 replays; `docs/studies/47-position-ratings-check.md` and `docs/app-findings/2026-12-13-position-rating-cost-real-players.md` in the Lab). Its later runs show that the figures the app took on 12 December, read from the first run while it was going, are 1.5 to 1.8 times too high for a real player.

## What the finished study says

- **Why the first run read high.** It lowered each starter's slot rating and left his other ratings as saved. Most of the owner's starters are rated 15 or more only where they play, so they were left natural in no position, which the game treats far worse than a man natural somewhere else. The later runs keep each starter natural in one other position.
- **The cost for a real player,** all ten outfield starters at once, 1,200 paired replays a level, in attribute points a player (SE 0.065):

| Slot rating | 17 | 15 | 14 | 12 | 10 | 5 | 1 |
|---|---|---|---|---|---|---|---|
| Measured | 0.13 | 0.28 | 0.37 | 0.41 | 0.57 | 0.71 | 0.85 |
| The 12 December curve | 0.18 | 0.30 | 0.45 | 0.74 | 1.04 | 1.24 | 1.28 |
| 0.05 a point held at 5 (before 12 December) | 0.15 | 0.25 | 0.30 | 0.40 | 0.50 | 0.75 | 0.75 |

- **The owner's saved line-ups** against everyone natural: the measured points predict the current tactic's loss at 0.91 of its measured size (SE 0.23) and the older tactic's at 1.28 (SE 0.55); the 12 December curve at 0.61 (SE 0.16) and 0.89.
- **The costs add up** (one starter alone costs what he costs among ten; 11,985 replays, curvature t −0.4 and −1.3), and the engine's 27.1.1 and 27.0.1 settings give the same costs. The question left open on 12 December is closed.
- **The two phases.** Both ratings count; out of possession a little more (t 2.4), too little to act on. The Lab's advice is to keep the mean of the two costs.
- **The slot.** One starter at a rating of 1, natural in one unrelated position (1,200 replays a group): striker 1.87 attribute points (SE 0.27), central midfield 1.00 (0.27), wide 1.09 (0.31), centre back 0.54 (0.33), full back 0.40 (0.38). Striker above central midfield t −3.2 and above wide t −2.7: solid. Defence below midfield 1.6 SE: weak. Measured only at a rating of 1, with the group taken from the in-possession position.
- **A related natural position** softens a rating of 1 (0.59 against 0.85, t 2.8) and makes no difference at 10 or 14.
- **No step at 15 for a real player.** The game's own number steps there only for a man natural nowhere else.

## Goals (the owner's four choices of 13 December 2026)

- **The curve is the measurement:** 0 at 20, 0.28 at 15, 0.57 at 10, 0.71 at 5, 0.85 at 1, straight lines between (the measured 17, 14 and 12 lie within 1 SE of the lines).
- **Striker slots pay 1.8 times the curve and every other outfield slot 0.8 times.** 1.8 is the striker's 1.87 over the mean of the ten starters (1.04; the five groups' costs weighted by their starters). 0.8 is the other four groups' cost weighted by their starters (0.80 attribute points) over the same mean (0.76, rounded); with the study's 2.3 strikers a match the ten slots then average 1.03 of the curve.
- **Depth's solid line is 12** in both phases (`depthSolidFamiliarity`): a rating of 12 costs 0.41 measured (0.45 on the line), halfway between 15's and 10's cost and about half a stranger's. Training's weeks to solid, Scouting's solid mark, the retraining tracker and Removal's evidence follow the parameter.
- **Related positions are left out.**
- The sources name the Lab's study page and findings file, and the sources that quoted 1.28 (`depthCoverFamiliarity`, the retraining lines, `ratingAbilityOffset`'s refit) give the finished figures. The memory note that waited for the write-up is closed.
- What moves on the captured squad is reported before the app is installed.

## Non-goals

- The even sharing between a slot's two phases, the goalkeeper's rule, the "out of position" warning line (10) and the FM26 reference configuration: unchanged.
- A size for centre back and full back below midfield (weak), and separate sizes for attacking midfield centre, defensive midfield and wing back (not measured).
- A rule for a man rated 15 or more nowhere: no real senior player is, and the app has met none.

## Approaches

1. **The measured points, a striker size, solid from 12 (chosen).** Uses the solid findings and leaves out the weak ones.
2. **Back to 0.05 a point held at 5.** Within 1.5 SE of the measurement at every level and as well supported, but it is not the measurement, and it under-charges a striker by half.
3. **The Lab's three sizes (striker 1.8, midfield and wide 1.0, defence 0.5).** Makes the app readier to field a stranger in defence on evidence of 1.6 SE.

## This design's calls, the owner's to change

- **The striker's size applies at every rating,** though it was measured only at 1. A multiple keeps one curve; the Lab has been asked to measure it at 15, 12, 10 and 5 (the brief of 13 December).
- **The slot's in-possession position decides its size,** as the study grouped them. In the owner's current tactic three slots are striker in possession and attacking midfield out of it; all three pay 1.8.
- **The size multiplies the slot's shared cost** (the mean of the two positions' costs), and where the cost applies to only one phase, that phase's cost.

## Left to the builder

- The two sizes live with the curve in `FamiliarityCost`, under the one `Parameter` (`EngineParameters` holds 126 pointers and must stay under 1 KB), with `isUsable` and `FitnessModel.problems(in:)` checking them (each a number above 0).
- The old-rule initialiser keeps both sizes at 1, so the selector tests' scenario and `tools/lab_scoring` are unchanged in meaning; the tool's header gains the two sizes.
- `ratingAbilityOffset` is fitted again and its source says what the fit gives.
- The sample's Scott Pollock at defensive midfield 15 (added on 12 December so the Loans tab had players to loan) stays unless the Loans pictures show it is no longer needed.
