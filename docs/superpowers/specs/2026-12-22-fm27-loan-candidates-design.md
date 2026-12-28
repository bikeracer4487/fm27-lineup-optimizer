# Loan Candidates: design

22 December 2026. Approved by the owner the same day.

## Why

The owner's loaned players do not get enough games. Large unused fees made no visible difference, and the status a club
promises says little (`docs/Research/fm27-loan-playing-time-in-the-save.md`). In a loan window about 20 players have up
to 8 bids each, and judging a bid means visiting the club's page, its formation analysis, its league and its fixtures.
The owner wants one place that shows every bid, how often the player would start there, how good the league is, and
which bid is best, before he accepts one.

It works if, for each player with bids, the tab names the best bid and says why in figures he can check.

## Goals

- Every loan bid on the owner's players, gathered from the game with one press.
- For each bid: the league and its reputation, the games left, and the likely starts a month from both formations.
- Squads fetched from FMRTE by a button for each club and one for all, each club once.
- A recommended bid for each player.
- A warning when two or more of his players in the same position could go to one club.
- Cup matches a player cannot play in are not counted.

## Not goals

Accepting or rejecting bids. Clubs that have not bid. Permanent transfers. Opening FMRTE's tabs (the owner opens them).
Predicting injuries or later signings.

It would be a failure if it recommended a club with hardly any games left, or showed a guess as if it were a fact.

## What the test in the game proved (22 December 2026)

A throwaway plugin read all of this in the background, with no screen opened:

- Bids: 153 on 20 players, from 121 clubs, matching the game's own count, in 3 seconds. Each has the club, type, length,
  promised status, fee and wage share.
