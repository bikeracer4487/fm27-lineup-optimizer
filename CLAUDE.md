# CLAUDE.md

## What this project is

The FM27 lineup optimizer is a native Mac app for Football Manager 27: SwiftUI, with the selection engine in Swift, for one save on this Mac. It replaced a Python and Electron app for FM26, which was removed from the tree on 1 December 2026 and is at the tag `fm26-final`. The owner judges the work by what the app shows.

## Where the detail is

This file holds the commands and the rules. How each part works, and why, is in three notes (the command-line examples and tools are in `docs/notes/commands.md`, the list of plans in `docs/notes/plans.md`). Read the section for the area you are changing before you change it, and keep it up to date when you change a rule:

- `docs/notes/engine.md`: what the engine has built, its test counts, the command line's options, and "How the engine works": Import, Identity, Rating profiles (the goalkeeper's rating among them), the port check, Selection (the picker's current rating and bans among them), the point scale, Planning, Advisors (Elevens, Depth, Training, retraining by choice, the retrainings under way and their record, the squad plan, stay and play for the squad plan, friendlies left out of a player's matches here, stay or loan between seasons, close calls between staying and a loan with a birthday from the imports, individual training, Rest, Player Removal, young players' reach, importance, opponent's strength, game plans, Mentoring (removed), Loans, Loan record, Loan candidates (and Loan fit, which it reads clubs with), players marked to sell, the squad rated once), a season's fixtures from the game, League table, Scouting, Jadedness trend, a stall, Offers (removed), league points, Contracts and the wage range (who is worth renewing among them), training by condition band.
- `docs/notes/app.md`: the app's package, each screen (the advisor screens, Scouting, Fixtures, Match Selection and Settings in one section; then retraining by choice with the Record tab, the Squad plan tab, individual training, Mentoring (removed), Rest, League, Earlier matches, Offers (removed), the top row's areas and tabs, Loans, Loan record, Loan candidates, Contracts, Squad: Refresh from FMRTE with the snapshots, fetching opponents and the player panel), the tests' run times, which pictures were checked for each change, and the scroll check.
- `docs/notes/history.md`: every plan and change in the order built, with what the owner asked, what it showed on the real squad, and the calls that are the owner's to change. Changes built with no plan are recorded only there.

Each area in the notes is one line, some over 20,000 characters, under its own heading or opening with its name in bold. List them with `grep -noE '^ *- \*\*[^*]+\*\*|^#.*' docs/notes/engine.md` and read only the lines you need.

Each plan's closing sections list the decisions that changed during the build and the limits and small faults left. A "this design's call" or "call this plan makes" is the tool's and the owner's to change. When a change ships, add its entry to `docs/notes/history.md` and a line to `docs/notes/plans.md`, put how it works in the notes for its area, and keep this file to commands, rules and pointers.

Design and plans (`docs/superpowers/`), in the order built, each with what the owner decided and where its plan and design are: `docs/notes/plans.md`. Read it to find the plan or design for an area.

## The engine: `LineupEngine/`

A Swift package (Swift 6, macOS 26, Swift Testing, Foundation only): the domain model, the FMRTE clipboard importer, the squad book, the FM27 role catalogue and tactics, the rating core, selection, the planner and the advisors. It has no UI and reads no files itself; it is handed data. Sources are in `Sources/LineupEngine/` (`Import/`, `Model/`, `Roles/`, `Rating/`, `Selection/`, `Planner/`, `Advisors/`, `Parameters/`, `Reporting/` for every sentence, `Resources/` for the rating profiles and tables and the role and training lists), and the command line is `Sources/lineup-cli/main.swift`, with its usage at the top.

Test it with:

    cd LineupEngine && swift test

Run one suite or test with `swift test --filter <name>`. Test output must be clean: no build warnings. The suite has 2,891 tests and takes about three and a half minutes.

