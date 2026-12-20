import Foundation

/// The words of the squad plan (`docs/superpowers/specs/2026-12-20-fm27-squad-plan-design.md`).
extension AdvisorText {
    /// How far ahead the plan looks, as a sentence says it: "in one season", "in two seasons".
    public static func squadPlanHorizon(seasons: Int) -> String {
        "in \(squadPlanSeasons(seasons))"
    }

    private static func squadPlanSeasons(_ seasons: Int) -> String {
        switch seasons {
        case 1: "one season"
        case 2: "two seasons"
        default: "\(seasons) seasons"
        }
    }

    /// Over the plan.
    public static func squadPlanIntro(seasons: Int) -> String {
        "The two elevens this tool expects \(squadPlanHorizon(seasons: seasons)), and what the players in them should start learning."
    }

    /// What is said once over the plan: that it is a forecast and how it is made, what it does not know, and the
    /// training facilities level the reach estimates assumed when none is set.
    public static func squadPlanNotes(seasons: Int, assumedFacilities: Int?) -> [String] {
        var notes = [
            "This is this tool's forecast of your squad \(squadPlanHorizon(seasons: seasons)), not a fact: young players grow as "
                + "their reach estimates say, older players fall by an estimate of decline that no test backs, and the rest "
                + "stay as they are.",
            "A player's whole rating is taken to his ability then, so the forecast does not know which of his attributes will grow.",
            "A player the plan has learn a place is counted as natural there by then. Players you sign are not counted.",
            retrainingTimingsCaution,
        ]
        if let assumedFacilities {
            notes.append("Training facilities are not set in Settings, so \(assumedFacilities) of 20 is used for the reach estimates.")
        }
        return notes
    }

    /// A step's lines: his place then; what to learn, his rating there and the weeks; the slot's other position when
    /// that follows; a retraining it would replace; his rating there today and then beside who holds the place now;
    /// and what each eleven gains, when that is enough to write.
    public static func squadPlanStepLines(_ step: SquadPlanStep, seasons: Int) -> [String] {
        func figure(_ value: Double) -> String { String(format: "%.1f", value) }
        let horizon = squadPlanHorizon(seasons: seasons)
        let position = PositionText.plain(step.position)
        var lines = ["\(step.eleven == .first ? "First" : "Second") eleven at \(PositionText.plain(step.choice.slot)) \(horizon), "
            + "when he is \(step.ageThen)."]

        var learn: String
        switch step.kind {
        case .underWay:
            learn = "He is learning \(position): he is \(step.familiarity) there."
        case .startNow where step.tiesRetraining, .whenBack where step.tiesRetraining:
            learn = "He is already learning \(position), where he is \(step.familiarity): starting ties that retraining to "
                + "this place, with its date and readings kept."
        case .startNow:
            learn = "Learn \(position): he is \(step.familiarity) there."
        case .whenBack:
            learn = "When he is back, have him learn \(position): he is \(step.familiarity) there."
        }
        if let weeks = weeksToSolidLine(weeks: step.weeks, basis: step.weeksBasis) { learn += " \(weeks)." }
        lines.append(learn)
        if let after = step.after { lines.append("After that, \(PositionText.plain(after)): the place uses both positions.") }
        if let replaces = step.replaces { lines.append("He is learning \(PositionText.plain(replaces)): starting this replaces it.") }

        var ratings = "As a natural there he rates \(figure(step.ratingIfNaturalNow)) today and \(figure(step.ratingThen)) \(horizon)"
        if let holder = step.holder {
            if let reason = holder.going {
                ratings += "; \(holder.name), who holds the place now, is \(name(reason))"
            } else if let then = holder.ratingThen {
                ratings += "; \(holder.name), who holds the place now, would rate \(figure(then)) then"
            } else {
                ratings += "; \(holder.name) holds the place now"
            }
        }
        lines.append(ratings + ".")

        if let effect = gainEffect(first: step.firstElevenGain, second: step.secondElevenGain) {
            lines.append("\(horizon.prefix(1).uppercased() + horizon.dropFirst()) that would \(effect).")
        }
        return lines
    }

    /// A step's caution when the weeks to learn what he lacks run past the plan's horizon, or his age band's own pace
    /// gives no weeks.
    public static func squadPlanMayNotFit(seasons: Int) -> String {
        "This may take longer than \(squadPlanSeasons(seasons))"
    }

    /// A player of today's elevens who is in neither then.
    public static func squadPlanLeftOut(_ player: SquadPlanLeftOut, seasons: Int) -> String {
        if let reason = player.going { return "\(player.name), in your elevens today, is \(name(reason))." }
        return "\(player.name), in your elevens today, is in neither \(squadPlanHorizon(seasons: seasons))."
    }

    /// With no step in the plan.
    public static func squadPlanNothingToLearn(seasons: Int) -> String {
        "Nobody in the elevens \(squadPlanHorizon(seasons: seasons)) has a position to learn for his place."
    }

    /// A player and place the owner has turned down, in the plan's list of them.
    public static func squadPlanTurnedDown(name: String, slot: SlotID) -> String {
        "\(name) at \(PositionText.plain(slot))"
    }

    /// What starting a step did.
    public static func squadPlanStarted(name: String, slot: SlotID) -> String {
        "\(name) is now training for \(PositionText.plain(slot)), as the squad plan has him. Set it up in the game as "
            + "well: the Individual tab has the focus and roles."
    }
}
