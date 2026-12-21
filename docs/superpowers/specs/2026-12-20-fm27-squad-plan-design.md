# The squad plan: what to retrain for the team of one or two seasons on

20 December 2026. Approved by the owner the same day, in conversation.

## Why

The Retraining tab judges a player as a natural at a position with today's attributes, and counts what today's two elevens would gain. It does not take a player's potential into account. The owner has young players with high potential on the edge of starting, and players who rate well but lack one of a slot's two positions, since his tactic rarely finds a player familiar with both the In Possession and the Out of Possession position of a slot. Since 19 December he can choose a player and a slot himself, but he has to spot the player. He asked for "something that recommends positional training based on what my team would look like in another season or two of training".

## What the owner decided

- **A squad plan, not a ranked list.** The tool picks the first and second elevens of the future squad and lists what each player in them must learn. He chose this over today's top five judged on the future, because a list judges one retraining at a time.
- **Players out on loan are counted.** They compete for the future elevens, and what one of them should learn is listed for when he is back.
- **The screen and its buttons** as described under "The screen" below, which he read as a sketch and approved.
- **The how is left to the tool.** He approved the squad and the forecast below as proposed; each is this design's call and his to change.

## Goals

- Say which players should start learning which position now, so that the elevens of one or two seasons on are as strong as the forecast allows.
- Show the forecast elevens, so each recommendation can be checked against who is expected to play where.
- One press starts a recommended retraining as the retraining tied to a slot that 19 December's change built.

## Not included

- A forecast of single attributes. A rating is taken to a future ability whole, as the young players' reach does.
- Future signings. The plan is about the players the club owns.
- Any change to the Retraining tab's Recommended cards, to the planner's rules for minutes, or to Player Removal, Scouting or Contracts.
- More than one tactic. The plan is for the primary tactic, as the Retraining tab is.
- Starting a retraining without the owner pressing a button.

## What would make it a failure

- A plan that moves players to new positions for gains too small to notice.
- A plan that changes between two visits with no change in the data.
- A word about advice on the screen that the engine did not write.

## The future squad

Every player of the squad book who is not going. A player is going when `Scouting.going` gives him one of these reasons: on loan here from another club, marked to sell, advised to leave by Player Removal, or in his last year and not being renewed. A mark to loan out is **not** a reason here, unlike in Scouting: he will be back. `Scouting.going` gives a player one reason and puts a mark first, so the plan hands it only the marks to sell: a player marked to loan out whom Player Removal advises to leave, or who is not being renewed, is still going (this design's call, after the builder's check). A player out on loan is in the future squad. An injured player is in it, as in the advisors' elevens.

## The forecast

For a horizon of `h` seasons, 1 or 2:

- **His ability then.** Take `Reach.estimate` with the growth context the advice already uses (training facilities, stalls). If it has a coming season (`bySeason.count > 1`), his ability then is `bySeason[min(h, bySeason.count - 1)]`. Otherwise it is his ability less the decline rule's fall for each of the `h` seasons begun at his age, his age plus one and so on (`Renewal.fall(at:rules:)`; `declineRules.seasons` is not used, the horizon is), never below 0. A player the growth table has no step for and the decline rule has no fall for keeps his ability.
- **His rating then at a slot.** His rating at full fitness times (offset + ability then) ÷ (offset + ability now), with `ratingAbilityOffset`: the rule `Development.scaled` already holds, which the plan shares and does not copy. The goalkeeper is scaled the same way.
- **His age then** is his age plus `h`.

## The plan

For each player of the future squad and each slot of the tactic there are up to two ratings then:

- **As he is.** His familiarity today, with a retraining under way counted as finished: natural at both positions of its chosen slot when it has one and the tactic still has that slot, otherwise natural at its position.
- **As a natural** at both of the slot's positions (`ratingIfNatural`). There is none where the game would not let him train (goal for goalkeepers only, and only goal for them, as `RetrainingWorth.mayTrain`), where he is already natural at both, or where the owner has turned the player and the slot down.

The elevens are solved as `RatedSquad.tiers()` solves them: the first eleven is the best assignment of players to slots, the second the best from the players the first did not use, players in key order so the answer does not depend on the order handed in. The value of a player at a slot is the higher of his rating as he is and his rating as a natural less the **learning price**. A player placed by the second of those learns the slot.

