# Growing Young Players to Sell Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A young player who will not make the team but is still growing 5 or more a season is kept (or loaned) to grow for a sale instead of being advised to sell, Contracts recommends renewing him, and the planner gives him no extra minutes.

**Architecture:** One engine test, `Removal.isGrowingToSell(_:rules:)`, read from a player's outlook, is used by Player Removal (reach points set aside, worth-developing path, "to sell" words), the Loans advice (considered, own heading), Contracts (recommended, sale-value line) and the planner's successor favour (passed over). The app shows the engine's new words through its existing rows; Contracts gains one line.

**Tech Stack:** Swift 6, Swift Testing, SwiftUI (macOS 26); packages `LineupEngine/` and `LineupApp/`.

**Spec:** `docs/superpowers/specs/2026-12-15-fm27-growing-to-sell-design.md`

## Global Constraints

- The line is `LoanOutRules.developingGrowthFrom` (5.0), compared with `LoanOut.growthNoise` as `LoanOut.judgement(growth:rules:)` compares it. No new parameter.
- The growth read is the outlook's `estimate.nextSeasonGrowth` (the same figure `LoanOut.nextSeasonGrowth` returns for a player with an outlook), so all four users agree.
- Both reach levels count: `.couldBeCover` and `.markedlyLower`, and only when `Removal.isWorthDeveloping(outlook)` is false.
- Growth in a sentence is rounded down to one decimal, as `loanJudgementLine` does it.
- Every `switch` stays exhaustive with no `default`. Every sentence lives in `AdvisorText`; views hold layout only; logic for a screen lives in `LineupAppCore` with tests.
- Engine test output has no build warnings. Each rule has a test where it changes an outcome and one where it does not.
- Exact copy (the owner's to change later):
  - reach line suffix: `"<reach line>: not counted against him while he grows about <g> a season, to sell later"`
  - action names: `.develop` → `"Keep and develop to sell"`, `.loanForMatches` → `"Loan out to grow for a sale"`; other actions keep today's names.
  - whys (prefix `P` = `"He is growing about <g> a season and will not make your team: "`):
    - `.develop` `.youthContract`: `P + "keep him growing to sell. He is too young to be loaned out on a youth contract."`
    - `.develop` `.stayingBetter`: `P + "keep him growing to sell. Staying is better for his growth: see Loans."`
    - `.develop` `.shortContract`: `P + "keep him growing to sell. Renew his contract before a loan."`
    - `.loanForMatches`: `P + "a loan gives him the matches to grow before a sale. See Loans for where and on what terms."`
    - `.monitor` `.neededForCover`: today's worth-developing sentence, `"He is needed as cover here, so a loan would leave the squad short."`
    - `.play`: today's sentence for a player not worth developing (unchanged).
  - Loans heading: `"Loan him out to grow him for a sale: " + ("England only" | "abroad allowed")`
  - Contracts line: `"Still growing about <g> a season: renew to keep his sale value up, since a contract with under 450 days left cuts his value."`

## Review Focus

- A player growing to sell whose other points alone reach high: still sold (Task 1 test `growingToSellWithOtherFaultsIsStillSold`).
- Growth exactly 5.0 after floating-point products, and 4.9: in and out (Task 1 test `theLineIsFiveWithRoundingNoise`).
- A player worth developing: advice, words and Loans heading byte-for-byte unchanged (Task 1 `aPlayerWorthDevelopingIsUnchanged`, Task 2 `theDevelopHeadingIsUnchanged`).
- A player growing to sell who is in an eleven and getting his matches: kept to play, with no "to sell" label (Task 1 `growingToSellGettingMatchesIsKeptToPlay`).
- A player growing to sell whom the owner marked to sell: Contracts still does not recommend him (Task 3 `markedToSellStillWins`).

---

### Task 1: Player Removal keeps a player growing to sell

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift` (`RemovalAdvice`, `advice(for:…)`, `youngAction`, new `isGrowingToSell`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText.swift` (`name(for:)`, `why`), `Reporting/AdvisorText+Development.swift` (`whyDevelop`, `whyLoanForMatches`, `whyWatch` callers, `growthFigure`), `Reporting/AdvisorText+Loans.swift` (`loanJudgementLine` uses `growthFigure`)
- Test: `LineupEngine/Tests/LineupEngineTests/RemovalTests.swift`, `AdvisorTextTests.swift`

**Interfaces:**
- Produces:
  - `static func Removal.isGrowingToSell(_ outlook: Outlook, rules: LoanOutRules) -> Bool` (internal; `public` if the app needs it, it should not)
  - `RemovalAdvice.growingToSell: Double?`: his growth over the next season when he is growing to sell, else nil.
  - `public static func AdvisorText.name(for advice: RemovalAdvice) -> String`: `name(advice.action)` except the two "to sell" names.
  - `static func AdvisorText.growthFigure(_ growth: Double) -> String`: one decimal, rounded down with `LoanOut.growthNoise`, as `loanJudgementLine` does today (which now calls it).

- [ ] **Step 1: Write the failing tests** in `RemovalTests` (reuse the suite's helpers for a young player, an outlook at a level, and a report; set growth through potential and Professionalism as the existing outlook tests do):
  - `aPlayerGrowingToSellIsNotSold`: a Brendan-like player (16, ability 77, potential 114, Professionalism 15, youth contract, U18, 23 months left, reach `.markedlyLower`) that is `.sell` with the rule off (growth under 5 via potential = ability + 2) is `.develop` with `keepReason == .youthContract`, `growingToSell != nil`, the reach line's points 0 and its text ending `": not counted against him while he grows about \(g) a season, to sell later"`, and he is not in `advisedToLeave`.
  - `coverLevelCountsToo`: the same at `.couldBeCover`.
  - `theLineIsFiveWithRoundingNoise`: `isGrowingToSell` true at growth 5.0 (and at `5.0 - 1e-12`), false at 4.9.
  - `growingToSellWithOtherFaultsIsStillSold`: growing to sell, with Temperament and Controversy points that reach high on their own → `.sell`, `growingToSell != nil` still set (the line still reads "not counted").
  - `aPlayerWorthDevelopingIsUnchanged`: a `.couldMakeSecond` player with growth 9 gives the same advice as before (`growingToSell == nil`, same action, why and reasons).
  - `growingToSellGettingMatchesIsKeptToPlay`: in the second eleven with enough starts → `.play`, `AdvisorText.name(for:) == "Keep and play"`.
  - `growingToSellFollowsTheWorthDevelopingOrder`: needed for cover → `.monitor`/`.neededForCover`; Loans not loaning → `.develop`/`.stayingBetter`; short contract with a loan → `.develop`/`.shortContract`; otherwise `.loanForMatches`.
  - In `AdvisorTextTests`: `theGrowingToSellWords` asserts `name(for:)` for develop and loanForMatches, and each why in Global Constraints with g = 9.4.

- [ ] **Step 2: Run and see them fail**

Run: `cd LineupEngine && swift test --filter "RemovalTests|AdvisorTextTests"`
Expected: FAIL (`isGrowingToSell`, `growingToSell`, `name(for:)` not defined).

- [ ] **Step 3: Implement**
  - `isGrowingToSell`: `!isWorthDeveloping(outlook) && outlook.estimate.nextSeasonGrowth + LoanOut.growthNoise >= rules.developingGrowthFrom.value`.
  - In `advice(for:…)`: when growing to sell and the reach line is used, add it with 0 points and the suffix; append `parameters.loanOutRules.value.developingGrowthFrom.evidence` to the evidence. Leave the place-versus-reach choice as it is (with the reach line at 0, the place line wins only when it is 0 or less, which is today's tie rule).
  - In `youngAction`: take the worth-developing path when `isWorthDeveloping(outlook) || growingToSell`.
  - `why(_:for:)` and `whyWatch` read `advice.growingToSell` for the sentences above; `whyWatch` gets `isWorthDeveloping: true` for a player growing to sell.

- [ ] **Step 4: Run the tests and see them pass**

Run: `cd LineupEngine && swift test --filter "RemovalTests|AdvisorTextTests|LoanOutTextTests"`
Expected: PASS. Then run the whole engine suite (`swift test`, about three minutes). Any existing test whose young player now counts as growing to sell is updated to what the design says, and listed for the history entry.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine/Sources/LineupEngine/Advisors/Removal.swift LineupEngine/Sources/LineupEngine/Reporting LineupEngine/Tests/LineupEngineTests
git commit -m "Player Removal: a young player growing to sell is kept to grow, not sold"
```

### Task 2: The Loans advice considers a player growing to sell

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (`LoanOutProspect`, `LoanOutAdvice`, `placement`), `Reporting/AdvisorText+Loans.swift` (`loanHeading`, its caller in `loanLines`)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanOutTests.swift`, `LoanOutTextTests.swift`, `LoanOutRemovalTests.swift`

**Interfaces:**
- Consumes: `Removal.isGrowingToSell(_:rules:)` (Task 1).
- Produces:
  - `LoanOutProspect.growingToSell: Bool` (a memberwise init parameter with default `false`; the outlook init becomes `init(outlook: Outlook?, nextSeasonGrowth: Double, rules: LoanOutRules)` and sets it from `isGrowingToSell`; update its callers in `Removal.report` and Loan fit).
  - `LoanOutAdvice.growingToSell: Bool`.
  - `public static func AdvisorText.loanHeading(englandOnly: Bool, growingToSell: Bool) -> String`.

- [ ] **Step 1: Write the failing tests**
  - `LoanOutTests.aPlayerGrowingToSellIsConsidered`: a prospect with `worthDeveloping: false, growingToSell: true` gets `.advice` (not `.notConsidered(.notWorthDeveloping)`), judged `.developing`, `growingToSell == true`.
  - `LoanOutTests.notGrowingEnoughIsStillNotConsidered`: `worthDeveloping: false, growingToSell: false` → `.notConsidered(.notWorthDeveloping)`.
  - `LoanOutTextTests.theGrowingToSellHeading`: `loanHeading(englandOnly: false, growingToSell: true) == "Loan him out to grow him for a sale: abroad allowed"`; and `loanLines` for such an advice starts with it.
  - `LoanOutTextTests.theDevelopHeadingIsUnchanged`: `loanHeading(englandOnly: true, growingToSell: false) == "Loan him out to develop him: England only"`.
  - `LoanOutRemovalTests.brendanMovesOutOfAdvisedToLeave`: the Task 1 Brendan-like player is listed under `.notConsidered(.youthContract(loanFromAge: 17))`, not `.advisedToLeave`; at 18 on a full-time contract, not in the U18s, he appears in `loanOut` or `betterStaying`.

- [ ] **Step 2: Run and see them fail**

Run: `cd LineupEngine && swift test --filter "LoanOutTests|LoanOutTextTests|LoanOutRemovalTests"`
Expected: FAIL.

- [ ] **Step 3: Implement**: `placement` stops at `notWorthDeveloping` only when `!prospect.worthDeveloping && !prospect.growingToSell`; pass `growingToSell` into `LoanOutAdvice`; `loanLines` calls the new heading.

- [ ] **Step 4: Run the tests and see them pass**, then the whole engine suite.

- [ ] **Step 5: Commit**: `git commit -m "Loans: a player growing to sell is considered, under his own heading"` (the files above).

### Task 3: Contracts recommends renewing a player growing to sell

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Contracts.swift` (`ContractEntry`, `reasons(…)`, its caller in `report`), `Reporting/AdvisorText+Contracts.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/ContractsTests.swift`, `AdvisorTextContractsTests.swift`

**Interfaces:**
- Consumes: `RemovalAdvice.growingToSell` (Task 1).
- Produces:
  - `ContractEntry.growingToSell: Double?` (from his Player Removal advice; nil out on loan).
  - `reasons(marked:advisedTo:worth:hasStandard:standing:need:growingToSell: Bool)`: no `.underStandard` when `growingToSell`.
  - `public static func AdvisorText.contractSaleValueLine(_ entry: ContractEntry) -> String?`: the Contracts line when `growingToSell` is set, else nil.

- [ ] **Step 1: Write the failing tests**
  - `ContractsTests.aPlayerGrowingToSellIsRecommended`: in his last year, under the standard, growing to sell → in `listed`, `reasons` empty, `growingToSell != nil`.
  - `ContractsTests.markedToSellStillWins`: the same player marked to sell → `notRecommended` with `.markedToSell`.
  - `ContractsTests.underTheStandardAndNotGrowingIsNotRecommended`: unchanged behaviour.
  - `AdvisorTextContractsTests.theSaleValueLine`: g = 9.4 gives the exact Contracts line; nil for an entry not growing to sell.
  - Add `developingGrowthFrom`'s evidence to the report's basis only when an entry is growing to sell (assert `basis` in the first test).

- [ ] **Step 2: Run and see them fail**: `cd LineupEngine && swift test --filter "ContractsTests|AdvisorTextContractsTests"`.

- [ ] **Step 3: Implement** as the Interfaces say.

- [ ] **Step 4: Run them and the whole engine suite; see them pass.**

- [ ] **Step 5: Commit**: `git commit -m "Contracts: renew a player growing to sell, to keep his sale value"`.

### Task 4: The planner's successor favour passes over a player growing to sell

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Planner/ImportanceRules.swift` (`successors`, `successorFavour`)
- Test: `LineupEngine/Tests/LineupEngineTests/ImportanceRulesTests.swift`

**Interfaces:**
- Consumes: `Removal.isGrowingToSell(_:rules:)`, `context.outlooks`.

- [ ] **Step 1: Write the failing test** `aPlayerGrowingToSellIsNoSuccessor`: a player not in `advisedToLeave`, with an outlook at `.couldBeCover`, whom `successors(…)` includes today: with growth 9 he is not in `successors(…)` and `successorFavour` gives him nothing; with growth 4 he is included as today; in both cases the development favour gives him nothing (it reads `isWorthDeveloping`).

- [ ] **Step 2: Run and see it fail**: `cd LineupEngine && swift test --filter ImportanceRulesTests`.

- [ ] **Step 3: Implement**: in both functions, skip a player whose `context.outlooks[player.id]` is growing to sell (`parameters.loanOutRules.value`).

- [ ] **Step 4: Run the suite and see it pass.** Then the whole engine suite; update the test count in `CLAUDE.md` and `docs/notes/engine.md` ("Tests").

- [ ] **Step 5: Commit**: `git commit -m "Planner: no successor minutes for a player growing to sell"`.

### Task 5: The app shows it

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/RemovalPresentation.swift` (lines using `AdvisorText.name(advice.action)`, about 182 and 230), `ContractsPresentation.swift` (`ContractRow.saleValueText: String?`, set from `AdvisorText.contractSaleValueLine`), `LineupApp/Sources/LineupAppUI/Advice/ContractsScreen.swift` (show `saleValueText` where `tierRollLines` show, with `Theme`'s text styles)
- Test: `LineupApp/Tests/…/RemovalPresentationTests.swift`, `ContractsPresentationTests.swift`, `PlayerPanelTests.swift`

- [ ] **Step 1: Write the failing tests**
  - `RemovalPresentationTests.aPlayerGrowingToSellReadsKeepAndDevelopToSell`: a row and the young-player card built from an advice with `growingToSell` set show `"Keep and develop to sell"`.
  - `ContractsPresentationTests.aGrowingToSellRowHasTheSaleValueLine`: its `saleValueText` is the engine's line; nil otherwise.
  - `PlayerPanelTests`: the panel's removal block title reads the new name for such a player.

- [ ] **Step 2: Run and see them fail**: `tools/test_app.sh --filter "RemovalPresentationTests|ContractsPresentationTests|PlayerPanelTests"`.

- [ ] **Step 3: Implement**: use `AdvisorText.name(for: advice)` in both places; add the row field and the view line.

- [ ] **Step 4: Run every app test**: `tools/test_app.sh` → all pass, no warnings. Update any sample-data test whose young player moved, and list them for the history entry.

- [ ] **Step 5: Draw and look at the pictures** of Player Removal, Loans, Contracts and the player panel, light and dark (command in `CLAUDE.md`), and run the scroll check. Record which pictures were checked in `docs/notes/app.md`.

- [ ] **Step 6: Notes**: `docs/notes/engine.md` (Advisors, Loans, Contracts and the wage range), `docs/notes/app.md`, `docs/notes/history.md` (entry with the owner's request, his five choices, the tests that changed, and what the sample shows), `docs/notes/plans.md` (one line). Commit: `git commit -m "App: growing to sell on Player Removal, Loans, Contracts and the player panel; notes"`.

- [ ] **Step 7: Hand over**: offer to install (`tools/build_app.sh`) so the owner can check Brendan Clark on his save; then push and move `main` forward (`git fetch . fm27-native:main && git push origin main`), after looking at every unpushed commit.
