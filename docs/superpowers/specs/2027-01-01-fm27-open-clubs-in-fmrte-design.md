# Opening loan-candidate clubs in FMRTE from the app: design

1 January 2027. The owner: "Some of the loan candidate pastes have 150+ teams, which becomes extremely tedious
opening all of them by hand before clicking the fetch button. If it's possible the lineup app should open a team if
it's not already open, and then close that tab afterward so the FMRTE app doesn't end up using too much memory. If a
team is already open, it should leave that tab open afterward."

## What the spike found

Tested on the owner's running FMRTE 27.2.1-build21, which was put back as found. All of it works with FMRTE in the
background: no click, no pointer movement, nothing on the clipboard.

- **The search overlay** opens on Command-F sent to FMRTE's process alone. Its field (`QuickSearchInput`) takes its
  text through Accessibility, and the results (`QuickSearchList`) are readable rows of a name and a type.
- **A club's unique id finds it exactly**: "677" gives "Luton Town / Club". The loan-candidate clubs carry that id
  (`LoanBidClub.id`).
- **A result opens** when its row is selected and focused through Accessibility and Return is sent to the process: a
  new tab at the end of the strip, selected, in about 1.4 seconds.
- **A tab closes** on an Accessibility press of the button in its row, in about 0.7 seconds.
- **The overlay closes** when a result is chosen. Otherwise its "See All Results" button opens a "Search Results" tab
  and closes it, and that tab is then closed.
- The toolbar's search box is only a launcher: nothing can be typed, pasted or set into it. Escape, a press on a
  result or on the backdrop, and mouse events sent to the process do nothing.
- Opening a club that is already open makes a second tab of it.

## What the owner approved

The Loan candidates fetch (one club, and "Fetch all"): a club whose tab is open is read from it and the tab left open;
a club with no tab is opened by its id, read, and its tab closed, also when the read fails.

## The design

- **`FMRTEWindow`** gains `openClub(id:) -> Int?` (the new tab's index, nil when it could not be opened, with the
  overlay left closed) and `closeTab(at:) -> Bool`.
- **`OpponentToFetch`** gains `clubID: Int?`. `RefreshFetcher`'s opponent step, finding no tab of the club's name and
  holding an id, opens the club, reads its squad from the tab opened (the id decides, not the name), and closes the
  tab whatever the read did. A tab that will not close gives the club a warning. With no id the step is as it was.
- **The Loan candidates fetch** hands each club's id. The opponents fetches hand none: fixtures carry names only.
- **`LiveFMRTE`** does the steps above. Command-F goes by key position, and only on a layout that types "f" there, as
  the copy's keys do. More than one Club row for an id opens none.
- **Sentences** (the app's `RefreshText`): the club could not be opened; its tab could not be closed. (The line beside
  the Loan candidates buttons this design first asked for was not written: that screen has no such line.)
- **The scripted FMRTE** of the tests and the sample holds clubs by id that can be opened, and records what was opened
  and closed.

## Not in this change

- The opponents fetches still need each club's tab open.
- Two bidding clubs of one name are still refused, as the tabs already open are found by name.
- FMRTE's memory is not measured; closing each opened tab is what keeps it down.

## Calls this design makes

- A tab the app opened is closed even when its squad could not be read.
- When a club cannot be opened the run goes on to the next.

## What changed in the build

The review's findings and what was left are at the end of the plan. In short: the search is emptied before each id, the
tab opened must show that id, and a run stops opening clubs after 3 in a row that will not open or 2 tabs that will not
close.

## The Squad screen and the fixture copy (added the same day)

The owner then asked for the same on the Squad screen's buttons, for his own club and the coming opponents, and that
the game's Copy as CSV button also copy the clubs' numbers, since fixtures and the club were known by name only.

- **Fixture Copy 0.2.0** keeps copying the words on screen, and adds two columns from the game's data, "Opposition id"
  and "Club id": the club's own fixture list (this season's and last, as Loan Scout reads a club's) gives each match's
  two teams, and the opponent is the one that is not the club, matched to the rows by day. Two matches on a day, or a
  match with a team missing, get no number. When the numbers cannot be read in 6 seconds the sheet is copied without
  them and the log says why.
- **The app** reads the two columns when the sheet has them, keeps the opponent's number on its fixture and the club's
  in the settings, at the paste, and hands them to the fetches. The club's own tab is opened before its three squads
  and closed after them, and must carry the club's name.
- **Opening by name was looked at and not built.** FMRTE's search returned the right club first for every short name
  tried ("Spurs", "Man Utd", "Newport", "OL", "SH Port", "R. Madrid"), so it can be added for fixtures with no number.
- **Limits:** a youth side is no club in FMRTE's search; the league's tab still has to be open; the plugin's new
  reading was not seen in the game when this was written.

### What the review of this part found

No crash risk in the plugin, and no way for the app to close a tab it did not open. Fixed: a fixture whose opponent is
typed over kept the old opponent's number, and the wrong club would have been opened and read; a row of the sheet now
takes its number only where its venue agrees with the side the club is on in the game's match of that day (a list shown
for another team of the club's, or a date a day off, gave a row somebody else's); a failure while the numbers are read
can no longer cost the copy; the wait is 10 seconds, not 6, since the waits for single values could add up to more; a
club's number is taken from any of its fixtures; numbers are read only under their own columns.

Left: the club's own number is cleared only when the typed club name changes, so another save's number can linger until
the next paste (the tab opened must carry the club's name, so nothing is read from it); the number is kept at the
paste even when the paste is then cancelled; a youth side's number may not be a club's in FMRTE.

### Several clubs for one id (the owner's report, the same day)

"For both FC Bayern and PSG, FMRTE searches for the team ID's and both teams are the first result returned, but both
had about 4 total results and so neither team was ever clicked." A short id (915, 868) is also in other clubs' numbers
and names, and the run refused more than one Club row. Since the tab opened is checked by the id on its page, the Club
rows are now tried in FMRTE's order, three at most, and a tab that is another club's is closed again. Fixture Copy
0.2.0 was seen working in his game by then: 50 fixtures of the season carried a number, and the club's own was read.

