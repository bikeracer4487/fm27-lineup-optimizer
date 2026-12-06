import Testing
@testable import LineupEngine

/// The sentence for what a player's kept readings show of his ability, and how well it is backed.
@Suite struct AbilityRecordTextTests {
    func day(_ y: Int, _ m: Int, _ d: Int) -> Day { Day(year: y, month: m, day: d)! }

    @Test func rising() {
        #expect(AdvisorText.abilityRecordLine(.rising(points: 3, since: day(2029, 9, 12), lastRise: day(2030, 2, 4)))
                == "His ability has risen 3 since 12 Sep 2029, last on 4 Feb 2030.")
        #expect(AdvisorText.abilityRecordLine(.rising(points: 1, since: day(2029, 9, 12), lastRise: day(2030, 2, 4)))
                == "His ability has risen 1 since 12 Sep 2029, last on 4 Feb 2030.")
    }

    @Test func flat() {
        #expect(AdvisorText.abilityRecordLine(.flat(ability: 121, was: 121, since: day(2029, 6, 4)))
                == "No rise in his ability since 4 Jun 2029: 121 then and now.")
    }

    @Test func flatAfterASmallDipGivesBothFigures() {
        #expect(AdvisorText.abilityRecordLine(.flat(ability: 121, was: 123, since: day(2029, 6, 4)))
                == "No rise in his ability since 4 Jun 2029: 123 then, 121 now.")
    }

    @Test func falling() {
        #expect(AdvisorText.abilityRecordLine(.falling(best: 125, bestDay: day(2029, 6, 4), below: 4))
                == "His ability is 4 below his best, 125 on 4 Jun 2029.")
    }

    @Test func atPotential() {
        #expect(AdvisorText.abilityRecordLine(.atPotential(ability: 121))
                == "He is at his potential ability, 121: there is no room to rise.")
    }

    @Test func tooShort() {
        #expect(AdvisorText.abilityRecordLine(.tooShort(days: 95))
                == "His readings cover only 3 months, too short to say whether he is still improving.")
        #expect(AdvisorText.abilityRecordLine(.tooShort(days: 20))
                == "His readings cover less than a month, too short to say whether he is still improving.")
        #expect(AdvisorText.abilityRecordLine(.tooShort(days: 30))
                == "His readings cover only 1 month, too short to say whether he is still improving.")
    }

    @Test func unknown() {
        #expect(AdvisorText.abilityRecordLine(.unknown) == "No readings of his ability are kept yet.")
    }

    @Test func theJudgementsAreThisToolsEstimate() {
        #expect(AbilityRecord.flat(ability: 121, was: 121, since: day(2029, 6, 4)).basis == .derived)
        #expect(AbilityRecord.falling(best: 125, bestDay: day(2029, 6, 4), below: 4).basis == .derived)
        #expect(AbilityRecord.tooShort(days: 95).basis == .derived)
    }

    @Test func theFiguresAreTheGames() {
        #expect(AbilityRecord.rising(points: 3, since: day(2029, 9, 12), lastRise: day(2030, 2, 4)).basis == .fm27Measured)
        #expect(AbilityRecord.atPotential(ability: 121).basis == .fm27Measured)
        #expect(AbilityRecord.unknown.basis == .fm27Measured)
    }
}
