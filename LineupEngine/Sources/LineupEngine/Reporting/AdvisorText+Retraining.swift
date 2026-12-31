import Foundation

/// The retraining table and its top list in words.
extension AdvisorText {
    /// The passage over the table of every player.
    public static let retrainingTableLines = [
        "Each figure is the player's rating at that slot of the primary tactic if he were natural there, with his position rating now under it.",
        "Press a figure to have him learn that position: the Individual tab then advises a role under it, and Match Selection favours him there for minutes in lesser fixtures. Press the filled figure to stop. A player learns one position at a time: Stop one before choosing another.",
        "A position he is already natural at cannot be chosen, a goalkeeper learns only in goal, and nobody else learns there.",
    ]

    /// A suggestion's caution while he is under solid at a position of his place in an eleven (16 December 2026, the
    /// owner: he would not start a retraining while a player is low where he already plays): "He is 1 at defensive
    /// midfield, where he plays in your first eleven: learn that first."
    public static func learnElevenSlotFirst(position: Position, familiarity: Int, eleven: TrainingSlotBasis) -> String {
        let which: String
        switch eleven {
        case .firstEleven: which = "first eleven"
        case .secondEleven: which = "second eleven"
        case .chosen, .retraining, .potential, .ownSlot, .noOwnSlot: which = "elevens"
        }
        return "He is \(familiarity) at \(PositionText.plain(position)), where he plays in your \(which): learn that first."
    }

    /// "Learn left-centre midfield": a suggestion's headline names the place in the tactic.
    public static func learn(_ slot: SlotID) -> String { "Learn \(PositionText.plain(slot))" }

    /// "1 at striker in possession, 18 at left attacking midfield out of possession"; one figure where both are the same.
    public static func familiarity(_ place: PlaceFamiliarity) -> String {
        guard place.ipPosition != place.oopPosition else {
            return "\(place.ipFamiliarity) at \(PositionText.plain(place.ipPosition))"
        }
        return "\(place.ipFamiliarity) at \(PositionText.plain(place.ipPosition)) in possession, "
            + "\(place.oopFamiliarity) at \(PositionText.plain(place.oopPosition)) out of possession"
    }

    /// Where a suggested player plays now and how familiar he is there: "Now left striker in your second eleven: 1 at ...".
    public static func playsNow(_ staying: RetrainingStaying) -> String {
        guard let place = staying.playsAt else { return "Now in neither eleven" }
        let eleven = staying.eleven == .firstEleven ? "first eleven" : "second eleven"
        return "Now \(PositionText.plain(place.slot)) in your \(eleven): \(familiarity(place))"
    }

    /// What the Individual tab has him training, with his familiarity there when it is not where he plays; nil with no advice.
    public static func trainsNow(_ staying: RetrainingStaying) -> String? {
        guard let training = staying.training else { return nil }
        let line = "Training for \(PositionText.plain(training.slot)) on the Individual tab: "
            + "\(ipRole(training)) and \(oopRole(training))"
        guard let place = staying.finishes, place.slot != staying.playsAt?.slot else { return line }
        return "\(line). He is \(familiarity(place))"
    }

    /// What finishing the place he trains for would add instead, and how much more the suggestion does; nil with no such
    /// place.
    public static func stayingLine(_ suggestion: RetrainingSuggestion) -> String? {
        let staying = suggestion.staying
        guard let place = staying.finishes else { return nil }
        let name = PositionText.plain(place.slot)
        if place.isNatural { return "He is natural at \(name) already, so there is nothing more to gain by staying" }
        guard let effect = gainEffect(first: staying.firstElevenGain, second: staying.secondElevenGain) else {
            return "Finishing \(name) instead would add nothing to either eleven"
        }
        let more = String(format: "%.1f", suggestion.advantage)
        return "Finishing \(name) instead, he would \(effect): "
            + (more == "0.0" ? "this adds a little more" : "this adds \(more) more")
    }