Running `select`, `plan`, `advise` and `scout` on the captured squad, with the commands written out, and the tools (`tools/capture_fmrte_paste.sh`, `tools/make_app_icon.sh`, `tools/lab_scoring/`, `tools/save_study/`, `tools/read_screenshot.swift`): `docs/notes/commands.md`. Tools' paths to the lab's files and the owner's save lie outside this repository, and nothing from them is committed.

Rules for the engine:

- No silent defaults. A missing column, unknown role, or blank or out-of-range value is an error that names the player and the column.
- Every tunable number for a rating or selection rule lives in `EngineParameters` or a `RatingProfile`, with an evidence label (FM27 measured, FM27 official, FM27 observation, carried over from FM26, derived) and a source. A `Parameter` keeps its value off the stack and is one pointer wide: `EngineParameters` goes down every call by value, and the engine's tests run on small stacks, so keep it small (a test holds it under 1 KB).
- Every rule gets a test where it changes an outcome and a test where it does not.
- The same inputs always give the same lineup: sums run in a fixed order.
- Errors and warnings become plain-words sentences in `Reporting/ErrorDescriptions.swift`; every `switch` over their cases is exhaustive, with no `default`.

## The app: `LineupApp/`

The Mac app: a second Swift package beside the engine, depending on it by path (Swift 6, macOS 26, SwiftUI and Observation, Swift Testing, no third-party code). Three targets:

- `LineupAppCore`: the app's state and every action, with no views. `AppModel` (observable, on the main actor, split by area into `AppModel+*.swift`) holds the state, saves each change through `Store` as versioned JSON, plans by calling the engine's `Planner` and works out the advice when it is first read after a change. Everything a screen shows that is built from data is worked out here (`*Presentation.swift`), with tests.
- `LineupAppUI`: the SwiftUI views and `Theme`. Views hold layout only.
- `LineupApp`: the few lines that start the app.

Build and test it with:

    cd LineupApp && swift build
    tools/test_app.sh                           # from the repository root: every test, in about two and a half minutes
    tools/test_app.sh --filter ScoutingTests    # one suite or test