- Reputation (0 to 200, with the game's word) for 114 of the 121 clubs. The other 7 had no league.
- Formations used in and out of possession, each with its share of minutes and its positions.
- All fixtures, played and to come, with date and competition. Last season's can be asked for too.
- A league's start and end dates, when it is running.
- A club's players, with each one's starts and substitute appearances. Read for one club only; how long it takes for all
  is not known.
- A player's season by competition. The game gives no direct answer to "is he cup-tied for this club".

Two traps: 16 of the 121 clubs had no league games because their league is not running in the save. And a league can have
a second stage not yet drawn: Espinho showed 2 games left, but last season its league had 14 more from February to May.

## Approaches

1. Ability only: his ability against the club's squad from FMRTE, as Loan fit does. It misses a manager who keeps picking
   a weaker player.
2. **Ability and actual starts (the owner's choice, 22 December 2026).** As 1, corrected by who has really been starting.
   Clubs that cannot suit him are ruled out from the gathered data first, so fewer squads need fetching.
3. Actual starts only: no FMRTE, but it cannot tell whether he is better than the man in the place.

The owner also chose one Gather button that does all the clubs, over gathering club by club.

## Part 1: the plugin, Loan Scout

Kept with the other plugins, outside this repository. It replaces the test plugin, which is removed.

- A **Gather bids** button on Transfer Activity. It shows progress, then "Gathered 153 bids from 121 clubs", or
  "Not gathered" with the reason in the log.
- It only reads. It presses nothing and changes nothing in the save.
- It reads the loan bids on the owner's players still open, then each distinct club once: its league (name, nation,
  reputation, end date), its formations in and out of possession, its league games played, its fixtures to come, last
  season's league fixtures, and its players' league starts. For each player with a bid it reads the competitions he has appeared in this
  season and for whom, as far as the game says.
- The work is spread over frames so the game stays usable. Aim: under a minute in all. It asks only for fields known to
  fill, since an empty one costs the full wait.
- If the game's date changes or the save is left during a run, the run stops and writes nothing.
- It writes one JSON file, `BepInEx/LoanScout/bids.json`, whole or not at all: a format version, the game date, the
  owner's club, the bids and the clubs. A value the game did not give is written as missing, never as 0.
- Money is written as the game shows it, in dollars.

## Part 2: the tab

**Loan candidates** takes Loan fit's place under Transfers. A sketch, with invented players:

    Loan candidates        Gathered 3 Jan 2034: 153 bids, 121 clubs
    [Read bids]  [Fetch all (64 clubs, about 8 minutes)]

    ! Stevenage could take 2 of your centre backs: A. Smith and B. Jones.

    A. Smith   D C   CA 88                        Best: Luton
      Club        League                Games left   Starts a month   Squad
      Luton       League One, 110       20           3.5              3 Jan   [Fetch]
      Stevenage   League Two, 89        20           1.6              3 Jan   [Fetch]
      Rotherham   League Two, 89        21           not fetched      -       [Fetch]
      Not suitable (3)  >
        Espinho   Portuguese Third      2 (14 more likely)   its league is too weak for him

- Players are listed by name, each with his bids, best first. A row opens to show the formations, his place at each
  position, who is ahead of him with their ability and starts, the games by competition, and the bid's terms.
- **Not suitable** is folded, each club with its reason. It can still be fetched.
- **Read bids** reads the plugin's file. The tab also reads a newer file by itself when the app comes to the front.
- **Fetch** copies one club's squad from its open FMRTE tab. **Fetch all** does the same for every club not ruled out for
  at least one player and not already fetched on this game date, each once. Both use the fetching that Fetch next
  opponents uses, with its progress, refusals and report. A club whose tab is not open is named in the report and the
  rest go on.
- Bids and fetched squads are saved, so a restart loses nothing. A new gathering replaces the bids and drops the squads of
  clubs no longer bidding.
- If the gathered date is not the app's current date, the tab says so. If the file is for another club, it is refused.

## Part 3: the engine's rules

Every number below that is not marked as existing is this design's estimate, is held in the parameters as such, and is
shown with "(this tool's estimate)".

**Games left.** Fixtures from the game date on, not friendlies, that are:

- league games, and
- cup matches already drawn, unless the bid does not let him play in cups, or he has appeared in that cup this season for
  another club. The game does not say who for, so any appearance in that cup counts as cup-tied. This is read from
  his appearances, not from the game's own ruling, so the row says "not counted: he has already played in the FA Cup".

They are counted to 30 June, when the season turns over, for leagues that run by calendar year too. A bid that ends
sooner is counted to its own end. Every bid seen in the test ran to "End of season". If a bid does not say whether he may
play in cups, cup matches are not counted and the row says so.

**A season not started.** In summer, or in January for a league that starts in spring, a club may have no league games
drawn yet. If it played league games last season, the tab uses that season's games over that season's months, and the row
says "from last season". For a loan that starts in summer the 30 June above is the next one. A league counts as not
running only when the club has no league games to come and had none last season.

**More likely.** When a league's end date is over 30 days after the club's last league fixture, the league games the club
played in that stretch last season are shown as "14 more likely". They count towards the starts a month, and the row
says so. With no games in that stretch last season, nothing is added.

**Months left.** From the game date (from June to August, from the league's first match, if later) to the league's end date (or the last match counted, if later: 28 December 2026), or 30 June if that is sooner. With no end date, to the last
fixture counted. Never less than one month.

**His place.** Loan fit's existing reading of a squad, `LoanFit.read`, is run on each formation the club has used for 10%
or more of its minutes. That gives his share of games in each: 0.8 or 0.65 as first choice, 0.35 or 0.15 as second, 0.05
below that (existing). In-possession formations are averaged by minutes used, so are out-of-possession ones, and his share
is the mean of the two. The game does not say which out-of-possession position goes with which in-possession one, so they
cannot be paired. A formation in possession with no position he is comfortable at counts as 0. One out of possession is
left out of the average; if that leaves none, his in-possession share drops one step. A club with no formation used this
season gets no estimate, and the row says why.

**Actual starts.** The rival is the man who would lose the place to him, or the holder ahead of him. A regular has started
70% or more of the club's league games so far; an irregular one under 40%. (League starts, not all starts: a check on 22
December 2026 found league starts add up exactly, 27 games for Luton and 16 for Espinho, and all starts do not.)

- He is first choice on ability but the rival is a regular: his share drops one step (0.8 to 0.65, 0.65 to 0.35).
- He is second choice and the rival is irregular: his share rises one step (0.15 to 0.35, 0.35 to 0.65).
- Otherwise it stays, as it does when the club has played fewer than 10 league games. His share is also not raised
  when the rival is injured, joined in the last 90 days, or has no joining date in the fetched squad: few starts then say
  nothing about whether the manager trusts him.

Players are matched between the game and FMRTE by the game's id, then by name within the club. A rival who cannot be
matched changes nothing, and the row says his starts are not known.

**Starts a month** = share × (games left + more likely) ÷ months left.

**Not suitable**, decided before any squad is fetched:

- no league games to come and none last season: "Its league is not running in your save."
- too few games: even a first choice (0.8) would start fewer than 3 a month, the bar the Loans tab already asks.
- (this list was replaced later on 22 December 2026: a club is ruled out when its league is not running or he would likely
  grow less there than by staying, and one abroad is only flagged; see `docs/notes/engine.md`)
- too weak a league: its reputation is below his fallback tier on the Loans tab (existing rule). A club with no
  reputation given is not ruled out for that reason alone.
- outside England, for a player the Loans tab says to loan in England only (existing rule).

(Changed again on 22 December 2026: every club within 1 of the best is named, and no club for two who share a position, in
place of the best bid and the warnings below; see `docs/notes/engine.md`.)

**The best bid.** (Changed later on 22 December 2026: the most likely growth comes first, with no bar on starts; see
`docs/notes/engine.md`.) Among bids with a fetched squad and 3 or more starts a month: a league in the tier he aims at first, then
his fallback tier, then a league above the tier he aims at; within each, the most starts a month, then the higher
reputation, then the club's name. If no bid reaches 3, the tab says none does and names the one with the most starts,
without recommending it. Until every suitable bid is fetched it says "Best so far".

**Two players, one club.** The warning names the club when two or more of the owner's players have a suitable bid from it
and share a position, by the rule the Loans tab already uses for loans sharing a club. A player already on loan there
counts. The recommendation itself does not move; when two recommended bids clash, the warning also names each player's next
best bid, so the owner decides who goes.

## What goes

Loan fit's screen, its paste, its typed formation and league, and its sample. Its engine stays, since the new tab uses it.
Its saved file is left where it is and no longer read. The Loans tab is not changed.

## Left to the builder

How the reads are batched, the file's field names, the split into files, and the tab's exact layout within the app's look.

## Not known until it is tried

- How long every club's starts take to read. If a run would take much over a minute, starts are gathered only for clubs
  with enough games left.
- How a bid words it when he cannot play in cups. "Can play in cup matches" was on all 16 bids checked; its absence is
  read as not allowed.
- How summer bids look, since the test was in January. The summer rules are tested on invented data until the owner's
  next summer window.

## Checking

- Engine: a test for each rule where it changes the outcome and where it does not.
- App: the reading of the file, its refusals, Fetch all's list, saving, the warning; then the pictures and the scroll
  check on real-sized data (20 players, 153 bids).
- Plugin: the file writing is tested outside the game. In the game, one gathering is compared by eye with three clubs'
  own screens.
- No bids file from the save is committed. The sample's is invented.
- Later: the starts loaned players really get are compared with what the tab said, since these estimates have never been
  checked against real loans.

## Calls this design makes, the owner's to change

1. Loan fit goes entirely, so a club that has not bid can no longer be checked by pasting its squad.
2. Fetch all skips clubs ruled out for every player they bid on.
3. Enough starts comes first; the league only chooses among bids that give them.
4. "More likely" games count towards the starts a month.
5. A regular is 70% of games, an irregular starter under 40%, and each moves his share one step.
6. Two clashing recommendations are flagged, not rearranged.
7. It works in the summer window too, using last season's games until this season's are drawn.
8. A player the Loans tab keeps in England is not recommended a club abroad.
