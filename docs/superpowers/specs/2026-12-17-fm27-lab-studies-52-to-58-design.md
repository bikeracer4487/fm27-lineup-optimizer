# Study designs: FM27 Match Lab, Studies 52 to 58

Written 17 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here has been run. The owner asked for
a review of the Lab's 51 studies against the app's rules, to find where the app has too little evidence, where a
number may be wrong, and where the game's updates may have changed it, and for studies the Lab can run overnight.

## 1. What the review found

**The Lab cannot run on the installed game.** Steam installed FM27 27.2.1 (build 2536568) on 15 December 2026, and
the game plugin's LC_UUID is now `0C3C149C-…` (x86_64) and `82818D44-…` (arm64). `BUILDS` in
`scripts/build_native_mac.py` stops at 27.2.0 (`523F319A-…`), so the host refuses to run. The 27.2.0 slices that the
automatic mapping compares against are kept in `private/mapping/27.2.0-2531741/`, and the save has matches recorded on
27.2.1 to validate with. Study 52 comes first, and nothing else runs until it passes.

**What 27.2.1 changed.** Three fixes (FM Scout's copy of the changelist, 15 December 2026; SI's forum refused the
fetch): past matches showing the wrong details and highlights when reloaded; "rare cases where the match result
changed when you selected Instant Result at certain moments during a match"; the start screen hanging on saves from
older versions. None names the match engine's football, but the second touches the Instant Result path, which is how
the Lab's assistant-managed replays are played.

**Where the app's evidence is weakest,** from `EngineParameters.fm27` and the rating profile, by whether a night of
replays can reach it:

| Area | App parameter | Its evidence now | Study |
|---|---|---|---|
| The whole selector on its current rules | Selection as a whole | Study 41 tested commit 7228d6b (3 December, 27.1.1); the Lab's `private/app_select` copy is 5a1b2b5 (3 December). 38 commits to Selection, Rating and Parameters since, among them the familiarity cost rebuilt from Studies 47 and 48 | 53 |
| Attribute curves | `curveSlopesPerPoint` (19 attributes, 5 bands) | harvestgreen22 on 27.1.x. Study 50 rejected the app's shape for Finishing on 27.2 (p 0.008) and found a straight line; Study 12 (27.0.1) found mostly straight lines. The app's curve is close to flat above 12 for Strength, Work Rate, Concentration, Composure and Agility | 54 |
| Goalkeepers | `goalkeeperWeights`; `familiaritySteps` at the goalkeeper's slot; the goalkeeper's condition and sharpness costs | FM-Arena's campaign on 27.0.x, "not measured again on 27.1.0"; the familiarity steps are FM26's; Study 21 (27.0.1) found no single goalkeeping attribute clear; no condition or sharpness cost has been measured for goalkeepers; goalkeepers were injured 3.75 times as often on 27.2 (Study 49) | 55 |
| Opponent strength and game plans | `opponentStrengthLines` (5% and 15%), `gamePlanRules`, `gamePlanAwaySteps` | "No test relates a gap in ability to results"; game plans carried over from one FM26 test of ten matches a plan against one side; the away step is "a guess"; Study 46 (mentality) covered only stronger opponents and did not test match plans | 56 |
| Keeping the same eleven | `stabilityAnchorRun` 3, `stabilityAnchorBonus` 0.05, `stabilityRecentBonus` 0.02 | Rescaled from the FM26 Python; no test. The Lab measured only lowest against highest team cohesion (+0.21 points a game, 27.0.1) | 57 |
| Which role in a slot | role choice (proposal P24, not built) | Study 45 (27.1.1): 6 of 18 role effects held over two runs; new effects "provisional"; not rerun on 27.2 | 58 |
| The weights of the two phases in the whole rating | `defensivePhaseWeightIP` 0.5, `otherPhaseWeightIP` 0.7 | Carried over from FM26; the Lab's finding file calls the second "weak". Study 48 measured 0.4/0.6 for the familiarity cost only | Analysis A1 (no replays) |
| Injury risk by position | none in the app | Study 49 measured strikers ×1.66 and goalkeepers ×3.75 on 27.2 against 27.1.1, and never turned it into a figure by position | Analysis A2 (no replays) |

