/// The individual training advice in words.
extension AdvisorText {
    /// The tab's passage: what the advice is, what it rests on and what the app cannot see.
    public static var individualTrainingLines: [String] { [
        "For each player: the focus and the two roles whose attributes are worth most to his rating at the slot named, above what an average attribute is worth to him.",
        "A focus moves a player's growth toward its attributes and does not add to it (FM27, one tester's young players). That the attributes the game's training screen marks are the ones trained is not measured, and nor is how fast anything grows; age is not counted.",
        "Players in the U21s and U18s are trained for the place in your tactic where they have most potential: where they would rate furthest above your squad's average as naturals, or least below it, whatever they know now. The aim is to learn it before they go on loan. A retraining you chose comes first.",
        "Every player is given a named role, never \"Playing position\": the game may not count him at the position you mean, and would then train another role. The In Possession role is written with the position the game lists it under, and the Out of Possession role with its group (Goalkeepers, Defenders, Midfielders or Attackers).",
        "The game marks no attributes for an Out of Possession role. The advice takes it to train the role's attributes, as Sports Interactive's FM26 guidance has it, and keeps to the roles of his position.",
        "This app cannot read what is set in the game. Press Set when a player's training is as advised: he is then hidden until the advice for him changes, an import finds him out on loan, or he joins or leaves the club's own players by a loan (the game clears his training then). A move between your squads keeps it.",
        "When your staff recommend ending a player's individual training, as unlikely to bring further improvement, list the hidden players and press Change focus: the next best focus is advised, which may be none. A focus moved on from is offered again if one of its attributes falls by \(EngineParameters.fm27.spentFocusReturnDrop.value) or more from where it stood, as after a long injury.",
        "A focus is also moved on from by itself, as if you had pressed Change focus, once none of its attributes has risen for \(EngineParameters.fm27.focusNoRiseDays.value) days. The days are checked at each import. They run on when you set him again with the same focus, and start again when you offer the focus again.",
    ] }

    /// The game's name for training the role the tactic gives the player: never advised, and said only of a record
    /// kept when it was (a goalkeeper set before 14 December 2026).
    public static let playingPosition = "Playing position"

    /// "(ST) Centre Forward": the advised In Possession role with the position the game's menu lists it under.
    public static func ipRole(_ advice: IndividualTrainingAdvice) -> String {
        "(\(PositionText.short(advice.ipRolePosition))) \(advice.ipRole.name)"
    }

    /// "(Attackers) Wide Outlet Winger": the advised Out of Possession role with the group the game's menu lists it in.
    public static func oopRole(_ advice: IndividualTrainingAdvice) -> String {
        "(\(PositionText.trainingGroup(advice.oopPosition))) \(advice.oopRole.name)"
    }

    /// "Worth most to him at centre-back: Jumping Reach, Anticipation, Acceleration and Pace"; nil when no
    /// attribute is worth more to him than his average.
    public static func worthMost(_ advice: IndividualTrainingAdvice) -> String? {
        guard !advice.worthMost.isEmpty else { return nil }
        return "Worth most to him at \(PositionText.plain(advice.ipPosition)): \(nameList(advice.worthMost.map(\.rawValue)))"
    }

    /// Why he is judged at his slot, when it is not his place in an eleven or his best own slot, and under which
    /// position his In Possession role is chosen when that is not the slot's own; at his place in an eleven he has not
    /// learnt, that the role trains it; nil otherwise.
    public static func judgedAt(_ advice: IndividualTrainingAdvice) -> String? {
        // The position, not the slot: training knows one centre-back, one central midfield and one striker, whichever
        // side of the tactic the slot is on.
        let slot = PositionText.plain(advice.ipPosition)
        switch advice.basis {
        case .chosen:
            // The slot is named, since the owner chose it and not its position.
            let chosen = "Judged at \(PositionText.plain(advice.slot)), the place you chose for him"
            guard advice.ipRolePosition != advice.ipPosition else { return chosen + "." }
            return chosen + ": choose his In Possession role under \(PositionText.plain(advice.ipRolePosition))."
        case .retraining:
            guard advice.ipRolePosition != advice.ipPosition else { return "Judged at \(slot), the position he is learning." }
            let learning = PositionText.plain(advice.ipRolePosition)
            return "Judged at \(slot), which defends at \(learning), the position he is learning: "
                + "choose his In Possession role under \(learning)."
        case .potential: return advice.target.map { trainedFor(advice, $0) }
        case .noOwnSlot: return "He is out of position at every slot of the tactic: judged at \(slot), where he rates best."
        case .firstEleven, .secondEleven:
            guard let learning = advice.learning else { return finishing(advice) }
            let eleven = advice.basis == .firstEleven ? "first eleven" : "second eleven"
            return "He plays \(PositionText.plain(advice.slot)) in your \(eleven) but is \(learning.familiarity) at "
                + "\(PositionText.plain(learning.position)): this role trains it. As a natural there he would rate "
                + "\(Int(learning.ratingIfNatural.rounded())) (\(Int(learning.ratingNow.rounded())) now)."
        case .ownSlot: return finishing(advice)
        }
    }

