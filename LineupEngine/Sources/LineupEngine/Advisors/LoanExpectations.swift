/// What Loan candidates expected of a loan when it rated the club's bid: kept so that, once the loan has run, its
/// estimate of his starts and his growth can be set against what he got (1 January 2027).
public struct LoanExpectation: Equatable, Codable, Sendable {
    /// The club, as the bids file names it.
    public var club: String
    /// The starts a month expected from the club's squad as it was read.
    public var startsAMonth: Double?
    /// The ability he was expected to gain over the loan, and by staying instead.
    public var growth: Double
    public var staying: Double
    /// The months the loan's games ran over.
    public var months: Double
    /// The game's day when the bid was rated.
    public var day: Day
    /// His ability at the import that first showed the loan; nil while the expectation waits for one.
    public var abilityAtStart: Int?

    public init(club: String, startsAMonth: Double?, growth: Double, staying: Double, months: Double, day: Day,
                abilityAtStart: Int?) {
        self.club = club; self.startsAMonth = startsAMonth; self.growth = growth; self.staying = staying
        self.months = months; self.day = day; self.abilityAtStart = abilityAtStart
    }
}

public enum LoanExpectations {
    /// An expectation for every bid of a player the club holds whose club's squad was read, so that it has a figure for
    /// his growth there of its own. A club not fetched has only what a first choice would gain, which is not what is
    /// expected of him, and is left out. In the report's order.
    public static func rated(_ report: LoanCandidatesReport, on day: Day) -> [PlayerID: [LoanExpectation]] {
        var found: [PlayerID: [LoanExpectation]] = [:]
        for candidate in report.players {
            guard let player = candidate.player else { continue }
            let his = candidate.bids.compactMap { bid -> LoanExpectation? in
                guard let growth = bid.growth, let staying = bid.staying else { return nil }
                return LoanExpectation(club: bid.club.name, startsAMonth: bid.startsAMonth, growth: growth.ability,
                                       staying: staying.ability, months: growth.months, day: day, abilityAtStart: nil)
            }
            if !his.isEmpty { found[player.id] = his }
        }
        return found
    }

    /// `waiting` with `new` put in: a new rating takes the place of a waiting one for the same player and club, the
    /// clubs' names compared as `PlayerID.normalise` leaves them; the others stay, and new clubs follow them.
    public static func merged(_ waiting: [PlayerID: [LoanExpectation]],
                              with new: [PlayerID: [LoanExpectation]]) -> [PlayerID: [LoanExpectation]] {
        var merged = waiting
        for (player, rated) in new {
            var his = merged[player] ?? []
            for expectation in rated {
                let club = PlayerID.normalise(expectation.club)
                if let index = his.firstIndex(where: { PlayerID.normalise($0.club) == club }) {
                    his[index] = expectation
                } else {
                    his.append(expectation)
                }
            }
            merged[player] = his
        }
        return merged
    }

    /// After an import on `today` that first showed the players of `began` at a loan club: each one's waiting
    /// expectation for that club becomes the loan's, for the club as the import names it and the season `today` is in
    /// (the coming season in June),
    /// with his ability at the import; his other waiting expectations are dropped, as they are when nobody rated the
    /// club he went to. A waiting expectation rated more than `expectationKeptDays` before `today` is dropped. One kept
    /// for a loan is never cleared.
    public static func settled(waiting: [PlayerID: [LoanExpectation]], kept: [PlayerID: [ClubSeason: LoanExpectation]],
                               began: [Player], today: Day, rules: LoanCandidateRules)
        -> (waiting: [PlayerID: [LoanExpectation]], kept: [PlayerID: [ClubSeason: LoanExpectation]]) {
        var waiting = waiting, kept = kept
        // The summer window opens in June: a loan first seen then is for the season to come, as the estimate of
        // staying reads June (`LoanCandidates.staying`), and its readings from July are that season's.
        let current = Season(containing: today)
        let season = today.month == 6 ? Season(startYear: current.startYear + 1) : current
        for player in began {
            guard let club = player.loanedTo else { continue }
            let name = PlayerID.normalise(club)
            if var expectation = waiting[player.id]?.first(where: { PlayerID.normalise($0.club) == name }) {
                expectation.abilityAtStart = player.currentAbility
                kept[player.id, default: [:]][ClubSeason(club: club, season: season)] = expectation
            }
            waiting[player.id] = nil
        }
        for (player, his) in waiting {
            let fresh = his.filter { $0.day.days(to: today) <= rules.expectationKeptDays }
            waiting[player] = fresh.isEmpty ? nil : fresh
        }
        return (waiting, kept)
    }
}
