import Foundation

/// The retraining table and its top list in words.
extension AdvisorText {
    /// The passage over the table of every player.
    public static let retrainingTableLines = [
        "Each figure is the player's rating at that slot of the primary tactic if he were natural there, with his position rating now under it.",
        "Press a figure to have him learn that position: the Individual tab then advises a role under it, and Match Selection favours him there for minutes in lesser fixtures. Press the filled figure to stop. A player learns one position at a time: Stop one before choosing another.",
        "A position he is already natural at cannot be chosen, a goalkeeper learns only in goal, and nobody else learns there.",
    ]

    /// A suggested retraining's reasons: what each eleven would gain with him natural at the position, and the estimate
    /// of how long he would take, when there is one.
    public static func retrainingReasons(_ suggestion: RetrainingSuggestion) -> [String] {
        let position = PositionText.plain(suggestion.choice.position)
        func figure(_ gain: Double) -> String { String(format: "%.1f", abs(gain)) }
        func shows(_ gain: Double) -> Bool { figure(gain) != "0.0" }
        let first = suggestion.firstElevenGain, second = suggestion.secondElevenGain
        func verb(_ gain: Double) -> String { gain > 0 ? "lift" : "lower" }
        let effect: String
        switch (shows(first), shows(second)) {
        case (true, true):
            // The second eleven's verb is written only when it differs from the first's.
            let again = verb(second) == verb(first) ? "" : "\(verb(second)) "
            effect = "\(verb(first)) the first eleven's ratings by \(figure(first)) in all and \(again)the second eleven's by \(figure(second))"
        case (true, false): effect = "\(verb(first)) the first eleven's ratings by \(figure(first)) in all"
        case (false, true): effect = "\(verb(second)) the second eleven's ratings by \(figure(second)) in all"
        case (false, false): effect = "lift the two elevens' ratings a little"
        }
        // With a retraining under way counted as finished, the gains are what he adds on top of it.
        let lead = suggestion.countsUnderWay ? "With the retrainings under way finished, as a natural" : "As a natural"
        var lines = ["\(lead) at \(position) he would \(effect)"]
        lines += suggestion.rivals.map { retrainingRivalLine($0, position: suggestion.choice.position) }
        if let weeks = suggestion.weeks {
            switch suggestion.weeksBasis {
            case .measured(let count, let band, let after)?:
                lines.append("About \(weeks) \(weeks == 1 ? "week" : "weeks") to be solid there, \(measuredPace(count: count, band: band, after: after))")
            case .ownPace?, .estimate?, nil:
                lines.append("About \(weeks) weeks to be rated 10 there, at his age and Versatility")
            }
        }
        return lines
    }

    /// Whose pace a measured figure of weeks is: "at the pace of 6 of your retrainings of players of 20 or under".
    public static func measuredPace(count: Int, band: AgeBand, after: Int?) -> String {
        "at the pace of \(count) of your retrainings of players of \(name(band, after: after))"
    }

    /// A player already learning the position a suggestion is for: which of the two would rate higher there as a
    /// natural, and how far he is from solid when that is known. A gap that shows as 0.0 is "the same".
    public static func retrainingRivalLine(_ rival: RetrainingRival, position: Position) -> String {
        let place = PositionText.plain(position)
        let figure = String(format: "%.1f", abs(rival.ratingGap))
        let compared = figure == "0.0" ? "the same" : "\(figure) \(rival.ratingGap > 0 ? "higher" : "lower")"
        let lead = "\(rival.name) is already learning \(place): as a natural he would rate \(compared) there"
        guard let weeks = rival.weeksToSolid else { return lead + "." }
        return "\(lead), and is about \(weeks) \(weeks == 1 ? "week" : "weeks") from solid."
    }

    /// The cautions a retraining may carry, as Training's recommendations word them. The first is said once over the
    /// list of suggestions, since it is true of every estimate; the others on the suggestion they apply to.
    public static let retrainingTimingsCaution = "Timings are estimates from earlier versions of the game; none is published for FM27"
    public static let mayNeverBeNatural = "He may never become natural there"
    public static let lowVersatilityCaution = "Low Versatility: this may take 18 months or more"

    /// What pressing another figure says of a player with a retraining under way.
    public static func alreadyLearning(name: String, position: Position) -> String {
        "\(name) is learning \(PositionText.plain(position)). Stop that before choosing another position for him."
    }
}