**The learning price** is one rule in `EngineParameters`, `squadPlanLearningPrice`, labelled derived: this design's call, with no test behind it. It has two parts, in rating points: 0.5 to start a retraining at all, and 0.1 for each point of position rating he is short of natural (20) over the slot's positions, a retraining under way counted as finished. So a player at 15 at the one position he lacks pays 1.0, one at 10 pays 1.5, one at 1 pays 2.4, and one at 1 at both of a slot's positions pays 4.3. A rating is about 61 + 0.69 × ability on the captured squad, so a point is about a point and a half of ability at one slot. The part to start stops the plan moving players to gain a fraction of a point, and keeps out a card for a player at 18 or 19, whom the game already shows as natural. The part for each point makes a far position dearer than a near one, since it takes longer and may not be finished by then. **Changed on 20 December 2026, at the owner's word after the first build:** the price was one point whatever the distance, so between two near-equal choices the plan picked a retraining from 1 as readily as one from 15. The sizes were tried on a copy of his squad: with no part to start, players at 18 and 19 got cards; at 0.05 a point the plan still asked him to replace a retraining under way and to move a centre-back of 25 to right midfield from 1; at 0.1 it kept every retraining under way and asked for three new ones in two seasons. One thing 0.1 costs: a player natural at one of a slot's positions and at 1 at the other gains little by the measured cost of a position rating (a low rating beside a natural one is read as 10), so the plan seldom asks him to learn the other from 1; a retraining of it already under way is still counted.

**A step** is reported for each player in a future eleven who was placed on familiarity he does not have today, whether the solve had him learn the slot or a retraining under way was counted as finished. With the slot's positions he is under 20 at today, In Possession first:

- none: no step;
- the first of them is what he learns next; but when he is already learning the other of the two, that one comes first, so that the plan does not have him replace a retraining of a position the place needs (**added in the build, 20 December 2026,** from the owner's squad: a player at 2 in a retraining of the Out of Possession position was told to start the In Possession one and replace it). When he has a retraining of that position under way that is tied to the step's slot, or to a slot the same to play, the step is **under way**. Otherwise it is **to start now**, or **for when he is back** when he is out on loan. A step to start says which other retraining of his it would replace, if he has one; when he is already learning the position, from a suggestion, a figure of the table or for another slot, it says so, and that starting ties that retraining to this slot with its date and readings kept. Tying it is what stops Being retrained telling the owner to consider stopping a retraining the plan relies on (this design's call, after the builder's check).

A player placed as he is, lacking a position because learning it gains less than the price, has no step.

**A step's gain** is what the plan would lose if he never learnt the place: the future elevens' total rating (first and second, the price not deducted) with the plan as it stands, less the same total with the plan solved again with him rated, at that slot and every slot the same to play, on the familiarity he has today and nothing else: no rating as a natural there, and no retraining under way counted as finished there. In that second solve nobody learns anything the plan does not already have him learn. So a step under way, and the second position of a slot, keep their gain after Start is pressed. It is reported for each eleven, as a suggestion's gain is today. (This design's call, after the builder's check. **Changed in the build, 20 December 2026:** the second solve first let anybody learn anything, as "Not him" does, and the plan's most valuable steps showed a gain of nothing, because another player learnt the place instead; so the gain is no longer what "Not him" would cost, but what the elevens lose if he does not learn the place and nothing else is started.)

**What a step carries:** the player, his age now and then, the eleven and the slot, the position to learn next and his familiarity there, whether the slot's other position follows, his rating at the slot today as a natural and then, who holds that place in the same eleven today and what he would rate there then (or the reason he is going), the gain to each eleven, the weeks, and the cautions.

**Weeks** are `Training.weeksToSolid` for the next position, from the owner's own pace where his age band has one, as on the Retraining tab. They run to solid (12), not to natural: a player already solid at the position has no weeks, and his card gives none.

**Cautions,** each the engine's sentence:

- it may not fit in the time: the weeks to solid for the positions he lacks and is under solid at, added up, are more than 52 × `h`, or the owner's own pace for his age band gives no weeks for one of them. A position he is already solid at counts as no weeks and brings no caution;
- he may never be natural there (`AdvisorText.mayNeverBeNatural`), when he is under `outOfPositionBelow` at a position to learn;
- low Versatility (`AdvisorText.lowVersatilityCaution`);
- learn where he plays today first (`AdvisorText.learnElevenSlotFirst`), by the rule the suggestions use, and not when the step itself has him learn that position (after the final review: it contradicted a card that puts a position he is already learning first).

**Notes said once over the plan,** each the engine's sentence: it is this tool's forecast and not a fact; a rating is taken to a future ability whole, so it does not know which attributes will grow; the sizes of decline from 30 have no test behind them; signings are not counted; the timings are older games' (`AdvisorText.retrainingTimingsCaution`); and the reach estimate's note when no training facilities level has been typed.

**Left out.** The plan names the players of today's two elevens who are in neither future eleven, each with why: going, with the reason, or no longer among the best 22.

