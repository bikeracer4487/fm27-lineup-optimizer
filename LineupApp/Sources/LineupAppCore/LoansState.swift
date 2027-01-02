import LineupEngine

/// What the Loans tab keeps: each player's entry, by id, and each loan club's league by season. Kept in a file of its
/// own; an entry for a player in no squad is kept and ignored, and so is a club league for a club no loan shows.
public struct LoansState: Equatable, Codable, Sendable {
    public var entries: [PlayerID: LoanOutEntry] = [:]
    /// The league each club played in each season, as the owner set it (the Loans tab's menu, the Loan record's, or
    /// his sheet). A running loan's league is its club's for the current season; an entry keeps no league of its own.
    public var clubLeagues: [ClubSeason: String] = [:]
    /// What Loan candidates expected of each bid it last rated with the club's squad read, by player: they wait here
    /// for the loan to show, since the bids file may be read again before it does (`LoanExpectations`).
    public var waitingExpectations: [PlayerID: [LoanExpectation]] = [:]
    /// What was expected of each loan that a rated bid became, by player and club-season. Never cleared, so a loan
    /// that has ended can still be set against it on the Loan record.
    public var expectations: [PlayerID: [ClubSeason: LoanExpectation]] = [:]
    /// The days the imports showed each player at each age, from which the loans advice reads his birthday
    /// (`AgeSightings`; FMRTE gives none). Every import adds its day; never cleared, since a day seen stays true.
    public var ages: [PlayerID: AgeSightings] = [:]
    /// The kept imports from before the ages were recorded have been read for them (`AppModel.fillAges`), once.
    public var agesReadFromImports = false

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case entries, clubLeagues, waitingExpectations, expectations, ages, agesReadFromImports
    }

    /// One loan's expectation as the file holds it: a list sorted by player, then club-season.
    private struct Expected: Codable {
        var player: PlayerID
        var club: String
        var season: Season
        var expectation: LoanExpectation
    }

    /// One club league as the file holds it: a list sorted by season, then club, so the file is the same for the same
    /// leagues.
    private struct ClubLeague: Codable {
        var club: String
        var season: Season
        var league: String
    }

    /// A file with a key missing (one from before the club leagues, or before the expectations) reads that key as empty.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        entries = try values.decodeIfPresent([PlayerID: LoanOutEntry].self, forKey: .entries) ?? [:]
        let leagues = try values.decodeIfPresent([ClubLeague].self, forKey: .clubLeagues) ?? []
        clubLeagues = Dictionary(leagues.map { (ClubSeason(club: $0.club, season: $0.season), $0.league) },
                                 uniquingKeysWith: { _, last in last })
        waitingExpectations = try values.decodeIfPresent([PlayerID: [LoanExpectation]].self, forKey: .waitingExpectations) ?? [:]
        for one in try values.decodeIfPresent([Expected].self, forKey: .expectations) ?? [] {
            expectations[one.player, default: [:]][ClubSeason(club: one.club, season: one.season)] = one.expectation
        }
        ages = try values.decodeIfPresent([PlayerID: AgeSightings].self, forKey: .ages) ?? [:]
        agesReadFromImports = try values.decodeIfPresent(Bool.self, forKey: .agesReadFromImports) ?? false
    }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(entries, forKey: .entries)
        try values.encode(clubLeagues.sorted { $0.key < $1.key }
            .map { ClubLeague(club: $0.key.club, season: $0.key.season, league: $0.value) }, forKey: .clubLeagues)
        try values.encode(waitingExpectations, forKey: .waitingExpectations)
        let kept = expectations.sorted { $0.key.key < $1.key.key }.flatMap { player, loans in
            loans.sorted { $0.key < $1.key }
                .map { Expected(player: player, club: $0.key.club, season: $0.key.season, expectation: $0.value) }
        }
        try values.encode(kept, forKey: .expectations)
        try values.encode(ages, forKey: .ages)
        try values.encode(agesReadFromImports, forKey: .agesReadFromImports)
    }

    /// Moves every stored league name (club leagues, entries' established and loan leagues) to the game's name
    /// (`LeagueNames.current`); an unknown or current name stays. Whether anything changed.
    mutating func renameLeagues() -> Bool {
        var changed = false
        for (key, league) in clubLeagues where LeagueNames.current(league) != league {
            clubLeagues[key] = LeagueNames.current(league)
            changed = true
        }
        for id in entries.keys.sorted(by: { $0.key < $1.key }) {
            guard var entry = entries[id] else { continue }
            let before = entry
            entry.loanLeague = entry.loanLeague.map(LeagueNames.current)
            if entry != before {
                entries[id] = entry
                changed = true
            }
        }
        return changed
    }

    /// Moves each entry's own loan league (files from before the club leagues) to its club's league for `season`,
    /// unless that is already set, and clears it from the entry. His club is the one the squads show him at (`clubs`),
    /// else his entry's; an entry whose club is known in neither keeps its league, so the owner's choice is not lost,
    /// and it moves at a later start when a squad shows his club. Whether anything changed.
    mutating func moveLoanLeagues(to season: Season, clubs: [PlayerID: String]) -> Bool {
        var changed = false
        for id in entries.keys.sorted(by: { $0.key < $1.key }) {
            guard var entry = entries[id], let league = entry.loanLeague,
                  let club = clubs[id] ?? entry.loanClub else { continue }
            let key = ClubSeason(club: club, season: season)
            if clubLeagues[key] == nil { clubLeagues[key] = league }
            entry.loanLeague = nil
            entries[id] = entry == LoanOutEntry() ? nil : entry
            changed = true
        }
        return changed
    }
}
