# Training by potential, and the position and role to ask for on loan: design

26 December 2026. Approved by the owner the same day.

## Why

The owner: young players go out on loan before they are good enough for the First Squad, so he does not control what they
learn. He wants every player in the U21s and U18s trained toward the position and role he has the highest potential in,
whatever his familiarity today, so that it is learnt while he is young and used on loan; and each loan suggestion to name
the position and role to agree. Evidence: `docs/Research/fm27-agreed-loan-position-and-role.md`.

## Approaches

- **Chosen by the owner: his rating against the squad's average there.** For each slot, his rating as a natural less the
  average of the club's players as naturals. The best difference wins; for a player below average everywhere, that is the
  slot where he is least below. One rule covers both.
- **His highest rating.** Central midfield rates high for everyone: 37 of the 52 outfield U21s and U18s went there.
- **His rating against the first eleven's.** 44 of 52 went to striker, where today's first eleven is weakest.

## The target

- For every player of the club, at every slot of the primary tactic he may train for (goalkeepers in goal only). Both of
  the slot's positions count as natural; attributes are today's. The forecast of growth scales all his ratings alike, so
  it is not used.
- The average is over the club's own players: on loan and injured counted, players on loan here left out, outfield
  players and goalkeepers apart.
- Slots that tie (left and right midfield) go to the side he knows better, then the tactic's order.
- **It is kept.** A target is saved and moves to another position only when that one is more than 1 point better
  (derived: over 55 months of the owner's imports this cut switches from 77 to 10 and gave up 0.04 points on average). It
  is kept while he is on loan.

## Individual training

- A U21 or U18 player is judged at his target, ahead of a place in the first or second eleven. A retraining the owner
  accepted or chose still comes first. First-team players are judged as today.
- The In Possession role is set under the slot's In Possession position until he is 16 there (where training at the club
  has stopped in this save), then under the Out of Possession position until 10, then the slot's own again. Focus and
  roles are chosen as today, at the target.
- His row says where he is judged and why: "Trained for central midfield, where he has most potential: 3 points above
  your squad's average there. He is 1 there now." Below average everywhere: "the least below your squad's average (12
  points)."

## Loans

- Each suggestion to loan a player out names what to agree: "Ask for: central midfield, as Midfield Playmaker." On the
  Loans tab, and beside the player on Loan candidates.
- The position is his target once he is 10 or more there. Until then it is the best, by the same measure, of the
  positions he is 10 or more at, and a second line says so: "His target is central midfield, where he is only 1: train
  it before he goes, since loans hardly ever teach a position."
- The role is the In Possession role his training would be set to at that position. Where the tactic has no slot at any
  position he knows, the line names the position he knows best and no role.
- First-team players advised a loan get the line too.

## Not in this change

Match minutes, the Retraining and Squad plan tabs, which clubs Loan candidates ranks first, and the Loan Offers plugin,
which goes on leaving the position and role blank.

## Calls this design makes

The 1 point, the 16 and the two 10s; targets ahead of a place in the elevens; the club's whole squad as the average.

## Tests

Each rule where it changes the outcome and where it does not: above and below average, ties, the kept target, a loan, a
chosen retraining, a first-team player, a goalkeeper, 16 and 10 at the edges, a tactic without the kept slot, and training
files saved before this change. Then the optimized app tests, the pictures and the scroll check.