    /// Which half of his place the role trains, once he is solid at both; nil when there is none to choose.
    private static func finishing(_ advice: IndividualTrainingAdvice) -> String? {
        guard let half = advice.finishing else { return nil }
        let place = PositionText.plain(advice.slot), position = PositionText.plain(half.position)
        let start = "To finish \(place), this role trains \(position), where he is \(half.familiarity)"
        let other = PositionText.plain(half.otherPosition)
        guard half.otherFamiliarity < RetrainingWorth.natural else { return "\(start): he is natural at \(other)." }
        return "\(start): each point there adds at least as much as one at \(other), where he is \(half.otherFamiliarity)."
    }

    /// "Trained for central midfield, where he has most potential: 3 points above your squad's average there. He is 1
    /// there now."
    private static func trainedFor(_ advice: IndividualTrainingAdvice, _ target: TrainingTargetReason) -> String {
        let place = PositionText.plain(advice.ipPosition)
        let points = Int(abs(target.aboveAverage).rounded())
        let size = "\(points) \(points == 1 ? "point" : "points")"
        let standing = points == 0 ? "level with your squad's average there"
            : target.aboveAverage > 0 ? "\(size) above your squad's average there"
            : target.isHeld ? "\(size) below your squad's average there"
            : "the least below your squad's average (\(size))"
        // A held target is not his best place today, so it is not said to be.
        let line = target.isHeld
            ? "Trained for \(place), kept as his target since no other place is clearly better: \(standing)."
            : "Trained for \(place), where he has most potential: \(standing)."
        guard let familiarity = target.familiarity else { return line }
        guard advice.ipRolePosition != advice.ipPosition else { return line + " He is \(familiarity) there now." }
        let other = PositionText.plain(advice.ipRolePosition)
        return line + " That place defends at \(other), where he is \(familiarity): choose his In Possession role under \(other)."
    }

    /// What the advice changes in a player the owner had set as `was`: "Changed since you set him: Focus (was
    /// Resistance) and Out of Possession role (was Centre-Back)."; nil when nothing has changed. A role chosen under
    /// another position is a change, since it is another entry of the game's menu.
    public static func changedSinceSet(_ advice: IndividualTrainingAdvice, was: TrainingSetting) -> String? {
        let now = advice.setting
        var parts: [String] = []
        if was.focus != now.focus { parts.append("Focus (was \(was.focus))") }
        if was.ipRole != now.ipRole || was.ipRolePosition != now.ipRolePosition {
            let role = was.ipRole ?? playingPosition
            let under = was.ipRolePosition != now.ipRolePosition ? " under \(PositionText.plain(was.ipRolePosition))" : ""
            parts.append("In Possession role (was \(role)\(under))")
        }
        if was.oopRole != now.oopRole { parts.append("Out of Possession role (was \(was.oopRole))") }
        return parts.isEmpty ? nil : "Changed since you set him: \(nameList(parts))."
    }

    /// "Strength fell from 12 to 9 since Resistance was ended: it is offered again."
    public static func focusOfferedAgain(_ r: FocusOfferedAgain) -> String {
        "\(r.attribute.rawValue) fell from \(r.was) to \(r.now) since \(r.focus) was ended: it is offered again."
    }

    /// "No rise in Acceleration or Pace for 378 days: Quickness is ruled out for him."
    public static func focusWithoutRise(_ focus: TrainingFocus, days: Int) -> String {
        let names = focus.attributes.map(\.rawValue)
        let list = names.count < 2 ? names.joined() : names.dropLast().joined(separator: ", ") + " or " + names[names.count - 1]
        return "No rise in \(list) for \(days) days: \(focus.name) is ruled out for him."
    }

    /// "Moved on from Quickness and Resistance": the focuses the owner has said to move on from for a player, in the
    /// order given; nil for none.
    public static func movedOnFrom(_ focuses: [String]) -> String? {
        focuses.isEmpty ? nil : "Moved on from \(nameList(focuses))"
    }

    /// "No slot of the tactic to judge them at: A and B."; nil for nobody.
    public static func noSlotToJudge(_ names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        return "No slot of the tactic to judge \(names.count == 1 ? "him" : "them") at: \(nameList(names))."
    }
}
