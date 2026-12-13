# No Loans To Raise Value Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Loans advice stops advising a loan "to raise his value": a player not worth developing here is not considered, the age limit returns to 23, and no sentence says a loan raises value.

**Architecture:** The engine's `LoanOut.placement` gains one last reason for not considering a player and loses `LoanOutPurpose`; `Removal` loses `loanForValue`. The app's Loans presentation gains one group and takes the "or over" label's age from the engine's reason. No view changes.

**Tech Stack:** Swift 6, Swift Testing, the `LineupEngine` and `LineupApp` packages.

**Spec:** `docs/superpowers/specs/2026-12-13-fm27-no-loans-for-value-design.md`

## Global Constraints

- Every sentence about advice is the engine's (`AdvisorText`), shown by the app as written.
- Every `switch` over a reason is exhaustive, with no `default`.
- Every rule gets a test where it changes an outcome and a test where it does not.
- Test output is clean: no build warnings.
- `developingGrowthFrom`, its source string, the playing-time judgement, running loans' checks, Loan record and Player Removal's verdicts do not change.
- The working tree holds an uncommitted change to `tacticalTrainingLines` in `AdvisorText.swift` and its test in `AdvisorTextTests.swift`. It is not part of this work: do not revert it and do not commit it. Task 3 says how to stage round it.
- Commit only at Task 3, after the app's optimized tests pass and the pictures have been looked at (the owner's order of 5 December 2026). Do not push without the owner's word in this session.

## Review Focus

- A player who is both first choice (or needed as cover, next where cover is thin, getting his matches, at his potential) and not worth developing: he must still read as the earlier reason. Test in Task 1, Step 1.
- A player of 24 or 25 already out on loan: his loan is still checked. Test in Task 1, Step 1 (`aLoaneeOf24IsStillChecked`).
- A player of 24 who starts regularly: he reads "24 or over", not "Getting his matches here". Test in Task 1, Step 1.
- A youth contract under 17 that is also not worth developing: reads as the youth contract. Covered by the order test in Task 1, Step 1.
- The Not considered group's label when a test sets another age limit: it follows the reason's age. Test in Task 2, Step 1.

---

### Task 1: The engine's rule and words

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/LoanOut.swift` (`LoanOutPurpose` at line 89, `LoanOutAdvice.purpose`, `NotConsideredReason`, `placement`)
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/LoanOutRules.swift` (`considerToAge`, about line 349)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Removal.swift` (`RemovalAdvice.loanForValue`, lines 91–92, 538, 558, 580; `startsForLoan`, lines 262–268)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Loans.swift` (`loanHeading`, `loanNotConsidered`, `loanLines`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Development.swift` (line 259 and `loanForValueLine`, line 294)
- Test: `LineupEngine/Tests/LineupEngineTests/LoanOutTests.swift`, `LoanOutTextTests.swift`, `LoanOutRemovalTests.swift`; `loanForValue:` arguments removed in `AdvisorTextTests.swift`, `AdvisorTextCeilingTests.swift`, `ContractsTests.swift`

**Interfaces:**
- Produces: `NotConsideredReason.notWorthDeveloping`; `AdvisorText.loanHeading(englandOnly: Bool) -> String`; `LoanOutAdvice` without `purpose`; `RemovalAdvice` without `loanForValue`; `LoanOutRules.fm27.considerToAge.value == 23`. `LoanOutPurpose` and `AdvisorText.loanForValueLine` no longer exist.

- [ ] **Step 1: Write the failing tests**

In `LoanOutTests.swift`:

```swift
// In playersOutsideTheAdviceAreNotConsidered, replace the first line:
#expect(try place(lad(age: 24)) == .notConsidered(.tooOld(consideredToAge: 23)))

// Replace aPlayerOf25IsConsidered:
@Test func aPlayerOf23IsConsideredAndOneOf24IsNot() throws {
    // The owner's decision of 13 December 2026: 24 and 25 were considered only for loans to raise value.
    guard case .advice = try place(lad(age: 23)) else { Issue.record("not considered at 23"); return }
    #expect(try place(lad(age: 24)) == .notConsidered(.tooOld(consideredToAge: 23)))
}

// Replace thePurposeFollowsWorthDeveloping:
let notWorth = LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil, nextSeasonGrowth: 10)

