# The engine's command line on the captured squad, and the tools

Moved word for word from `CLAUDE.md` on 5 December 2026. The command line's options are in `docs/notes/engine.md`, "The command line's options".

Try it on the captured squad. `select` prints the lineup with reasons; `--profile` picks the rating profile: `fm27` the standard (the four-tactic profile since 30 November 2026; `four-tactic` names the same one), `carried-over`, and, for `select` only, `both` (the standard and carried-over, compared, with the ratings that move most):

    cd LineupEngine && swift run -q lineup-cli select \
      --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
      --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
      --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
      --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City"

Plan the next five fixtures (`--saving 0` turns off saving players for bigger fixtures, `--development 0` the favour to young players):

    cd LineupEngine && swift run -q lineup-cli plan \
      --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
      --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
      --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
      --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
      --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures.json \
      --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13

Run every advisor:

    cd LineupEngine && swift run -q lineup-cli advise \
      --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
      --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
      --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
      --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
      --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures-with-competitions.json \
      --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13

`advise` also takes `--league-situation`, `--league-table` with `--league-format`, and (with `plan`) `--fitness-readings`; what each does, and the sample files to try them with, are in `docs/notes/engine.md`, "The command line's options".

Judge players pasted from FMRTE's search grid (`--candidates` is a saved paste, here the captured search of 109 players at other clubs; the captured U21 is the owner's own, so it is left out whole as candidates):

    cd LineupEngine && swift run -q lineup-cli scout \
      --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
      --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
      --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
      --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
      --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures-with-competitions.json \
      --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13 \
      --candidates Tests/LineupEngineTests/Fixtures/captures/scouting-search.tsv

Tools:

- `tools/capture_fmrte_paste.sh <name>` saves the clipboard and FMRTE's column layouts for the player grids and the standings grids (those with both a `TeamName` and a `Points` column) as a test fixture; `--list-grids` lists the grids it would save and writes nothing. It has not yet been run on a standings paste: `league-table` was rebuilt from the design's appendix, and a real capture should replace it. How each capture was taken: `LineupEngine/Tests/LineupEngineTests/Fixtures/captures/README.md`.
- `tools/make_app_icon.sh` rebuilds the app's icon from its source artwork.
- `tools/lab_scoring/` sets the app's rating against a FM27 Match Lab study (numpy for the scripts). Study 38: `swift run -q lab-scoring <the lab's squads.json> <pieces.json>` rates every player of the lab's squads in every slot with the app's profiles, and `python3 fit.py <pieces.json> <the lab's run folder>` fits the results on those ratings. Study 40: `swift run -c release -q lab-scoring study40 <the lab's run folder> <an output folder>` rates every configuration with the standard profile, and `python3 fit40.py <that folder>` (how well the rating follows the results), `cells40.py` (the multiplier the profile applies at each position, and the best value for a cell) and `worth40.py` (league points a level at the app's positions) read it. Study 42: `lab-scoring study42 <the lab's run folder> <an output folder>` and `python3 fit42.py <that folder>` (the rating and the familiarity cost's size, with men and roles drawn). Study 51: `lab-scoring study51 <the lab's run folder> <an output folder>` and `python3 fit51.py <that folder>` (the results on the rating with one slope for the striker slots and one for the other forward slots). The lab's files are private to the lab: every path lies outside this repository and nothing from them is committed.
- `tools/save_study/` sets the engine's fitness forecast against the snapshots the app keeps of every import (`snapshots/` beside the app's files) and the study's four hand-written files (`schedules.json`, `matches.json`, `bands.json`, `events.json`, kept in `study/` beside them; their shapes are in `Sources/SaveStudy/StudyFiles.swift`). From `tools/save_study`: `swift run -q save-study check <the app's data folder> <the study folder> <from day> <to day>` names what would spoil the study (a day with no refresh, a date used twice, a match with no refresh after it, a day with no schedule, a name that is no player's); `swift run -q save-study intervals <the app's data folder> <the study folder> <an output folder> [--no-schedules] [--allow-missing-matches]` writes one row for each pair of a player's consecutive readings, with the engine's forecast beside what happened, and stops at a day with no schedule or a match the files do not hold unless told not to; `python3 fit.py <that folder>` prints the fits (numpy; `--self-test` checks them on made-up rows); `backfill` writes the snapshots of an import made before the app kept them. Test it with `cd tools/save_study && swift test` (71 tests). Every path lies outside this repository and nothing from them is committed: the snapshots are the owner's save.
- `swift tools/read_screenshot.swift <image> <out-dir>` reads the text of a long screenshot with the Vision framework (`text.txt`, each line with its y and x in pixels) and cuts it into half-size tiles (`tile-NN.png`) to check it by eye. OCR can misread numbers and tables: check every figure taken from it against the image.
