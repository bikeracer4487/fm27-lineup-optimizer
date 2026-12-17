# The Lab's night of 16 December: Rest's injury risk by position, and sources — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rest's reason for a tired striker or attacking midfielder gives his risk of injury in a match. The phase
weights and the condition floor cite the Lab's new analyses. The night is recorded in the notes and in the Lab's
queue.

**Architecture:** Four new `EngineParameters`, each one pointer wide. A pure function in `RiskRules` turns a player
and his condition into his position, the ratio to the average starter and "one match in N". `AdvisorText` holds the
sentence, and `Rest` appends it to its condition reason. The app shows Rest's reasons as written, so no app code
changes.

**Tech Stack:** Swift 6, Swift Testing, `LineupEngine` package.

**Spec:** `docs/superpowers/specs/2026-12-17-fm27-lab-night-of-16-december-design.md`

## Global Constraints

- Work on branch `fm27-native`. Commit messages say why. End each with the attribution lines from the session's
  reminder.
- No silent defaults. A missing position in `positionInjuryRisk` is a problem `FitnessModel.problems(in:)` names.
- Every tunable number lives in `EngineParameters`, with an evidence label and a source.
- `MemoryLayout<EngineParameters>.size <= 1024` must still pass (each `Parameter` is one pointer).
- Every rule gets a test where it changes an outcome and a test where it does not.
- Sentences live in `Reporting/`. Nothing the owner reads is an id: positions use `PositionText.plain`.
- Do not reword any existing source string that names a `.py` file. Append to it only.
- `cd LineupEngine && swift test` passes with no build warnings, about three minutes.

## Review Focus

- **No position at all** (empty familiarity, as `Player.fixture()` has): no sentence, no crash. This is covered in
  Task 2, and every existing Rest test relies on it.
- **A tie between a risky and a safe position** (ST 18 and D C 18): the riskier one names the sentence. Covered in
  Task 2.
