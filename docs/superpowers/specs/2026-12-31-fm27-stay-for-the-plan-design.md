# Stay and play for the squad plan: design

31 December 2026. The owner's request: "It seems like players who are supposed to be in the first team after one
season in the squad planner should stay at home and play."

## Why

The Loans advice judges only today: a player of 23 or under stays when he is first choice, needed as cover, next in
line where cover is thin, or already getting his matches. It never reads the squad plan. On the owner's data of July
2035 three of the plan's first eleven a season on were told to go on loan: Geovanne Hub (20, ability 164, second eleven
today), Matías Olivares (18, 138, in neither eleven) and Fyn Deen (17, 124, in neither eleven).

The owner's save supports keeping them when they start (`docs/Research/fm27-development-in-the-save.md`, section 5):

- At 19 to 23, one or two first-team starts a month at home grew a player +0.8 a month against +0.6 for a loan with
  three or more starts. A first-team place with no start grew +0.2.
- At 18, three or more home starts gave +1.5 against about +1.0 for a loan with three or more; one or two home starts
  gave +0.6.

All three are in the plan by learning a position, which a loan club will not train.

Deen showed a second disagreement. The plan places by rating alone. Player Removal's outlook also holds the ability
rule of 25 November 2026 (`Development.fallsShort`): a young player never passes a rival whose ability is above his own
ceiling. Deen's rating at his ceiling (161) passes Daniel Pitchford's (155), but his ceiling of 151 is below
Pitchford's ability of 161, so the outlook calls him cover at best, and with growth of 5 or more that is "growing to
sell", which takes away Match Selection's favours.

## What the owner decided

1. **Who stays:** anyone in the squad plan's first eleven one season on, whatever his place today. Not the second
   eleven (twelve players could not all start), and no test of his place today.
2. **Stay comes with play:** Match Selection favours every such player for starts in low and medium fixtures until he
   has had his starts for the month, Deen included.
3. **The plan wins for its first eleven:** a player in it is developed for the team, never growing to sell. The ability
   rule stays for everyone else and in Scouting.

## Goals

- The Loans tab, Player Removal, Match Selection and the Squad plan tab agree about a player in the plan's first eleven
  a season on.
- Each row says why, in the engine's words.

## Not in this change

- A player out on loan who is in the plan's first eleven is not recalled for that; the recall rule of 16 December 2026
  stays as it is.
- The ability rule itself is unchanged, and so is the squad plan's solve.
- The two-season plan decides nothing here.

## Approaches

- **One fact on the outlook (chosen).** `Outlook` gains `plannedFirstAt: SlotID?`, and `Removal.isWorthDeveloping`
  answers yes when it is set. Every reader of that function follows: Player Removal's young-player rule,
  `isGrowingToSell`, the Loans prospect, the last-loan rule and the planner's development floor. One place holds the
  decision.
- **A check at each reader.** Each of Loans, Removal and the planner reads the plan's eleven itself. More places to
  keep in step, and the next reader added would miss it.
- **Change the plan or the ability rule.** Turned down by the owner (decision 3).

## The design

### The plan's first eleven a season on

`SquadPlan.report` is split so its solve can be run alone: `SquadPlan.firstEleven(...)` returns `[PlayerID: SlotID]`
from the same inputs and the same solve, with no steps, gains or notes. `report` calls the same code, so the Squad plan
tab and the advice cannot differ.

It needs who is going, which comes from Player Removal. So the advice is worked out in two passes:

1. Player Removal without the plan, then who is not being renewed, then the plan's first eleven one season on.
2. Player Removal again with that eleven.

The second pass cannot change who is going: a player advised to leave or not being renewed in the first pass is not in
the plan, and being in the plan only removes reasons to leave. A test holds the two passes to the same
`advisedToLeave`. The app does this where it works the advice out and where it works out Player Removal for the match
plan; the command line's `advise` does the same. When the plan cannot be worked out, the advice is as it is today.

Turning a plan step down ("Not him") changes the plan, so it now also has the advice and the match plan worked out
again.

### Player Removal and the outlook

`Development.outlooks` takes the eleven and sets `plannedFirstAt`. His level and standing lines are unchanged: they
still say what the ability rule found. Player Removal adds a line, "In your first eleven a season on at left striker
(Squad plan), so he is developed for the team.", and keeps him to develop with a new `KeepReason.inThePlan` when he
is not already kept to play. He is never growing to sell and gets no last-loan verdict.

### Loans

`LoanOut.placement` takes `plannedFirstAt`. A player with it who passes the earlier checks (age, youth contract, first
choice, cover, getting his matches, at potential) gets advice to stay: `StayReason.inThePlan(slot:)`, under Better
staying. His lines:

- "In your first eleven a season on at right midfield (Squad plan): keep him and play him."
- At 19 to 23, the sentence the tab already has: "In your save one or two first-team starts a month here grew a player
  of his age as much as a loan with regular starts."
- At 18 or under: "In your save three or more first-team starts a month grew a player of 18 more than a loan with
  regular starts, and one or two grew him less: give him three." The ages and the three are in `LoanSaveRules`, FM27
  measured in the save.

### Match Selection

`PlanRequest` carries the eleven, and the planner's outlooks are built with it, so:

- **Low and sharpness fixtures:** he gets the development floor, as any player worth developing does.
- **Medium fixtures:** he counts as a successor at his planned slot when the fixture's tactic has that slot, he can
  play it and is not first choice there, whatever his band. The reason reads "In your first eleven a season on at left
  striker (Squad plan) (×1.05)". The cap of two favoured successors in a medium lineup stays; players kept for the plan
  are ahead of other successors in it (this design's call).
- **High fixtures:** nothing, as now.
- The favour stops once he has had his starts for the month (`developmentStartsPerMonth`, 4), as it does for everyone.

### Tests

Each rule has a test where it changes the outcome and one where it does not: Loans (planned and not, and planned but
first choice today), Player Removal (a cover-at-best player with growth, planned and not), the planner (floor and
medium favour, planned and not; the cap's order), the two passes agreeing, and the Squad plan report's first eleven
equal to `firstEleven`.

### What the owner sees on his data

Hub, Olivares and Deen move from "Loan out" to "Better staying" on the Loans tab with the lines above; Deen is no
longer grown for a sale; Match Selection's reasons show the favour on them in low and medium fixtures. To be checked
on a copy of his data before and after, with the time the advice takes.

## Calls this design makes

- Players kept for the plan come first under the medium cap.
- At 17 or under the tab uses the sentence for 18: the save has no first-team months at home at 17.
- A planned player who is at his potential keeps today's "at potential" reason; he is not on the Loans lists.

## What changed in the build

The decisions that changed, what the review found and the limits left are at the end of the plan,
`docs/superpowers/plans/2027-01-01-fm27-stay-for-the-plan.md`. In short: a planned player's reach and a wage over twice
his limit are not counted against him; a change of today's date also works the advice out again; the fixtures are
planned again only when whom Player Removal advises to leave or the plan's eleven has changed.
