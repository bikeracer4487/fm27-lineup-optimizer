# Loans placed by the game's own league for a player: design

15 December 2026, approved the same day. The owner chose proposals P50 and P51, and on approving it P52 and P53, of `docs/notes/proposed-changes-from-research.md`, from the review of his loans with 2031/32 complete (`docs/Research/fm27-loans-by-league-in-the-save.md`, called D2 here).

## Why

The Loans tab chooses leagues with a table of ability against tiers carried over from FM24 research (`comfortableTierFromAbility`, labelled derived). FM27's coach report names the league a player's ability belongs in, under the Current Ability stars: "Good Sky Bet Championship player". The owner read that line for 59 players (D2, section 2). It first names a league at about these abilities:

| Ability | League |
|---|---|
| 84 | National League |
| 95 | League Two |
| 105 | League One |
| 116 | Championship |
| 128 | Premier League |

Everyone below 84 is called a North/South player. Measured against those lines, the owner's loans of players of 84 and up grew 0.32 ability a month more one league above the game's league than at it (se 0.15; 24 loans against 17), with starts holding (D2, section 3). From 84 up, the app's tiers aim at the player's own league or below it. A player the game calls a Championship player is offered League One.

The established level, which today keeps a developing player out of any league below it, adds nothing once the league and his ability are allowed for (D2, section 5).

**What success looks like:** the owner opens the Loans tab and the league each player is pointed at is a league above the one the game names for him, from 84 up. The tab no longer carries an established level that changes nothing.

**Anti-goals:**
- Comparing a league's reputation with a player's ability. They are different scales. A first draft of P50 did this and the owner rejected it.
- Making an "established level" that no longer counts look as if it still matters.

## What the owner decided

- **The game's lines replace the FM24 table:** 84, 95, 105, 116 and 128, as above, and North/South below 84.
- **From 84 up, the league above the game's league for him is offered first ("aim"), and his own league is the fallback.**
- **No stretch.** "A stretch: Tier N, if a club there will start him" goes, and nothing two leagues up is offered.
- **The established level no longer refuses a league or gives a reason to stay (P51).** On the Loans tab the "Established at" menu, the line stating the rule, and the recording of the level at each import all go.
- **The menu that sets a running loan's league ("Loan club's league") stays,** for information and for the Loan record.
- **Under 84 the offer stays as it is:** North/South and below.
- **Approach B (below):** keep tiers, one per English league.

## Approaches

- **A. Rebuild the advice around a ladder of leagues.** An ordered list of English leagues and the game's lines, with the aim as the next rung up and bands abroad attached by reputation. It is the cleanest model, but it reworks everything that speaks in tiers: the advice, its sentences, how bands are offered, the menus' order and a large body of tests.
- **B. Keep tiers, one per English league (chosen).** Redraw the tiers so each English league is alone in its own: Premier League, Championship, League One, League Two, National League, North/South, below North/South. The game's lines become the table that gives a player's own tier, the aim is the tier above, and the fallback his own. Bands abroad keep working as now, by every tier their reputation reaches into, and so land beside the English league of matching reputation. The structure, the starts bar, the running-loan check, Loan fit and most tests carry over.
- **C. Keep today's tiers and swap only the table.** Ruled out: Tier 6 holds League Two and the National League together, so "the league above" a National League player would be in his own tier.

## The rule

### Tiers: one per English league

Seven tiers, each holding one English league, strongest first:

1. Premier League
2. Sky Bet Championship
3. Sky Bet League One
4. Sky Bet League Two
5. Enterprise National
6. Enterprise North and Enterprise South, which share a reputation
7. Below Enterprise North/South

**A tier's span of reputation (this design's call)** is drawn from the English leagues' own reputations, not from fixed levels. The table's English leagues are ordered by reputation; North and South count as one. Each tier runs from halfway to the league below it up to the point under halfway to the league above. Tier 1 runs to 200 and Tier 7 down to 0. With today's figures (190, 136, 110, 89, 79, 63, 49) the spans are:

| Tier | League | Span |
|---|---|---|
| 1 | Premier League | 163 to 200 |
| 2 | Championship | 123 to 162 |
| 3 | League One | 100 to 122 |
| 4 | League Two | 84 to 99 |
| 5 | National League | 71 to 83 |
| 6 | North/South | 56 to 70 |
| 7 | below North/South | 0 to 55 |

