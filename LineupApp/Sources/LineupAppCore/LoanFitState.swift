import LineupEngine

/// The league Loan fit uses for a club.
public enum LoanFitLeagueChoice: Equatable, Sendable {
    /// Nothing chosen in Loan fit: the league the Loans tab holds for the club in the app's current season, none when it
    /// holds none. So a league set on the Loans tab later, or a new season's, is followed.
    case followsLoansTab
    /// "Not set" chosen in Loan fit: no league, whatever the Loans tab holds.
    case notSet
    /// A league chosen in Loan fit.
    case chosen(String)
}

/// What the Loan fit tab keeps for one loan club: its formation (by name, nil when the positions were changed from a
/// preset), the eleven positions with the goalkeeper first, and the club's league.
public struct LoanFitClub: Equatable, Codable, Sendable {
    public var formation: String?
    public var positions: [Position]
    public var league: LoanFitLeagueChoice
    /// The league's games in a season and its months, typed for a league abroad (a reputation band, which has none of
    /// its own); nil until typed. With no months typed the season is taken at the club's own (`seasonMonths`).
    public var games: Int?
    public var months: Int?

    public init(formation: String?, positions: [Position], league: LoanFitLeagueChoice, games: Int? = nil,
                months: Int? = nil) {
        self.formation = formation
        self.positions = positions
        self.league = league
        self.games = games
        self.months = months
    }

    /// In the file, `league` holds a league chosen and `leagueNotSet` is true when "Not set" was chosen; with neither
    /// the club follows the Loans tab. A file written before 10 December 2026 holds only `league`, copied from the Loans
    /// tab or chosen, which cannot be told apart: a league there reads as chosen, none as following.
    private enum CodingKeys: String, CodingKey {
        case formation, positions, league, leagueNotSet, games, months
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        formation = try container.decodeIfPresent(String.self, forKey: .formation)
        positions = try container.decode([Position].self, forKey: .positions)
        games = try container.decodeIfPresent(Int.self, forKey: .games)
        months = try container.decodeIfPresent(Int.self, forKey: .months)
        if let name = try container.decodeIfPresent(String.self, forKey: .league) {
            league = .chosen(name)
        } else if try container.decodeIfPresent(Bool.self, forKey: .leagueNotSet) == true {
            league = .notSet
        } else {
            league = .followsLoansTab
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(formation, forKey: .formation)
        try container.encode(positions, forKey: .positions)
        try container.encodeIfPresent(games, forKey: .games)
        try container.encodeIfPresent(months, forKey: .months)
        switch league {
        case .followsLoansTab: break
        case .notSet: try container.encode(true, forKey: .leagueNotSet)
        case .chosen(let name): try container.encode(name, forKey: .league)
        }
    }
}

/// The Loan fit tab's saved settings, by club (`PlayerID.normalise` of its name). A club with nothing saved starts on
/// the first formation (4-4-2), following the league the Loans tab holds for it. Kept in a file of its own.
public struct LoanFitState: Equatable, Codable, Sendable {
    public var clubs: [String: LoanFitClub] = [:]

    public init() {}
}
