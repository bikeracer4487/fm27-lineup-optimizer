# FM27 Match Lab, the night of 16 to 17 December 2026: what the app takes

17 December 2026. The owner asked for a review of the night's Lab results and a plan for the app. He took the
recommended option on each of four questions. Designs for the studies are in
`2026-12-17-fm27-lab-studies-52-to-58-design.md`.

## What the Lab found

Final, with a findings file in the Lab's `docs/app-findings/`:

- **Study 52** (27.2.1): the 2,000 replays of 27.2.0 configurations are identical on 27.2.1. Every figure measured on
  27.2 holds. Nothing changes in the app.
- **Analysis A1** (the phase weights, 99,871 held replays rated again with the app at 612e83b): the best fit is
  0.57 and 0.32 (SE 0.21 and 0.20). The surface is flat, and the app's 0.5 and 0.7 are inside the 95% bound
  (2 dLogL 3.6, p 0.16). The eleven's rating at the best pair and at the app's pair correlates 0.999.
- **Analysis A2** (injuries by position, 2.9 million starters): at 95-100% condition on 27.2, a fit starter is hurt
  7.1 times in 1,000 matches. By position, against that rate: striker 1.87, wide attacking midfielder 1.85,
  attacking midfielder centre 1.65, central midfielder 1.23, wide midfielder 1.11, full back 0.51, goalkeeper 0.48,
  defensive midfielder 0.42, centre back 0.10. The ratios hold from 75% to 100% condition (p 0.15).
- **Analysis A3** (the attribute point on 27.2): 0.0332 a game like for like (SE 0.0011), so 0.0338 stays. 27.2
  against 27.1.1 is 1.06 (t 1.5), not Study 49's 1.08 (t 2.8). Nothing in the app quotes Study 49's figure.

Run, with no page or findings file yet. These are my readings of the run folders, `runs/s53/analysis.json` and
`runs/s55/report.md`. The Lab's own pages come first when they appear.

- **Study 53** (the app at 612e83b in play, 35,653 replays, 43 saved matches, tired and men-missing states). Each arm
  is measured against the app's full pick, in expected points a game:
  - the saved eleven −0.137 (SE 0.009), about 6.3 points a season;
  - a pick by rating alone −0.159 (SE 0.009);
  - no familiarity cost −0.036 (SE 0.008, t −4.3);
  - one slot size of 1.0 +0.007 (SE 0.004, t 1.6); with men missing +0.013 (t 1.9);
  - the related-position rule off +0.005 (t 1.2);
  - phase shares of 0.5 +0.000;
  - the emphasis cells off −0.001;
  - Finishing's old curve −0.002;
  - the injury-prone floor off: no eleven changed, so the floor is still untested.

  No rule gains points at 2 SE when it is turned off.
- **Study 55 Part A** (goalkeepers, 44,969 replays, both sides' goalkeepers drawn). Goals conceded a game for each
  level:
  - Agility −0.028, Reflexes −0.021, Aerial Reach −0.007 and Concentration −0.003. This is the app's order, with a
    shape close to its own: 1 : 0.76 : 0.24 : 0.12 measured, against 1 : 0.90 : 0.38 : 0.26.
  - Expected points do not move, because a goalkeeper acts on goals, not on xG.
  - In goalkeeper attribute points, condition costs about 1.3 at 70% and 1.9 at 60%. The app charges every starter
    3.2 and 4.3. The goalkeeper's sharpness costs are close to the app's.
  - A goalkeeper's injuries do not rise as his condition falls.
  - The test run: his position rating, 20 against 1, is worth 0.76 goals a game, and an outfield player in goal
    costs about 1.0.
- **Study 54** (attribute curves) was not run: its test run failed its own pass mark. Strength 20 against 6 gave
  t 2.6 in expected points but +0.61 goals a game (t 5.2). The test chose the wrong outcome; it found no fault in
  the study.

## What the owner chose

1. **Study 54 runs tonight, as built.** It is first in the queue. It already fits real points and goals minus xG.
2. **`otherPhaseWeightIP` stays 0.7,** and its source cites Analysis A1. No value changes.
3. **Injury risk by position goes into Rest's sentence.** Who is rested does not change.
4. **The striker's slot size stays 1.6.** The Lab tests 1.3 and 1.0 at striker on a later night (Study 53 Part B,
   below).

## Changes to the app

### Rest: a tired attacker's risk of injury (engine, with the sentence; the app shows it as written)

