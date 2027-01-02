import Foundation

/// The Loan candidates tab's words (docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md).
extension AdvisorText {
    public static func loanUnsuitable(_ reason: LoanUnsuitable) -> String {
        switch reason {
        case .leagueNotRunning: "Its league is not running in your save."
        case .noRecordAbroad:
            "The game gives it no league, and there is no record of how players grow at such clubs outside England."
        case .nationNotKnown:
            "The game gives it no league, and the bids do not say its nation. Gather them again with Loan Scout 0.1.3 or later."
        case .growsLessThanStaying(let likely, let staying, let asFirstChoice):
            (asFirstChoice ? "Even as first choice his likely growth is " : "Likely growth ")
                + "\(loanGrowthFigure(likely)), less than the \(loanGrowthFigure(staying)) of staying with you."
        case .alreadyThere(let others): loanAlreadyThere(others)
        }
    }

    /// "Sky Bet League One, 110"; "Below Enterprise North/South" for an English club with no league; nil when not known.
    public static func loanLeague(_ one: LoanCandidate) -> String? {
        if one.club.isBelowNorthAndSouth { return LeagueNames.belowNorthAndSouth }
        return one.club.league.map { [$0.name, $0.reputation.map(String.init)].compactMap { $0 }.joined(separator: ", ") }
    }

