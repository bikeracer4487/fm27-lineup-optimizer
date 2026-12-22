import Foundation

/// The Loan candidates tab's words (docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md).
extension AdvisorText {
    public static func loanUnsuitable(_ reason: LoanUnsuitable) -> String {
        switch reason {
        case .leagueNotRunning: "Its league is not running in your save."
        case .growsLessThanStaying(let likely, let staying, let asFirstChoice):
            (asFirstChoice ? "Even as first choice his likely growth is " : "Likely growth ")
                + "\(loanGrowthFigure(likely)), less than the \(loanGrowthFigure(staying)) of staying with you."
        }
    }

    /// "20"; "2 (14 more likely)"; "46 (from last season)".
    public static func loanGamesLeft(_ games: LoanGames) -> String {
        if games.fromLastSeason { return "\(games.scheduled) (from last season)" }
        return games.likely > 0 ? "\(games.scheduled) (\(games.likely) more likely)" : "\(games.scheduled)"
    }

    public static func loanCupNotCounted(_ cup: LoanCupNotCounted) -> String {
        switch cup {
        case .cupTied(let name): "\(name) not counted: he has already played in it this season."
        case .notAllowed(let name): "\(name) not counted: the bid does not let him play in cups."
        case .notKnown(let name): "\(name) not counted: the bid does not say whether he can play in cups."
        }
    }

    public static let loanNoFormation = "The club has used no formation this season, so there is no estimate."

    /// Beside a bid from abroad for a player the Loans tab keeps in England.
    public static let loanNotInEngland = "Not in England: the Loans tab says to loan him in England only."

    /// A player's best bid in a line. The rest are those of the club `best` names.
    public static func loanBest(_ best: LoanBest, club: String?, growth: Double?, staying: Double?,
                                isOutsideEngland: Bool = false) -> String {
        let named = (club ?? "") + (isOutsideEngland ? " (not in England)" : "")
            + (growth.map { ", likely growth \(loanGrowthFigure($0))" } ?? "")
            + (staying.map { " (staying \(loanGrowthFigure($0)))" } ?? "")
        return switch best {
        case .recommended: "Best: \(named)"
        case .bestSoFar: "Best so far: \(named)"
        case .nothingFetched: "Fetch a squad to see how much he would grow."
        case .noneSuitable: "No club here is likely to grow him more than staying."
        case .notHeld: "Refresh your squads to judge these bids."
        }
    }

    /// `names` gives the clubs of the next-best bids.
    public static func loanClash(_ clash: LoanClash, club: String, names: [Int: String]) -> String {
        let place = inWords(clash.positions.map(PositionText.plain))
        let players = inWords(clash.players)
        var line: String
        if clash.alreadyThere.isEmpty {
            line = "\(club) \(clash.recommended ? "is the best bid for" : "could take") \(clash.players.count) of your players at "
                + "\(place): \(players)."
        } else {
            line = "\(club) \(clash.recommended ? "is the best bid for" : "could take") \(players) at \(place), where "
                + "\(inWords(clash.alreadyThere)) \(clash.alreadyThere.count == 1 ? "is" : "are") already on loan."
        }
        for next in clash.nextBest {
            line += next.club.flatMap { names[$0] }.map { " Next best for \(next.player): \($0)." }
                ?? " \(next.player) has no other squad fetched that would grow him more than staying."
        }
        return line
    }

    /// One formation as the club would treat him: "4-2-3-1, 97% in possession: Likely first choice at …".
    public static func loanReading(_ reading: LoanFormationReading) -> String {
        "\(reading.formation), \(Int(reading.weight.rounded()))% \(reading.inPossession ? "in" : "out of") possession: "
            + loanFitPlace(reading.report.place)
    }

    /// What the rival's starts did to the estimate; nil when they did nothing.
    public static func loanStep(_ reading: LoanFormationReading, games: Int) -> String? {
        guard let starts = reading.rivalStarts, let rival = reading.rivalName else { return nil }
        let record = "\(rival) has started \(starts) of the club's \(games) league games"
        return switch reading.step {
        case .none: nil
        case .down: "\(record), so he is put a step lower."
        case .up: "\(record), so he is put a step higher."
        }
    }

    public static let loanRivalNotKnown = "How often his rival has started is not known, so this goes by ability alone."

    static func inWords(_ names: [String]) -> String {
        names.count <= 1 ? (names.first ?? "") : names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
    }
}

/// The bids file's words.
extension AdvisorText {
    public static let loanBidsNone = "Press Gather bids on Transfer Activity in the game first."
    public static let loanBidsEmpty = "No club was bidding to loan any of your players."
    public static let loanEnglandNotKnown =
        "The Loans tab has no advice yet, so clubs outside England are not flagged for anyone."

    public static func loanBidsOtherClub(_ club: String, own: String) -> String {
        "These bids are for \(club)'s players, not \(own)'s, so they were not read. Gather bids again in your own save."
    }

