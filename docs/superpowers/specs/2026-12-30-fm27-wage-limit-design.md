# A wage limit for each player, by ability and age

30 December 2026. The owner approved this design in the conversation it came from, with two additions of his own (marked below).

## Why

When a player asks for a new contract at two or three times what he is worth, the owner wants to know to sell him and bring in a younger one. The limit is soft: something to negotiate against, not a cap.

## What the limit is

What one in four Premier League players of his ability and age, up to 31, is paid more than. The figures and the checks are in `docs/Research/fm27-wages-by-ability-in-the-save.md`. Position is left out, since it predicts nothing once ability is known. So is the extra that players of 32 and over are paid, which looks like pay for ability they have lost.

It is given only where it was measured: the club's league is the Premier League (Settings, the league's tab in FMRTE), the squads are in dollars, and his ability is 100 or more.

## What is built

- **The player panel** shows, for every player of the club's own: his limit, what he is paid against it, the agent's figure (typed there or on Contracts, one value), and what the figure says. Within the limit: fine. Above it: negotiate. Twice it or more: sell him rather than pay. From 30, a second limit at the ability this tool expects of him in two seasons (`declineRules`).
- **Contracts** shows the same lines on each listed row.
- **Above their limit (the owner's addition).** The last part of Contracts lists every player of the club's own paid above his limit, in his last year or not, the furthest above in percent first, each with the marks "To sell" and "To loan out".
- **Player Removal (the owner's addition)** advises selling any player paid twice his limit or more, at the high level where his points would have kept him.
- **An agent's figure typed mid-contract** is kept at the next import while his contract still ends on the same day.

## Approaches

1. The panel and Contracts (chosen): the panel is there for any player at any time, so a demand can be typed when it is made.
2. Contracts alone: lists only the last 12 months, so a demand made earlier has nowhere to go.
3. A column on the Squad screen: shows the limit, with nowhere to type the demand.

## Calls this design makes

- Player Removal reads what he is paid now, not the agent's figure.
- It overrides "develop" and "renew anyway", since the owner said any player.
- The count on the Contracts tab stays the players to renew.
- The numbers are from one day in one save. They are replaced by measuring again, not scaled.

## Order of work

Engine: `WageLimit`, its parameter, its words, Player Removal's rule, each with tests both ways. Core: the rows, the panel block, the kept figure. Views. Pictures, scroll check, notes.
