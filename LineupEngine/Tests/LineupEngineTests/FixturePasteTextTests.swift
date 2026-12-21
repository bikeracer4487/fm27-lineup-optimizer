import Testing
@testable import LineupEngine

@Suite struct FixturePasteTextTests {
    private func day(_ iso: String) -> Day { Day(iso: iso)! }

    @Test func theHeadingNamesTheSeason() {
        #expect(FixturePasteText.heading(seasonStart: day("2033-06-01")) == "Season 2033/34, from the game")
        #expect(FixturePasteText.heading(seasonStart: day("2099-06-01")) == "Season 2099/00, from the game")
    }

    @Test func theTitlesCount() {
        #expect(FixturePasteText.added(2) == "2 added")
        #expect(FixturePasteText.moved(1) == "1 moved")
        #expect(FixturePasteText.changed(3) == "3 changed")
        #expect(FixturePasteText.removed(1) == "1 removed")
    }

    @Test func theSummaryJoinsTheCounts() {
        #expect(FixturePasteText.summary(["2 added", "1 removed"])
            == "2 added, 1 removed. Nothing is changed until you press Apply.")
    }

    @Test func aMatchInOneLine() {
        #expect(FixturePasteText.match(on: day("2033-09-06"), "Benfica", venue: "away", competition: "Champions League")
            == "Tue 6 Sep: Benfica (away), Champions League")
        #expect(FixturePasteText.match(on: day("2033-09-06"), "Benfica", venue: nil, competition: nil) == "Tue 6 Sep: Benfica")
    }

    @Test func aMovedMatch() {
        #expect(FixturePasteText.move("Man Utd", venue: "away", competition: "League", from: day("2033-09-03"), to: day("2033-09-04"))
            == "Man Utd (away), League: Sat 3 Sep to Sun 4 Sep")
        #expect(FixturePasteText.move("Chelsea", venue: "home", competition: "Cup", from: day("2034-05-20"), to: day("2034-05-27"),
                                      becomes: ("neutral", "Cup"))
            == "Chelsea (home), Cup: Sat 20 May to Sat 27 May, becomes Chelsea (neutral), Cup")
    }

    @Test func aChangedMatch() {
        #expect(FixturePasteText.change(on: day("2033-09-24"), "Liverpool", from: ("home", "Friendly"), to: ("away", "Friendly"))
            == "Sat 24 Sep: Liverpool (home), Friendly, becomes Liverpool (away), Friendly")
    }

    @Test func theNotes() {
        #expect(FixturePasteText.confirmedDiffers(on: day("2033-08-20"), "Southampton")
            == "Southampton on Sat 20 Aug has a confirmed lineup, so it stays as it is, though the game's list differs. "
            + "To change it, unlock it in Match Selection first.")
        #expect(FixturePasteText.unknownCompetition("UEFA Super Cup")
            == "\"UEFA Super Cup\" is not a competition the app knows. A new match in it is saved with its competition not set.")
        #expect(FixturePasteText.leftOut("Benfica", on: day("2033-08-20"), keptBy: "Southampton")
            == "Benfica cannot be put on Sat 20 Aug: Southampton keeps that day in the app, and a club plays one match a day.")
        #expect(FixturePasteText.allBefore(today: day("2033-08-20"))
            == "Every match in this list is before today in the game (20 Aug 2033), so there is nothing to compare.")
        #expect(FixturePasteText.nothingToChange == "The app's fixtures already match the game's.")
    }
}