- **Condition under 60%:** the sentence says the Lab measured nothing lower. Covered in Task 2.
- **A goalkeeper or centre back below the floor:** under the 1.5 line, so no sentence. Covered in Task 2.
- **An injury-prone striker** whose floor is 75%: the sentence still uses the position and condition alone (the
  design's call). Covered in Task 2.

---

### Task 1: The four injury parameters

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift`. Add the declarations beside
  `positionConditionLoad` (about line 648) and the values in `fm27` after `positionConditionLoad:` (about line 1048).
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift:157-160`. Add the missing-entry check.
- Test: `LineupEngine/Tests/LineupEngineTests/EngineParametersTests.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/FitnessModelTests.swift`

**Interfaces:**
- Produces:
  - `positionInjuryRisk: Parameter<[Position: Double]>`
  - `fitInjuryRate: Parameter<Double>`
  - `injuryByCondition: Parameter<[CurvePoint]>`
  - `injuryRiskNoteFrom: Parameter<Double>`

- [ ] **Step 1: Write the failing tests**

In `EngineParametersTests`:

```swift
@Test func injuryRiskByPositionIsStudyA2s() {
    let p = EngineParameters.fm27
    let r = p.positionInjuryRisk.value
    #expect(r[.striker] == 1.9 && r[.attackingMidLeft] == 1.85 && r[.attackingMidRight] == 1.85)
    #expect(r[.attackingMidCentral] == 1.65 && r[.midfielderCentral] == 1.2)
    #expect(r[.midfielderLeft] == 1.1 && r[.midfielderRight] == 1.1 && r[.defensiveMidfielder] == 0.4)
    #expect(r[.defenderLeft] == 0.5 && r[.defenderRight] == 0.5 && r[.defenderCentral] == 0.1 && r[.goalkeeper] == 0.5)
    #expect(r[.wingBackLeft] == 0.5 && r[.wingBackRight] == 0.5)
    #expect(Set(r.keys) == Set(Position.allCases))
    #expect(p.positionInjuryRisk.evidence == .fm27Measured)
    #expect(p.positionInjuryRisk.source.contains("Analysis A2") && p.positionInjuryRisk.source.contains("wing backs")
            && p.positionInjuryRisk.source.contains("untested"))
    #expect(p.fitInjuryRate.value == 0.0071 && p.fitInjuryRate.evidence == .fm27Measured)
    #expect(p.injuryByCondition.value == [CurvePoint(x: 0.62, factor: 5.7), CurvePoint(x: 0.67, factor: 2.74),
                                          CurvePoint(x: 0.72, factor: 1.37), CurvePoint(x: 0.77, factor: 1.12),
                                          CurvePoint(x: 0.87, factor: 0.96), CurvePoint(x: 0.975, factor: 1.0)])
    #expect(p.injuryByCondition.evidence == .fm27Measured && p.injuryByCondition.source.contains("Study 49"))
    #expect(p.injuryRiskNoteFrom.value == 1.5 && p.injuryRiskNoteFrom.evidence == .derived)
    #expect(p.injuryRiskNoteFrom.source.contains("17 December 2026"))
}
```

In `FitnessModelTests`, follow the existing missing-entry test's pattern (about line 60):

```swift
@Test func aPositionMissingFromTheInjuryRiskIsAProblem() {
    var parameters = EngineParameters.fm27
    var risk = parameters.positionInjuryRisk.value
    risk[.striker] = nil
    parameters.positionInjuryRisk = Parameter(risk, .fm27Measured, source: "test")
    #expect(FitnessModel.problems(in: parameters) == ["positionInjuryRisk has no entry for ST (C)"])
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter "injuryRiskByPositionIsStudyA2s|aPositionMissingFromTheInjuryRiskIsAProblem"`
Expected: build fails, because `positionInjuryRisk` does not exist.

- [ ] **Step 3: Add the parameters**

Each gets a one-line doc comment. Copy the values and these sources:

- **`positionInjuryRisk`:** every position, as in the test, `.fm27Measured`. Source: "FM27 Match Lab, Analysis A2
  (17 December 2026; docs/app-findings/2026-12-17-injuries-by-position.md in the Lab): injured starters in 1,000 a
  match at 95 to 100% condition on 27.2 over the team's 7.1, 2.0 million starters: striker 1.87, wide attacking
  midfielder 1.85, attacking midfielder centre 1.65, central midfielder 1.23, wide midfielder 1.11 (one tactic), full
  back 0.51, goalkeeper 0.48, defensive midfielder 0.42, centre back 0.10; the ratios hold from 75 to 100% condition;
  wing backs untested (no saved match has one), taken as full backs; not checked against the game". The slot is the
  in-possession position.
- **`fitInjuryRate`:** 0.0071, `.fm27Measured`. Source: "FM27 Match Lab, Analysis A2: 7.1 injured in 1,000 a match
  for a starter at 95 to 100% condition, full sharpness, no jadedness and the squad's own Injury Proneness, on 27.2
  (SE 0.1)".
- **`injuryByCondition`:** the six points in the test, `.fm27Measured`. Source: "FM27 Match Lab, Study 49 on 27.2,
  injured starters by condition at kick-off over the rate at 95 to 100%: 85 to 89% 0.96, 75 to 79% 1.12, 70 to 74%
  1.37, 65 to 69% 2.74, 60 to 64% 5.7, at each band's middle, straight lines between; nothing measured below 60%
  (docs/app-findings/2026-12-17-injuries-by-position.md in the Lab)".
- **`injuryRiskNoteFrom`:** 1.5, `.derived`. Source: "the owner's call of 17 December 2026: Rest gives the risk for a
  position hurt at least 1.5 times as often as the average starter (striker and attacking midfielders)".

In `FitnessModel.problems(in:)`, beside the load check, add
`"positionInjuryRisk has no entry for \(position.rawValue)"` for each missing position.

- [ ] **Step 4: Run them to see them pass, then the parameter suites**

Run: `cd LineupEngine && swift test --filter "EngineParametersTests|FitnessModelTests|EvidenceTests"`
Expected: PASS. That includes the 1 KB size test and the stored count at `EngineParametersTests.swift:12`. If that
count is a literal, raise it by 4.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift LineupEngine/Tests/LineupEngineTests/EngineParametersTests.swift LineupEngine/Tests/LineupEngineTests/FitnessModelTests.swift
git commit   # why: the Lab's Analysis A2 measured injury risk by position on 27.2, which Rest is to say
```

---

### Task 2: The risk, its sentence, and Rest

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Selection/RiskRules.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Rest.swift:164-170`, the `lowCondition` branch.
- Test: `LineupEngine/Tests/LineupEngineTests/RiskRulesTests.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/RestTests.swift`

**Interfaces:**
- Consumes: Task 1's four parameters and `FitnessModel.evaluate(_:at:)`, which is internal and fine within the
  module.
- Produces:
  - `public struct InjuryRisk: Equatable, Sendable { public let position: Position; public let ratio: Double; public let perMatch: Double; public let belowMeasured: Bool }`
  - `RiskRules.injuryRisk(for player: Player, condition: Double, parameters: EngineParameters) -> InjuryRisk?`
  - `AdvisorText.injuryRiskReason(_ risk: InjuryRisk, condition: Double) -> String`

**How the risk is worked out:**
- **His position:** the highest value in `player.familiarity`. On a tie, the position with the higher
  `positionInjuryRisk`. A further tie is broken by `Position.allCases` order. Empty familiarity gives nil.
- **The line:** nil when the ratio is under `injuryRiskNoteFrom`.
- **The figure:** `perMatch = fitInjuryRate × ratio × FitnessModel.evaluate(injuryByCondition, at: condition)`.
- **Below 60%:** `belowMeasured = condition < 0.60`.

**The sentence**, with N = `Int((1 / perMatch).rounded())`, the ratio to one decimal and the condition through
`Display.percent`:
- normally: "Playing \(PositionText.plain(position)), he is hurt about \(ratio) times as often as the average
  starter: at \(percent) condition, about one match in \(N)";
- when `belowMeasured`: "Playing \(plain), he is hurt about \(ratio) times as often as the average starter: below 60%
  condition, more often than one match in \(N), and the Lab measured nothing lower". N is the same as at 60%, because the curve holds its lowest point below 62%.

- [ ] **Step 1: Write the failing tests**

In `RiskRulesTests`:

```swift
@Test func aStrikersRiskAtTwoConditions() throws {
    let p = EngineParameters.fm27
    let striker = Player.fixture(familiarity: [.striker: 20, .attackingMidLeft: 15])
    let at69 = try #require(RiskRules.injuryRisk(for: striker, condition: 0.69, parameters: p))
    #expect(at69.position == .striker && at69.ratio == 1.9 && !at69.belowMeasured)
    #expect(Int((1 / at69.perMatch).rounded()) == 34)   // 0.0071 × 1.9 × 2.192
    let at65 = try #require(RiskRules.injuryRisk(for: striker, condition: 0.65, parameters: p))
    #expect(Int((1 / at65.perMatch).rounded()) == 19)   // 0.0071 × 1.9 × 3.924
}

@Test func belowTheLineOrWithNoPositionThereIsNoRisk() {
    let p = EngineParameters.fm27
    #expect(RiskRules.injuryRisk(for: .fixture(familiarity: [.defenderCentral: 20]), condition: 0.65, parameters: p) == nil)
    #expect(RiskRules.injuryRisk(for: .fixture(familiarity: [.goalkeeper: 20]), condition: 0.65, parameters: p) == nil)
    #expect(RiskRules.injuryRisk(for: .fixture(familiarity: [.midfielderCentral: 20]), condition: 0.65, parameters: p) == nil)  // 1.2
    #expect(RiskRules.injuryRisk(for: .fixture(), condition: 0.65, parameters: p) == nil)
}

@Test func aTieTakesTheRiskierPosition() throws {
    let p = EngineParameters.fm27
    let risk = try #require(RiskRules.injuryRisk(for: .fixture(familiarity: [.defenderCentral: 18, .striker: 18]),
                                                 condition: 0.68, parameters: p))
    #expect(risk.position == .striker)
}

@Test func underSixtyPercentIsBeyondWhatWasMeasured() throws {
    let risk = try #require(RiskRules.injuryRisk(for: .fixture(familiarity: [.attackingMidCentral: 20]),
                                                 condition: 0.55, parameters: .fm27))
    #expect(risk.belowMeasured && risk.ratio == 1.65)
}
```

In `RestTests`:

```swift
@Test func aTiredStrikerIsToldHisRiskOfInjury() throws {
    let advice = try #require(try one(Player.fixture(familiarity: [.striker: 20], condition: 0.65)))
    #expect(advice.reasons == ["Condition 65% is below the 70% floor",
        "Playing striker, he is hurt about 1.9 times as often as the average starter: at 65% condition, about one match in 19"])
}

@Test func aTiredCentreBackOrAFitStrikerGetsNoRiskSentence() throws {
    let back = try #require(try one(Player.fixture(familiarity: [.defenderCentral: 20], condition: 0.65)))
    #expect(back.reasons == ["Condition 65% is below the 70% floor"])
    #expect(try one(Player.fixture(familiarity: [.striker: 20], condition: 0.75)) == nil)
}

@Test func anInjuryProneStrikersRiskLeavesHisPronenessOut() throws {
    let man = Player.fixture(attributes: [.injuryProneness: 18], familiarity: [.striker: 20], condition: 0.72)
    let advice = try #require(try one(man))
    #expect(advice.reasons.last == "Playing striker, he is hurt about 1.9 times as often as the average starter: at 72% condition, about one match in 54")
}

@Test func belowSixtyPercentTheSentenceSaysNothingWasMeasured() throws {
    let advice = try #require(try one(Player.fixture(familiarity: [.attackingMidLeft: 20], condition: 0.55)))
    #expect(advice.reasons.last?.contains("below 60% condition, more often than one match in 13, and the Lab measured nothing lower") == true)
}
```

Hand figures:
- At 72%: 0.0071 × 1.9 × 1.37 = 0.01848, so one match in 54.
- AM (L) at 55%: the curve holds its lowest point, 5.7, below 62%, so 0.0071 × 1.85 × 5.7 = 0.07487, one match in
  13, the same as at 60%.

If `Player.fixture`'s argument order differs, follow its signature in `Tests/LineupEngineTests/Support/PlayerFixture.swift`.

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter "RiskRulesTests|RestTests"`
Expected: build fails, because `injuryRisk` does not exist.

- [ ] **Step 3: Implement**

- `InjuryRisk` and `RiskRules.injuryRisk` go in `RiskRules.swift`, as described above.
- `AdvisorText.injuryRiskReason` goes in `AdvisorText.swift`. The ratio uses `String(format: "%.1f", ratio)` or the
  file's own number helper, whichever the file already uses.
- In `Rest`, after the condition reason is appended:
  `if let risk = RiskRules.injuryRisk(for: player, condition: player.condition, parameters: parameters)`. Then append
  `AdvisorText.injuryRiskReason(risk, condition: player.condition)`, and append the evidence of
  `positionInjuryRisk`, `fitInjuryRate`, `injuryByCondition` and `injuryRiskNoteFrom`.

- [ ] **Step 4: Run the engine's whole suite**

Run: `cd LineupEngine && swift test 2>&1 | tail -5`
Expected: every test passes, with no warnings. Existing Rest tests use no familiarity, so their reasons are
unchanged. If `RestTextTests` or a CLI snapshot lists the reasons, update it only where a fixture has a natural
striker or attacking midfielder below the floor.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine/Sources/LineupEngine/Selection/RiskRules.swift LineupEngine/Sources/LineupEngine/Reporting/AdvisorText.swift LineupEngine/Sources/LineupEngine/Advisors/Rest.swift LineupEngine/Tests/LineupEngineTests/RiskRulesTests.swift LineupEngine/Tests/LineupEngineTests/RestTests.swift
git commit   # why: the owner's choice of 17 December: say a tired attacker's injury risk, without changing who rests
```

---

### Task 3: Sources for the phase weights and the condition floor

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift:975-976` (phase weights) and the
  `conditionFloor:` source (about line 1012).
- Test: `LineupEngine/Tests/LineupEngineTests/EngineParametersTests.swift`

- [ ] **Step 1: Write the failing test**

```swift
@Test func thePhaseWeightsAndTheFloorCiteTheNightOf16December() {
    let p = EngineParameters.fm27
    for w in [p.defensivePhaseWeightIP, p.otherPhaseWeightIP] {
        #expect(w.evidence == .carriedOverFM26)
        #expect(w.source.hasPrefix("rating_calculator.py (branch customizable-tactics)"))
        #expect(w.source.contains("Analysis A1") && w.source.contains("0.57 and 0.32"))
    }
    #expect(p.defensivePhaseWeightIP.value == 0.5 && p.otherPhaseWeightIP.value == 0.7)
    #expect(p.conditionFloor.value == 0.70)
    #expect(p.conditionFloor.source.contains("Analysis A2") && p.conditionFloor.source.contains("7.1 in 1,000"))
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `cd LineupEngine && swift test --filter thePhaseWeightsAndTheFloorCiteTheNightOf16December`
Expected: FAIL on `contains("Analysis A1")`.

- [ ] **Step 3: Append to the sources**

- **The phase weights:** replace `carried(0.5)` and `carried(0.7)` with
  `Parameter(value, .carriedOverFM26, source: pythonSource + a1)`. `a1` is a local string: "; FM27 Match Lab,
  Analysis A1 (17 December 2026): the app's rating at 36 pairs of weights against 99,871 replays of Studies 38, 40
  and 49 fits best at 0.57 and 0.32 (SE 0.21 and 0.20) on a flat surface; 0.5 and 0.7 are inside the 95% bound and
  the eleven's rating at either pair correlates 0.999, so the owner kept them (docs/app-findings/2026-12-17-phase-weights.md
  in the Lab)".
- **The condition floor:** append "; FM27 Match Lab, Analysis A2 (17 December 2026): a fit, sharp, unjaded starter
  is hurt 7.1 in 1,000 a match at 95 to 100% (Study 39's design gives 11.0 with sharpness, jadedness and Injury
  Proneness drawn at random), and each position keeps its ratio to the team from 75 to 100%, so one floor serves
  every position".

- [ ] **Step 4: Run it and the parameter suite to see them pass**

Run: `cd LineupEngine && swift test --filter EngineParametersTests`
Expected: PASS, including `theRecheckOn272IsInTheSourcesOfWhatItRechecked`.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift LineupEngine/Tests/LineupEngineTests/EngineParametersTests.swift
git commit   # why: the Lab's A1 and A2 back the values kept; the sources say so
```

---

### Task 4: The app, the notes and the Lab's queue

**Files:**
- Modify: `docs/notes/history.md` (new entry, last)
- Modify: `docs/notes/plans.md` (one line)
- Modify: `docs/notes/engine.md`, in the Rest part of the Advisors line (find it with
  `grep -n "Rest" docs/notes/engine.md`)
- Modify: `docs/Research/fm27-injuries-in-a-match.md` (a section "By position, on 27.2 (Analysis A2)")
- Modify: `docs/superpowers/specs/2026-12-17-fm27-lab-studies-52-to-58-design.md` (a section "After the first night")
- Add: both specs and this plan

- [ ] **Step 1: Run the app's tests and check the pictures**

Run: `tools/test_app.sh`
Expected: every test passes. The engine change reaches the app only through Rest's reasons.

Then draw the pictures with the command in `CLAUDE.md` and look at the Rest screen, light and dark. Rest's reasons
are shown as written, and the sample may have no tired attacker. If none shows the new sentence, say so in
`docs/notes/app.md`'s list of pictures checked.

- [ ] **Step 2: Write the notes**

- **`history.md`:**
  - The night's results, as in the design's "What the Lab found". Mark Study 53 as the first test in play of the
    whole selector since Study 41: 0.137 expected points a game over the saved eleven, and the familiarity cost
    earns 0.036.
  - The four choices.
  - What waits for the Lab's pages of Studies 53 and 55, and for Study 55 Part B.
- **`plans.md`:** one line naming both specs and this plan.
- **`engine.md`:** Rest's injury sentence, the four parameters and the 1.5 line.
- **The research note:** A2's table, the 27.2-against-27.1.1 ratios for striker (1.33) and goalkeeper (about 9), and
  A2's caveats (one club, not checked against the game, counts and not days).
- **The studies design, "After the first night":**
  - Study 54 runs tonight as built.
  - Study 53 Part B: the striker's size at 1.3 and at 1.0 with 0.85 elsewhere, and one size of 1.0, on the
    men-missing states and the current tactic's matches; about 15,000 replays, reported in expected and real points.
  - The order: tonight Study 54, then 55 Part B, then 53 Part B; the next night Studies 58 and 57; then Study 56.

- [ ] **Step 3: Commit**

```bash
git add docs/notes/history.md docs/notes/plans.md docs/notes/engine.md docs/notes/app.md docs/Research/fm27-injuries-in-a-match.md docs/superpowers/specs/2026-12-17-fm27-lab-studies-52-to-58-design.md docs/superpowers/specs/2026-12-17-fm27-lab-night-of-16-december-design.md docs/superpowers/plans/2026-12-17-fm27-lab-night-of-16-december.md
git commit   # why: record the Lab's night of 16 December and what the app took from it
```

- [ ] **Step 4: Finish as `CLAUDE.md` orders**

- Offer to install the app (`tools/build_app.sh`).
- This is not one of the largest app changes, so there is no unoptimized run.
- Look at every unpushed commit (`git log origin/fm27-native..`).
- Push `fm27-native`, then move `main` forward: `git fetch . fm27-native:main && git push origin main`.