**Reason:** the owner sets the English reputations in Settings each season. League Two (89) and the National League (79) are 10 apart, so a fixed line would let one season's figures put two English leagues in one tier. Midpoints keep each league alone in its tier whatever is set.

**Which league is which tier (this design's call).** Each tier belongs to its English league by name, in the bundled table's order: Premier League, Championship, League One, League Two, Enterprise National, Enterprise North and South, Below Enterprise North/South. A tier never takes its league from where the league's reputation falls. Only the spans, which place bands abroad, read the reputations.

**North and South set to different figures (this design's call).** Tier 6 uses the mean of the two figures when its spans are drawn. Both stay in Tier 6, and nothing is refused.

**Figures out of order (this design's call).** Settings keeps each figure the owner types, as now. If an English league's figure is not above the next league's (or the mean of North and South), the spans cannot be drawn. Then the table of leagues is refused, and the app does what it already does when the table cannot be built: it falls back to the bundled figures and shows a problem sentence. Each refusal is a sentence in `ErrorDescriptions`, and names both leagues: "League Two's reputation, 78, must be above Enterprise National's, 79."

- The game's reputations follow the pyramid, so this arises only while a new season's figures are half typed, and the sentence says which one to fix.
- Refusing each figure as it is typed was ruled out: it would make the owner type a season's figures in a safe order.

**A table missing one of the seven** (a league removed, or renamed so its name no longer matches) cannot have its spans drawn. That is an error naming the league, not a shorter ladder ("No silent defaults"). Where the check sits, so that the empty catalogue and tests with partial catalogues still build, is the builder's.

`tierMinimumLevel` and the synthetic `belowNationalLeague` league go. Tier 7 is the table's own "Below Enterprise North/South" (49, 46 games over 10 months), and Tier 6 is Enterprise North and South (63, 46 games over 10 months).

**Bands abroad** are offered under every tier their range reaches into, as now (`LoanTiers.tiersOffered`), with the new spans:

| Band | Tiers |
|---|---|
| Superb (180 to 199) | 1 |
| Excellent (160 to 179) | 1, 2 |
| Impressive (140 to 159) | 2 |
| Good (120 to 139) | 2, 3 |
| Fairly Good (100 to 119) | 3 |
| Decent (80 to 99) | 4, 5 |
| Average (60 to 79) | 5, 6 |
| Below Average (40 to 59) | 6, 7 |
| Poor and No Rating | 7 |

Each band's range is compared only with league reputations, which is the same scale.

### The game's league for a player

`comfortableTierFromAbility` is replaced by the game's lines, held as a `LoanTierRules` table, highest first and ending at 0:

| Least ability | Tier |
|---|---|
| 128 | 1 |
| 116 | 2 |
| 105 | 3 |
| 95 | 4 |
| 84 | 5 |
| 0 | 6 |

Evidence: **FM27 observation**. Source: the coach report's line under Current Ability, read by the owner for 59 players at the end of 2031/32 and set beside their abilities in the import of 1 July 2032 (D2, section 2). Lines are taken where the game first names each league; they are blurred by 2 or 3 points. The name, for example `leagueFromAbility`, is left to the builder.

### What is offered

The player's own tier is the one the table gives for his current ability.

| His own tier | Aim | Fallback |
|---|---|---|
| 2 to 5 (ability 84 to 127) | the tier above | his own tier |
| 1 (128 and up; the game calls him a Premier League player) | Tier 1: another Premier League club | Tier 2: the Championship (this design's call: there is no league above, and the owner did not object) |
| 6 (under 84) | Tier 6: North/South | Tier 7: below North/South (the owner's "as it is") |

- **Within each tier,** a league is offered where a regular starter gets the bar (3 starts a month), as now. A band is offered with no starts figure and the line on what to look for abroad, as now. England-only and home-grown filter the leagues as now.
- **When the aim has no league passing,** the fallback is shown alone, as the minimum is today when the optimal tier is empty. When neither has one, he is better staying with `.tooFewStarts` or `.noLeagueListed`, as now.
- **The U18s rule is unchanged:** at 17 or under in the U18s he is better staying.
- `stretchTier`, `loanStretchLine` and the stretch line on a row go.

### The words

Tier numbers mean nothing to the owner now that a tier is a league, so the lines lead with the league (this design's call). For example, for a player of 100:

- "Aim: Sky Bet League One, or a league abroad of Fairly Good or Good reputation." followed by the status line and the starts line, as now.
- "Fallback: Sky Bet League Two, or a league abroad of Decent reputation."
- A line saying why, after the heading: "The game would call him a League Two player (ability 95 to 104). In your save a loan a league above the game's league grew a player of 84 or more about 0.3 ability a month more than one at it." For a player under 84 the line says "a North/South player (ability under 84)" and leaves out the save's sentence. For a player of 128 and up it says "a Premier League player (ability 128 or more)" and leaves it out too.

Exact wording is the builder's, in `AdvisorText+Loans.swift`, as the project's rules require. The figures come from the rules: the bounds from the table, and the ability gain from a parameter with its source.

### The established level goes

From the advice:
- `StayReason.belowEstablished`, its sentence, and the "at or above …" clause of `.tooFewStarts`.
- `isBelowEstablished`, `LoanOutAdvice.established` and `establishedUnlisted`.
- `LoanCheck.belowEstablished` and `loanBelowEstablished`.

The judgement that only switched the floor goes with it: `LoanJudgement` and `loanJudgementLine`, on loan-out rows, better-staying rows and running loans.

`LoanOutRules.developingGrowthFrom` and `LoanOut.growthNoise` stay. "Growing to sell" reads them (`Removal.swift`, `Contracts.swift`, `AdvisorText+Development.swift`; `docs/superpowers/specs/2026-12-15-fm27-growing-to-sell-design.md`). Their sources are reworded so they no longer speak of the established level. Loan fit reads no judgement and no tier, only the menus' order of leagues.

From the recording:
- `LoanOutRules.established` (`EstablishedRule`).
- The part of `LoanOut.updatedEntries` that raises the established league. Its other jobs stay: dating a new loan, taking a running one from 1 August, starting again at another club, clearing an ended one.
- `loanEstablishedRule`, and `loanClubLeagueNotFound` with what feeds only it (`LoanOutReport.clubLeague` and `clubLeagueName`, and `LoanOutInputs.clubLeague` if nothing else reads it). Settings' league tab stays: the league table reads it.

From the app:
- The row's "Established at" menu, `establishedLabel`, `youthOnly`, `chooseEstablished` and `setEstablishedLeague`.
- The note lines that state the rule and the club's league.

`LoanOutEntry.establishedLeague` is no longer written. A saved loans file that holds one still opens, and the key is passed over, as `fullGames` was on 14 December 2026.

`loanLeagueAssumed` no longer says the league counts towards an established level. It says the starts are measured against an assumed league until it is set.

## What stays

- Who is considered.
- The starts bar of 3.
- The running-loan check, with its recall windows and shared places.
- The Loan record.
- Loan fit.
- The "Loan club's league" menu and the club-league sheet.
- The bands' words and ranges.
- England-only and home-grown.
- The menus' order of leagues abroad, by tier, now from the new spans.

## Non-goals

- Reading the game's description for each player. FMRTE has no column for it, and the table stands in for it.
- Leagues abroad on the game's lines. They are placed by reputation against the English leagues, as above.
- A stretch two leagues up.
## Two sentence fixes (P52, P53; added by the owner on approving this design)

- **P52:** the stalled player's sentence says one of seven:

  > "His growth has stalled: in your save a new loan club restarted one of seven such players."

  The seventh was Matthew Gillies at York (D2, section 7). The source comment and the notes follow.
- **P53:** `LoanSaveRules.fewStartsWorseToAge` becomes 17, so a running loan behind its starts carries "In your save a player of 17 or under with fewer than 3 starts a month grew less on loan than at home." only at 17 or under. At 18, a loan with 1 or 2 starts grew as the U21s did (D2, section 6). The parameter's source cites D2.

## Left to the builder

- Names of types, fields and the parameter.
- Exact sentences, kept to the meaning above and to the project's style.
- How the tiers' spans are computed and handed to `tiersOffered`, `LoansPresentation.leagueNames` and Loan fit's menus. They depend on the catalogue's reputations now, not on fixed levels.
- Updating `FitnessModel.problems`' check on the tiers.
- The command line's output.
- The sample data, tests (a test where each rule changes an outcome and one where it does not), the pictures of the Loans tab, the scroll check.
- The notes: `docs/notes/engine.md` (Loans), `docs/notes/app.md` (Loans), `history.md` and `plans.md`.
