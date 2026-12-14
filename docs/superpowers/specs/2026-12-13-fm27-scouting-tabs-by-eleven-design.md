# Scouting: a tab for each thing shopped for, players grouped by position

13 December 2026.

## What the owner asked

"I'd also like you to tweak the scouting tab: Group players by the position they'd best fit into and make each
position collapsible with Collapse/Expand All buttons. Get rid of the organization of players who could start, players
who fill depth, and players who could pass a first choice. In fact, I think what I'd like is a 'First XI', 'Second
XI', and a 'Future Starter' tab. That way I can choose to look for more starters, more depth, or more young players."

## Why

The Candidates tab sorts pasted players into five parts (answers a need today, could answer a need later, would start
where there is no need, could pass a first choice where there is no need, the rest), each split by slot. The owner
shops with one question at a time: a starter, depth, or a young player. He wants that question to be the tab, and the
position to be the only grouping inside it.

## Goals

- Three tabs that each answer one question, and a fourth so nothing pasted disappears.
- Inside a tab, one collapsible group for each position, with Collapse all and Expand all.
- No new judgement: every tab is built from what the engine already works out for a pasted player at each slot.

## Not goals

- No change to how a pasted player is judged at a slot, to the Needs tab, to hiding players, to the wage lines or to
  the cautions.
- No saved state: which groups are closed is kept while the app is open, as the open rows are now.

## What would make it a failure

- A pasted player who appears on no tab.
- A heading or sentence written outside the engine.
- A list that fails the scroll check.

## What exists now

- `Scouting.candidates` judges each pasted player at every slot of the tactic he can play: a `CandidateSlot` with his
  `level` today (`wouldStart`, `wouldMakeSecond`, `wouldCountAsCover`, `belowCover`), his margin over the first
  choice, the second choice, and, for a player of `developingUpToAge` or under, `later` (his reach, with the level
  `couldPassFirst` among others).
- It then picks one headline slot and one part for him (`Scouting.headline`), and `CandidatesReport.groups(orderedBy:)`
  lists the parts' groups. `ScoutingPresentation.candidatesSheet` turns them into rows; a group shows five rows and
  hides the others behind "N more players"; the rest is closed behind its own line.
- The screen has two tabs, Needs and Candidates (`ScoutingView`), and an "Order by Today / Later" control.

## Approaches

1. **Regroup in the engine; the tabs replace Candidates.** The engine gives, for each of four lists, the position
   groups and who is in each at which slot. Core turns them into rows; the view lays them out. **Chosen:** who is on
   which tab and under which position is a rule, and rules are the engine's.
2. Filter the present groups in Core. Rejected: the present headline slot is chosen by need first, so a player would
   sit under a position that is not his best fit, and the rule would live outside the engine.
3. Keep Candidates and add a filter control inside it. Rejected: the owner asked for tabs.

## The design

### The four lists (the owner's choices)

A pasted player who is not already held and not hidden is on every list he fits:

| List | He is on it when | Listed under |
|---|---|---|
| First XI | he would start today at a slot (`level == .wouldStart`) | the slot where his margin over the first choice is greatest; a slot with no first choice counts as the greatest |
| Second XI | he would start nowhere, and would make the second eleven at a slot (`.wouldMakeSecond`) where he rates within `depthCoverShare` of the first choice (`Depth.isWithinCoverShare`) | of those slots, the one where his rating is furthest over the second choice's; a slot with no second choice (`secondChoice == nil`) counts as the greatest |
| Future Starter | he would start nowhere, and his reach could pass the first choice at a slot (`later?.level == .couldPassFirst`) | the slot with the greatest reach margin |
| Others | he is on none of the three | his best level today, then the greatest margin, as the rest is chosen now; a player who can play no slot of the tactic is in a last group of his own |

- A player who would start today is on First XI only (the owner: "every tab he fits", with that exception).
- A young player who would make the second eleven and could pass a first choice is on Second XI and on Future
  Starter, under the slot that is best for each.
