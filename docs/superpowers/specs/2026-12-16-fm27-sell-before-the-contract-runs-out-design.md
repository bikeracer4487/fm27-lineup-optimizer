# Sell before the contract runs out: design

16 December 2026. The owner approved the recommendation the same day ("Go with all recommendations").

## Why

The owner: Contracts says which players in their last year not to renew, and Player Removal which to sell, but "it's
possible for a player to be recommended NOT to renew but they're also not recommended to sell, which means I lose out on
any possibility of profit when their contract runs out." In his save six players were not recommended for renewal and only
two (Viggo Gebel, Edson DeJonge-Seiros) were advised to sell; Tyreik Cully, Preston Fearon, Robinho and Ross McCausland
would leave for nothing.

The cause: Contracts does not recommend renewing a player whose worth is under the first eleven's standard
(`RenewalWorth.meetsStandard` false, and not growing to sell). Player Removal advises selling only at the high level, by
its points, and a contract ending adds 15 or 25; a useful player under the standard stays at medium or keep.

## Approaches

- **Chosen: always advise selling him**, with the caution to sign a replacement first where he is needed (the rule
  Player Removal already has for anyone advised to go). Any fee is more than nothing, and this tool cannot see a
  player's transfer value to judge when a sale is not worth it.
- **Sell only when he is not needed:** a needed player would still run down to nothing. Rejected.
- **A line on Contracts alone:** two screens would disagree. Rejected.

## The rule

A player of the club's own here, in the last year of his contract (`Contracts.part` is `lastYear` or `approachable` on
the advice's day), on a full-time or youth contract, whose worth is known and under the standard
(`worth?.meetsStandard == false`), who is not growing to sell, and whom the owner has not kept with "Renew anyway", is
advised to sell: at the high level with the action `sell` when his points would leave him at medium or keep. His
reasons gain a line, at no points: "Contract ends in 8 months and he is under the standard of your first eleven: sell
him before he leaves for nothing." A player the points already put at high or critical keeps that advice (terminated or
released as before). Being advised to leave, he carries Player Removal's caution to sign a replacement first where he is
first choice or needed as cover, and Contracts lists him among those not recommended with "advised to sell".

"Renew anyway" reaches Player Removal: `Removal.report` and `AdvisorsRequest` take `renewing: Set<PlayerID>` (default
empty), which Core fills from the Contracts choices; "Renew anyway" and "Follow the advice" then plan again.

## What stays

The points, the levels, every parameter; players out on loan and on loan here; a player growing to sell; Contracts' own
lists.

## Left to the builder

Exact wording; notes (`engine.md` Player Removal and Contracts, `history.md`, `plans.md`, `app.md` pictures).