- **New parameters**, with sources from the Lab's A2 findings file (`docs/app-findings/2026-12-17-injuries-by-position.md`):
  - `positionInjuryRisk: Parameter<[Position: Double]>`, keyed like `positionConditionLoad`, with an entry for every
    position: ST 1.9, AM (L) and AM (R) 1.85, AM (C) 1.65, M (C) 1.2, M (L) and M (R) 1.1, DM 0.4, D (L) and D (R)
    0.5, D (C) 0.1, GK 0.5. These are FM27 measured. WB (L) and WB (R) are 0.5, derived and labelled untested,
    because no saved match has a wing back. `FitnessModel.problems` names a missing entry, as it does for the load.
  - `fitInjuryRate`: 7.1 in 1,000 a match, FM27 measured.
  - `injuryByCondition`: the factor by condition at kick-off, from Study 49 on 27.2. It is 1 at 95-100%, 0.96 at
    85-89%, 1.12 at 75-79%, 1.37 at 70-74%, 2.74 at 65-69% and 5.7 at 60-64%, as straight lines between the bands'
    middles. Below 60% nothing was measured, and the sentence says so.
  - `injuryRiskNoteFrom`: 1.5, derived, the owner's call of 17 December 2026. A position at or above it gets the
    sentence.
- **When the sentence shows:** Rest lists a player for condition below his floor, and his position is at or above
  `injuryRiskNoteFrom`. His position is the one he is rated highest at; on a tie, the riskier of the tied positions.
  *My call: Rest is not handed the tactic.*
- **The sentence** goes in `AdvisorText` or `ErrorDescriptions` with the other Rest reasons. Its form is, for example:
  "A striker is hurt about twice as often as the average starter; at 65% condition, about one match in 27". The
  figure is `fitInjuryRate × positionInjuryRisk × injuryByCondition`, rounded to a whole "one match in N". The rate
  leaves Injury Proneness out, because the injury-prone floor already speaks for it. *My call.*
- **The advice's evidence** gains the parameters' evidence when the sentence shows.
- **Tests:**
  - A striker below the floor gets the sentence, and a centre back below the floor does not.
  - A striker above the floor is not listed for condition, so he gets no sentence.
  - The figure at two conditions, worked by hand.
  - A missing position entry is named by `problems`.
  - The sentence at 60% and below says nothing was measured there.

### Sources only (no value changes)

- `defensivePhaseWeightIP` and `otherPhaseWeightIP` stay `.carriedOverFM26`. Their sources add the A1 finding: the
  best fit is 0.57 and 0.32, the app's pair is inside the 95% bound, and picks barely change. The `.py` part of the
  string is kept word for word.
- `conditionFloor`'s source adds the A2 base rate (7.1 in 1,000 for a fit, sharp, unjaded starter, against Study 39's
  design's 11.0 with those drawn at random). It also adds that the positions keep their ratios from 75% to 100%.
- **Study 52** needs no source change: a source that says 27.2 is true of 27.2.1. The history records it.

### Notes

- `docs/notes/history.md`: the night's results, including Study 53's whole-app result as the first test of the
  selector since Study 41, and the four choices.
- `docs/notes/plans.md`: one line.
- `docs/notes/engine.md`: Rest's section.
- `docs/Research/fm27-injuries-in-a-match.md`: A2's table by position.

## Changes to the Lab's queue

These go in `2026-12-17-fm27-lab-studies-52-to-58-design.md`:

- **Study 54** runs tonight as built (about 4 to 5 hours). Its failed test is recorded on its page, with Strength's
  goals result.
- **Study 53 Part B** (new, about 15,000 replays):
  - the full pick with the striker's slot size at 1.3, and at 1.0, keeping 0.85 elsewhere;
  - one size of 1.0 again;
  - on the men-missing states, where the lean was strongest, and the tactic's own matches;
  - reported in expected points and real points.
- **The order:**
  - tonight: Study 54, then Study 55 Part B, then Study 53 Part B;
  - the next night: Studies 58 and 57;
  - the night after: Study 56, which has the most work before its replays (finding the match plan).

  *My call, for the night's budget of about 170,000 replays.*

## Left until the Lab's pages appear

- **Study 53's own page.** If its figures differ from the readings above, the history follows the page.
- **Study 55:**
  - `goalkeeperWeights` are relabelled as FM27 measured only from the Lab's findings file, with its own conversion
    from goals to points.
  - A goalkeeper's own condition cost waits for that file. Goalkeepers lose 0.2 of an outfield player's condition in
    a match, so the cost seldom decides a pick.
  - The familiarity steps in goal wait for Part B.

## Approaches

The review weighed three ways to use A2:
- a sentence in Rest, chosen;
- the research note only;
- a condition floor by position.

The Lab advised against the floor: equalising the absolute risk would rest a fit striker. Equalising the relative
risk needs nothing, because the ratios are the same at every condition the app allows. For the striker's slot size,
moving to 1.3 or 1.0 now was set aside: Study 53's lean is under 2 SE, and Study 48 measured 1.6 directly.
