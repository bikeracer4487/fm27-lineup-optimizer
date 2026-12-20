# A retraining the owner chooses: a player and a slot

19 December 2026. Approved by the owner the same day, in conversation.

## Why

The Retraining tab judges a player as a natural at a position with today's attributes. A young player with a lot of room below his potential may show no gain there today and still be worth training for it. The owner wants to choose the player, from a list in alphabetical order, and a position in his tactic, and have the player's training worked out for it.

## Today

Pressing a figure under "Every player" accepts any retraining, and the Individual tab then judges the player at that position. Three things fail a prospect: Being retrained says "Consider stopping: he would lift neither eleven"; a position he is natural at cannot be chosen; and the choice is of a position, so of two slots sharing it the app takes the one he rates best at today.

## Design

- **A part, "Choose for yourself",** on the Retraining tab above the suggestions: a menu of players, a menu of slots and a button, "Train him there".
- **Players:** everyone the club can train, by name A to Z, each with his age, whatever his age. A player out on loan is left out.
- **Slots:** each slot of the primary tactic the game lets him train for (goal for goalkeepers, the rest for everyone else), those he is natural at among them.
- **The record:** a retraining like any other, with the slot kept on it (`Retraining.chosenSlot`; nil for one accepted from a suggestion or a figure, and in files from before). Its position is the one the slot still asks of him: In Possession while under 20, then Out of Possession, else In Possession.
- **Individual training** is worked out at that slot while the tactic has it and still uses the position there; otherwise at the position, as for any retraining. It goes on once he is solid or natural, until the owner stops it.
- **Being retrained** says it is the owner's choice. The verdicts that he adds nothing today and that another learner is ahead are not given; a stall still is. What he adds today, where he stands and the weeks are shown as before.
- **One at a time:** choosing a player again replaces his retraining, whose readings are kept as past. The same position with another slot keeps the date and the readings and changes the slot.
- **Match minutes:** favoured as any accepted retraining is (x1.15 in low and sharpness fixtures, x1.08 in medium from 10), until natural. The owner chose this over training alone.

Not included: a forecast of his rating at his potential. Nothing here says the choice is a good one.

## Approaches

1. **Extend the retraining records (chosen).** One list, so minutes, progress, the Record tab and Individual training follow.
2. A separate list of training targets: it could disagree with the retrainings under way.
3. Only hide "Consider stopping": leaves the natural position and the slot unsolved.
