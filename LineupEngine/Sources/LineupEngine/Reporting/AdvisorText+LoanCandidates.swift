import Foundation

/// The Loan candidates tab's words (docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md).
extension AdvisorText {
    public static func loanUnsuitable(_ reason: LoanUnsuitable) -> String {
        switch reason {
        case .leagueNotRunning: "Its league is not running in your save."
        case .tooFewGames(let most):
            "Too few games: even as first choice he would start about \(oneDecimal(most)) a month (this tool's estimate)."
        case .leagueTooWeak: "Its league is too weak for him."
        case .englandOnly: "The Loans tab says to loan him in England only."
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

    /// A player's best bid in a line. `club` and `starts` are those of the club `best` names.
    public static func loanBest(_ best: LoanBest, club: String?, starts: Double?, asked: Double) -> String {
        let named = club ?? ""
        switch best {
        case .recommended: return "Best: \(named)"
        case .bestSoFar: return "Best so far: \(named)"
        case .noneEnough(_, let more):
            return (more ? "No squad fetched so far" : "No bid") + " gives him \(bar(asked)) starts a month. The most is \(named), about "
                + "\(oneDecimal(starts ?? 0)) (this tool's estimate)."
        case .nothingFetched: return "Fetch a squad to see how often he would start."
        case .noneSuitable: return "None of these clubs suits him."
        case .notHeld: return "Refresh your squads to judge these bids."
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
                ?? " \(next.player) has no other bid that gives him enough starts."
        }
        return line
    }

    /// One formation as the club would treat him: "4-2-3-1, 97% in possession: Likely first choice at …".
    public static func loanReading(_ reading: LoanFormationReading) -> String {
        "\(reading.formation), \(Int(reading.weight.rounded()))% \(reading.inPossession ? "in" : "out of") possession: "
            + loanFitPlace(reading.report.place)
    }

    /// What the rival's starts did to the estimate; nil when they did nothing.
    public static func loanStep(_ reading: LoanFormationReading, rival: String, games: Int) -> String? {
        guard let starts = reading.rivalStarts else { return nil }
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
