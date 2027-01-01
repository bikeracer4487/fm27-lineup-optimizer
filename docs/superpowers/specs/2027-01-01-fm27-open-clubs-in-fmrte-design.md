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
