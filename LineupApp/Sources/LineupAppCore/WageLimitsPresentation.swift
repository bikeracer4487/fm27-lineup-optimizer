import Foundation
import LineupEngine

/// One of the club's three wage figures the owner types.
public enum WageLimitField: CaseIterable, Sendable { case wageBudget, wagesSpent, highestWage }

/// One of the club's three wage figures over Scouting's candidates: its label, in the period the squads' wages are
/// shown by, and what is kept in it.
public struct WageLimitRow: Equatable, Sendable {
    public var field: WageLimitField
    /// "Wage budget, a year", "Wages spent, a year", "Highest wage you can offer, a year".
    public var label: String
    /// The figure as kept, for the period, rounded to a whole unit, with a comma between each group of three digits:
    /// "1,560,000"; blank when none is.
    public var text: String
}

/// The club's wage budget, wages spent and highest wage, which give each pasted candidate's wage lines their ceiling,
/// budget left and most to offer (`WageRange.guide`). They were typed on the Contracts screen until it was removed on
/// 13 December 2026; they are typed on Scouting's Candidates tab now and kept in the scouting file.
public enum WageLimitsPresentation {
    /// The engine's line over the three fields.
    public static var intro: String { AdvisorText.wageFiguresIntro }

    static func per(_ period: WagePeriod) -> String {
        switch period {
        case .weekly: "a week"
        case .monthly: "a month"
        case .yearly: "a year"
        }
    }

    /// A club figure's label, in the period wages are shown by: "Wage budget, a year".
    public static func label(_ field: WageLimitField, period: WagePeriod) -> String {
        switch field {
        case .wageBudget: "Wage budget, \(per(period))"
        case .wagesSpent: "Wages spent, \(per(period))"
        case .highestWage: "Highest wage you can offer, \(per(period))"
        }
    }

    /// A weekly figure as its field shows it: for the period, rounded to a whole unit, with a comma between each
    /// group of three digits; blank for none.
    static func text(perWeek: Double?, period: WagePeriod) -> String {
        perWeek.map { TypedNumber.grouped(Int(period.amount(perWeek: $0).rounded())) } ?? ""
    }

    static func rows(_ limits: WageLimits, money: MoneyStyle) -> [WageLimitRow] {
        WageLimitField.allCases.map { field in
            let perWeek: Double?
            switch field {
            case .wageBudget: perWeek = limits.wageBudgetPerWeek
            case .wagesSpent: perWeek = limits.wagesSpentPerWeek
            case .highestWage: perWeek = limits.highestWagePerWeek
            }
            return WageLimitRow(field: field, label: label(field, period: money.period),
                                text: text(perWeek: perWeek, period: money.period))
        }
    }
}

/// The two keys of the file the Contracts screen kept that are still used: read once, by `carryOverWageLimits`.
struct WageLimitsLeftBehind: Decodable {
    var limits: WageLimits?
    var limitsEntered: Day?
}

extension AppModel {
    /// The three fields over Scouting's candidates, from the figures kept.
    public var wageLimitRows: [WageLimitRow] {
        WageLimitsPresentation.rows(scouting.limits, money: squad.book.moneyStyle)
    }

    /// Sets one of the club's wage figures from what the owner typed, in the period the squads' wages are shown by,
    /// kept by the week. Blank clears it and 0 is a value. The day entered is today in the game, or nil once all three
    /// are blank. Saves the scouting file and nothing else; does not plan. The candidates' wage lines are worked out
    /// when read, so they follow at once.
    public func setWageLimit(_ field: WageLimitField, text: String) {
        let perWeek = TypedNumber.value(text).map { squad.book.moneyStyle.period.perWeek(Double($0)) }
        var limits = scouting.limits
        switch field {
        case .wageBudget: limits.wageBudgetPerWeek = perWeek
        case .wagesSpent: limits.wagesSpentPerWeek = perWeek
        case .highestWage: limits.highestWagePerWeek = perWeek
        }
        guard limits != scouting.limits else { return }
        scouting.limits = limits
        let none = limits.wageBudgetPerWeek == nil && limits.wagesSpentPerWeek == nil && limits.highestWagePerWeek == nil
        scouting.limitsEntered = none ? nil : settings.currentDate
        save(.scouting)
    }

    /// Once, at the first start after the Contracts screen was removed: takes the wage figures the owner typed there
    /// from the file it kept (`contracts.json`), which is read and left as it is, and keeps them in the scouting file.
    /// With no such file, or one that cannot be read, there is nothing to take. Either way it is not tried again, so
    /// figures the owner later clears stay cleared. Not when the scouting file could be neither read nor moved aside,
    /// which is never written over.
    func carryOverWageLimits(from store: Store) {
        guard !scouting.limitsCarriedOver, !store.isLeftUnread(.scouting) else { return }
        if let kept = store.readLeftBehind("contracts", as: WageLimitsLeftBehind.self), let limits = kept.limits,
           scouting.limits == .none {
            scouting.limits = limits
            scouting.limitsEntered = kept.limitsEntered
        }
        scouting.limitsCarriedOver = true
        save(.scouting)
    }
}
