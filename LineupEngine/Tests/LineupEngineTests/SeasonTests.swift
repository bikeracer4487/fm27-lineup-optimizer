import Testing
@testable import LineupEngine

@Suite struct SeasonTests {
    @Test func aSeasonStartsOnTheFirstOfAugust() {
        #expect(Season(containing: Day(year: 2030, month: 7, day: 31)!) == Season(startYear: 2030))
        #expect(Season(containing: Day(year: 2030, month: 6, day: 30)!) == Season(startYear: 2029))
        #expect(Season(containing: Day(year: 2030, month: 8, day: 1)!) == Season(startYear: 2030))
        #expect(Season(startYear: 2030).label == "2030/31")
        #expect(Season(label: "2030/31") == Season(startYear: 2030))
        #expect(Season(label: "2030/32") == nil && Season(label: "2030-31") == nil && Season(label: "30/31") == nil)
        #expect(Season(startYear: 2099).label == "2099/00")
        #expect(Season(label: "2099/00") == Season(startYear: 2099))
        #expect(Season(startYear: 2030).start == Day(year: 2030, month: 8, day: 1)!)
    }

    @Test func seasonsAndClubSeasonsAreOrdered() {
        #expect(Season(startYear: 2029) < Season(startYear: 2030))
        let a = ClubSeason(club: "B", season: Season(startYear: 2029))
        let b = ClubSeason(club: "A", season: Season(startYear: 2030))
        let c = ClubSeason(club: "C", season: Season(startYear: 2030))
        #expect(a < b && b < c)
    }

    @Test func aDayKnowsItsYearAndMonth() {
        let day = Day(year: 2031, month: 3, day: 9)!
        #expect(day.year == 2031 && day.month == 3)
    }
}