**Turned down.** "Not him" is on a step to start now and a step for when he is back; a step under way has no button, and a retraining is stopped where it is today, under Being retrained on the Retraining tab, never from this screen. "Not him" keeps the player and the slot. The plan then gives him no rating as a natural at that slot or at any slot of the tactic that is the same to play (the same positions and roles in both phases, as the Retraining table's columns merge them), and is worked out again. At those slots a retraining of his under way is not counted as finished either: he is rated there as he is today (**added after the final review, 20 December 2026:** "Not him" did nothing on a card that rested on a retraining already under way). The plan's turned-down list is its own: a position turned down on the Retraining tab does not count here, since that answered a different question. A kept slot the tactic no longer has is ignored and stays in the file.

## The screen

A tab of its own under Training: Retraining, **Squad plan**, Record, Individual. Behind the same gate as the Retraining tab, for the primary tactic.

```
Squad plan                      [ In one season | In two seasons ]

(the notes, once)

START NOW
┌───────────────────────────────────────────────────────────────┐
│ Fabrizio Beltrame, 19        first eleven at left wing-back    │
│ Learn defender left: he is 8 there. About 30 weeks.            │
│ As a natural he rates 142 today and 171 in two seasons;        │
│ Sam Reed, who holds the place now, rates 158 then.             │
│ (gains, cautions)                      [ Start ]  [ Not him ]  │
└───────────────────────────────────────────────────────────────┘

UNDER WAY          the same cards, with no button
WHEN HE IS BACK    the same cards, with Not him only

THE ELEVENS IN TWO SEASONS
  Place   First eleven              Second eleven
  D L     Beltrame, 21   171  ↑     Reed, 30       158
  D C     Horner, 22     166        Pesquer, 20    149  ↑
  (↑ a player who has to learn the place; a mark for one out on loan today)

(left out)

TURNED DOWN        each with Allow again
```

- **The switch** chooses one season on or two. It opens on two and is kept while the app is open.
- **Start now** has the largest gain first, then first eleven before second, then name.
- **Start** begins the retraining `trainAtChosenSlot` begins today, for that player and slot, through one shared action: the slot is kept on it, another retraining of his ends, and a retraining of the same position keeps its date and readings. Individual training then judges him at the slot, the planner favours him for minutes, and Being retrained does not tell him to stop for adding nothing today. The half-second rule between training actions applies.
- **Two positions:** the card asks for the In Possession position first. When he is natural there, the plan's next card for him is the Out of Possession one, and Start moves his retraining to it.
- **Not him** and **Allow again** save to the training file, in a new field that files from before open without.
- Every sentence is the engine's (`AdvisorText`). Core holds the headings and the switch's labels. The lists are plain stacks; the elevens table has eleven rows.

## Where it goes

- **Engine:** `Advisors/SquadPlan.swift` (the future squad, the forecast, the solve, the steps) and `Reporting/AdvisorText+SquadPlan.swift`. The parameter in `EngineParameters` with its evidence label and source. The command line's `advise` prints the plan for two seasons.
- **App:** a `TrainingView` case and its tab, `SquadPlanPresentation.swift` and `AppModel+SquadPlan.swift` in Core, the screen in the views. The plan is worked out when first read after a change and kept in the advice's cache, one horizon at a time.
- **Notes:** `docs/notes/engine.md`, `app.md`, `history.md` and `plans.md`, and the tests' counts in `CLAUDE.md`.

## Approaches

1. **One solve with a price on learning (chosen).** Every player has a rating as he is and a rating as a natural at every slot; the elevens are picked once from both, with the price on the second. It sees retrainings that only pay off together and gives one answer for one set of data. The owner left the how to the tool; this is its pick.
2. **Add one retraining at a time.** Start from the future elevens with nobody learning, add the single retraining that lifts them most, repeat. It reuses `RetrainingWorth` as it is, but cannot see a pair that only works together, which is why the owner chose a plan over a list.
3. **Everyone natural everywhere, then prune.** Solve with no price and drop the retrainings that add little. The answer depends on the order they are dropped in.

## Tests

Each rule has a test where it changes the outcome and one where it does not: growth puts a prospect in an eleven; decline takes a player of 30 or over out; the price blocks a small gain and allows a larger one; two retrainings that only pay off together are both planned; each going reason leaves a player out, and marked to loan out does not; a player out on loan is placed and his step is for when he is back; a retraining under way is counted as finished, with and without a chosen slot; one not tied to the step's slot gives a step to start, and one tied to it a step under way; a step's gain is the same before and after it is started; a mark to loan out with another reason to go; a player already solid has no weeks and no caution; a turned-down slot, and one the same to play, is not planned; goalkeepers only in goal; one season and two give different plans; In Possession before Out of Possession; the order of the players handed in does not change the plan. In the app: the tab, the parts, Start, Not him, Allow again, the saved field and a file from before.

## Left to the builder

- The names of types and functions beyond those given, and how the report is laid out in code.
- Whether the two horizons are worked out together or one when asked for.
- The wording of each new sentence, in the manner of `AdvisorText`.
- The sample data's plan, so the pictures show each part, and which pictures are drawn.

## Limits known at the design

- The forecast scales a whole rating by ability; a player's best slot then is his best slot as a natural today.
- The decline sizes are the tool's estimate.
- A planned player counts as natural at both positions by the horizon, whatever the weeks say; the caution is the only check.
- Positions a player picks up by playing there are not forecast.
- Only a player in his last year can be going for his contract; one whose contract ends inside the horizon and is not yet in its last year is counted as staying.
- The second eleven is solved after the first, as everywhere in the tool.

## To report when built

How many steps the plan asks for on the owner's squad at a learning price of 0.5, 1.0 and 2.0, at each horizon, so he can judge the number.
