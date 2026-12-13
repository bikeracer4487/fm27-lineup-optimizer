# Retraining: counting what is under way, a record of how long it takes, and advice on stopping

13 December 2026. A design for the Retraining tab (`RetrainingOptions`, `RetrainingTracker`, `TrainingPresentation`), a new engine reader of the kept imports, and a new Record tab in Training.

## Intent

The owner wrote that the Retraining tab "helpfully tells me how much each player's retraining will improve a specific thing, but it falls short in a few areas":

- "The screen does not take into account players that have already been selected for retraining. If I select one player to retrain at Striker, then other Striker retraining suggestions should become lower priority or at least factor it in or tell me how they compare with the player(s) already retraining there. It may be that I choose a younger player to retrain but then also an older player who will eventually be better at that position but will just take significantly longer."
- "I'd like to build in some tracking to the retraining screen, much like the Loans screen so we can gather more data over time as to how long it takes for a player to retrain in a position. We'll have to account for factors like age and Versatility and number of times played in a position."
- "Players who have been selected for retraining don't continue to show how they'll affect the team. It's hard for me to tell if I should continue or abandon a player's retraining. In-app advice in this area would be welcome."

(The fourth point of the same message, the timings caution on every card, shipped the same day.)

## What exists

- **Recommended** (`RetrainingOptions.report`): at most five suggestions. A candidate's benefit is the rise in the first and second elevens' total rating with him natural at the position, the elevens solved again from the ratings as they are today. A player with a retraining under way is not suggested; what he is learning is not counted for anyone else.
- **Being retrained** (`RetrainingTracker`, `TrainingPresentation.underWay`): each accepted retraining with a track from 1 to 20, the rating at each import since it was accepted, the pace, the weeks to solid, and a caution when it has stalled or is well behind the estimate. It does not say what he would add.
- **The estimate** (`Training.estimatedWeeks`): weeks from a table by how far apart the two positions are, his age and his Versatility, carried over from earlier versions of the game.
- **The kept imports** (`SquadSnapshot`, one file an import, read today only by the Loan record): every player with every position rating, age and attributes on each import's day.

## What the owner's kept imports hold (read on 13 December 2026, figures only)

456 imports over 21 months of the save, 124 players. A position rating rose between two imports 233 times, almost always by one point, and fell 191 times. Joined into spells (a run of rises with no gap of eight weeks), there are 145 spells; 24 gained three points or more, and 21 of those lasted two weeks or more. Of those 21, sixteen are players of 20 or under at a middle pace of 0.9 points a week; four are 21 to 24 (0.4 a week) and one is older. Nineteen of the 21 have a Versatility of 8 to 14. So the record starts with enough to say something about players of 20 or under and little about anyone else, and nothing yet about Versatility.

## Goals

### A. Suggestions count the retrainings under way (the owner's choice: "count it as done, and compare")

- Each accepted retraining of a player who is staying is counted as finished: he is natural at the position in the ratings the suggestions start from. A candidate's benefit is what he adds on top of that. A second player for a position someone is already learning shows only what he adds beyond him, and falls down the list or off it.
- A suggestion for a position somebody is already learning names him and compares the two in a sentence: which would rate higher there as a natural and by how much, and how far each is from solid (the learner at his own measured pace when he has one, else by the estimate; the candidate by the estimate). For example: "Jaden Dixon is already learning right midfield: as a natural he would rate 1.9 lower there, and is about 55 weeks from solid at his pace."
- The benefit sentence says so when anything was counted: "With the retrainings under way finished, as a natural at right back he would lift the second eleven's ratings by 5.4 in all".
- With no retraining under way the suggestions are exactly as today.

### B. A retraining under way says what it is worth and whether to go on (the owner's choice: "lift gone, overtaken or stalled")

Each row gains, from the engine:

- **What he would add:** the rise in each eleven's total rating with him natural at the position, the other retrainings under way counted as finished (what he adds on top of them), in the suggestion's sentence.
- **Where he stands today:** his rating at the position's best slot now and as a natural, and whether he is first choice, second choice or neither there today.
- **Weeks left:** to solid, at his own pace when the tracker has one, else at his age band's measured pace, else by the estimate.
- **A verdict**, one of:
  - **Keep going**, with the figures.
  - **Consider stopping: nothing to gain.** As a natural he would lift neither eleven, even with no other retraining counted (a signing, or his own decline, since he was accepted). Each eleven is looked at by itself, not the two gains summed: a player who moves up into the first eleven takes his rating out of the second, so the sum can fall while the first eleven gains (decided in the build).
  - **Consider stopping: overtaken.** He adds nothing on top of the others, and another player learning the same position would rate higher there as a natural and is no further from solid. The sentence names him and gives both gaps. When the other would be better but is further off, both keep going and the sentence says so, as the owner asked: a younger player now and an older, better one later.
  - **Consider stopping: stalled.** The tracker's existing reading: no gain over `retrainingStalledAfterWeeks`. Its sentence already says to check in the game that he is training there.
