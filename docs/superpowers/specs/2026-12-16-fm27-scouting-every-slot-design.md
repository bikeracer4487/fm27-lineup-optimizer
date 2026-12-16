# Scouting judges every slot a candidate could be trained for: design

16 December 2026.

## Why

The owner found that many of the players at the top of Scouting's Reach tab "can play no slot" of his tactic,
whatever their potential. Scouting judges a pasted player only at a slot where his familiarity is at least
`outOfPositionBelow` (10) at both of the slot's positions, in possession and out of possession
(`Scouting.playableSlots`, through `Depth.isOwnSlot`). The owner's primary tactic changes shape between the phases: its
wide midfielders defend as full-backs, its central midfielders as defensive midfielders and its strikers as attacking
midfielders. A natural winger with 1 at full-back is never rated anywhere, though the engine can rate anyone at any
slot (the measured familiarity cost, FM27 Studies 47 and 48), and the retraining screen already works out his rating
as a natural at a slot for the owner's own players (`RetrainingOptions`, `ratingIfNatural`).

The owner's words: Scouting is "only looking at positions players are solid in and not evaluating their actual rating
for a given position/role in my tactic or what they COULD be after training in the affected positions."

(The same report named an 18-year-old, CA 128 and PA 182, missing from Reach. He was on the hidden list, so every
Scouting list left him out; "Show again" under the hidden players' line brings him back. No change was asked for that.)

## What the owner decided

Approach A of three (16 December 2026):

- The lists of today (First XI, Second XI, and Others' level today) take a candidate's rating **today** at every slot
  the game would let him train for, the familiarity cost included.
- The lists of later (Future Starter, and the Reach order of the list of everyone, with what makes an eleven) take his
  rating **once retrained to natural** at the slot, grown to his reach, with the weeks of retraining it would take.

## Approaches

- **A (chosen):** today's lists by today's rating with the cost; Future Starter and Reach by the retrained rating with
  the weeks. Today's lists stay honest; the lists about the future show what he could become.
- **B:** every list by the retrained rating with the weeks. More players on First XI, some unable to start for months.
- **C:** every list by today's rating with the cost alone. The least change, but a winger who must learn full-back
  stays low everywhere, which is the fault reported.

## The rule

### The slots he is judged at

Every slot of the tactic the game would let him train for: goal for a goalkeeper only, and only goal for him
(`RatingEngine.isGoalkeeper`, the rule `RetrainingOptions.mayTrain` uses). A missing familiarity is still an error
naming the player and the position.

Only pasted candidates change. `Scouting.playableSlots` keeps its filter (`Depth.isOwnSlot`) for its two other callers,
`Contracts` (players out on loan) and `Scouting.prospects` (young players out on loan, for the needs), which judge the
owner's own players; candidates get a function of their own (this design's call, from the builder check).

Each `CandidateSlot` gains:

- `isPlayable`: his familiarity is at least `outOfPositionBelow` (10) at both positions (what `playableSlots` required
  until now).
- `needsRetraining`: his familiarity is under `depthSolidFamiliarity` (12) at either position.
- `ratingIfNatural`: his rating with both of the slot's positions at 20, everything else as it is. Worked out as
  `RetrainingOptions` does (one function for both, so they never differ).
- `retraining`, only where `needsRetraining`: the positions under solid he would learn, in-possession first, then
  out-of-possession (the game's order, as `RetrainingCell.learns`), each with its weeks to solid
  (`Training.weeksToSolid`), and their sum. A position with no estimate (an inversion, or a measured pace of nothing)
  leaves the sum unknown, and the sentence says so.

### Today

His level at each slot (`Scouting.level`) is read from `rating` as now; the cost of being unfamiliar is already in it.
At a slot where he is not playable he is never cover: `wouldCountAsCover` falls to `belowCover` there (this design's
call). `Scouting.level` itself is unchanged, so its other caller, Contracts, and today's slots at familiarity 10 and 11
read as before. The First XI, Second XI and Others listings (`Scouting.listings`) are unchanged in form; they now see
every slot.

The league-points figure (`ResultsWorth`) takes both players as at home at the slot, so it says nothing true of a slot
he has not learnt: a slot's `results` is set only where he is playable, and `bestLeaguePoints` therefore reads the same
slots as before (this design's call). The league-points order is unchanged in its result.

### Later

At a slot that `needsRetraining`, his reach (`Development.slotOutlook`) is grown from `ratingIfNatural` in place of
`rating`; at any other slot it is grown from `rating`, as now, so a slot he is already solid at reads as before (this
design's call: weeks are only known up to solid, and the reach of players already listed should not move with no
retraining line to say why). Future Starter, the reach margin, the weak line's reach, `makesAnEleven` and the Reach
order all read that. At a slot that needs retraining, every line about later there says so, with the weeks.

### What the row shows

The slot a candidate is listed under is chosen as now. Today's lines at a slot where he is not playable say he would
be out of position there and at which position, with his familiarity; the later line at a slot needing retraining
names the positions to learn and the weeks. The open row's other slots (`ScoutingOtherSlot`) are no longer every slot
he is judged at, which for an outfield player would be every outfield slot: they are the slots where he is playable,
and any other slot where he would start or make the second eleven today, or whose reach could pass the first choice
or make the second eleven (this design's call).

Every sentence is the engine's, in `AdvisorText` (`+Scouting`), with tests; Core shows them as written.

## What stays

- The rating, the familiarity cost and every parameter. No new tunable number.
- The owner's own players: Depth, the elevens, Development's outlooks for the squad, the retraining screen, Contracts'
  judgement of players out on loan and Scouting's prospects among them.
- Hidden and held players, the league-points order, the wage lines.

## Non-goals

- Advising a retraining for a candidate, or ranking candidates by how short their retraining is.
- The loan recall (the owner's second request of 16 December 2026), which is designed apart.

## Left to the builder

- The exact sentences, in the style of `AdvisorText+Scouting` and `AdvisorText+Retraining`.
- Moving the per-slot rivals (`Development.rivals`) out of the per-candidate loop, since every candidate is now rated at
  every slot; the "can play no slot" group, which only an empty tactic can now fill.
- Whether `Scouting.candidates` takes the owner's measured retraining paces (`RetrainingPaces`) as the retraining
  screen does, passed from Core; with none it uses the carried-over estimate. This design's call: pass them.
- Notes: `docs/notes/engine.md` (Scouting), `docs/notes/app.md` (Scouting), `docs/notes/history.md`,
  `docs/notes/plans.md`; the pictures of the Scouting screen, and the scroll check.