@Test func aPlayerNotWorthDevelopingIsNotConsidered() throws {
    #expect(try place(lad(), prospect: notWorth) == .notConsidered(.notWorthDeveloping))
    guard case .advice = try place(lad()) else { Issue.record("worth developing, not considered"); return }
    // On playing time too: under 5 growth changes how a loan is judged, not whether he is considered.
    #expect(try place(lad(), prospect: LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil,
                                                       nextSeasonGrowth: 2)) == .notConsidered(.notWorthDeveloping))
}

@Test func everyEarlierReasonComesBeforeNotWorthDeveloping() throws {
    #expect(try place(lad(age: 24), prospect: notWorth) == .notConsidered(.tooOld(consideredToAge: 23)))
    #expect(try place(youth(age: 16), prospect: notWorth) == .notConsidered(.youthContract(loanFromAge: 17)))
    #expect(try place(lad(), prospect: notWorth, firstChoiceAt: .D_L) == .notConsidered(.firstChoice(.D_L)))
    #expect(try place(lad(), prospect: notWorth, neededAt: .M_C) == .notConsidered(.neededAsCover(.M_C)))
    #expect(try place(lad(), prospect: notWorth, gettingMatches: true) == .notConsidered(.gettingMatches))
    #expect(try place(lad(potential: 104), prospect: notWorth) == .notConsidered(.atPotential))
}
```

In `aPlayerAtHisPotentialIsNotConsidered`, the ages become `[19, 23]`. In `nextSeasonGrowthIsHisReachEstimatesWhenConsideredAndNothingPastTheAge` nothing changes (it reads the parameter).

In `LoanOutTextTests.swift`:

```swift
@Test func theHeadingSaysWhere() {
    #expect(AdvisorText.loanHeading(englandOnly: true) == "Loan him out to develop him: England only")
    #expect(AdvisorText.loanHeading(englandOnly: false) == "Loan him out to develop him: abroad allowed")
}

// In eachReasonNotConsideredHasASentence, replace the first two and add the third:
#expect(AdvisorText.loanNotConsidered(.tooOld(consideredToAge: 23))
    == "24 or over: a loan adds little growth; loan him for fitness or squad space, not development.")
#expect(AdvisorText.loanNotConsidered(.atPotential) == "At his potential ability: a loan cannot grow him.")
#expect(AdvisorText.loanNotConsidered(.notWorthDeveloping)
    == "Not worth developing here, and a loan does not raise his value.")
```

In `LoanOutRemovalTests.swift`:

```swift
// Replace aValueLoanLeavesRemovalsVerdictAndPointsToLoans:
@Test func aPlayerNotWorthDevelopingIsNotLoanedOut() throws {
    // Attributes of 10 against the first choices' 14: cover at best, so not worth developing.
    let lad = young("Lad", age: 19, all: 10)
    let report = try report([lad])
    #expect(try advice(lad.id, in: report).action != .loanForMatches)
    #expect(!report.loanOut.loanOut.map(\.player).contains(lad.id))
    #expect(!report.loanOut.betterStaying.map(\.player).contains(lad.id))
    #expect(report.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .notWorthDeveloping)
}

// In removalLoansExactlyWhomLoansLoansOut, the second loop's condition becomes `where !loan.renewFirst`.

// Replace aPlayerOf24WithLittleRoomIsLoanedForPlayingTime and startsAreCountedAtEveryAgeConsidered:
@Test func startsAreCountedToTheAgeConsidered() throws {
    let lad = young("Lad", age: 23, ability: 120)
    let started = try report([lad], history: history(startedBy: lad.id))
    #expect(started.loanOut.notConsidered.first { $0.player == lad.id }?.reason == .gettingMatches)
    #expect(try report([lad]).loanOut.loanOut.map(\.player).contains(lad.id))
    let older = young("Older", age: 24, ability: 120)
    let report = try report([older], history: history(startedBy: older.id))
    #expect(report.loanOut.notConsidered.first { $0.player == older.id }?.reason == .tooOld(consideredToAge: 23))
}