- Reached solid, behind the estimate, no longer in the squad and advised to leave keep their present words. Nothing stops a retraining by itself: the owner presses Stop.
- **Which verdict is shown.** A row has one. Nothing to gain comes before overtaken, which comes before stalled; otherwise keep going. A retraining well behind the estimate is told to keep going, with its caution beside it. A row that has reached solid has a verdict only when there is nothing to gain; otherwise its present words stand. A row whose player is no longer in the squad has none.
- **Who can overtake.** Only a learner with a pace of his own (the tracker's, from a week or more of readings with a gain). A stalled learner, or one with no reading yet, overtakes nobody.

### C. A record of how long retraining takes (the owner's choices: "every rating rise in the save", "own tab", and, after the builder's check, "your retrainings only" for the pace)

- **The engine reads the kept imports** (`RetrainingRecord`, handed the snapshots as the Loan record is). One reading of each player on each day he is at the club and not out on loan.
- **Rises from playing.** For each player and position, a **spell** is a run of rises in his rating: it starts at the reading before the first rise and ends at the last rise that is followed by eight weeks with none, or at the latest reading. A rise between two readings more than eight weeks apart (a player back from a loan) is in no spell, since when he gained is not known (found by the review). A spell carries the rating it went from and to, its days, his age and Versatility when it began, how many confirmed line-ups in those days started him at that position, and whether one of the owner's retrainings at that position overlaps it. Spells of three points or more over two weeks or more are listed, with their pace in points a week, and summed up by age band (20 or under, 21 to 24, 25 to 29, 30 or over). **They set no estimate:** they are the fast cases only, mostly players who were playing the position (in the owner's save, 0.9 points a week for players of 20 or under, against 0.1 to 0.2 for his own retrainings).
- **The owner's retrainings set the pace.** Every retraining he accepted that has run six weeks or more (under way, stopped or replaced; the slow and the stalled among them) gives a pace: the points gained from its first reading to its last, over the weeks between. By age band, the number of them, their middle pace, and the pace the carried-over estimate gave for the same retrainings (its weeks from the rating he started at to solid; a retraining with no estimate is left out of that column). A band with five or more has a **measured pace**.
- **The estimates use it.** Where a player's age band has a measured pace, the weeks on a suggestion, on a row under way that has no pace of its own, and in the tracker's "well behind" test come from it: the points still to gain to solid over the pace, rounded up, said as "About 60 weeks to be solid there, at the pace of 6 of your retrainings of players of 20 or under". The caution that timings come from earlier versions of the game is then not shown for him. Every other player keeps the carried-over estimate and its caution. The command line and `Training.report`'s recommendations for cover keep the carried-over estimate.
- **A Record tab** in Training, between Retraining and Individual (where Mentoring was): a short explanation; "Your retrainings" (the table by age band, then each retraining, the newest first: player, position, from and to, weeks, points a week, age, Versatility, starts at the position, and how it ended); then "Learnt by playing" (the table by age band and each spell, the same columns). Worked out when the tab is first opened after an import and kept until the next, as the Loan record is.
- **The paces are kept.** When the record is worked out, the measured paces by band are saved with the training state, so the Retraining tab and the player panel use the last ones without reading the imports; they are worked out again, off the main thread, when the Retraining or the Record tab is next shown after an import (decided in the build: the paces do not reach the plan, so saving them plans nothing again). Before the first read there are none and the carried-over estimate stands.
- **The app keeps what it threw away.** A retraining that is stopped, or replaced by accepting another position for the same player, goes into a list of past retrainings with its readings, the day it was accepted and the day it ended, when it had been read on two days or more: an acceptance taken straight back leaves nothing (decided in the build). A retraining of a player who has left stays in Being retrained until the owner presses Stop, as now. Retrainings stopped before this change are not known, and their readings are gone.

## Non-goals

- Falls in a rating (191 in the kept imports: a position not played or trained slips). The record counts rises. A fall inside a spell does not end it; the spell's gain is its last rating less its first.
- Minutes at a position. Only starts in confirmed line-ups are known, and only the in-possession position of the slot (and the out-of-possession one where a tactic of the same name is still held).
- Grouping by Versatility, by how far apart the two positions are, or by starts, until the save has the spread for it.
- A change to who the planner favours for minutes while he learns.
- Goalkeepers, who learn only in goal.

## Approaches

For A: count as done and compare (chosen); compare only; hide a position somebody is learning. For C: every rise in the save (chosen) or accepted retrainings only; a tab of its own that feeds the estimates (chosen), a tab that only shows, or a section of the Retraining tab. For B: advise stopping when the lift is gone, when overtaken or when stalled (chosen); the same without the comparison; figures with no verdict. Each was put to the owner as a question on 13 December 2026.

## This design's calls, the owner's to change

- A spell ends after eight weeks with no rise and is listed from three points over two weeks; a retraining counts for a pace from six weeks; a band needs five retrainings. All are parameters, labelled as this tool's estimate.
- The age bands are four, and the middle pace (the median) is used, not the mean.
- "Overtaken" needs both: the other is better as a natural and no further from solid. Better but slower is not a reason to stop. A learner who has reached solid is no weeks off; a learner whose own weeks are not known is overtaken by nobody (settled after the review).
- A band whose middle pace is nothing (half or more of its retrainings gained nothing) gives no weeks, and says so on the card and in the Record tab; it does not fall back to the carried-over estimate (settled after the review).
- The carried-over estimate's sentence says "to be solid there", as the rows and the tracker read it, not "rated 10 there" (settled after the review).
- A measured pace is one figure for a band at every rating from 1 to 20, though the first points may come slower or faster than the last.
- A spell that overlaps one of the owner's retrainings is marked, and still listed under "Learnt by playing".
- A retraining's pace runs from its first reading to its last, so one that never moved counts as 0 and pulls the band's middle down, as it should.
- The record reads every kept import each time it is worked out, as the Loan record does; the paces it finds are saved so nothing else waits for that read.

## Left to the builder

- Where the elevens are solved again with the retrainings counted, and how the result is shared between the suggestions and the rows, so the squad is not rated twice.
- The parameter that holds the record's numbers, with `EngineParameters` at its size limit.
- The sample data for the Record tab's pictures (the Loan record's kept-imports sample is the model), and the scroll check for the new tab.
- The sentences, in `AdvisorText`, and the Record tab's layout in the Tactics board's style.
