import Foundation

/// The words of a player's wage limit. A limit is written "about" and to three figures, since it is no closer than that.
extension AdvisorText {
    public static let nobodyAboveLimit = "Nobody is paid above his wage limit."
    public static let aboveLimitIntro = "Every player paid above his wage limit, the furthest above it first, whenever his contract ends."

    /// "about $10,800,000 a year".
    static func limitFigure(_ perWeek: Double, _ money: MoneyStyle) -> String {
        let amount = money.period.amount(perWeek: perWeek)
        let step = amount >= 1000 ? pow(10, (log10(amount)).rounded(.down) - 2) : 1
        let rounded = (amount / step).rounded() * step
        return "about \(Display.wage(perWeek: money.period.perWeek(rounded), money))"
    }

    /// "28% above" up to twice the limit, "2.3 times" from there; under 1% "just above".
    private static func distance(_ times: Double) -> String {
        if times >= 2 { return "\(String(format: "%.1f", (times * 10 + 1e-9).rounded(.down) / 10)) times" }
        let percent = Display.percent(times - 1)
        return percent == "0%" ? "just above" : "\(percent) above"
    }

    /// His limit, what he is paid against it and, from 30, the limit at the ability expected of him later; for one
    /// still developing who is paid above it, that it is no reason to sell him.
    public static func wageLimitLines(_ standing: WageLimitStanding, stillDeveloping: Bool = false, money: MoneyStyle) -> [String] {
        let limit = "His wage limit is \(limitFigure(standing.limitPerWeek, money)), for ability \(standing.ability) at age \(standing.age) in the \(standing.league)."
        let paid = Display.wage(perWeek: standing.paidPerWeek, money)
        let against: String
        switch standing.verdict {
        case .within where standing.paidPerWeek <= 0: against = "He is paid no wage now."
        case .within: against = "He is paid \(paid), \(Display.percent(standing.times)) of it."
        case .above(let times), .sell(let times): against = "He is paid \(paid), \(distance(times)) it."
        }
        var lines = ["\(limit) \(against)"]
        if let later = standing.later {
            let seasons = "\(later.seasons) \(later.seasons == 1 ? "season" : "seasons")"
            let then = later.limitPerWeek.map { "his limit then would be \(limitFigure($0, money))" }
                ?? "no limit is given for an ability that low"
            lines.append("In \(seasons) this tool expects his ability to be about \(later.ability) (its own estimate: no test measures decline): \(then).")
        }
        if stillDeveloping, standing.verdict != .within { lines.append(stillDevelopingLine) }
        return lines
    }

    /// Added to Player Removal's reason, and said of him wherever he is shown above his limit (`stillDevelopingLine`).
    static let wageNotCountedWhileDeveloping = ": not counted against him while he is still developing"
    public static let stillDevelopingLine = "He is still developing, so this is no reason to sell him: the limit is for his ability today."

    /// What the agent's figure says against his limit. One still developing (`RemovalAdvice.isStillDeveloping`) is never
    /// sold for it.
    public static func wageLimitVerdictLine(_ verdict: WageLimitVerdict, stillDeveloping: Bool = false) -> String {
        switch verdict {
        case .sell(let times) where stillDeveloping:
            "The agent's figure is \(distance(times)) his wage limit, which is for his ability today. He is still developing: negotiate."
        case .within: "The agent's figure is within his wage limit."
        case .above(let times): "The agent's figure is \(distance(times)) his wage limit: negotiate."
        case .sell(let times): "The agent's figure is \(distance(times)) his wage limit: sell him rather than pay it."
        }
    }

    /// Player Removal's reason: "Paid $27,000,000 a year, 2.5 times his wage limit of about $10,800,000 a year".
    static func paidOverLimit(_ standing: WageLimitStanding, money: MoneyStyle) -> String {
        "Paid \(Display.wage(perWeek: standing.paidPerWeek, money)), \(distance(standing.times)) his wage limit of \(limitFigure(standing.limitPerWeek, money))"
    }

    /// How far to trust a limit.
    public static func wageLimitEvidence(_ rules: WageLimitRules) -> String {
        "A wage limit is what one in four \(rules.league) players of his ability and age, up to 31, was paid more than on \(fullDay(rules.measuredOn)) in your save. It is not what he will ask, and it goes out of date as wages rise."
    }
}
