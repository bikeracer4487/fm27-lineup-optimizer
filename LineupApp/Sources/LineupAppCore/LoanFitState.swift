import LineupEngine

/// What the Loan fit tab keeps for one loan club: its formation (by name, nil when the positions were changed from a
/// preset), the eleven positions with the goalkeeper first, and the club's league (nil: not set).
public struct LoanFitClub: Equatable, Codable, Sendable {
    public var formation: String?
    public var positions: [Position]
    public var league: String?

    public init(formation: String?, positions: [Position], league: String?) {
        self.formation = formation
        self.positions = positions
        self.league = league
    }
}

/// The Loan fit tab's saved settings, by club (`PlayerID.normalise` of its name). A club with nothing saved starts on
/// the first formation (4-4-2) and the league the Loans tab holds for it. Kept in a file of its own.
public struct LoanFitState: Equatable, Codable, Sendable {
    public var clubs: [String: LoanFitClub] = [:]

    public init() {}
}
