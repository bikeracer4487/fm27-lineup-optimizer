# FM27: does the position and role agreed for a loan change where he plays?

26 December 2026. Asked by the owner, who suspected that a borrowing coach plays a loanee where it suits the team
whatever was agreed. Two sources: a reading of FM27's Mac code, and the kept imports of the owner's save (26 January 2030
to 21 October 2034). A web search found no Sports Interactive statement and no test that settles it.

## Short answers

1. **The agreement is read when a squad is picked** (FM27, read from the code; not seen working in play). The routine
   that selects a squad of players scores each player for a place, and one term of that score is his loan agreement. The
   agreed position and role score 255, the agreed position with another role 204, any other position 25 or 1.
2. **How much the term weighs against the others was not found.** The score is a weighted mean of many terms.
3. **A loan hardly ever teaches a new position** (the owner's save). What he should be used as has to be learnt first.

## The code

- The loan contract stores an agreed position and an agreed role. The game also keeps, for each, whether he has been
  used as agreed, and has a loan-unhappiness conversation about it.
- A second routine of the player's, which scores him factor by factor, also reads the agreement: his position score is
  raised to at least 200 in the agreed position and held to 170 or 140 elsewhere (a character value of the person passed
  to the routine, probably the manager, moves both), then multiplied by 1.2 for the agreed role and 0.9 or 0.8 for
  another role in the agreed position. Which screens or decisions call this one was not traced.
- With no position agreed, the first routine's term gives no bonus to any position.

## The save

Outfield loans of 60 days or more between their first and last import: 233, of 111 players. Position ratings by where they
stood when the loan began:

| Rating at the start | Positions | Rose | Fell |
|---|---|---|---|
| 1 to 4 | 2,546 | 9 | 48 |
| 5 to 9 | 90 | 2 | 8 |
| 10 to 14 | 103 | 5 | 17 |
| 15 to 17 | 222 | 33 | 41 |
| 18 to 19 | 36 | 2 | 9 |

Two of the 2,636 positions under 10 reached 10. At the club, in 143 spells of players of 21 or under, 13 of 1,630 did,
among them eight that went from 1 to 15 or 16. Of 18 positions taken from under 10 to 10 or more at the club, by players
of any age, 12 stopped at exactly 16, which looks like training's ceiling.

## Limits

- The 45 loan reports of 2030/31 show no position or role clause, and FMRTE does not show one, so the save has no loan
  known to have been agreed with a position. It cannot test the clause.
- The save's comparison of home and loan is not a controlled one: the owner chose who trained what.
- Whether a borrowing club trains a loanee in the agreed position is not known.
- Read from one build of the game by hand; an update can change it.

**To test it:** agree a position and role on some of the next loans, and compare the positions they start in.
