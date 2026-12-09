# Loans judged by growth: short design

8 December 2026. A small change to the Loans advice (`LoanOut`, design `2026-12-04-fm27-loans-tab-design.md`).

## Intent

The owner asked why setting a player's "Established at" league to League Two or League One stops him being recommended for a loan. The answer: the FM24 match-points code cuts a match's points when it is not a step up from the level he is established at, and the Loans advice requires 125 points a month. That reasoning holds only while a loan can still grow his ability. The owner's view (8 December 2026): a player who is not likely to keep developing is loaned for playing time and exposure, so more clubs scout and bid for him; for him match points and his established level should not count, only starting regularly in the highest league where he is likely to. A player still likely to develop enough to change his value keeps the points rule.

## Goals

- Split the Loans advice by whether the player is **likely to keep developing**, not by whether he is worth developing for the first team.
- Likely: today's advice, unchanged.
- Not likely: advise a loan to the leagues of his comfortable tier (the highest where his ability says he would be a regular starter), with the tier below as the fallback, ignoring match points and "Established at".
- Each row says which test was used and why, in the engine's words.

## Non-goals

- "To develop" and "to raise his value" (`LoanOutPurpose`) stay as they are: they answer whether the club wants him back, a different question.
- The over-25 limit (`considerToAge`) and every other reason a player is not considered stay as they are.
- No change to how the reach estimate works.

## Anti-goals

- An age cut-off standing in for "likely": the owner asked about the player, not his age.
- A player still growing losing the points check because he is labelled "to raise his value".

## The rule

- **Likely to keep developing:** his reach estimate (`Reach.estimate`, with the growth context Player Removal already has, so a stall counts) gives 5 or more ability over the next season: `bySeason[1] − bySeason[0]`, capped at his ceiling; 0 when the estimate has no next season. The 5 is a new number in `LoanOutRules` (`developingGrowthFrom`, evidence derived, source the owner's decision of 8 December 2026: 5 ability over a season usually moves a player's value; 1 or 2 is rounding). It lives inside `LoanOutRules`, so `EngineParameters` does not grow.
- **Not likely (playing time):** he is loaned out. The optimal tier is his comfortable tier (`comfortableTier`), the minimum the tier below, as today, with the England-only and home-grown filters as today, but every league in those tiers is offered: none is dropped for being below his established level, and no points bar applies. A row shows the starts a month a regular starter gets there (`expectedStarts`), not points.
- **Running loans:** `LoanOut.check` takes the same split. For a player likely to develop, it is as today. For one not likely, "on course" means his starts reach a regular starter's by now (`regularStarterShare` × the league's games a month × the months since the later of 1 August and the day the app first saw the loan, rounded up), and the line "below the level he is established at" is not given.
- **The estimate's source:** Development's outlook carries the estimate for players it covers; for others (24 and 25, and players on loan), Player Removal works it out with `Reach.estimate`. A missing Professionalism, Ambition or Determination is the error that names the player and the attribute, as everywhere.
- **Words:** new sentences in `AdvisorText+Loans.swift`, such as "Judged on playing time: his growth over the next season is estimated at 3, under 5, so match points and the level he is established at do not count." and "Judged on match points: his growth over the next season is estimated at 8." The exact wording is the builder's.

## Approaches

1. **(Chosen) Pass the reach estimate's next-season growth into `LoanOut` and branch there.** One question (can he still grow?) decides how the loan is judged; the reason for the loan stays separate.
2. **A third purpose beside "to develop" and "to raise his value".** Rejected: it mixes why we loan him with how the loan is judged; a player we want back can have stopped growing, and one we would sell can still be growing.
3. **An age cut-off (24 and over judged on playing time).** Rejected: the owner asked for "likely", which is about the player.

## Left to the builder

- The shape of a playing-time league option (an optional points field or a separate case) and of the new `StayReason`-free path.
- Where the next-season growth is worked out (in `LoanOutProspect` or a new input), as long as there is one estimate per player per report.
- The app: the Loans row shows the new line; the "Established at" menu stays, since it counts again if his estimate rises. Sample data gets one player on each path and one running loan on the playing-time path; pictures of the Loans tab are looked at.
- Tests: each rule gets a test where it changes the outcome and one where it does not (5.0 exactly; a stall; a below-level league offered on the playing-time path and refused on the points path; the running check's two bars).
- Notes: `docs/notes/engine.md` (Loans), `docs/notes/app.md` (Loans), `docs/notes/history.md`, `docs/notes/plans.md`.