@Test func aLoaneeOf24IsStillChecked() throws {
    let away = young("Away", age: 24, ability: 100, potential: 102, loanedTo: "Barnet")
    #expect(try report([away]).loanOut.outOnLoan.map(\.player) == [away.id])
}
```

`aConsideredPlayerWithoutAmbitionNamesHim` uses a player of 24, whose growth is no longer read. Change his age to 19: his outlook's estimate then needs Ambition. If the error it throws is still `RatingError.missingAttribute(player: "NoAmbition", attribute: .ambition)`, keep the test; if another check names a different attribute first, assert that error and say so in the test's comment.

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter LoanOut 2>&1 | tail -30`
Expected: does not compile (`notWorthDeveloping`, `loanHeading(englandOnly:)` unknown).

- [ ] **Step 3: Change the engine**

- `LoanOut.swift`: delete `LoanOutPurpose` and `LoanOutAdvice.purpose`. Add `case notWorthDeveloping` to `NotConsideredReason`, documented "His prospect is not worth developing here (`LoanOutProspect.worthDeveloping` false): a loan is advised only to develop a player the club wants back." In `placement`, straight after the `atPotential` line: `if !prospect.worthDeveloping { return .notConsidered(.notWorthDeveloping) }`. Update the comments that name "to raise his value" or the ages 24 and 25.
- `LoanOutRules.swift`: `considerToAge` is `23, .carriedOverFM26`, source: `"the owner's decision of 13 December 2026, from \(research) Part 3: from 24 a loan adds little growth, at most about +1 CA a month at the top band (E1, FM24); 24 and 25 were considered from 5 December 2026 only for loans to raise value, which docs/Research/fm27-loans-playing-time-development-value.md found a loan does not do"`.
- `Removal.swift`: delete `loanForValue` (property, local, assignment, initialiser argument). `gettingMatches:` takes `matchesHere?.isEnough ?? false`; delete `startsForLoan` and its comment (only a player with no outlook reached it, and he is never advised now).
- `AdvisorText+Loans.swift`: `loanHeading(englandOnly:)` returns `"Loan him out to develop him: " + (englandOnly ? "England only" : "abroad allowed")`; `loanLines` calls it; `loanNotConsidered` gives the three sentences in the tests.
- `AdvisorText+Development.swift`: delete `loanForValueLine` and the line that appends it.
- Remove the `loanForValue:` argument wherever a test builds a `RemovalAdvice`.

- [ ] **Step 4: Run the engine's tests**

Run: `cd LineupEngine && swift test 2>&1 | tail -15`
Expected: every test passes, no warnings. A test elsewhere that fails because a fixture player moved from Loan him out to Not considered is updated only after confirming he is not worth developing or is 24 or 25; list each such test in the history entry.

- [ ] **Step 5: Print the sample's Loans advice**

Run the `advise` command from `docs/notes/commands.md` and read the "Loan him out", "Better staying" and "Not considered" blocks: no line says "value", and the new reason prints with the others.

---