`tools/test_app.sh` runs the tests from an optimized build kept in `LineupApp/.build/tests`; use it while working (1,627 tests). `cd LineupApp && swift test` is the unoptimized run, with the assertions an optimized build leaves out. It takes about 25 minutes (1,524 seconds on 5 December 2026, every suite running on the main actor, one test at a time), longer than a foreground command is given, so run it in the background. Run it only for the largest changes to the app (the owner's rule of 5 December 2026); for the rest, the optimized run is the last test run.

The order at the end of a change to the app, whatever its size (the owner's rule of 5 December 2026): once the optimized tests pass and the pictures have been looked at, offer to install the app (`tools/build_app.sh`) before any unoptimized run, so the owner can use it while that runs; commit and push only after the unoptimized run passes, or straight after the optimized run when there is none.

Run it:

- `cd LineupApp && swift run LineupApp --sample-data ..` opens it on the engine's captures in a temporary directory. It does not touch real data, the clipboard or FMRTE's file; its Refresh from FMRTE copies from a scripted FMRTE built from the captures.
- `cd LineupApp && swift run LineupApp --fmrte-dry-run --club <name> [--league-tab <name>] [--opponent <name>]` runs Refresh from FMRTE's copies against the real FMRTE (running, with the game loaded and its window on screen; the terminal needs the Accessibility permission) and prints each part's row count or its sentence, whether the clipboard was put back, what FMRTE showed before and after, and the time taken. It imports nothing, touches none of the app's files, reads FMRTE's settings file only to recognise the league table, and prints no row. With `--opponents-only` and `--opponent <name>` given once or more, it copies only those clubs' squads, as Fetch next opponents does, and prints the seconds at each club; an opponent given as `<name>=<id>` carries the club's unique id, so a club with no tab open is opened in FMRTE, copied and closed again, as the Loan candidates fetch does.
- `tools/build_app.sh`, from the repository root, builds `build/FM27 Lineup Optimizer.app`, checks it can load the engine's resources, closes any open copy of the app and installs the build as `/Applications/FM27 Lineup Optimizer.app`, replacing what is there; if it closed an open copy, it opens the new one. That is the real app: it reads the clipboard and `~/Library/Application Support/FMRTE27/config.json`, and saves under `~/Library/Application Support/FM27 Lineup Optimizer/`. It is signed with the owner's Apple Development certificate, named in the git-ignored `tools/signing-identity` or in `LINEUP_SIGNING_IDENTITY`, so macOS's Accessibility permission (which Refresh from FMRTE needs) survives a reinstall; with neither it signs ad hoc and says so.

Draw the screens without opening a window, from the repository root, on the test script's optimized build (a few minutes; an unoptimized run takes over ten):

    swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --pictures "$(pwd)/LineupApp/.build/pictures"

That writes a PNG of every screen and its variants, light and dark. A screen is not done until its pictures have been looked at. The pictures draw buttons as an inactive window would, and a picture does not scroll; judge the real look in the running app, and say what was not checked there. Which pictures were checked for each change is in `docs/notes/app.md`.

Scroll the screens without opening a window (about 45 seconds; run it after changing a screen that scrolls):

    swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --scroll-check

It scrolls every list of the sample's screens in the default and the smallest window and exits 0 when every list kept one length throughout, 1 naming those that changed length while only their position changed, and 3 when a position did not settle in 20 seconds.

Rules for the app:

- The engine decides; the app shows. A view never computes a rating, a reason or a rule. Sentences for errors, warnings and reasons are the engine's (`ErrorDescriptions.describe`, and the reasons on picks and omissions), shown as written. Where the engine has no sentence for something, add one to the engine.
- Every word about advice (level names, actions, verdicts, evidence notes and sentences) comes from the engine (`AdvisorText`, `PositionText`, and the reasons on the reports), shown as written. Core holds only plain labels and headings.
- The Training screen ignores a training action within half a second of the end of the last one (`AppModel.trainingActionInterval`): accepting or turning down a card moves the next card's buttons under the pointer, so a double-click would otherwise act on the next player too.
- No lazy stack (`LazyVStack`, `LazyHStack`, a `List`) holds a screen's rows: it estimates its length, and an estimate that changed at every pass froze the app (29 November 2026). A list is a plain stack in a scroll view, headings that must stay in sight use `PinnedHeadingsTable`, and the scroll check passes.
- A plain stack builds every row it holds, in sight or not, and 500 rows take seconds to draw. A list that can grow that long builds its first rows and shows the rest when asked, as the Scouting lists do (`ScoutingPresentation.rowsShownAtFirst`, 19 December 2026).
- A row of a list holds no system menu (`Picker`, `Menu`): each builds all its items when the screen is drawn. A row's menu is a field that opens the system's menu when clicked (`LeagueMenu`, `ChoiceMenu`).
- Logic for a screen lives in `LineupAppCore` with tests. If a view needs an `if` about data, that is a sign it belongs in Core.
- The look is the Tactics board in `docs/superpowers/specs/2026-11-13-fm27-app-visual-direction.md`. Its two typefaces, Bricolage Grotesque and Figtree, ship with their licences in `LineupAppUI`'s resources and are registered when the app starts. Every colour, typeface and measure comes from `Theme`; no view holds a literal colour, font name or measure.
- Nothing the owner reads is an id or a code: slots are "D L" on a token and "left back" in a sentence; fixtures are named by opponent and date.
- A file that cannot be read gives a notice and a fresh start for that file, and the unreadable file is kept aside. Nothing in a test, a picture run or a sample-data run touches `~/Library/Application Support` or the real clipboard.
- Unsaved changes to a tactic are kept in the model until saved or reverted. Only the earliest planned fixture can be confirmed. A confirmed match keeps its load on its starters in later fixtures until their squad is imported again.

## Research

`docs/Research/fm27-*.md` and `docs/Research/fm27_roles.json` are FM27; the other files in `docs/Research/` are FM26, and so is `docs/new-research/` (the old app's design research), apart from the owner's screenshots in its `loan-screens/`. Prefer FM27 evidence. Where it is silent, use the FM26 research and label it as carried over (the owner's rule: a lot carries over between game years). An attribute FM27 tested and found to have no effect is a finding, not a gap.

The owner supplies forum threads as long screenshots to be turned into research documents. The copy attached to the conversation is shrunk too small to read; the full-size file is in `~/Downloads` (`screenshot-<date>-<time>.png`). Read it with `tools/read_screenshot.swift` into the scratchpad, check every number, table and list against the image, and watch for a capture that repeats the page from the top. Keep the transcript out of the repository, since forum posts are not ours to publish: the document summarises them, quotes briefly and says what was not seen. The first was `docs/Research/fm27-progression-tier-ca-cap.md` (30 November 2026).

Every change to the app that the forum research suggests goes in `docs/notes/proposed-changes-from-research.md`, at the owner's request of 30 November 2026. Add to it with each new research document; what was decided and what is still open is at its top.

## The old FM26 app

It is not in the tree. It is at the tag `fm26-final` and on `origin/customizable-tactics`, the same commit; read a file with `git show fm26-final:<path>`.

- A source in `EngineParameters` or a `RatingProfile` that names a `.py` file "(branch customizable-tactics)" means the file there. Those strings are tested; do not reword them.
- What the old Python ran, and what it wrote but never connected, is in the design, `docs/superpowers/specs/2026-11-12-fm27-native-app-design.md`, section 7.
- The port check (`RatingConfiguration.fm26Reference`, `RatingReferenceTests`) holds the rating core to 594 cases the old Python produced. Where they came from, and where the tool that made them is now, is in `LineupEngine/Tests/LineupEngineTests/Fixtures/reference/README.md`.
- The engine-tests rating profile, the standard until 30 November 2026, is no longer a choice. Its loader stays for the tests that use it, and its numbers are the fixture `LineupEngine/Tests/LineupEngineTests/Fixtures/profiles/rating_profile_fm27.json`.

## Data and privacy

This repository is public. Player data files and app state never go in it, except test fixtures under `LineupEngine/Tests/LineupEngineTests/Fixtures/`. A research document from the owner's save may name players and give their in-game figures, and the owner's screenshots behind it may be committed with it, under `docs/new-research/` (the owner's decision of 9 December 2026: the save's players are fictional or public professionals). The first was `docs/Research/fm27-loan-playing-time-in-the-save.md`. The only thing taken from `~/Library/Application Support` is FMRTE's column layouts for the player grids and the standings grid, which the capture tool saves beside each fixture; copy nothing else from there. The old app's player files were removed from the tree at the clean-up and remain in the history, which is public. Before a push, look at every unpushed commit, not only the files at the head: a later commit does not remove what an earlier one added.

## Git

Work on branch `fm27-native`. Say why in commit messages. The rewrite stays in this repository (the owner's decision of 1 December 2026): `main` is the Mac app since that day, moved forward to `fm27-native` with no merge commit, and the repository was renamed `fm27-lineup-optimizer` (GitHub redirects the old address; the folder on this Mac keeps the name `fm26-lineup-optimizer`, because Claude Code's memory for the project is filed under the folder's path). When a piece of work is finished and pushed, move `main` forward to it the same way (`git fetch . fm27-native:main && git push origin main`); do not open a pull request unless asked. `origin/customizable-tactics` is the old app's last commit, which the tag `fm26-final` marks; do not delete the branch or the tag: the engine's sources name the branch, and the README, this file and the reference fixtures' note name the tag. Do not delete the tag `mentoring-and-contracts-final` either: it keeps the Mentoring code removed on 13 December 2026, and the notes name it.
