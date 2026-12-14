# Loans judged on starts, and the Loan record's stalled months: design

14 December 2026. The owner chose proposals P44 with P49, P46, P48 and P47 of `docs/notes/proposed-changes-from-research.md`, from the review of his save's development record (`docs/Research/fm27-development-in-the-save.md`, called D1 here). Two parts, built one after the other.

## Why

The Loans tab asks for starts by an arithmetic of match points carried over from FM24: about 3.3 starts a month of a player with no established level and about 4.8 of one loaned at his established level. His save showed growth rising with starts to about 4 a month, whatever the established level, and no sign that a match at a player's own level is worth half. The same save says when staying is the better choice, and that eleven stalled players hold a fifth of the loan months in the Loan record.

## Part 1: the Loans advice

### Approaches

1. **Starts replace match points throughout the advice (chosen).** One bar, 3 starts a month, for every league offered and every loan running. The points, the bands, the youth floor and the "full games this season" figure leave the advice, since each exists only to feed the points.
2. **Keep the points for choosing leagues and change only the starts asked.** Smaller, but a league could pass on points that need 4.8 starts while its line says 3.
3. **Keep the points and add the save's sentences beside them.** Leaves the halving at the established level that the save does not show.

### The rule

- **The bar** is 3 starts a month (`LoanOutRules.startsAMonth`, FM27 measured, D1 section 2). Each offered league's line reads "He needs about 3 starts a month; a regular starter there gets about 3.7." A running loan is on course when his starts reach 3 a month by now.
- **Leagues offered** are those in the tier where his ability makes him a comfortable starter and the tier below it, as now, where a regular starter gets the bar or more.
- **The established level** only limits the leagues: for a player likely to keep developing (growth over the next season of 5 or more, the owner's rule of 8 December), no league below it is offered, and a running loan below it is still said to be. For a player under that growth it does not count, as now.
- **The established league is raised from a loan season too:** 11 or more appearances at a loan club whose league is set raise it, as a home season does (P49).
- **Better staying** (this design's call, wider than the sentence the owner approved): a player of 17 or under in the U18s is listed under "Better staying", with "At 17 in the U18s he grows as fast as on a loan with regular starts, and faster than on one without (your save): loan him only for a certain starting place." His save had the U18s at +2.1 ability a month at 17, a loan with 3 or more starts at +1.9 and one with fewer at +1.0 to +1.2. The other reasons to stay are the two that remain: every league where he would start is below his established level, or none is listed.
- **Three more sentences from the save** (P46, P48):
  - a running loan behind its starts, for a player of 18 or under: "In your save a player of 18 or under with fewer than 3 starts a month grew less on loan than at home.";
  - loan-out advice for a player of 19 to 23: "In your save one or two first-team starts a month here grew a player of his age as much as a loan with regular starts.";
  - loan-out advice for a stalled player: "His growth has stalled: in your save a new loan club restarted one of six such players."

### What goes

- The lines of points ("On loan at Tier 6 as a regular starter: about 139 points a month.", "Staying here: …"), the stay reasons about points, the foot note on the FM24 thresholds, and the "Full games this season" field on a row.
- `MatchPoints`' bands, youth floor, ratio, points for a match and for staying; `LoanOutRules.matchPoints` but its `establishedAppearances`; `stayingFullGames`; `LoanOutEntry.fullGames` (a saved file that still holds one is read and the figure dropped).
- `LoanJudgement.matchPoints` becomes `.developing`: "Likely to keep developing: his growth over the next season is estimated at 5.7, 5 or more, so no league below the level he is established at is offered."

### What stays

Who is considered at all (age, contract, first choice, cover, getting his matches here, at his potential, not worth developing), the tiers by ability, home-grown and England-only, renew first, the recall windows, shared loan places, and the Loan fit tab, which asks the same bar.

## Part 2: the Loan record

- **A stalled month** is a loan or home month at whose start the player, below his potential, had not risen in ability for 183 days or more (`stallDays`, the app's own measure of a stall), by his readings up to then. It is read as it was at the time, not with hindsight.
- **Each league row and each playing-time row** keeps its figure over every month and gains a second line when it holds stalled months: "Without 39 stalled months: 30 months, +0.7 ability a month, 0.4 under home."
- **A player's months** say "stalled" on each such month, and his own line counts them.
- The home baseline is unchanged.

## Not in this design

P45 (what a division is worth), which the owner did not take. The Loan record's monthly reach, the false-prospect rule and Player Removal's Ambition line, which he chose to leave.

## Limits

- The bar and the sentences rest on one save: 603 loan months of 60 players, with 28 months of 11 players behind the U18s' figure at 17.
- The save cannot rule out a small shortfall at the established level (D1 section 7).
- A stalled month is found from the kept imports, so a player's first six months in the record are never stalled.

## Tests

Each rule where it changes an outcome and where it does not: the bar at each league and in the running check (2 and 3 starts a month); a league below the established level for a developing player and for one who is not; the established league raised by 11 loan appearances and not by 10, nor with no league set; the U18 player of 17 and of 18, and a 17-year-old in the U21s; each sentence at and beside its age; a saved entry with a full-games figure still read; a stalled month at 183 days and not at 182, at his potential and below it; a row with and without stalled months.
