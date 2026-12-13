# No loans to raise value: short design

13 December 2026. A small change to the Loans advice (`LoanOut`, designs `2026-12-04-fm27-loans-tab-design.md` and `2026-12-08-fm27-loans-judged-by-growth-design.md`) and to Player Removal's line that points to it.

## Intent

The owner has read in several places that loaning a player out does not change his value or how easily he sells (13 December 2026). His own report of 9 December found the same for players of 24 to 35: value is priced from the table of the nation whose club holds the contract, and "no FM27 evidence found of any loan-driven value increase" (`docs/Research/fm27-loans-playing-time-development-value.md`). So the app must stop advising a loan "to raise his value".

Today the Loans tab gives that heading to every considered player who is not worth developing here (first choice nowhere, reach no better than cover), and to every player of 24 or 25, who has no outlook. The age limit was raised from 23 to 25 on 5 December only for those loans. Player Removal tells a young player watched as not worth developing "A loan could raise his value: see Loans." Two sentences for players not considered also speak of value.

## Goals

- A loan is advised for one purpose: to develop a player the club wants back.
- A player not worth developing here is not advised a loan. He is listed under Not considered, with the reason in the engine's words.
- No sentence in the app says or implies that a loan raises a player's value.

## Non-goals

- How a loan is judged stays as it is: on match points when his growth over the next season is 5 or more, on playing time under it (the owner's decision of 13 December 2026: a player wanted back and not getting matches here is still loaned for matches). `developingGrowthFrom` and its source are untouched.
- Loans already running are still checked, at any age and whatever the player's prospects.
- Loan fit and Loan record are untouched.
- Player Removal's verdicts are untouched: a player not worth developing is still kept to play or watched, and whether to sell him is still its score's to say.

## Anti-goals

- A player worth developing losing his loan advice.
- A player dropped from the tab with no reason shown.

## The rule

- **Not worth developing here:** a new reason for not being considered, `NotConsideredReason.notWorthDeveloping`, given when his prospect is not worth developing (`LoanOutProspect.worthDeveloping` false: his outlook says so, or he has none). It is checked last, after "at his potential ability", so every reason given today is still given first. Its sentence: "Not worth developing here, and a loan does not raise his value." Such a player is in neither Loan him out nor Better staying.
- **Purpose goes:** with one purpose left, `LoanOutPurpose` and `LoanOutAdvice.purpose` are removed. The heading reads "Loan him out to develop him: England only" or "…: abroad allowed".
- **Age:** `considerToAge` goes back to 23, the oldest age an outlook covers (`developingUpToAge`). Its source says why: 24 and 25 were added on 5 December 2026 for loans to raise value, which the report of 9 December found a loan does not do. A player of 24 or over reads "24 or over: a loan adds little growth; loan him for fitness or squad space, not development."
- **At his potential:** "At his potential ability: a loan cannot grow him."
- **Player Removal:** `RemovalAdvice.loanForValue` and "A loan could raise his value: see Loans." are removed. The young player watched as not worth developing keeps his other lines.

## Approaches

1. **(Chosen) Leave them out.** The owner named two purposes for a loan on 4 December: to develop a future first-team player and to raise a value before a sale. The second is gone, and the first is for players wanted back.
2. **Keep the rows under a new reason** ("for matches, and to save his wages"). Rejected by the owner: it keeps advice for players the club has no plan for.
3. **Keep only those still growing** ("to grow him before a sale"). Rejected: it assumes ability gained on loan lifts his price, which nothing measured supports.

For the player worth developing whose growth is under 5, the owner was offered match points for everyone, or leaving him out as well, and kept the playing-time test.

## Left to the builder

- Whether the code that counts starts and works out growth for players past the ages an outlook covers (added on 5, 6 and 8 December for 24 and 25) is removed or stays because running loans and Loan fit still use it. Remove only what nothing reaches.
- The app: a group "Not worth developing here" under Not considered, in the engine's order; the "26 or over" group's label follows the age the engine gives and is not a literal. The player panel shows the new reason as it shows the others. Sample data keeps at least one player to loan out and gains one not worth developing; pictures of the Loans tab, Player Removal's open young player and the player panel are looked at, and the scroll check is run.
- The command line prints the new reason with the others.
- Tests: each rule gets a test where it changes the outcome and one where it does not (not worth developing and otherwise loanable, now not considered; worth developing, unchanged; an earlier reason still winning over the new one; 23 considered and 24 too old; Player Removal's lines without the value line).
- Notes: `docs/notes/engine.md` (Loans, Player Removal), `docs/notes/app.md` (Loans), `docs/notes/history.md`, `docs/notes/plans.md`, `docs/notes/proposed-changes-from-research.md`, and the test counts in `CLAUDE.md`.

## Limits

- Loan fit reads a player's growth through the same age limit (`LoanOut.nextSeasonGrowth`), so a player of 24 or 25 chosen there is asked on playing time, as one of 26 or over is today. Nothing else in Loan fit changes. A loan already running is judged from his reach estimate at any age, so at 24 and 25 Loan fit and the running check can differ, as they could from 26 before.
- A player of 23 or under with no outlook (his current ability is not known) reads as not worth developing here. Before this change he was offered a loan to raise his value, so he was never offered one to develop him.
- The owner's sources of 13 December were not supplied; the notes cite his report of 9 December and record his reading as the reason for the change.
