# Scouting All Tab Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A sixth Scouting tab, All, lists every pasted player in one list ordered by league points or by reach, with a switch that hides players who would make neither eleven.

**Architecture:** The engine orders the players, picks the slot each is shown at, says who the switch hides and writes the figures and sentences. Core builds the tab's sheet and holds the order and the switch. The view lays the rows out in a plain stack.

**Tech Stack:** Swift 6, Swift Testing, SwiftUI; packages `LineupEngine` and `LineupApp`.

**Spec:** `docs/superpowers/specs/2026-12-13-fm27-scouting-all-tab-design.md`

## Global Constraints

- The engine decides and writes every word about advice; Core holds plain labels; views hold layout only; every measure comes from `Theme`.
- No lazy stack; the scroll check passes.
- Every rule has a test where it changes an outcome and one where it does not. Test output is clean.
- Never stage `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText.swift` or `LineupEngine/Tests/LineupEngineTests/AdvisorTextTests.swift`.
- The four list tabs and the Needs tab do not change.

## Review Focus

- A player with no slot, and one whose every slot has no measured figure: last in the league-points order, never dropped.
- A player with a figure at two slots: placed by the greater, shown at that slot.
- A young player whose reach could only make the second eleven: kept by the switch.
- The order is a strict order: the same inputs give the same list, with no tolerance that could make it cyclic.
- The switch on with everyone hidden: the sentence, the paste row and the hidden list still show.

---

### Task 1: The engine's order, slot and switch

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/ScoutingLists.swift`, `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Scouting.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/ScoutingAllTests.swift` (new), `ScoutingTextTests.swift`

**Interfaces (produces):**

```swift
public enum CandidateOrder: String, CaseIterable, Sendable { case leaguePoints, reach }

extension Candidate {
    /// He would start, holds a real second-eleven place, or his reach could pass a first choice or make the second eleven.
    public var makesAnEleven: Bool { get }
    /// His greatest measured league-points figure and the slot it is at; nil with none measured.
    public var bestLeaguePoints: (slot: CandidateSlot, points: Double)? { get }
    /// His reach, or his current ability when he has no estimate.
    public var reachAbility: Double { get }
}

extension CandidatesReport {
    /// Every candidate (or only those who make an eleven), best first by `order`, each with the slot he is shown at.
    public func everyone(orderedBy order: CandidateOrder, hidingOutsiders: Bool) -> [ListedCandidate]
    /// How many candidates make neither eleven, now or later.
    public var outsiderCount: Int { get }
}

extension AdvisorText {
    public static func name(_ order: CandidateOrder) -> String              // "League points", "Reach"
    public static func leaguePointsFigure(_ points: Double?) -> String
    public static func reachFigure(_ candidate: Candidate) -> String
    public static func outsidersHidden(_ count: Int) -> String
    public static let nobodyMakesAnEleven: String
}
```

- [ ] Step 1: write the failing tests (membership of `makesAnEleven` on each side of each condition; the greater of two figures and its slot; no figure last; reach against current ability; ties by key; the switch; the words).
- [ ] Step 2: run `cd LineupEngine && swift test --filter 'ScoutingAllTests|ScoutingTextTests'`; expected: does not build.
- [ ] Step 3: implement.
- [ ] Step 4: run `cd LineupEngine && swift test`; expected: all pass, no warnings.
- [ ] Step 5: commit.

### Task 2: Core, the view, the pictures

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/AdviceState.swift` (`ScoutingView.all`), `Navigation.swift` (`scoutingOrder`, `scoutingHidesOutsiders`), `ScoutingPresentation.swift` (`AllCandidatesSheet`, `ScoutingCandidateRow.figureText`, labels), `AppModel+Scouting.swift`, `LineupApp/Sources/LineupAppUI/Advice/ScoutingScreen.swift`, `ScoutingCandidatesTab.swift`, `Theme.swift` if a measure is needed, `LineupApp/Sources/LineupApp/main.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/ScoutingAllTabTests.swift` (new), `ScoutingPresentationTests.swift`

- [ ] Step 1: write the failing tests (the tabs and the All tab's count; the sheet's rows follow the engine's order under each order; the figure beside the name; the switch's line and the empty sentence; the navigation's defaults).
- [ ] Step 2: implement Core and the view (`ScoutingAllTab`: the paste row with the Order by control and the switch at its end, the rows in one plain stack, the hidden list and notes).
- [ ] Step 3: pictures `scouting-all`, `scouting-all-reach`, `scouting-all-hiding`, `scouting-all-small`; a scroll-check case with every row open.
- [ ] Step 4: `tools/test_app.sh`; draw the pictures and look; run the scroll check.
- [ ] Step 5: notes (`engine.md`, `app.md`, `history.md`, `plans.md`, `CLAUDE.md` counts); commit.
