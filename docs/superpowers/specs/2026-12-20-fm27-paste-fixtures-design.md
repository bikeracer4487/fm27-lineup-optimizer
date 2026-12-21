# Paste a season's fixtures from the game: design

20 December 2026. Approved by the owner the same day. Plan: `docs/superpowers/plans/2026-12-20-fm27-paste-fixtures.md`.

## Why

FM adds and moves matches during a season: the Champions League's dates arrive, league matches are rescheduled around
them, friendlies are cancelled. Today each change is made in the app by hand. The owner wants to copy the season from
FM's Fixture Schedule with one button and paste it into the app's Fixtures screen, which brings its fixtures up to date.

Two parts, joined only by the text on the clipboard: a small FM27 plugin (kept with the other plugins, outside this
repository) and a paste on the app's Fixtures screen.

## Approaches

1. **Review, then apply (the owner's choice, 20 December 2026).** The paste lists what it would add, move, change and
   remove; nothing changes until Apply. One click more, and an incomplete paste cannot quietly delete fixtures.
2. Apply at once, with Undo. A click fewer, but a bad paste replans the matches before it is noticed.
3. A file the plugin writes and the app picks up. No clipboard step, but it ties the app to the game's folder, and
   the review would still be wanted.

## The text

As the owner asked: the season on display, played and upcoming, as CSV with a heading line.

    Date,Opposition,Venue,Competition
    Sat 20 Aug 2033,Southampton,Away,Premier League
    Sun 8 Aug 2032,Spurs,Neutral,English Community Shield

The date, opposition and competition are as FM shows them, the opposition without the number in brackets. H, A and N
are written Home, Away and Neutral. A value holding a comma or a quotation mark is quoted.

## The plugin: Fixture Copy

- A "Copy as CSV" button on the Fixture Schedule screen, built the way Loan Offers builds its button. It changes nothing in the game.
- FM's table (`StreamedTable`, over `StreamedListView`) draws only the rows in view, but gives its row count
  (`ListItemCount`) and any row's item (`TryGetItemFromView`). The plugin reads the rows from the table's data. If the
  data does not give the four values, it scrolls the table through and reads the drawn rows, then puts the scroll back.
- It copies only when it has read every row the table says it has. The button then says how many ("Copied 48
  matches"); otherwise it says "Not copied", leaves the clipboard alone, and the log says why.
- Not known until it is tried in the game: which of the two ways of reading works, and whether an active Filter can be
  seen. If it can, the button does not copy while one is on; if not, the app's review is the safeguard.

## The app: Paste fixtures

A "Paste fixtures" button beside "Add fixture", and on the empty screen. It opens a review on the board:

    Season 2033/34, from the game
    2 added     Tue 6 Sep   Benfica (away), Champions League ...
    1 moved     Man Utd (away), League: Sat 3 Sep to Sun 4 Sep
    1 removed   Sat 24 Sep  Liverpool (home), Friendly
    [Apply]  [Cancel]

Rules:

- **Season.** 1 June up to, not including, the next 1 June, worked out from the pasted dates (the owner's range).
  Fixtures outside it are not touched. A paste spanning two seasons is refused.
- **Protected.** A fixture with a confirmed lineup is never changed or removed. If the paste disagrees with one from
  today on, the review says so. Pasted matches before today in the game are not added, and a fixture before today is
  never removed.
- **Matching.** First the same date and opponent; then the same opponent, competition and venue, nearest dates first.
  Opponents are compared by the engine's normalised names.
- **Moved or changed.** Date, venue and competition are taken from the paste. Importance, tactic, opponent strength,
  squad reading, bans and hand-picked or ruled-out players stay. A match before today with no confirmed lineup that the
  paste dates from today on was postponed, so it is moved.
- **Added.** With the importance the app suggests, the primary tactic, and opponent strength not set.
- **Removed.** From today on, in the season, not confirmed and not in the paste, friendly or not.
- **Competition.** The club's league (the league table tab's name in Settings) is League. A name starting "UEFA
  Champions League", "UEFA Europa League" or "UEFA Conference League" is that competition. One starting "English FA Cup",
  "Carabao Cup" or "English Community Shield" is Cup, as the owner has them now, whatever round follows the name. "Friendly" is Friendly. Any other name is
  left Not set, or as it was on a fixture already saved, and the review names it. The Europa and Conference League
  names have not been seen in the game.
- **Venue.** Neutral (a ground belonging to neither side: the Community Shield and the FA Cup and Champions League
  finals, the owner says) is saved as Not set, as those matches are now.
- **Refusals.** An empty clipboard, a wrong heading, or a row with an unreadable date or venue or a blank value
  refuses the whole paste in a plain sentence naming the row. A paste that changes nothing says so.
- **Apply** makes every change in one save and one replan. If the fixtures, the confirmed lineups or today in the game
  have changed since the paste, the review is worked out again first.

Reading the text, the competition names and the sentences are the engine's; matching and the review's rows are in
`LineupAppCore`, with tests; the view holds layout only.

## Not included

Results, kick-off times, other clubs' schedules, more than one season at a time, pasting without review.

## Calls this design makes, the owner's to change

The names "Copy as CSV", "Paste fixtures" and "Fixture Copy"; removing any missing match, not only friendlies; the
suggested importance for new matches; an unknown competition left Not set and not refused.

## Checking

- Plugin: the CSV writing and row checks are tested outside the game; the button and the reading need a run in the game.
- App: a test for each rule where it changes an outcome and where it does not, the optimized test run, the pictures
  and the scroll check. Then the install is offered, before any commit of the app's change.
