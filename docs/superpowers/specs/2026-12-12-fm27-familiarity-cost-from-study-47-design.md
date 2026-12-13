# The familiarity cost from Study 47: short design

12 December 2026. A change to the rating core (`FamiliarityCost`, `RatingEngine`) and to Depth's solid line (`depthSolidFamiliarity`).

## Intent

The owner asked for the rating to follow FM27 Match Lab Study 47 (position ratings checked again, on FM27 27.2) before the study is written up, because its findings are large. The rating feeds every screen, so Match Selection, Elevens, Depth, Training, Player Removal, Loans, Loan fit, Scouting and Contracts all follow from one change.

## What the study measured

Read on 12 December 2026 at 24,639 of 25,920 replays (24 of the owner's saved matches, 60 seeds, every arm against all ten outfield starters natural in their slots on the same seeds). The position arms were complete (1,435 to 1,439 paired replays each); the arms still filling were controls. One point on every attribute of one outfield starter is 0.0336 expected points a game.

| Every outfield starter's rating for his slot | Expected points a game (t) | Attribute points a player (SE 0.06) | The app charged |
|---|---|---|---|
| 15 | −0.102 (−5.2) | 0.30 | 0.25 |
| 10 | −0.348 (−17.5) | 1.04 | 0.50 |
| 5 | −0.416 (−21.1) | 1.24 | 0.75 |
| 1 | −0.429 (−21.7) | 1.28 | 0.75 |

- **Both phases count about equally.** In the four matches with eight starters whose two positions differ, the in-possession rating at 1 (the other at 20) costs 0.37 attribute points a player (SE 0.16) and the out-of-possession rating at 1 costs 0.58 (SE 0.18); both at 1 cost 1.39 (SE 0.13). Study 35's Part C found the same on 27.1 (the two could not be told apart). The app weighted the cost by the slot's phase weight, 0.7 in possession for most slots.
- **The owner's line-ups as saved** lose 0.044 expected points a game against all natural (t −2.4); the four latest (three Premier League, one Carabao Cup), with 3 to 5 starters rated 1 or 2 in one phase, lose 0.21 (SE 0.05). The curve above with the cost shared evenly between the phases predicts the 24 matches at 1.06 times its size (SE 0.25); the rule the app had needs 1.76 (SE 0.42).
- **The ratings around the slot** cost nothing when the slot is natural (0.07, SE 0.04) but more when it is not (every outfield rating at 1: 2.11 against 1.28). No real player is rated 1 everywhere, and the saved line-ups fit the slot's rating alone, so the app keeps to the slot's rating.
- **The record's Role Suitability, Capability and overall value** change nothing on 27.2.
- **Not settled.** Studies 35 and 38, on 27.1 and one man at a time, measured about 60% of this size, and the six saved matches with one to three men out measured under the new curve (not solid). The study cannot tell a change in 27.2 from many men out at once costing more each. Charging too much is the cheaper mistake: Study 44 found sizes up to half as large again as the old rule played the same, and smaller ones lost.

## Goals

- The cost of a position rating is the measured curve: 0 at 20, 0.30 at 15, 1.04 at 10, 1.24 at 5, 1.28 at 1, straight lines between, in attribute points. It is one `Parameter` labelled FM27 measured, its source naming Study 47, the replay count read, and Studies 35, 38 and 44.
- A slot's two phases share the cost evenly: the cost is the mean of the two positions' costs, and each phase's rating loses that cost read on its own rating. Where the two positions are the same nothing changes but the curve. The attribute fit keeps its phase weights.
- Depth's solid line goes back to 15 in both phases (`depthSolidFamiliarity`), the owner's choice of 12 December 2026: 10 now costs 1.04, nearly a stranger's cost. Training's weeks to solid, Scouting's solid mark, the retraining tracker and Removal's evidence follow the parameter.
- The sources of `depthCoverFamiliarity` (any rating is an option, kept) and `depthSolidFamiliarity` give the new figures.
- What moves on the owner's captured squad (who enters and leaves the eleven, which slots turn thin) is reported to him before the app is installed.

## Non-goals

- The goalkeeper's rule (the carried-over steps in goal and for a goalkeeper outfield). Study 47's keeper arms repeat Study 21b: large in goals conceded, small in expected points.
- The "out of position" warning line (`outOfPositionBelow`, 10), which also says who is a goalkeeper.
- A term for the ratings around the slot.
- The FM26 reference configuration and the port check, which never used the cost.

## Approaches

1. **The measured curve, shared evenly between the phases (chosen by the owner).** Fits the direct arms and the saved line-ups, and charges a man rated 20 in possession and 1 out of it 0.64 where the app charged 0.23.
2. **The curve with the phase weights kept.** Smaller change, but an out-of-possession rating of 1 stays at 0.38 against a measured 0.58, and an in-possession rating of 1 at 0.90 against 0.37 (3.3 SE off).
3. **Wait for the write-up.** The position arms are complete, so the figures will not move; waiting costs matches played on the old rule.

## Left to the builder

- The curve's shape in code (the condition cost's `CostPoint` curve is the model), its validity check in `FitnessModel.problems(in:)`, and keeping `EngineParameters` under its size limit.
- `tools/lab_scoring` reads `perPoint` and `heldAt` for Study 42's fit; it must still build.
- Ratings 11 to 14 and 2 to 4 were not measured; the straight lines are this design's call.
- When the study is finished and written up in the Lab, check the figures against the page and name the page in the source.