    /// "20"; "2 (14 more likely)"; "46 (from last season)"; "assumed" when there are none to count.
    public static func loanGamesLeft(_ games: LoanGames) -> String {
        if games.assumed != nil { return "assumed" }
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

    /// "No place for him in 4-4-2 Diamond Narrow, the formation it starts in most (20 of 20 games)."
    public static func loanNoPlace(_ one: LoanNoPlace) -> String {
        "No place for him in \(one.formation), the formation it "
            + (one.started.map { "starts in most (\($0.games) of \($0.of) \($0.of == 1 ? "game" : "games"))." }
                ?? "uses most (\(Int(one.weight.rounded()))% of its minutes).")
    }

    /// One club in a player's line of those to accept.
    public struct LoanAccepted: Equatable, Sendable {
        public let club: String
        public let growth: Double
        public let isOutsideEngland: Bool
        /// Its main formation has no place for him.
        public let hasNoPlace: Bool
        /// His growth there is within a point of staying's (`LoanCandidate.level`).
        public let isLevel: Bool

        public init(club: String, growth: Double, isOutsideEngland: Bool, hasNoPlace: Bool = false, isLevel: Bool = false) {
            self.club = club; self.growth = growth; self.isOutsideEngland = isOutsideEngland; self.hasNoPlace = hasNoPlace
            self.isLevel = isLevel
        }

        /// `sayingLevel` is false when the line's heading already says every club is level.
        func flags(sayingLevel: Bool) -> String {
            let flags = (isOutsideEngland ? ["not in England"] : []) + (hasNoPlace ? ["no place in its main formation"] : [])
                + (isLevel && sayingLevel ? ["about level with staying"] : [])
            return flags.isEmpty ? "" : " (\(flags.joined(separator: ", ")))"
        }
    }

    /// A player's line: "Accept: Stevenage +2.3, Ajax +2.0 (not in England). Staying: +0.3." `clubs` are those of `best`.
    /// When every one of them is about level with staying the line says that in place of "Accept": "About level with
    /// staying, so the choice is yours: Carshalton +14.7. Staying: +15.0."
    public static func loanBest(_ best: LoanBest, clubs: [LoanAccepted], staying: Double?) -> String {
        let allLevel = !clubs.isEmpty && clubs.allSatisfy(\.isLevel)
        let list = clubs.map { "\($0.club) \(loanGrowthFigure($0.growth))\($0.flags(sayingLevel: !allLevel))" }
            .joined(separator: ", ") + "." + (staying.map { " Staying: \(loanGrowthFigure($0))." } ?? "")
        return switch best {
        case .recommended: allLevel ? "About level with staying, so the choice is yours: \(list)" : "Accept: \(list)"
        case .bestSoFar: allLevel ? "About level with staying so far: \(list)" : "Accept so far: \(list)"
        case .nothingFetched: "Fetch a squad to see how much he would grow."
        case .noneSuitable: "No club here suits him better than staying."
        case .noneLeft: "Every club that suits him is kept for another of your players."
        case .notHeld: "Refresh your squads to judge these bids."
        }
    }

    /// "Charlie Brown is already on loan there at defensive midfield."
    static func loanAlreadyThere(_ others: [LoanShared]) -> String {
        inWords(others.map(\.name)) + (others.count == 1 ? " is" : " are") + " already on loan there at " + sharedPositions(others) + "."
    }

    /// "Kept for Charlie Brown at defensive midfield."
    public static func loanKept(for others: [LoanShared]) -> String {
        "Kept for " + inWords(others.map(\.name)) + " at " + sharedPositions(others) + "."
    }

    /// "Stevenage is left out for A. Smith. Kept for B. Jones at centre-back."
    public static func loanLeftOut(_ one: LoanLeftOut, club: String) -> String {
        "\(club) is left out for \(one.player). " + (one.alreadyThere ? loanAlreadyThere(one.others) : loanKept(for: one.others))
    }

    /// "Left out, already away on loan: A. Smith at Luton (2 bids) and B. Jones at Farnham (1 bid). The game keeps listing
    /// a player's offers for a while after he has gone."
    public static func loanAway(_ away: [LoanAway]) -> String {
        "Left out, already away on loan: "
            + inWords(away.map { "\($0.name) at \($0.club) (\($0.bids) \($0.bids == 1 ? "bid" : "bids"))" })
            + ". The game keeps listing a player's offers for a while after he has gone."
    }

    private static func sharedPositions(_ others: [LoanShared]) -> String {
        inWords(Position.allCases.filter { position in others.contains { $0.positions.contains(position) } }.map(PositionText.plain))
    }

    /// One formation as the club would treat him: "4-2-3-1, started in 19 of 20 games, in possession: Likely first choice
    /// at …"; "4-2-3-1, 97% in possession: …" by minutes.
    public static func loanReading(_ reading: LoanFormationReading) -> String {
        let used = reading.started.map { "started in \($0.games) of \($0.of) \($0.of == 1 ? "game" : "games")," }
            ?? "\(Int(reading.weight.rounded()))%"
        return "\(reading.formation), \(used) \(reading.inPossession ? "in" : "out of") possession: "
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
    public static let loanCandidatesEstimate = "Accept every club named beside a player: he would grow about as much at each, and no "
        + "club is named for two players of one position. Starts and growth are this tool's estimates; click a club for how they were reached."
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
            + (staying.startsAMonth > 0
                ? "at \(oneDecimal(staying.startsAMonth)) starts a month for you "
                    + (staying.startsFromLastSeason ? "last season." : "so far this season.")
                : staying.startsNotOnRecord ? "with no match of last season confirmed to count his starts from."
                : staying.startsFromLastSeason ? "with no starts for you last season." : "with no starts for you counted this season.")
    }

    /// On a bid whose club and staying are within a point: "About level with staying: +14.7 against +15.0. The choice is yours."
    public static func loanLevel(_ level: LoanLevel) -> String {
        (level.asFirstChoice ? "As first choice he would be about level with staying: " : "About level with staying: ")
            + "\(loanGrowthFigure(level.likely)) against \(loanGrowthFigure(level.staying)). The choice is yours."
    }

    /// Beside staying, for a player of 17 in a youth squad: "His 18th birthday is about 4 Feb 2036, going by your
    /// imports: the U21s are counted as worth less to him from then." No tense: an import may still show him at 17
    /// after the day.
    public static func loanYoungAtHome(_ young: YoungAtHome, squad: Squad) -> String {
        let squad = "the \(name(squad))"
        return switch young {
        case .until(let day, let age):
            "His \(age)th birthday is about \(fullDay(day)), going by your imports: \(squad) are counted as worth less to him from then."
        case .byAtTheLatest(let day, let age):
            "His \(age)th birthday is by \(fullDay(day)) at the latest, going by your imports: \(squad) are counted as worth less "
                + "to him from then."
        case .birthdayNotKnown(let age):
            "Your imports do not show his birthday, so \(squad) are counted at their worth to a \(age)-year-old throughout."
        }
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
        if let assumed = games.assumed {
            return "The game gives no matches for its league. A clear first choice is assumed to start "
                + "\(oneDecimal(assumed.starts)) a month, over \(oneDecimal(games.months)) months, as your players have at this level."
        }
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