    /// A suggestion's reasons: what each eleven would gain with him natural at both halves of the place, what finishing
    /// the place he trains for would add instead, those already learning the position, how long he would take when there
    /// is an estimate, and which half comes first when he lacks both.
    public static func retrainingReasons(_ suggestion: RetrainingSuggestion) -> [String] {
        let place = suggestion.place
        let both = place.ipPosition == place.oopPosition ? "" : " in both phases"
        let effect = gainEffect(first: suggestion.firstElevenGain, second: suggestion.secondElevenGain)
            ?? "lift the two elevens' ratings a little"
        // With a retraining under way counted as finished, the gains are what he adds on top of it.
        let lead = suggestion.countsUnderWay ? "With the retrainings under way finished, as a natural" : "As a natural"
        var lines = ["\(lead) at \(PositionText.plain(place.slot))\(both) he would \(effect)"]
        if let staying = stayingLine(suggestion) { lines.append(staying) }
        lines += suggestion.rivals.map { retrainingRivalLine($0, position: suggestion.choice.position) }
        let first = PositionText.plain(suggestion.choice.position)
        if let weeks = weeksToSolidLine(weeks: suggestion.weeks, basis: suggestion.weeksBasis, at: "at \(first)") {
            lines.append(weeks)
        }
        if place.toLearn.count > 1 { lines.append("He learns \(first) first, then \(PositionText.plain(place.toLearn[1]))") }
        return lines
    }

    /// The weeks a retraining should take to solid and whose pace that is, or why no weeks are given; nil with neither.
    static func weeksToSolidLine(weeks: Int?, basis: WeeksBasis?, at place: String = "there") -> String? {
        switch (weeks, basis) {
        case (let weeks?, .measured(let count, let band, let after)?):
            return "About \(weeks) \(weeks == 1 ? "week" : "weeks") to be solid \(place), \(measuredPace(count: count, band: band, after: after))"
        case (let weeks?, .ownPace?), (let weeks?, .estimate?), (let weeks?, nil):
            return "About \(weeks) \(weeks == 1 ? "week" : "weeks") to be solid \(place), at his age and Versatility"
        case (nil, .measured(let count, let band, let after)?):
            // The band's middle pace is nothing: no weeks can be given, and the card says why.
            return "No weeks are given: half or more of your \(count) retrainings of players of \(name(band, after: after)) gained nothing"
        case (nil, .ownPace?), (nil, .estimate?), (nil, nil):
            return nil
        }
    }

    /// Whose pace a measured figure of weeks is: "at the pace of 6 of your retrainings of players of 20 or under".
    public static func measuredPace(count: Int, band: AgeBand, after: Int?) -> String {
        "at the pace of \(count) of your retrainings of players of \(name(band, after: after))"
    }

    /// What a player natural at a position would do to the two elevens' total ratings: "lift the first eleven's ratings
    /// by 0.7 in all and the second eleven's by 3.1"; nil when neither figure shows.
    static func gainEffect(first: Double, second: Double) -> String? {
        func figure(_ gain: Double) -> String { String(format: "%.1f", abs(gain)) }
        func shows(_ gain: Double) -> Bool { figure(gain) != "0.0" }
        func verb(_ gain: Double) -> String { gain > 0 ? "lift" : "lower" }
        switch (shows(first), shows(second)) {
        case (true, true):
            // The second eleven's verb is written only when it differs from the first's.
            let again = verb(second) == verb(first) ? "" : "\(verb(second)) "
            return "\(verb(first)) the first eleven's ratings by \(figure(first)) in all and \(again)the second eleven's by \(figure(second))"
        case (true, false): return "\(verb(first)) the first eleven's ratings by \(figure(first)) in all"
        case (false, true): return "\(verb(second)) the second eleven's ratings by \(figure(second)) in all"
        case (false, false): return nil
        }
    }