- A tie between slots goes to the earlier slot in the tactic's order.
- A second-eleven place that is open takes anyone who can play the slot, whatever his rating. The present list
  already ranks such a place below cover when he is under `depthCoverShare` of the first choice; the same test keeps
  him off Second XI, so one thin slot does not fill the tab. He is on Others (or Future Starter, if he fits it).

### Position groups (the owner's choice: one group a position)

- Slots with the same in-possession and out-of-possession positions are one group: three striker slots are one
  "Striker" group. Each row still names the first choice he is compared with at his own slot.
- Groups are in the tactic's order, by the first slot of each. A group with nobody is not listed.
- The heading is the position, with the need the Needs tab gives for any of the group's slots: "Left back · needs a
  better player", "Goalkeeper · needs more depth", "Centre-back · needs a better player and more depth". The same
  heading on every tab. The engine writes it.
- A group whose two positions differ is named by its in-possession position; where two groups would then share a
  name, each adds its out-of-possession position.
- Within a group, best first: by margin over the first choice on First XI, over the second choice on Second XI, by
  reach margin on Future Starter, and on Others by level and then margin. Players with no rival to be measured
  against come first, among themselves by rating at the slot. Rating at the slot breaks any other tie, then the key.
- The count of players is beside each heading.

### The screen

- The tabs beside the tactic menu are Needs, First XI, Second XI, Future Starter and Others, in the engine's words.
  While players are held, each of the four carries its count ("First XI 3").
- The paste row (Paste players, Clear, "7 players read.", the left-out line) is above the list on each of the four,
  as it is on Candidates now. Collapse all and Expand all stand at the end of that row.
- Every position group opens and closes on its heading. All are open at first. Collapse all closes every group of
  the tab shown and Expand all opens them; each is inactive when there is nothing for it to do. What is closed is
  kept for each tab while the app is open and survives a new paste.
- An open group shows all its players. The five-row limit and its "N more players" line go.
- A row is as now: the Today lines at the slot he is listed under, the Later lines, the cautions, the wage caution,
  Hide; opened, his other slots and his wage lines. On Others a closed row shows only his first line today and his
  cautions, as the rest does now.
- On Second XI the Today lines add one engine sentence after the first, so the order can be seen: how he rates
  against the second choice at the slot ("Rates 4.2% above Tom Jones, your second choice there."), or that the place
  is open ("Nobody is second choice there.").
- The wage lines are unchanged. They name the slot of his best level, which on Second XI and Future Starter can be
  another slot than the one he is listed under.
- A tab with nobody says so in the engine's sentence, for example "None of the 7 pasted players would start today."
- The hidden players' list and the evidence notes stay at the foot of each of the four.
- The "Order by" control goes.

## Constraints

- The engine decides and writes every word; Core holds labels; views hold layout; every measure is from `Theme`.
- No lazy stack. The scroll check passes.
- Every rule has a test where it changes an outcome and one where it does not.
- `lineup-cli scout` prints the four lists in place of the five parts.

## Left to the builder

- The names of the new types, and whether `CandidatePart`, `CandidateOrder`, `NeedAnswer` and `Candidate.headline`
  stay, shrink or go. Nothing unused is left behind.
- How the later lines are read for the slot a player is listed under, now that he has no single headline slot.
- The sample data: enough pasted players that each of the four tabs has someone, in more than one position.
- The pictures: each tab light and dark, one with groups closed, one empty tab, and the smallest window.

## Calls this design makes, the owner's to change

- The tabs take the place of Candidates beside Needs, not a second row of tabs inside it.
- All groups open at first.
- An open group shows everyone; no five-row limit.
- The need is on the heading on every tab, not only on the tab it bears on.
- Counts on the tabs.
- The "Order by Today / Later" control goes.
- A player who would only count as cover at a slot short of depth is on Others, not on Second XI.
- A place in the second eleven held under `depthCoverShare` of the first choice does not put a player on Second XI.
- The Second XI row's sentence against the second choice.

## The builder's check

A fresh reader asked four things; each was settled here and is in the text above: the open second-eleven place (kept
off Second XI under the cover share), the order of players with no rival (by rating), a sentence against the second
choice on Second XI (added), and the wage lines naming another slot (left as they are).
