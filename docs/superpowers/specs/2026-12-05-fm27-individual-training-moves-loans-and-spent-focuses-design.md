# Individual training: squad moves, loan changes and spent focuses

5 December 2026. A small change to the Training screen's Individual tab (the design it changes: `2026-12-02-fm27-individual-training-advice-design.md`, sections 12 to 14).

## What the owner asked, and why

- **Squad moves.** "Players retain their training settings when moving between squads, so we don't need to display them again if they move from the U18s to the U21s or between other squads, we only need to display them again if their recommended training settings change."
- **Loan changes.** He sold Billie Tourle and took him back on loan, so the player never left, but went from his own player to a loaned-in one, and the game cleared his training settings. "When that happens, the app should display that player again with their recommended settings."
- **Spent focuses go with the player.** The focuses ruled out for a player go when he is no longer in any of the owner's squads.
- **Research:** whether a focus the staff say to end can become worth setting again, and whether the three wordings of the message mean different things. Several players have now had three or four focuses ruled out, and he wants to know whether to keep them ruled out for good. The answer is in `docs/Research/fm27-individual-training-focuses-and-roles.md`, "When the staff say to end a focus".

## What the research found, in short

No source says what triggers the messages or what the wordings mean. Reports say they come for young players far below any ceiling and days after a focus was set, and that the check runs again over time. The one case named in which a spent focus is worth setting again is a long injury that cost the player physical attributes. In the owner's save, none of the 24 players with spent focuses was at his potential, several messages came within one or two weeks of the focus being set, and the focus's attributes barely moved in the months after.

## The decisions

The owner chose, on 5 December 2026:

- **A ruled-out focus comes back after a drop.** It stays ruled out unless one of its attributes falls below where it stood when it was ruled out. Offer again stays as it is.
- **Change focus stays one click.** The app does not ask which wording the staff used.

## What gets built

1. **A move between squads keeps the setting.** A player set in one squad stays hidden after he moves to another, as long as the advice for him is what was recorded. The record no longer drops at a move, and the list compares the advice alone. His readings carry on at his new squad's imports.
2. **A change of loan standing ends the setting.** Each Set records whether the player is the club's own or loaned in, and from which club, as the app's loan rule says (with the club override). After each import, a setting ends when that is different now: own to loaned in, loaned in to own (bought), or loaned in from another club. As before, going out on loan or leaving every squad ends it too. A mark made before this change has no record of it: it ends if the player is loaned in now, and otherwise takes his standing now. So Billie Tourle is listed again at the next import after the install.
3. **The values with a spent focus.** Change focus keeps the focus's attributes as they stand that day (Quickness: Acceleration and Pace). For a focus ruled out before this change, the values are the last reading of the setting that ended that day, which the app kept; failing that, the player's attributes the first time the app opens after the change.
4. **A spent focus comes back after a drop.** The engine decides: a focus is offered again for a player when any of its attributes is now at least the drop below its kept value. The drop is a new `EngineParameters` value of **2** displayed points, labelled derived (this design's call: a single point can be one step of the game's finer scale, and four of the owner's players have lost one point since their message with no known injury; a long injury costs more). After each import the app takes such a focus off the player's spent list, and the engine's sentence on the row says why, for example "Strength fell from 12 to 9 since Resistance was ended: it is offered again." If the advice then changes, he is listed again as any player whose advice changed.
5. **Spent focuses are checked once a refresh has imported all its squads.** Refresh imports the first team, the U21s and the U18s in turn, and a player moved down is in no squad between two of them, which today ends his setting and empties his spent list. The checks that end settings and spent lists run once after the last squad of a refresh. A single pasted squad still checks at once (a limit: paste the squad a player moved to first, or use Refresh).
6. **The words.** The tab's passage and the notes say that a move between squads keeps a setting and a change of loan standing ends it.

## Approaches considered

- **Where the "comes back" rule lives.** In the engine, beside the rule that leaves spent focuses out, with its number in `EngineParameters` (chosen: the project's rule that the engine decides). The app only checking values was rejected, since a view or Core would then hold a rule.
- **Loan standing.** Recording the standing with each Set and comparing (chosen), against ending the setting whenever an import's club or loan columns change for him, which would also end it at a loan's renewal with the same club.
- **Refresh order.** Running the checks once after the refresh (chosen), against waiting for every squad to be imported since he went missing, which needs a new record of when each player went missing for a case Refresh already covers.

## Non-goals

- Telling the three wordings apart, or learning from them.
- Offering a focus again after a set time.
- Ending a spent focus at a loan change: the staff's verdict was about the player, not his club (this design's call).
- A player out on loan keeps his spent list: he is still in the owner's squads (this design's call).

## Left to the builder

The names of the new fields and the sentence's exact words (in `AdvisorText`), the save format's version handling (a file from before reads as no standing recorded and no values kept), and the tests: each rule with a case where it changes the outcome and one where it does not.