    /// `gathered` and `now` are days as the app writes them.
    public static func loanBidsDated(gathered: String, now: String) -> String {
        "The bids were gathered on \(gathered) and the app is on \(now). Gather them again if bids have changed."
    }

    /// FMRTE's tabs are found by name alone.
    public static func loanClubsOfOneName(_ name: String, nations: [String]) -> String {
        "Two clubs called \(name) are bidding" + (nations.isEmpty ? "" : " (\(inWords(nations)))")
            + ", and FMRTE's tabs cannot be told apart by name, so neither squad was fetched."
    }

    /// What the bid offers: "End of season, to 30 Jun 2034. Playing time promised: Star Player. Pays 90% of his wages."
    public static func loanTerms(_ bid: LoanBid, ends: String?) -> String {
        var parts = [bid.length + (ends.map { ", to \($0)" } ?? "")]
        if let status = bid.status { parts.append("Playing time promised: \(status)") }
        if let fee = bid.fee { parts.append("Fee: \(fee)") }
        if let share = bid.wageShare { parts.append("Pays \(share)% of his wages") }
        return parts.joined(separator: ". ") + "."
    }

    /// The order at one of his positions as far as him and the next man: "At centre-back, 2 places: 1. A 95 (20 starts),
    /// 2. B 90 (starts not known), 3. A. Smith 88." `starts` gives a man's league starts by the name on his row.
    public static func loanOrder(_ chart: LoanFitChart, starts: [String: Int]) -> String {
        let him = chart.rows.firstIndex { $0.isHim } ?? 0
        let shown = chart.rows.prefix(max(him + 2, chart.places + 1)).enumerated().map { index, row in
            let record = row.isHim ? "" : starts[row.name].map { " (\($0) \($0 == 1 ? "start" : "starts"))" } ?? " (starts not known)"
            return "\(index + 1). \(row.name) \(row.ability)\(record)"
        }
        return "At \(PositionText.plain(chart.position)), \(chart.places) \(chart.places == 1 ? "place" : "places"): "
            + shown.joined(separator: ", ") + "."
    }
}

/// The tab's figures.
extension AdvisorText {
    public static let loanCandidatesEstimate = "Starts a month and likely growth are this tool's estimates. "
        + "Click a club for how they were reached."
    public static let loanSquadNotFetched = "not fetched"
    public static let loanReputationNotKnown = "The league's reputation is not known."

    /// "3.5".
    public static func loanStartsFigure(_ starts: Double) -> String { oneDecimal(starts) }

    /// "+3.1"; "0.0".
    public static func loanGrowthFigure(_ ability: Double) -> String {
        let figure = String(format: "%.1f", ability)
        return figure == "0.0" ? figure : "+\(figure)"
    }

    /// "Staying with you: about +2.0 ability over 4.9 months, at 1.5 starts a month for you so far this season."
    public static func loanStaying(_ staying: LoanStaying) -> String {
        "Staying with you: about \(loanGrowthFigure(staying.ability)) ability over \(oneDecimal(staying.months)) months, "
            + (staying.startsAMonth > 0 ? "at \(oneDecimal(staying.startsAMonth)) starts a month for you so far this season."
                : "with no starts for you counted this season.")
    }

    /// "Likely growth: about +3.1 ability over 4.5 months. Each start is worth about 0.13, in a league a level below his own."
    public static func loanGrowth(_ growth: LoanGrowth) -> String {
        let why = switch growth.level {
        case .oneAbove: ", in a league a level above his own."
        case .own: ", in a league at his own level."
        case .oneBelow: ", in a league a level below his own."
        case .twoOrMoreBelow: ", in a league two or more levels below his own."
        case .twoOrMoreAbove: ", as in his own league: too few loans two levels up to say more."
        case .notMeasured: ". For a player of his ability the league has made no clear difference."
        }
        return "Likely growth: about \(loanGrowthFigure(growth.ability)) ability over \(oneDecimal(growth.months)) months. "
            + "Each start is worth about \(String(format: "%.2f", growth.perStart))\(why)"
    }

    /// "Games counted: FA Cup 1, Sky Bet League One 20."
    public static func loanGamesByCompetition(_ games: LoanGames) -> String {
        guard !games.byCompetition.isEmpty else { return "No games are arranged yet." }
        return "Games counted: " + games.byCompetition.map { "\($0.name) \($0.count)" }.joined(separator: ", ")
            + ", over \(oneDecimal(games.months)) months."
    }

    /// Where the games not arranged come from; nil when all are.
    public static func loanGamesNote(_ games: LoanGames) -> String? {
        if games.fromLastSeason { return "This season's games are not arranged yet, so last season's are used." }
        guard games.likely > 0 else { return nil }
        return "Its league has a later stage still to be drawn: the club played \(games.likely) more games in that stretch last season."
    }
}