    /// A retraining under way in three lines: whether to go on (nil when it has reached solid and still adds), what he
    /// would add as a natural, and where he stands today. `isCaution` when the verdict is to consider stopping.
    public static func underWayLines(_ row: RetrainingUnderWay) -> (verdict: String?, isCaution: Bool, worth: String, today: String) {
        let place = PositionText.plain(row.choice.position)
        func weeks(_ n: Int) -> String { "\(n) \(n == 1 ? "week" : "weeks")" }
        func figure(_ value: Double) -> String { String(format: "%.1f", value) }

        let verdict: String?
        switch row.verdict {
        case nil: verdict = nil
        case .keepGoing?:
            let going: String
            switch (row.weeksLeft, row.weeksBasis) {
            case (let left?, .ownPace?): going = "Keep going: about \(weeks(left)) to solid at his pace."
            case (let left?, .measured(let count, let band, let after)?):
                going = "Keep going: about \(weeks(left)) to solid, \(measuredPace(count: count, band: band, after: after))."
            case (let left?, .estimate?):
                going = "Keep going: about \(weeks(left)) to solid, by the estimate from earlier versions of the game."
            case (_, _): going = "Keep going."
            }
            // He adds nothing on top of the others, but the one ahead of him is further off: better later.
            if let later = row.betterLater {
                let off = later.weeksFurther.map { "but is \(weeks($0)) further from solid." }
                    ?? "how far he is from solid is not known yet."
                verdict = "\(going) \(later.name), also learning \(place), would rate \(figure(later.ratingGap)) higher there as a natural"
                    + (later.weeksFurther == nil ? "; " : " ") + off
            } else {
                verdict = going
            }
        case .nothingToGain?:
            verdict = "Consider stopping: as a natural at \(place) he would lift neither eleven."
        case .overtaken(let by, let gap, let nearer)?:
            let off = nearer > 0 ? "is \(weeks(nearer)) nearer to solid" : "is no further from solid"
            verdict = "Consider stopping: \(by), also learning \(place), would rate \(figure(gap)) higher there as a natural and \(off)."
        case .stalled?:
            verdict = "Consider stopping: his rating there has not moved; check in the game that he is training there."
        }
        let isCaution: Bool
        switch row.verdict {
        case .nothingToGain?, .overtaken?, .stalled?: isCaution = true
        case .keepGoing?, nil: isCaution = false
        }

        let lead = row.countsOthers ? "With the other retrainings under way finished, as a natural" : "As a natural"
        let worth = gainEffect(first: row.firstElevenGain, second: row.secondElevenGain)
            .map { "\(lead) at \(place) he would \($0)" } ?? "\(lead) at \(place) he would add nothing to either eleven"

        let standing: String
        switch row.placeToday {
        case .first: standing = "first choice there"
        case .second: standing = "second choice there"
        case .neither: standing = "in neither eleven there"
        }
        let today = "Today he rates \(figure(row.ratingNow)) at \(place) (familiarity \(row.familiarity)), \(standing); "
            + "as a natural he would rate \(figure(row.ratingIfNatural))."
        return (verdict, isCaution, worth, today)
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

    /// The line over the two menus for choosing a player and a slot (19 December 2026).
    public static let chosenRetrainingIntro = "For a player you expect to grow into a place. The suggestions below judge him on today's attributes, so they can miss one with room to develop. The Individual tab then works out his focus and roles for that place until you stop it."

    /// What choosing the slot would have him learn and how he rates there, and, with another retraining under way
    /// (`learning`), that this replaces it. Today's attributes only: nothing here forecasts his growth.
    public static func chosenSlotLines(_ reading: ChosenSlotReading, learning: Position?) -> [String] {
        func figure(_ value: Double) -> String { String(format: "%.1f", value) }
        let place = PositionText.plain(reading.slot)
        var lines = [reading.isNatural
            ? "He is natural at \(place), where he rates \(figure(reading.ratingNow)): his training is worked out for that place."
            : "At \(place) he would learn \(PositionText.plain(reading.position)), where he is \(reading.familiarity) now. "
                + "With today's attributes he rates \(figure(reading.ratingNow)) in that place, and \(figure(reading.ratingIfNatural)) as a natural."]
        if let learning, learning != reading.position {
            lines.append("He is learning \(PositionText.plain(learning)): this replaces it.")
        }
        return lines
    }

    /// Under the lines of a slot he is set to already.
    public static let alreadyTrainingThere = "He is already training for that place."

    /// What choosing a player for a slot did.
    public static func chosenTraining(name: String, slot: SlotID) -> String {
        "\(name) is now training for \(PositionText.plain(slot)), your choice. Set it up in the game as well: the Individual tab has the focus and roles."
    }

    /// What a player chosen for a slot is doing, on his row: "Training for left back, your choice".
    public static func trainingFor(_ slot: SlotID) -> String { "Training for \(PositionText.plain(slot)), your choice" }
}
