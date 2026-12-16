# Recall a loanee who would make an eleven and get his games: design

16 December 2026. The owner asked for it and chose the recommendation the same day ("Go with all recommendations").

## Why

The owner: "If a player is out on loan but they reach a point where they'd be included in the Second XI, I'd like you
to display a message recommending that they be recalled from their loan at the next opportunity." Asked what the
recall is for: "Bring them back when they would make the Second XI and get enough games."

The elevens leave players out on loan out (`SquadTiers.compute`), so nothing compared a loanee with the squad. The
Loans advice can loan out a second-eleven player who is not getting his matches here; a rule on the Second XI alone
would recall him at once, which "and get enough games" rules out.

## Approaches

- **Chosen:** each loanee put back alone into the squad's elevens; he is recalled when he would make the first eleven,
  or hold a real second-eleven place (rated within `depthCoverShare` of the first choice there, as Scouting's Second XI
  reads it) at a slot whose second-eleven player now gets his matches here (`Development.matchesHere(...).isEnough`,
  the rule the Loans advice already reads). The recall timing is the existing one (`LoanOut.recallTiming`).
- **Every loanee back at once:** one loanee could push another out; the answer for each would depend on the others.
  Rejected.
- **The Second XI alone:** recalls a player loaned out for the matches he was not getting. Rejected.

## The rule

For each player of the club's own out on loan: the elevens for the primary tactic are worked out again with him as
here (`loanedTo` cleared), injured players kept in as the advisors read them. With a first-eleven place he is to be
recalled; with a second-eleven place within `depthCoverShare` of that slot's first choice, he is to be recalled when the
slot's second-eleven player in the elevens without him gets his matches here. An open second place (nobody there now)
recalls nobody: nothing says what games it gives.

`LoanCheck.recallToSquad: LoanRecall?` (`slot`, `eleven`: first or second, `incumbent`: the second-eleven player's
name for a second-eleven place, `timing`: `RecallTiming`). Its line comes first among the loan's lines:

- "Recall him at the next chance: he would make your first eleven at left back."
- "Recall him at the next chance: he would make your second eleven at left back, where Josh Ashby gets his matches now."

then the timing: "A recall window is open until Sun 1 Feb, if the loan allows it." / "The next recall window opens on
Thu 1 Jan, if the loan allows it." / "No recall window opens before his loan ends: he returns at the end of the season."

It is worked out where the Loans advice's checks are (`Removal.report`), from recalls the callers that hold the tactic,
the catalogue and the profile work out (`LoanOut.recalls`).

## What stays

The loan's starts check and its lines, the Loans advice for players here, every parameter.

## Left to the builder

Exact wording; notes (`engine.md` Loans, `app.md` pictures, `history.md`, `plans.md`).
