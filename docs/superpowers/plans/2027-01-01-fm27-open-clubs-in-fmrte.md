# Opening loan-candidate clubs in FMRTE from the app: plan

**Spec:** `docs/superpowers/specs/2027-01-01-fm27-open-clubs-in-fmrte-design.md`

**Rules:** `CLAUDE.md`'s rules for the app; nothing in a test, picture or sample run touches the real FMRTE or the
clipboard; one commit at the end, after the optimized tests and the pictures; the install is asked for first.

1. **Core: the window's two calls and the fetcher.** `FMRTEWindow.openClub(id:)` and `closeTab(at:)`, `NoFMRTE`,
   `ScriptedFMRTE` (clubs by id, what was opened and closed, faults for a club that will not open and a tab that will
   not close), `OpponentToFetch.clubID`, `RefreshFetcher`'s opponent step, `RefreshText`'s sentences. Tests in
   `OpponentsFetcherTests`: a club not open is opened, read and closed, and the tabs and the tab showing are as before;
   a club open is left open and nothing is opened; one that will not open fails alone and the rest go on; a read that
   fails still closes the tab; a tab that will not close keeps the copy with a warning; with no id the step is as it
   was.
2. **App: the Loan candidates fetch hands the ids.** `AppModel+LoanCandidates`, the line beside the buttons. Tests in
   `LoanCandidatesTests`: "Fetch all" with no club open keeps every squad and leaves FMRTE's tabs as they were.
3. **UI: the live window.** `LiveFMRTE.openClub(id:)` and `closeTab(at:)` by the spike's steps, and the dry run's
   `--opponent` taking `name=id`. Checked on the owner's running FMRTE with the dry run.
4. **Pictures, scroll check, notes, test counts; ask to install; commit, push, move `main`.**

## What the build found

- Checked against the owner's FMRTE with the dry run: Luton, open, was read and left open; Wrexham (`--opponent
  "Wrexham=741"`) was opened, read and closed in 9.0 s against 7.7 s; an unknown id gave its sentence and left the
  search closed. Each time the same 59 tabs, the same tab showing, the clipboard put back.
- The tab opened is found as the one whose removal gives the strip as it was, not taken to be the last, so no other
  tab is read or closed as the club's.
- "Fetch all" counts 9 seconds a club, 7 before.

## What the review found (1 January 2027)

A fresh reviewer read the change and found no way for it to close a tab it did not open. Fixed, each with a test that
failed first where the scripted FMRTE can show it:

- **A row left from the last search could be opened as this club's.** The field is emptied and its results waited to go
  before the id is set, and the tab opened must show the id on its page or it is closed again. On the owner's FMRTE the
  first version of this failed every club: an emptied field gives no value through Accessibility, which reads as nil.
- **Nothing stopped a run after repeated failures.** No more clubs are opened once 3 in a row would not open or 2 opened
  tabs would not close; clubs with a tab open are still read.
- **A tab left open could go unsaid**, when the read also failed or its copy was not kept. Both are now said.
- **The logic that protects the owner's tabs had no test.** Tests now open a tab that shares a name with one of his,
  move the indices between the open and the close, and close the opened tab from outside; which tab FMRTE opened is
  worked out in Core (`FMRTEText.openedTab`) with its tests.

Left as they are: the close presses the first button of the tab's row, with no identifier to match; the index of the
tab to close is found, then the strip walked again, so a tab of the owner's closed in those milliseconds could be the
one pressed; a tab that opens after the 8 seconds waited is left open and said not to have opened; an id that also
matches another club's name gives two Club rows and is refused; the readiness check does not look at the "f" key; an
open tab of another club with the bidder's name is read as the bidder's, as before, and always opening by id would end
that and the refusal of two clubs of one name; the sample's scripted FMRTE opens no club by id; the design's line
beside the buttons was not written, as that screen has no such line to change.

## Limits left

- The opponents fetches still need each club's tab open: fixtures carry names only.
- Two bidding clubs of one name are still refused.
- FMRTE's search field is left holding the last id searched for.
- An unknown id costs the 5 seconds the results are waited for.
- The button in the running app was not pressed: the fetch was run through the dry run.
