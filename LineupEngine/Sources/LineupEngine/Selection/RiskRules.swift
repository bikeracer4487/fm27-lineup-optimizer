public enum Importance: String, Codable, CaseIterable, Sendable {
    case high, medium, low, sharpness
}

/// Why a player is kept out of a lineup whatever his rating.
public enum Exclusion: Equatable, Sendable {
    case injured
    case outOnLoan(to: String)
    case banned
    /// His condition, the floor that applied to him, and whether that was the floor of a player prone to injury
    /// (`EngineParameters.injuryProneFloor`) and not the standard one.
    case belowConditionFloor(condition: Double, floor: Double, injuryProne: Bool)
    case jaded(Int)
    /// Produced by the selector when the user rejects a player, never by `RiskRules`.
    case rejected
    /// The manager has marked him to sell and the match is not High importance. Produced by the selector for the players
    /// the planner hands it (`SelectionRequest.sold`), never by `RiskRules`.
    case markedToSell
}

/// A starter's chance of being hurt in a match at his position and condition, for Rest's sentence.
public struct InjuryRisk: Equatable, Sendable {
    /// The position he is rated highest at.
    public let position: Position
    /// How often he is hurt there over the average starter (`positionInjuryRisk`).
    public let ratio: Double
    /// His chance of being hurt in one match: `fitInjuryRate × ratio × injuryByCondition`, Injury Proneness left out.
    public let perMatch: Double
    /// His condition is under 60%, below anything the Lab measured; `perMatch` is then the figure at 60%.
    public let belowMeasured: Bool
}

public enum RiskRules {
    /// The lowest condition the Lab measured injuries at (Study 49's 60 to 64% band).
    static let lowestMeasuredCondition = 0.60

    /// His risk of injury in a match at `condition`, when his position is one hurt at least `injuryRiskNoteFrom` times
    /// as often as the average starter; nil otherwise. His position is the one he is rated highest at, from
    /// `outOfPositionBelow` up (a player rated lower everywhere has none); on a tie, the riskier position, then
    /// `Position.allCases` order.
    public static func injuryRisk(for player: Player, condition: Double, parameters: EngineParameters) -> InjuryRisk? {
        let risk = parameters.positionInjuryRisk.value
        var best: (position: Position, rating: Int, ratio: Double)?
        for position in Position.allCases {
            guard let rating = player.familiarity[position], rating >= parameters.outOfPositionBelow.value,
                  let ratio = risk[position] else { continue }
            if let b = best, rating < b.rating || (rating == b.rating && ratio <= b.ratio) { continue }
            best = (position, rating, ratio)
        }
        guard let best, best.ratio >= parameters.injuryRiskNoteFrom.value else { return nil }
        let factor = FitnessModel.evaluate(parameters.injuryByCondition.value, at: condition)
        return InjuryRisk(position: best.position, ratio: best.ratio,
                          perMatch: parameters.fitInjuryRate.value * best.ratio * factor,
                          belowMeasured: condition < lowestMeasuredCondition)
    }

    /// The condition below which this player is left out: the standard floor, or the injury-prone floor when his
    /// Injury Proneness is at or over the rule's line and that floor is the higher. Throws
    /// `RatingError.missingAttribute` for a player with no Injury Proneness on his record.
    public static func conditionFloor(for player: Player, parameters: EngineParameters) throws -> (floor: Double, injuryProne: Bool) {
        guard let proneness = player.attributes[.injuryProneness] else {
            throw RatingError.missingAttribute(player: player.name, attribute: .injuryProneness)
        }
        let standard = parameters.conditionFloor.value, rule = parameters.injuryProneFloor.value
        return proneness >= rule.fromInjuryProneness && rule.floor > standard ? (rule.floor, true) : (standard, false)
    }

    /// First match wins: injured; out on loan; banned, in the fixture his ban is served in (`isNextFixture`: the
    /// planner's earliest fixture that takes bans); condition below his floor; jaded above the threshold unless the
    /// match is high importance. Throws as `conditionFloor(for:parameters:)` does for a player the first three do not
    /// already rule out.
    public static func exclusion(
        for player: Player, loan: LoanStatus, importance: Importance,
        isNextFixture: Bool, parameters: EngineParameters
    ) throws -> Exclusion? {
        if player.isInjured { return .injured }
        if case .loanedOut(let club) = loan { return .outOnLoan(to: club) }
        if player.isBanned && isNextFixture { return .banned }
        let own = try conditionFloor(for: player, parameters: parameters)
        if player.condition < own.floor {
            return .belowConditionFloor(condition: player.condition, floor: own.floor, injuryProne: own.injuryProne)
        }
        if player.jadedness > parameters.jadedThreshold.value && importance != .high { return .jaded(player.jadedness) }
        return nil
    }

    /// A loan is a fact the user cannot overrule: the player is at another club. The other exclusions are advice.
    /// An injury is among them (revised 18 November 2026): FMRTE says that a player is injured, not whether he can
    /// play through it, and the game passes some injured players fit to play. Nothing but the owner's choice picks him.
    public static func canBeOverridden(_ exclusion: Exclusion) -> Bool {
        switch exclusion {
        case .outOnLoan: false
        case .injured, .banned, .belowConditionFloor, .jaded, .rejected, .markedToSell: true
        }
    }
}
