# The squad plan: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Squad plan tab under Training that forecasts the two elevens of one or two seasons on and lists who should start learning which position now.

**Architecture:** A new engine advisor, `SquadPlan`, forecasts each staying player's ability, rates him at every slot as he is and as a natural, and solves the two elevens once with a price on learning. The app works the report out when the tab first reads it, keeps it in the advice's cache by horizon, and starts a step through the action that already starts a retraining tied to a slot.

**Tech Stack:** Swift 6, SwiftUI, Swift Testing; no third-party code.

**Spec:** `docs/superpowers/specs/2026-12-20-fm27-squad-plan-design.md`. Read it whole before any task: it holds the rules, and this plan holds the names and the tests.

## Global constraints

- Sentences are the engine's (`AdvisorText`); plain labels and headings are Core's; views hold layout only, with measures from `Theme`.
- No silent defaults: a player without Professionalism, Ambition or Determination, or without a familiarity the tactic uses, is the engine's error naming him and the column.
- The new number lives in `EngineParameters` with its evidence label and source; `EngineParameters` stays under 1 KB.
- The same inputs give the same plan: players in key order, sums in a fixed order.
- Training files saved before this read unchanged (no turned-down list).
- No lazy stacks, no system menu in a row, no build warnings. Training actions go through `trainingAction` (half-second guard).
- Nothing on this screen ends a retraining except Start replacing another of the same player.
- Work on `fm27-native`; commit after each task; push only at the end, after the owner has been offered the install.

## Review focus

1. Fewer staying players than places (one goalkeeper, or under 22 players): a place with nobody is empty in the report and a dash on the screen, with no error (Tasks 2 and 5).
2. A reach estimate shorter than the horizon (a player of 26 at two seasons) holds its last season, and a player of 29 at two seasons takes one season's fall from 30 (Task 1).
3. The tactic changes: a turned-down slot or a retraining's chosen slot the tactic no longer has is ignored, kept in the file, and raises nothing (Tasks 2 and 4).
4. A player without Professionalism makes the plan fail with the engine's sentence on this tab only; Retraining, Record and Individual still show (Task 4).
5. Start pressed twice within half a second acts once, although the next card has moved under the pointer; two players of one name keep apart in a fixed order (Tasks 2 and 4).

### Task 1: The future squad and the forecast

