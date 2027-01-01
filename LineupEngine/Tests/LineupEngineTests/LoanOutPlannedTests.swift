import Foundation
import Testing
@testable import LineupEngine

/// A player in the squad plan's first eleven one season on stays at home
/// (docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md).
extension LoanOutTests {
    var planned: LoanOutProspect {
        var prospect = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil)
        prospect.plannedFirstAt = .M_R
        return prospect
    }

    @Test func aPlayerOfThePlansFirstElevenStaysAtHome() throws {
        // Unplanned, a league passes and he is loaned out.
        let without = try advice(lad())
        #expect(without.loanHimOut && without.stayReason == nil)
        let with = try advice(lad(), prospect: planned)
        #expect(!with.loanHimOut && with.aim == nil && with.fallback == nil)
        #expect(with.stayReason == .inThePlan(slot: .M_R))
        #expect(!with.growingToSell && !with.renewFirst)
    }

    @Test func thePlanComesBeforeTheU18sReason() throws {
        let boy = lad(age: 17, squad: .u18)
        #expect(try advice(boy).stayReason == .inTheU18s(age: 17))
        #expect(try advice(boy, prospect: planned).stayReason == .inThePlan(slot: .M_R))
    }

    @Test func thePlanDoesNotChangeWhoIsNotConsidered() throws {
        #expect(try place(lad(), prospect: planned, firstChoiceAt: .D_L) == .notConsidered(.firstChoice(.D_L)))
        #expect(try place(lad(), prospect: planned, neededAt: .M_C) == .notConsidered(.neededAsCover(.M_C)))
        #expect(try place(lad(), prospect: planned, gettingMatches: true) == .notConsidered(.gettingMatches))
        #expect(try place(lad(potential: 104), prospect: planned) == .notConsidered(.atPotential))
        #expect(try place(lad(age: 24), prospect: planned) == .notConsidered(.tooOld(consideredToAge: 23)))
        #expect(try place(youth(age: 16), prospect: planned) == .notConsidered(.youthContract(loanFromAge: 17)))
    }

    @Test func aProspectTakesThePlansSlotFromHisOutlook() {
        #expect(LoanOutProspect(outlook: nil, rules: rules).plannedFirstAt == nil)
        #expect(LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil).plannedFirstAt == nil)
    }

    @Test func thePlansLines() throws {
        let place = "In your first eleven a season on at right midfield (Squad plan)"
        #expect(AdvisorText.plannedFirstEleven(at: .M_R) == place)
        #expect(AdvisorText.loanStayReason(.inThePlan(slot: .M_R), rules: rules) == place + ": keep him and play him.")
        let young = "In your save 3 or more first-team starts a month grew a player of 18 more than a loan with regular "
            + "starts, and 1 or 2 grew him less: give him 3."
        #expect(AdvisorText.loanPlanStarts(age: 18, rules: rules) == young)
        #expect(AdvisorText.loanPlanStarts(age: 17, rules: rules) == young)
        #expect(AdvisorText.loanPlanStarts(age: 19, rules: rules) == AdvisorText.loanFirstTeamStarts)
        #expect(AdvisorText.loanPlanStarts(age: 23, rules: rules) == AdvisorText.loanFirstTeamStarts)
        #expect(AdvisorText.loanPlanStarts(age: 24, rules: rules) == nil)

        let at18 = try advice(lad(age: 18), prospect: planned)
        #expect(AdvisorText.loanLines(at18, rules: rules, monthsOrFewer: 12)
                == [place + ": keep him and play him.", young])
        let at20 = try advice(lad(age: 20), prospect: planned)
        #expect(AdvisorText.loanLines(at20, rules: rules, monthsOrFewer: 12)
                == [place + ": keep him and play him.", AdvisorText.loanFirstTeamStarts])
        // Another reason to stay says nothing of the plan.
        let boy = try advice(lad(age: 17, squad: .u18))
        #expect(AdvisorText.loanLines(boy, rules: rules, monthsOrFewer: 12)
                == [AdvisorText.loanStayReason(.inTheU18s(age: 17), rules: rules)])
    }

    @Test func theSavesStartsForAPlannedPlayer() {
        let save = rules.save.value
        #expect(save.planStartsYoungToAge == 18 && save.planStartsYoung == 3)
        #expect(rules.save.evidence == .fm27Measured)
    }
}
