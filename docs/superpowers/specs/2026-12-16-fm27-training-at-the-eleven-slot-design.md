# Individual training at the slot a player plays in the elevens: design

16 December 2026. Approved by the owner the same day.

## Why

The owner: Christian Wright's place in the First XI is the defensive midfield slot of the primary tactic (DM in
possession, centre-back out of it). He is 20 at centre-back and 1 at DM, and the Individual tab had him training a Right
Midfielder role, offering DM only as a retraining. "An optimized training suggestion would have him training at
Defensive Midfielder, since I believe raising that familiarity would have a greater effect than any boost to
attributes." And of the Retraining tab: "I generally wouldn't want to start retraining a player if they still have a low
rating at a position that they're frequently played in already."

The cause: `IndividualTraining.slot(for:...)` takes his place in the first or second eleven only when it is one of his
own slots (`Depth.isOwnSlot`, familiarity 10 or more in both phases); Wright's is not, so he was judged at his best-rated
own slot, right midfield (M (R) 16), whose In Possession roles train right midfield. In FM27 the In Possession role set
for a player also sets the position he trains (`docs/notes/engine.md`, Individual training).

## Approaches

- **Chosen:** judge him at the slot he plays in the elevens, learnt or not, so the role advised trains it; say so on the
  row; caution on Retraining suggestions while a position of his eleven's slot is under solid.
- **Weigh familiarity against attributes by a formula:** no measured pace of familiarity from role training exists; it
  would add an invented number. Rejected.
- **Accept a retraining for him automatically:** overrides a choice that is the owner's. Rejected.

## The rule

### Individual training

The slot a player is judged at, in order: the accepted retraining's slot (unchanged); his place in the first eleven,
then the second, **whatever his familiarity there**; else his best-rated own slot; else the best slot he is an option at
(both unchanged).

Where his eleven's slot has a position under `depthSolidFamiliarity`, the advice carries what he would learn there
(`IndividualTrainingAdvice.learns`: the In Possession position while it is under solid, else the Out of Possession one,
the order the retraining screen uses) and his rating now and as a natural at the slot (`RatingEngine.ratingIfNatural`).
When only the Out of Possession position is under solid, the In Possession roles are listed under that position
(`ipRolePosition`), as for a retraining accepted at an out-of-possession position, since the game sets the trained
position through that menu; the tactic's own role is then not among them.

The row gives one line from the engine: "He plays left defensive midfield in your first eleven but is 1 at defensive
midfield: this role trains it. As a natural there he would rate 74 (68 now)." ("second eleven" for a second-eleven
place).

### Retraining

A suggestion (`RetrainingSuggestion`) for a player whose first- or second-eleven slot has a position under solid, other
than the position suggested, carries a caution in the engine's words: "He is 1 at defensive midfield, where he plays in
your first eleven: learn that first." A suggestion for that very position carries none. The list's order is unchanged.

## What stays

The focus (attributes alone), every parameter, the planner, the Retraining table, a player with an accepted retraining.

## Left to the builder

Exact wording in the style of `AdvisorText+Training` and `AdvisorText+Retraining`; the notes (`engine.md` Individual
training and Retraining by choice, `app.md` pictures, `history.md`, `plans.md`).
