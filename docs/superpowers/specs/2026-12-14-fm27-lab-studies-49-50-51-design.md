# FM27 Match Lab, Studies 49, 50 and 51: what the app took

14 December 2026. The owner asked for the Lab's latest results as cards with a recommendation on each, and chose the recommended option on all five. No plan: each change is a value or a note.

## What the Lab found

- **Study 49** (final 03:17; seven earlier studies replayed on FM27 27.2, 95,524 replays): none of the app's fitness, attribute or role numbers changes. Injuries in a match are about a fifth more frequent, with the same shape by condition. One weak sign: Stamina for wide attacking midfielders was worth 0.93 of the team's value on 27.2 against 1.37 on 27.1.1 (SE 0.30).
- **Study 50** (final 10:11; 82,160 replays of Study 40's 19 saved matches on 27.2, one attribute set to one level for one group in paired arms): a level of Finishing is worth 0.13 real points a season in a striker and 0.07 in a wide attacking midfielder; a straight line from 8 to 20 fits, and the app's curve shape is rejected for strikers (p 0.008); Strength (0.12 striker, 0.08 wide) and a striker's Composure (0.12) add goals too.
- **Study 51** (final 10:28; 59,940 replays of 73 saved matches, real forwards' attributes drawn into the forward slots): the better man is not worth more at a striker slot; Finishing shows among real forwards in goals beyond xG (+0.21 a season a level at striker). It left the app's own rating slope by kind of slot for the app to compute.

## What changed

1. **League points a level** (`resultsWorthRules`): Finishing 0.13 at striker and 0.07 at AM (L) and AM (R), where both were 0.22; new cells for Strength, 0.12 at striker and 0.08 at AM (L) and AM (R), and for a striker's Composure, 0.12. The owner chose all five over Finishing alone. Finishing is the Lab's solid; Strength and Composure are its "likely", firm in goals and sized by what a goal was worth to a strong favourite.
2. **Finishing's curve** in the standard rating profile: 0.49 a level in each of the bands 8-12, 12-16 and 16-20, where they were 0.42, 0.17 and 0.88: the same total. The bands under 8 were not measured and stay. The owner chose the straight line over the strikers' lean (0.76, 0.39, 0.32; t 1.7, which the Lab does not suggest). The curve is one for every position; it was measured on strikers and wide attacking midfielders.
3. **Wide attacking midfielders' Stamina** stays 1.5, as the Lab suggests; its source says 27.2 did not confirm it. The owner chose that over 1.2 and 1.0.
4. **Sources.** The nine parameters Study 49 rechecked say so, and the condition floor's note takes 27.2's injury rates. No value changed.
5. **Study 51 on the app's own rating** (`tools/lab_scoring`, `lab-scoring study51` and `fit51.py`, added for it): a rating point at a striker slot was worth 0.69 of one at the other forward slots in expected points (SE 0.10, t −2.6); 0.58 (SE 0.12) with two strikers, 0.89 (SE 0.28) with a lone striker, and with three strikers the strikers' slope is level with the others' elsewhere. For an attribute point: 0.027 expected points a game at a striker slot (SE 0.003), 0.039 wide (SE 0.004) and 0.056 at attacking midfield centre (SE 0.012, 8 matches), against the rating's scale of about 0.036. Study 40's scoring had 1.35 and Study 38's 0.75 to 0.91. The owner chose no change over counting a two-striker tactic's striker slots less: the three studies disagree on direction and the effect shows in one tactic.

## Limits

- Study 50's real points are a strong favourite's (2.1 points a game); a goal is worth more in closer matches.
- By tactic, Study 50 has a lead that a striker's Finishing is worth more with two strikers and a wide man's more with a lone striker (together p 0.02). The values taken are the average.
- Study 51's forwards are two saves'.

## Tests

The league-points table cell for cell and a figure worked from it; Finishing's three bands equal with the bands under 8 and another attribute's bends unchanged; each rechecked parameter's source naming Study 49 and one the recheck did not reach not naming it.
