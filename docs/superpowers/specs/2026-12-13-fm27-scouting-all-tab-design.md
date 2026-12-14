# Scouting: every pasted player in one list, by league points or by reach

13 December 2026. A short design for a small change.

## What the owner asked

"I'd like two new sorting abilities for the scouting screen: 1. Sort by league points per season they would
add/subtract. 2. Sort by the potential ability that the app believes the player could reach. For players without
projected growth, just use their current ability. The ideal view for these would be all players in one list, with the
ability to hide players that would start in neither XI nor grow into either XI."

## Why

The four list tabs answer "who for this position". These two orders answer "who is the best buy of everything I
pasted", whatever his position, so they need one list.

## What exists

- At each slot a pasted player can play, the engine works out the league points a season he would add over the first
  choice there (`CandidateSlot.results`). It is a sentence in his row and sorts nothing. A slot with no first choice,
  or a position the FM27 test had no player at, has no figure.
- A player of `developingUpToAge` or under has a reach (`ReachEstimate.reach`, the row's "could reach about 93").
- The lists already say whether he would start, holds a second-eleven place within the cover share, or could pass a
  first choice; a slot's `later.level` says whether his reach could make the second eleven.

## Approaches

1. **A sixth tab, All, with the two orders and the switch; the four tabs unchanged.** Chosen by the owner.
2. The same, and an "Order by" control inside the four tabs' position groups. Offered and not taken.
3. One list in place of the four tabs, with filters. Rejected: he asked for the tabs a few hours earlier.

## The design

- **The tab:** All, after Needs, with its count while players are held. One flat list.
- **Order by** League points (the default) or Reach, best first.
  - League points: his greatest measured figure over the slots he can play; his row shows him at that slot, so the
    sentence in it matches the order. A player with no measured figure comes after those with one, by his rating at
    the slot he is shown at, then his key.
  - Reach: his reach, or his current ability when he has none; then current ability, then his key. His row shows him
    at the slot he is listed under on the first tab he is on.
- **The figure:** each row carries, beside the name, the number it is ordered by, in the engine's words: "+8.1 league
  points a season", "0.6 league points a season less", "league points not measured"; "could reach about 93",
  "ability 72".
- **The switch:** "Hide players who would make neither eleven". Off at first. On, it leaves a player only if he would
  start at a slot, holds a second-eleven place within the cover share, or his reach could pass a first choice or make
  the second eleven at a slot. A line says how many are hidden; with everyone hidden the engine's sentence says so.
- The paste row, the rows' lines, Hide, the hidden list and the evidence notes are as on the other list tabs. Collapse
  all and Expand all are not on this tab: it has no groups.
- The order and the switch are kept while the app is open and are not saved.

## Calls this design makes, the owner's to change

- The orders are on All only.
- A player whose reach could make the second eleven later stays under the switch, though the tabs put him on Others:
  the owner's words were "nor grow into either XI".
- League points is the default order.
- A row's slot follows the order chosen.
- A closed row is brief (his name, the figure, his details, his first line today and his cautions) and opens to the
  rest, as on Others: decided on seeing the picture, where 109 players at ten lines each could not be read down.

## Constraints

The engine decides the order, who the switch hides and every word; Core holds labels; the view lays out; no lazy
stack; the scroll check passes; every rule has a test where it changes an outcome and one where it does not.