### Task 2: The app's Loans tab

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/LoansPresentation.swift` (`NotConsideredGroup`, lines 130–160, and the group rows, lines 112–118)
- Modify, if the sample no longer shows both: `LineupApp/Sources/LineupAppCore/SampleData.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/LoansPresentationTests.swift`; `loanForValue:` arguments removed in `RemovalPresentationTests.swift` (lines 15, 551); `LoanFitTests.swift` reads the parameter and needs no change

**Interfaces:**
- Consumes: `NotConsideredReason.notWorthDeveloping`, `.tooOld(consideredToAge:)`, `.youthContract(loanFromAge:)` from Task 1.
- Produces: `NotConsideredGroup.notWorthDeveloping`, ordered after `.atPotential` and before `.advisedToLeave`; `NotConsideredGroup.label(for reason: NotConsideredReason) -> String` replacing the `label` property.

- [ ] **Step 1: Write the failing tests** in `LoansPresentationTests.swift`

```swift
// Replace eachReasonHasItsGroup's expectations:
#expect(NotConsideredGroup.label(for: .tooOld(consideredToAge: 23)) == "24 or over")
#expect(NotConsideredGroup.label(for: .tooOld(consideredToAge: 25)) == "26 or over")
#expect(NotConsideredGroup.label(for: .youthContract(loanFromAge: 17)) == "On a youth contract, under 17")
#expect(NotConsideredGroup.label(for: .nextWhereThin(.M_L)) == "Next in line where cover is thin")
#expect(NotConsideredGroup.label(for: .atPotential) == "At his potential ability")
#expect(NotConsideredGroup.label(for: .notWorthDeveloping) == "Not worth developing here")
let order = NotConsideredGroup.allCases
#expect(order.firstIndex(of: .atPotential)! < order.firstIndex(of: .notWorthDeveloping)!)
#expect(order.firstIndex(of: .notWorthDeveloping)! < order.firstIndex(of: .advisedToLeave)!)
```

In `notConsideredIsOneRowAReason` the first title becomes "24 or over (n)" and a "Not worth developing here (n)" row may appear: take the counts from the run in Step 3, after checking each moved player's age or outlook.

- [ ] **Step 2: Run to see them fail**

Run: `tools/test_app.sh --filter LoansPresentationTests 2>&1 | tail -20`
Expected: does not compile.

- [ ] **Step 3: Change the presentation**

`NotConsideredGroup` gains the case and its mapping. `label(for:)` switches over the reason: `.tooOld(let age)` gives `"\(age + 1) or over"`, `.youthContract(let fromAge)` gives `"On a youth contract, under \(fromAge)"`, the rest their present labels. A group's row takes its label from its first member's reason.

- [ ] **Step 4: Run every app test**

Run: `tools/test_app.sh 2>&1 | tail -15`
Expected: all pass. Tests that counted the sample's loan rows change only where a player of 24 or 25, or one not worth developing, left Loan him out; if the sample then has nobody to loan out or nobody in the new group, adjust `SampleData.swift` so the Loans picture shows both.

- [ ] **Step 5: Draw and read the pictures, run the scroll check**

Run the pictures command and the scroll check from `CLAUDE.md`. Read `loans-*` (light, dark, smallest), `removal-young-open-light` and the player panel's picture of a player not considered: the heading reads "to develop him", the new group shows, "24 or over" shows, and no "raise his value" remains (`tools/read_screenshot.swift` for small text). Scroll check exits 0.

---

### Task 3: Notes, counts, commits

**Files:**
- Modify: `docs/notes/engine.md` (Loans; Player Removal's line), `docs/notes/app.md` (Loans; pictures checked), `docs/notes/history.md`, `docs/notes/plans.md`, `docs/notes/proposed-changes-from-research.md`, `CLAUDE.md` (the two test counts)

- [ ] **Step 1: Write the notes.** The history entry gives what the owner asked (13 December 2026), his two decisions (leave them out; keep the playing-time test), what changed on the sample squad (who moved where), the Loan fit side effect, and the calls that are his to change (the three sentences, the reason's place in the order, 23). The earlier entries of 5, 6 and 8 December stay as written.
- [ ] **Step 2: Offer the owner the install** (`tools/build_app.sh`), as the order in `CLAUDE.md` asks.
- [ ] **Step 3: Commit in three commits** (engine; app; notes with design and plan), each message saying why. `AdvisorTextTests.swift` holds both this work's hunks and the tactical-training hunk: stage only this work's with `git diff LineupEngine/Tests/LineupEngineTests/AdvisorTextTests.swift > patch`, delete the `tacticalTrainingLines` hunk from the patch, `git apply --cached patch`. Leave `AdvisorText.swift` unstaged. Check `git diff --cached --stat` before each commit.
- [ ] **Step 4: Ask the owner before pushing** and moving `main` forward (`git push`, then `git fetch . fm27-native:main && git push origin main`), after looking at every unpushed commit.