**Files:** create `LineupEngine/Sources/LineupEngine/Advisors/SquadPlan.swift`; modify `Advisors/Development.swift` (`scaled` loses `private`), `Parameters/EngineParameters.swift`, `Selection/FitnessModel.swift` (the parameter's check); test `LineupEngineTests/SquadPlanForecastTests.swift`.

**Produces:**

    EngineParameters.squadPlanLearningPrice: Parameter<Double>   // 1.0, .derived, source: this design's call of 20 December 2026, no test behind it
    public enum SquadPlan {
        public static let seasonsOffered = [1, 2]
        /// Scouting.going handed only the marks to sell.
        public static func going(players: [Player], ownClub: String?, marks: [PlayerID: SaleMark],
                                 advisedToLeave: Set<PlayerID>, notBeingRenewed: Set<PlayerID>) -> [Going]
        static func abilityThen(_ player: Player, seasons: Int, growth: GrowthContext,
                                parameters: EngineParameters) throws -> Double
        static func ratingThen(_ rating: Double, of player: Player, abilityThen: Double,
                               parameters: EngineParameters) -> Double   // Development.scaled
    }

- [ ] Failing tests:
  - `going`: loaned in, marked to sell, advised to leave and not being renewed are each going; marked to loan out alone is not; marked to loan out and advised to leave is going as `.advisedToLeave`; marked to loan out and not being renewed is going as `.notBeingRenewed`; loaned out is not.
  - `abilityThen`: a player of 19 with room equals `Reach.estimate(...).bySeason[1]` at one season and `[2]` at two; a stalled player keeps his ability; a player of 26 at two seasons equals `bySeason.last`; a player of 28 keeps his ability at both; a player of 29 loses 0 at one season and 3 at two; a player of 31 loses 3 then 3 + 6; a player of 35 with ability 5 is 0, not below; a player without Professionalism throws `RatingError.missingAttribute`.
  - `ratingThen`: rating 150 at ability 100 taken to 110 with offset 90 is 150 × 200 ÷ 190; equal abilities give the rating unchanged.
  - `FitnessModel.problems(in:)` names a negative `squadPlanLearningPrice`; 0 is allowed.
  - `MemoryLayout<EngineParameters>.size` test still passes.
- [ ] `swift test --filter SquadPlanForecastTests`; see them fail. Implement. See them pass. Commit.

### Task 2: The solve, the steps and the report

**Files:** modify `Advisors/SquadPlan.swift`; test `LineupEngineTests/SquadPlanTests.swift`. Build test squads as `RetrainingOptionsTests` does.

**Consumes:** Task 1; `RetrainingWorth.natural`, `RatingEngine.ratingIfNatural`, `AssignmentSolver.maximise`, `Training.weeksToSolid`, `IndividualTraining.elevenSlotLearning`, `Tactic.assignments`.

**Produces:**

    public struct SquadPlanChoice: Hashable, Codable, Sendable { public let player: PlayerID; public let slot: SlotID }
    public enum SquadPlanEleven: Equatable, Sendable { case first, second }
    public enum SquadPlanStepKind: Equatable, Sendable { case startNow, underWay, whenBack }
    public struct SquadPlanPlace: Equatable, Sendable {
        slot: SlotID; player: PlayerID; name: String; ageThen: Int; ratingThen: Double
        learns: Bool          // he has a step
        isOnLoan: Bool        // out on loan today
    }
    public struct SquadPlanHolder: Equatable, Sendable { name: String; ratingThen: Double?; going: GoingReason? }
    public struct SquadPlanStep: Equatable, Sendable {
        kind: SquadPlanStepKind; choice: SquadPlanChoice; name: String; age: Int; ageThen: Int; eleven: SquadPlanEleven
        position: Position; familiarity: Int   // what he learns next, and his rating there today
        after: Position?                       // the slot's other position, when he is under 20 there too
        ratingIfNaturalNow: Double; ratingThen: Double
        holder: SquadPlanHolder?               // nil when he holds the place today, or nobody does
        firstElevenGain: Double; secondElevenGain: Double
        weeks: Int?; weeksBasis: WeeksBasis?
        replaces: Position?                    // a retraining of another position that Start would end
        tiesRetraining: Bool                   // he is already learning `position`; Start ties it to this slot
        cautions: [String]
    }
    public struct SquadPlanLeftOut: Equatable, Sendable { player: PlayerID; name: String; going: GoingReason? }
    public struct SquadPlanReport: Equatable, Sendable {
        tactic: String; seasons: Int
        first: [SquadPlanPlace]; second: [SquadPlanPlace]   // the tactic's slot order; a slot with nobody is absent
        steps: [SquadPlanStep]                              // largest gain, then first eleven, then name, then key
        leftOut: [SquadPlanLeftOut]                         // today's first eleven, then second, in slot order
        notes: [String]
        facilitiesAssumed: Bool
    }
    extension SquadPlan {
        public static func report(tactic: Tactic, players: [Player], ownClub: String?, seasons: Int, going: [Going],
                                  elevens: ElevensReport, accepted: [Retraining], turnedDown: Set<SquadPlanChoice>,
                                  paces: RetrainingPaces, growth: GrowthContext, catalog: RoleCatalog,
                                  profile: RatingProfile, parameters: EngineParameters) throws -> SquadPlanReport
    }

`seasons` outside `seasonsOffered` is a `precondition`, as `GrowthContext` treats a facilities level. The gain's second solve changes only that player's values at the slot and those the same to play; nobody is rated again.

- [ ] Failing tests, each rule once where it changes the plan and once where it does not:
  - Growth: a prospect who rates under the first choice today is first eleven at two seasons and second at one; with potential equal to ability he is in neither.
  - Decline: a first choice of 33 is passed at two seasons by a player of 27 he beats today; at 29 he is not.
  - Price: with two players each natural at the other's better slot, a swap worth 0.6 in total is not planned and both are placed as they are with no step; worth 3.0 it is planned, with two steps; with `squadPlanLearningPrice` 0 the 0.6 swap is planned.
  - A pair: retraining A alone and B alone each gain nothing, both together gain; both are steps.
  - Going: a player `going` holds no place, whatever his rating; today's holder who is going appears in the step's `holder` with his reason and in `leftOut`.
  - Loaned out: he is placed, `isOnLoan`, and his step is `.whenBack`.
  - Under way: a retraining with no chosen slot counts him natural at its position; one with a chosen slot, natural at both of that slot's positions; a chosen slot the tactic no longer has counts as its position only.
  - Step kind: learning the next position tied to the step's slot, or to a slot the same to play, is `.underWay`; learning it with no slot or another slot is `.startNow` with `tiesRetraining`; learning another position is `.startNow` with `replaces`.
  - Gain: a step's two gains are equal before and after its retraining is accepted with the slot; barring one centre-back slot of two the same to play does not make the gain 0.
  - Turned down: the choice, and its twin slot, give no step; he may be planned at a slot that is not the same to play; a turned-down slot the tactic lacks changes nothing.
  - Goalkeepers: an outfield player is never planned in goal, nor a goalkeeper outfield.
  - In Possession first: under 20 at both, `position` is the In Possession one and `after` the other; natural In Possession, `position` is the Out of Possession one and `after` nil.
  - Weeks and cautions: a player at 14 has `weeks` nil and no time caution; weeks above 52 at one season carry the caution and at two do not; a measured pace of nothing carries it; under 10 carries `mayNeverBeNatural`; low Versatility and `learnElevenSlotFirst` as on a suggestion.
  - Left out: a second-eleven player of today in neither future eleven has `going` nil.
  - Review focus 1: a squad with one goalkeeper has no goalkeeper place in `second`; a squad of 15 fills the first eleven and four places.
  - Review focus 5: two players of one name and equal ratings come out in key order.
  - The players handed in reversed give an equal report.
- [ ] `swift test --filter SquadPlanTests`; see them fail. Implement. See them pass. Commit.

### Task 3: The sentences and the command line

**Files:** create `Reporting/AdvisorText+SquadPlan.swift`; modify `Advisors/SquadPlan.swift` (the report's `notes` and each step's cautions use the sentences), `Sources/lineup-cli/main.swift`; test `LineupEngineTests/SquadPlanTextTests.swift`.

**Produces:**

    AdvisorText.squadPlanStepLines(_ step: SquadPlanStep, seasons: Int) -> [String]
        // the place ("first eleven at left wing-back"); what to learn, his rating there and the weeks; his rating as a
        // natural today and then, with the holder's rating then or why he is going; what each eleven gains; what Start
        // replaces or ties; that the other position follows
    AdvisorText.squadPlanNotes(seasons: Int, facilitiesAssumed: Bool) -> [String]   // the spec's "notes said once"
    AdvisorText.squadPlanMayNotFit(seasons: Int) -> String
    AdvisorText.squadPlanLeftOut(_: SquadPlanLeftOut, seasons: Int) -> String
    AdvisorText.squadPlanNothingToLearn(seasons: Int) -> String
    AdvisorText.squadPlanTurnedDown(name: String, slot: SlotID) -> String
    AdvisorText.squadPlanHorizon(seasons: Int) -> String          // "in one season", "in two seasons"

Slots are spoken with `PositionText.plain`; no id or code reaches a sentence. `advise` prints the plan for two seasons after its other parts, with `going` from `SquadPlan.going` (no marks on the command line).

- [ ] Failing tests: each function's exact sentence for one and for two seasons; a holder who is going reads his reason and no rating; a step with `tiesRetraining` says the date and readings are kept; a step with `replaces` names the position; `after` adds the line; no sentence holds a `SlotID` raw value.
- [ ] See them fail, implement, see them pass. Run `advise` on the captured squad (`docs/notes/commands.md`) and read the plan it prints. Run the whole engine suite (`cd LineupEngine && swift test`): no warnings. Commit.

### Task 4: The app's state, sheet and actions

**Files:** modify `StoredTypes.swift` (`TrainingState.planTurnedDown: Set<SquadPlanChoice>`, read with `decodeIfPresent`, and `forgetUnusedNames` keeps the names of its players), `AdviceState.swift` (`TrainingView.squadPlan`, title "Squad plan"; `AdviceCache.squadPlan: [Int: SquadPlanState]`), `Area.swift` (`AreaTab.squadPlan`; Training's tabs are retraining, squadPlan, record, individual), `Navigation.swift` (`squadPlanSeasons = 2`, kept while the app is open), `ChosenTrainingPresentation.swift` (the body of `trainAtChosenSlot` moves to `startRetraining(of:at:)`, which both callers use inside `trainingAction`), every place that empties `adviceCache?.retrainingOptions` or `scoutingNeeds` (empties `squadPlan` too); create `SquadPlanPresentation.swift`, `AppModel+SquadPlan.swift`; tests `SquadPlanSheetTests.swift`, additions to `TrainingStateTests`, `ChosenTrainingTests` (unchanged behaviour).

**Produces:**

    public enum SquadPlanState: Equatable, Sendable { case notReady(AdviceState), failed([String]), ready(SquadPlanReport) }
    AppModel.squadPlan: SquadPlanState                   // for navigation.squadPlanSeasons; primary tactic
    AppModel.squadPlanSheet: SquadPlanSheet              // parts in order: notes, startNow, underWay, whenBack, elevens, leftOut, turnedDown; an empty part is absent
    AppModel.showSquadPlan(seasons: Int)
    AppModel.startPlanStep(_ choice: SquadPlanChoice)    // .startNow only
    AppModel.turnDownPlanStep(_ choice: SquadPlanChoice) // .startNow and .whenBack
    AppModel.allowPlanStepAgain(_ choice: SquadPlanChoice)
    SquadPlanSheet.Card { choice; title ("Fabrizio Beltrame, 19"); lines: [String]; cautions: [String]; canStart, canTurnDown: Bool }
    SquadPlanSheet.Row  { place ("D L" token); first, second: Cell? }   // Cell: name, age then, rating then, learns, isOnLoan

- [ ] Failing tests:
  - A training file without the key opens with an empty list; one with it round-trips; a turned-down player's name survives `forgetUnusedNames`.
  - The sheet on the sample: parts in order, an empty part absent, cards in the report's order, `canStart` only on start-now cards, `canTurnDown` on start-now and when-back cards, none on under-way ones; ratings formatted as the Retraining table formats them; a place with nobody is a nil cell.
  - `showSquadPlan(seasons: 1)` changes the report; each horizon is worked out once until a change (`timesSquadPlanWorkedOut`).
  - Start: accepts with the slot and the next position; ends another position's retraining as past; ties a retraining of the same position keeping `acceptedOn` and readings; the card is then under way with equal gains; a second press within half a second does nothing (review focus 5).
  - Two positions: once an import shows him at 20 at the In Possession position, his card is to start now for the Out of Possession one, and Start moves his retraining to it with the slot kept.
  - Not him: the step goes, the plan is worked out again, the choice is listed under Turned down with the engine's sentence; Allow again brings it back; both survive a relaunch.
  - A mark to sell, a "Not renewing" on Contracts and a new import each change the plan when next read.
  - Review focus 3: the primary tactic changed to one without the stored slot shows the plan with no error and keeps the stored choice.
  - Review focus 4: a player without Professionalism gives `.failed` with the engine's sentence here while `retrainingOptions` is `.ready`.
- [ ] `tools/test_app.sh --filter SquadPlan`, then the suites touched; see them fail. Implement. See them pass. Commit.

### Task 5: The screen, the sample and the pictures

**Files:** create `LineupAppUI/Advice/SquadPlanTab.swift`; modify `Advice/TrainingScreen.swift` (the case), `Theme.swift` as needed, `ScreenPictures.swift` and `LineupApp/Sources/LineupApp/main.swift` (the pictures), `ScrollCheck.swift` if tabs are listed there, the sample data (`SampleData*.swift`) so its plan has a card to start, one under way, one for when he is back and one turned down; test `SampleSquadPlanTests.swift`.

**Consumes:** Task 4's sheet and actions. Cards follow `RetrainingCard`; the elevens table is a plain stack of eleven rows, with a dash for a nil cell; the switch is drawn as the Loan record's switch between its two measures is.

- [ ] Failing test: the sample's two-season sheet has every part, and its one-season sheet differs from it.
- [ ] See it fail, set the sample, see it pass. Build the view.
- [ ] `tools/test_app.sh`: every test passes.
- [ ] Draw the pictures (command in `CLAUDE.md`), adding the tab in two seasons and in one, light and dark. Look at them at the default and the smallest window: every part, no clipped line, the marks legible.
- [ ] Run the scroll check: exit 0.
- [ ] Commit.

### Task 6: The owner's squad, the notes and the hand-over

- [ ] Work the plan out on the owner's squad at a learning price of 0.5, 1.0 and 2.0 and at each horizon, as earlier changes were tried on it; write down the number of steps and the names in each. Nothing from his files is committed beyond what `docs/notes/history.md` already holds of such trials.
- [ ] Update `docs/notes/engine.md` (an area "The squad plan" under Advisors), `app.md` (the tab, the pictures checked, what was not checked in the running app), `history.md` (what the owner asked, the calls that are his to change, the trial's numbers), `plans.md` (a line), and the test counts and the seventeen-to-eighteen tabs in `CLAUDE.md` and the notes.
- [ ] Commit. Offer the install (`tools/build_app.sh`). This is a new screen and a new saved field, so run the unoptimized app tests in the background (`cd LineupApp && swift test`, about 25 minutes) after the offer. When they pass, look at every unpushed commit, push `fm27-native`, and move `main` forward (`git fetch . fm27-native:main && git push origin main`).