**Rechecked on 27.2 already, and left alone:** condition, sharpness and jadedness costs, the kick-off sharpness rule,
the condition a match takes, the condition floor and Injury Proneness (Study 49); attribute values by slot (Study 49
on Study 40's design, 392 values, nothing moved beyond chance); the role share (Study 49); the familiarity cost
(Studies 47 and 48); Finishing (Studies 50 and 51).

**Not proposed, and why:**

- **Condition below 60% and sharpness below 35%** (`conditionCostUntested`, `sharpnessCostUntested`, both guesses):
  the 0.70 condition floor keeps such a player out of the eleven, and the projection does not let sharpness fall below
  35%, so the guesses never decide a pick. *Reading of the code, worth checking.*
- **Team instructions, tweaks, set pieces, player and opposition instructions:** the app advises none of them.
  Studies 5 and 8 ran on 27.0.1, before the host held edited instructions through the match (7 December), so their
  figures are the Lab's oldest. Worth a night for the owner's own tactic (`optimise.py`), not for the app.
- **Recovery between matches, training, growth, loans, contracts, retraining:** the engine plays one match, not the
  days between. The save study and the owner's record answer these.
- **Wide attackers' Stamina** and **a weight for striker slots** are settled until a further study measures them.
  Nothing below measures either by slot group, so neither is reopened.

## 2. Budget and order

Studies 50 and 51 ran at about 20,000 replays an hour on 10 workers; with FM27 open it is about half. A night of nine
hours holds about 180,000.

| Night | Run | Replays | Hours at 10 workers |
|---|---|---|---|
| 1 | Study 52: map 27.2.1, validate, identity check | about 2,000 (more only if Part B is needed) | 1 to 3 of mapping, then 0.2 |
| 1 | Study 53: the app's lineup in play | 40,000 | 2 |
| 1 | Study 54: attribute curves | 60,000 | 3 |
| 1 | Study 55: goalkeepers, Parts 0 and A | 45,000 | 2.3 |
| 1 | Analyses A1, A2 and A3, beside the replays | none | light |
| 2 | Study 55 Part B, Study 56, Study 57, Study 58 | about 155,000 | 8 |

If Study 52 needs its Part B, Study 55 moves to the second night. Every study gets a pilot before its run, a page in
`docs/studies/`, a row in the index and a file in `docs/app-findings/`, as the Lab's guide requires. Run
`scripts/backup_results.py` after each.

**Before the first night:** FM27 closed (for `setup.py`), Steam running and logged in.

---

## Study 52: FM27 27.2.1, mapped and checked against 27.2.0

### The question

**Can the Lab run on 27.2.1, and does it play the same matches as 27.2.0?**

### Part 0: map the build (no replays)

- Follow `docs/MACOS.md`, "Re-deriving the addresses (automated)": thin the new plugin to x86_64 and arm64 in
  `private/mapping/27.2.1-2536568/`, run `port/map/update_rvas.py` against `private/mapping/27.2.0-2531741/`,
  `exec_locate.py`, then `write_build_header.py`; add the build to `BUILDS` (and `ARM64_BUILDS` if the arm64 slice
  maps) and to the `#elif` list in the header; `setup.py` with FM27 closed for the catalogue and the
  player-instruction policies.
- Keep the 27.2.1 slices in `private/mapping/27.2.1-2536568/`, so the next patch has its reference.
- **Stop if any function or data address is left unresolved,** or if the engine version word or a struct offset
  moved and the host's read-back checks fail. Write that down for the owner and run nothing else. The host refuses an
  unmapped build in any case.

### Validation (a few replays)

- **Three or more matches saved in the game on 27.2.1** (the save's matches dated after 15 December 2026 14:24),
  replayed on their own seeds: score, xG, shots, cards and goal minutes must match the game exactly, as for every
  earlier build. One instant-result match and one watched match at least.
- **The in-match condition offset** (moved on 27.2.0 to 0x2178): kick-off and full-time readings for one match, against
  the game's own.
- `tests/` passes.

### Part A: identity with 27.2.0 (about 2,000 replays, 10 minutes)

- **Replay configurations already played on 27.2.0, on their seeds:** 700 from `runs/s49-values`, 700 from
  `runs/s49-condition`, 600 from `runs/s49-injuries`.
- **Compare each replay with its 27.2.0 result:** score, xG for and against, each player's full-time condition, the
  injury incidents.
- **If every replay is identical,** every figure measured on 27.2.0 (Studies 47 to 51 and Study 49) stands on 27.2.1.
  The findings file says so, and Part B is not run. *My expectation: the Instant Result fix concerns switching to
  Instant Result partway through a match, which the Lab never does, so identity is likely.*
- **If any differ,** report the share that differ and by how much, and run Part B.

### Part B: only if Part A finds a difference (about 52,000 replays, 2.5 hours)

Study 49's method on 27.2.1, for the three studies the app leans on most: Study 31 Part A (condition and sharpness,
12,240), Study 39 (injuries, 20,000) and Study 40 (attribute values, 20,000), each study's own report on the new
results beside the 27.2.0 results of the same configurations.

### What the app needs back

A findings file: "27.2.1 plays the same matches as 27.2.0" (no change to the app; sources that name 27.2 stay true),
or Part B's table in Study 49's layout.

---

## Study 53: the app's lineup in play, on its current rules

### The question

**Does the app's current selector still beat a pick by rating, and does each rule added since 3 December earn its
place?**

### Why this is the gap

- **The app judged in play is three weeks old.** Study 41 played commit 7228d6b; the Lab's harness copy
  (`private/app_select`, `ENGINE_COMMIT` 5a1b2b5) is from 3 December. Since then the familiarity cost has been rebuilt
  from Studies 47 and 48 in four steps (13 December: the curve 0.26/0.59/0.76/0.90, striker slots ×1.6 and the others
  ×0.85; phase shares 0.4 and 0.6; a related-position rule reading a rating under 10 as 10 for a player natural in a
  related position; attacking midfield centre at the striker's size). Finishing's curve became a straight line and
  `resultsWorthRules` gained Strength and Composure (14 December). Each change came from a study of its own part,
  and none has been played as a whole.
- **Study 41 left three things untested** (41:138-140): the injury-prone floor, the emphasis cells, and the planner
  across a run of fixtures.
- **The owner judges the work by what the app shows.** This is the one study that tests what the app does, not a
  number inside it.

### The run

- **Bring the harness up to date:** copy the current `LineupEngine` at main's head into `private/app_select` with
  the `app-select` and `app-select-cost` harnesses, record the commit in `ENGINE_COMMIT`, and check the harness
  builds warning-free.
- **States and matches:** Study 41's (tired and men-missing states on the saved matches), with the current tactic's
  saved matches added. Study 50 noted that the current tactic was missing from its matches.
- **Arms:**
  1. the saved eleven;
  2. a pick by rating alone;
  3. the app's full pick;
  4. the full pick with one rule off at a time:
     - the familiarity cost (none);
     - one slot size for every slot (1.0, in place of 1.6 and 0.85);
     - phase shares 0.5 and 0.5 (in place of 0.4 and 0.6);
     - the related-position rule off;
     - the `labEmphasis` cells off;
     - the injury-prone floor off (the plain 0.70 condition floor for everyone);
     - Finishing's old curve (0.42, 0.17, 0.88).
- **Only states where an arm's eleven differs from the full pick's** need replaying; an identical eleven plays an
  identical match. Report how often each rule changes the eleven.
- **Size:** 40,000 replays, about two hours. Seeds from 1, the arms paired.
- **Outcomes:** expected points and xGD per arm against the full pick, with injuries per arm (the runner keeps them).

### What the app needs back

A findings file:

- **The full pick against the rating pick and the saved eleven,** beside Study 41's +0.18 a game.
- **For each rule,** what turning it off costs in expected points a game and a season (46 matches), with SE.
- **Plainly:** any rule whose removal gains points at 2 SE or more. That rule is a candidate to undo, and it is the
  owner's call.

### Limits

- One match at a time: the planner's spreading of minutes across fixtures is still untested.
- The states are drawn, not the save's own weeks.

---

## Study 54: attribute curves on 27.2

### The question

**Is each attribute worth the same at every level, or does its value bend as the app's curves say?**

### Why this is the gap

- **The app's curves** (`curveSlopesPerPoint`, bands 1-4, 4-8, 8-12, 12-16, 16-20) come from harvestgreen22's figures
  on 27.1.x. Several bend hard where the squad's players sit:

  | Attribute | Slope per point, by band (8-12, 12-16, 16-20) |
  |---|---|
  | Strength | 1.26, 0.53, 0.18 |
  | Work Rate | 0.57, 0, 0.02 |
  | Concentration | 0.90, 0.98, 0.30 |
  | Composure | 0.12, 0.03, 0.03 |
  | Agility | 0.47, 0.28, 0 |
  | Decisions | 0.05, 0, 0.47 |
  | Anticipation | 0.79, 1.10, 0.64 |
  | Pace | 3.26, 2.18, 2.03 |
  | Acceleration | 2.63, 2.19, 1.89 |
  | Jumping Reach | 1.45, 1.36, 2.13 |

- **The Lab's own evidence says straight.** Study 12 (27.0.1) found mostly straight lines. Study 50 (27.2) rejected
  the app's shape for Finishing (p 0.008), and the app took a straight line. Study 50 also found a striker's
  Composure worth 0.12 league points a season a level between 8 and 16, where the app's curve has Composure almost
  flat above 8.
- **A wrong bend misprices exactly the comparisons the app makes:** a 13 against a 17 in Strength, Work Rate or
  Composure is close to nothing in the app today.

### The run

- **Random design** (5 to 15 times as efficient as paired arms for many small effects, by the Lab's guide). For each
  replay and each of the ten attributes above, one level is drawn evenly from 6 to 20, and every outfield starter of
  the team gets that level, as Studies 12 and 50 set levels. Everything else is as saved.
- **Matches:** Study 40's 19 saved matches and the current tactic's saved matches.
- **Size:** 60,000 replays, three hours.
- **Pilot:** the written values in the engine's input (as Study 50's pilot checked), and Strength at 6 against 20 on
  a few hundred seeds to confirm the levels are read.
- **Fit:** expected points and xGD on piecewise-linear terms for each attribute, with knots at 8, 12 and 16 (the
  app's bands) and a constant for each match. For each attribute:
  - the slope in each band, with SE;
  - a test of a straight line against the app's shape, as Study 50 did;
  - goals minus xG for Composure, Concentration and Decisions, for effects that act through finishing.

### What the app needs back

A findings file, Study 50's layout:

- **For each attribute,** the measured slope in each band, with SE, beside the app's.
- **A suggested curve:** a straight line wherever a line is not rejected, scaled to the same total from 8 to 20, as
  Finishing's was. The total is set by the attribute values Study 49 already confirmed, so only the shape changes.
- **Bands under 8 are not measured** and stay as they are.

### Limits

- **A team's curve, not a position's:** every outfield starter moves together. A bend that exists only at one
  position is averaged in.
- **Ten attributes of the 19 the app bends;** the rest wait for a second run if these move.

---

## Study 55: goalkeepers on 27.2

### The question

**What is each goalkeeping attribute worth on 27.2, what does a goalkeeper out of position cost, and what do a
goalkeeper's condition and sharpness cost?**

### Why this is the gap

- **`goalkeeperWeights`** come from FM-Arena's campaign on 27.0.x and have not been measured since. The Lab's
  Study 21 (27.0.1) found no single attribute clear (Positioning t 2.7, Concentration t 2.0). Study 13b found Agility
  and Reflexes worth about 0.8 to 1.1 goals a season a level.
- **At the goalkeeper's slot the app still uses FM26's familiarity steps** (`familiaritySteps`, 1.00 down to 0.10),
  for a goalkeeper and for an outfield player in goal. Studies 35, 47 and 48 did not cover the goalkeeper.
- **No study has measured a goalkeeper's condition or sharpness cost,** and the app charges the outfield figures.
  His load in a match is 0.2 of an outfield player's (Study 36), so the cost may differ.
- **Goalkeepers were injured 3.75 times as often on 27.2** as on 27.1.1 (2.7 to 10.0 in 1,000 a match; Study 49).
  That makes the back-up goalkeeper matter more.

### Part 0: pilot (a few hundred replays)

- **Is the goalkeeper's position rating read?** The goalkeeper at rating 20 against 1 at his slot, 200 seeds.
- **An outfield player in goal:** a real outfield player's attributes and ratings in the goalkeeper's slot, against
  the saved goalkeeper. Study 37's check swap gave +0.25 goals conceded at 40 seeds (t 1.9).
- **Check the written values** in the engine's input.

### Part A: the random run (45,000 replays)

For each replay, for **both** goalkeepers (the opponent's goalkeeper doubles the data, scored on the goals the
opponent concedes):

- each goalkeeping and mental attribute the app weights is shifted by an even draw from −5 to +5, kept within 1 to 20
  (Study 13b's design for the goalkeeper);
- condition is drawn evenly from 60% to 100%, and sharpness from 35% to 100%.

Matches: Study 40's and the current tactic's.

**Fit:**

- Goals conceded minus xG faced, xG faced, and expected points, on every attribute's shift, with a constant for each
  match.
- The condition and sharpness costs in bands (Study 31's bands), in goals conceded and in attribute points.
- Injuries to goalkeepers by condition band.

### Part B: familiarity at the goalkeeper's slot (second night, about 25,000 replays)

Paired arms, if Part 0 shows the rating is read: the goalkeeper's rating at his slot set to 20, 15, 12, 10, 5 and 1,
and an outfield player in goal.

### What the app needs back

- **`goalkeeperWeights`:** each attribute's value relative to the team's attribute point, with SE, beside the app's.
- **A goalkeeper's familiarity steps,** to replace FM26's, or a statement that the outfield curve fits him too.
- **A goalkeeper's condition and sharpness costs,** or a statement that the outfield figures fit within their SE.
- **A goalkeeper's injury rate by condition** on 27.2.

### Limits

- **Attributes are shifted, not set to levels,** so the values are straight-line values around the squad's goalkeepers.
- **Two saves' goalkeepers.**

---

## Study 56: opponent strength, game plans, and mentality against weaker sides

### The question

**How many points is a gap in the app's best-eleven rating worth, which game plan does best at each gap and venue,
and does a held mentality matter against weaker sides?**

### Why this is the gap

- **`opponentStrengthLines`** (stronger from 5%, much stronger from 15%) split every fixture for the advice, and
  their source says no test relates a gap in ability to results.
- **`gamePlanRules`** carry over from FM26: one FRVR test of ten instant results a plan against one much stronger
  side. Every other row is reasoning. **`gamePlanAwaySteps`** is "a guess, not a measure".
- **Study 46** (mentality held) covered 74 fixtures, all against stronger opponents. Weaker opponents (46:146) and
  match plans (46:153) were not covered, and its findings file is provisional.

### Part 0: find the match plan (no replays, then 400)

- **Find where the match plan lives.** Instant-result matches carry the plan chosen before the match (`port/REPORT.md`,
  "Match plans undo team-instruction edits at kick-off"), but the plan's copy of the tactic is not in the records the
  host reads. Find the plan's id in the saved match, and whether the host can write it.
- **Check that a written plan is played:** "Settle for a draw" against "Go for a big win" on 200 seeds of one match
  must differ in the mentality the engine logs or in xG.
- **If the plan cannot be written,** Part B is not run; the findings file says so. Parts A and C stand alone.

### Part A: the strength gap (40,000 replays)

- **For each replay,** every opponent player's attributes are shifted by a whole number drawn from −6 to +6, kept
  within 1 to 20, and our squad is left as saved. Each replay also draws one mentality held through the match from the
  seven (Study 46's `FM27_MAC_HOLD_MENTALITY`), which is Part C.
- **Express each replay's gap as the app's own:** both best elevens scored with the app's rating through
  `tools/lab_scoring`, as the app's opponent-strength percentage.
- **Venue:** home and away from the saved matches.
- **Fit:**
  - expected points, and win, draw and loss shares, against the gap, by venue;
  - where 5% and 15% fall on that curve, and the lines that would split the fixtures into bands of equal points
    distance.

### Part B: game plans by gap and venue (if Part 0 succeeds; 40,000 replays)

- **For each replay,** one plan is drawn from the eight the app knows, with no plan as a ninth, crossed with Part A's
  drawn gap. Mentality is not held, so the plan sets it.
- **Fit:** expected points for each plan, in each of the app's five strength bands, home and away.
- **Report:** the best plan in each band and the plans that cost points at 2 SE or more; these are the app's use and
  avoid lists.

### Part C: mentality against weaker sides (inside Part A)

Study 46's report on Part A's replays, by gap band, with the weaker bands that Study 46 lacked.

### What the app needs back

- **`opponentStrengthLines`:** points against the gap, and the suggested lines with the points each band covers.
  Offer the values the data points to, not only 5 and 15.
- **`gamePlanRules`:** use and avoid lists by band, measured.
- **`gamePlanAwaySteps`:** whether a plan's best band moves with venue, and by how much.
- **The mentality file updated** to cover weaker sides; its provisional mark comes off if Part C agrees with Study 46.

### Limits

- **A shifted opponent is not a real weaker club:** every attribute moves together. Study 14 found a rank
  correlation of 0.84 between levelled and real strength.
- **The squad's own tactic only.**

---

## Study 57: team cohesion and morale, by level

### The question

**What is a level of team cohesion worth in a match, and does it matter who in the eleven is new?**

### Why this is the gap

- **The app pays a bonus for keeping a player in his slot:** 0.05 for three matches running, 0.02 for the last match
  (`stabilityAnchor*`, `stabilityRecentBonus`). These were rescaled from the FM26 Python, with no test.
- **The Lab measured cohesion only at its ends:** lowest against highest, +0.21 points a game (Study 5, 27.0.1).
  Morale set at kick-off was within ±0.04 (Study 15).

### Part 0

- **Is team cohesion one figure for the team, or held for each player?** Study 37 found that team and club cohesion
  "stay with the slot", and that a saved value of 255 cannot be written.
- **If it is held for each player,** Part A draws each starter's own cohesion. If it is one figure, Part A draws the
  team's.

### Part A (30,000 replays)

- **For each replay:** team cohesion drawn evenly across its valid range (for each starter, if Part 0 allows);
  club cohesion drawn the same way; morale drawn from its range. Matches: Study 40's and the current tactic's.
- **Fit:** expected points and xGD against each, in bands and as a line.
- **If cohesion is held for each player:** whether one low starter costs his own share or more.

### What the app needs back

- **The value of a cohesion level in expected points,** and from it the size the stability bonus should have, given
  how far one change in the eleven moves cohesion.
- **That last link is the game's,** between matches, and is not in the Lab's reach. The save's snapshots may hold it.
  Say so in the file.
- **If cohesion is worth nothing measurable** across its range: the stability bonus has no match basis, and keeping
  it is the owner's call.

---

## Study 58: role choice on 27.2

### The question

**Do the six role effects that held on 27.1.1 still hold on 27.2, on both of the owner's tactics?**

### Why this is the gap

Study 45 Part C (27.1.1) found 6 of Study 42's 18 role effects held over two runs, and called new effects
provisional (role-choice-duties:45). Proposal P24 (role choice) is not built while that stands. Study 49 reran
Study 42's role share on 27.2, but not role choice.

### The run (40,000 replays)

Study 45 Part C's design (roles and duties drawn at random in each slot) on 27.2. It uses the saved matches of the
current tactic and of the earlier one, with the seeds weighted towards the slots of the six effects and the strongest
provisional ones.

### What the app needs back

The role-choice file updated: each of the six effects with its 27.2 value and SE, beside 27.1.1's, and which
provisional effects now clear 3 SE on both runs. P24's decision waits on this.

---

## Analyses on results already held (no replays)

They need little processor time and can run while the replays do.

- **A1. The phase weights of the whole rating** (`defensivePhaseWeightIP` 0.5, `otherPhaseWeightIP` 0.7, FM26).
  - Score the configurations of Studies 38, 40, 47 and 49's value rerun with the app's rating at a grid of phase
    weights, 0.3 to 0.8 in steps of 0.1, through `tools/lab_scoring`. This needs a switch for the two weights.
  - Find the pair whose rating best predicts each replay's expected points, as Study 51's slope was computed.
  - Report the best pair with its range, and the loss of fit at 0.5 and 0.7.
- **A2. Injury risk by position on 27.2.**
  - From Study 49's injury replays: injured starters in 1,000 a match by position group, at 95-100% condition, with
    SE, and the ratio to the team's rate.
  - The app has no figure by position. A striker's ×1.66 rise and a goalkeeper's 10 in 1,000 may matter to Rest.
- **A3. The value of an attribute point on 27.2.**
  - Studies 47 to 51 each measured it on 27.2. Pool them, to settle whether 27.2's point is 1.08 times 27.1.1's
    (Study 49: t 2.8).
  - The app converts Lab costs at 0.0338 where a study did not measure its own.

## What the app does with the results

As with Studies 49 to 51: each findings file is read against `EngineParameters.fm27` and the rating profile. Any
change goes to the owner as one multiple-choice question a recommendation, with the measured values across the range
shown, and no value changes without his choice.

## After the first night (17 December 2026)

What the night held: Study 52 and Analyses A1, A2 and A3 are final, with findings files. Studies 53 and 55 Part A ran
to the end, with no page yet. Study 54's test run failed its own pass mark and the study was not started. What the
app took is in `2026-12-17-fm27-lab-night-of-16-december-design.md`. The owner chose:

- **Study 54 runs tonight, as built.** Its test run did read the levels: Strength 20 against 6 gave t 2.6 in
  expected points but +0.61 goals a game (t 5.2), because Strength works through goals, not xG (as Study 12 found).
  The pass mark chose the wrong outcome. Its page records the failed test with that table.
- **Study 53 Part B (new, about 15,000 replays).** Study 53 found that one slot size of 1.0 gains +0.007 expected
  points a game (t 1.6; +0.013, t 1.9, with men missing). Study 51 found no premium at striker. Part B plays the
  app's full pick against three arms:
  - the striker's size at 1.3, with 0.85 elsewhere;
  - the striker's size at 1.0, with 0.85 elsewhere;
  - one size of 1.0 everywhere, again.

  It runs on Study 53's men-missing states and the current tactic's saved matches, and reports expected points and
  real points. The owner keeps 1.6 until it reports.
- **The order:**
  - tonight: Study 54, then Study 55 Part B (familiarity in goal; the test run found the position rating worth
    0.76 goals a game), then Study 53 Part B;
  - the next night: Studies 58 and 57;
  - the night after: Study 56.

**For Study 55's page:** a goalkeeper's attributes act through goals conceded, not xG. Report its values in goals,
and convert them to points the way Study 50 converted Finishing. Its expected points do not move.
