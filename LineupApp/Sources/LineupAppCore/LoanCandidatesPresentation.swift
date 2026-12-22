import Foundation
import LineupEngine

/// One club's bid in a player's list.
public struct LoanCandidateRow: Equatable, Sendable, Identifiable {
    /// The player's number and the club's: "2002100001-677".
    public let id: String
    public let club: Int
    public let name: String
    /// "Sky Bet League One, 110".
    public let league: String
    public let games: String
    /// "3.5", "not fetched", or a dash when a squad fetched gives no figure.
    public let starts: String
    /// "+3.1", or a dash without a figure.
    public let growth: String
    /// The day its squad was fetched: "3 Jan", or a dash.
    public let squad: String
    /// The player's best bid, for now or for good.
    public let isBest: Bool
    /// The club could take another of the owner's players of his position.
    public let clashes: Bool
    /// Why it cannot suit him, or why its squad gives no figure.
    public let reason: String?
    /// Its league is not in England, for a player the Loans tab keeps there.
    public let caution: String?
    /// How the figure was reached and the bid's terms, shown when the row is open.
    public let detail: [String]
}

/// One player with a bid.
public struct LoanCandidatesPlayerSection: Equatable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    /// "D C, CA 88"; nil when the app does not hold him.
    public let facts: String?
    public let best: String
    /// Whether a club is recommended, for now or for good.
    public let hasBest: Bool
    /// Those that may suit, best first.
    public let rows: [LoanCandidateRow]
    public let unsuitable: [LoanCandidateRow]
    /// "Not suitable (3)"; nil when none is.
    public let unsuitableTitle: String?
    /// "8 bids".
    public let bidsLabel: String
}

/// What is open on the tab: the players whose bids are listed, those whose clubs not suitable are too, the bids whose
/// detail is shown, and the whole list of clashes.
public struct LoanCandidatesOpen: Equatable, Sendable {
    public var players: Set<Int> = []
    public var unsuitable: Set<Int> = []
    public var bids: Set<String> = []
    public var clashes = false

    public init() {}

    /// Every player's bids, or only the first player's, with the first bid's detail and the clubs not suitable.
    public static func opened(_ sheet: LoanCandidatesSheet, all: Bool) -> LoanCandidatesOpen {
        var open = LoanCandidatesOpen()
        for player in all ? sheet.players[...] : sheet.players.prefix(1) {
            open.players.insert(player.id)
            open.unsuitable.insert(player.id)
            open.bids.formUnion(all ? player.rows.map(\.id) : player.rows.prefix(1).map(\.id))
        }
        open.clashes = all
        return open
    }
}

public struct LoanCandidatesSheet: Equatable, Sendable {
    /// "Gathered 3 Jan 2034: 153 bids, 121 clubs"; nil before any are read.
    public let gathered: String?
    /// The gathering's day is not the app's.
    public let datedLine: String?
    /// What the figures rest on.
    public let notes: [String]
    /// Why the file was refused, or the bids could not be judged.
    public let problem: String?
    /// What to do when there are no bids.
    public let hint: String?
    /// "Fetch all (64 clubs, about 8 minutes)"; nil when none is left.
    public let fetchAllTitle: String?
    /// The clubs that could take two of his players of one position, those that are recommendations first.
    public let clashes: [String]
    public let players: [LoanCandidatesPlayerSection]
}

public enum LoanCandidatesPresentation {
    public static let readButton = "Read bids"
    public static let fetchButton = "Fetch"
    public static let columns = ["Club", "League", "Games left", "Starts a month", "Likely growth", "Squad"]
    public static let clashHelp = "This club could take another of your players of his position"
    static let none = "–"
    /// How many clashes are listed before "Show more".
    public static let clashesShownAtFirst = 5
    /// A club's squad took about this long to copy from FMRTE in the fetches of December 2026.
    static let secondsAClub = 7

    public static func moreClashes(_ count: Int) -> String { count == 1 ? "Show 1 more" : "Show \(count) more" }

    static func fetchAllTitle(clubs: Int) -> String? {
        guard clubs > 0 else { return nil }
        let minutes = (clubs * secondsAClub + 59) / 60
        return "Fetch all (\(clubs) \(clubs == 1 ? "club" : "clubs"), about \(minutes) \(minutes == 1 ? "minute" : "minutes"))"
    }

    @MainActor public static func sheet(model: AppModel) -> LoanCandidatesSheet {
        guard let bids = model.loanCandidates.bids else {
            // A refusal that says to gather the bids is already the hint.
            let problem = model.loanCandidatesProblem.flatMap { $0 == AdvisorText.loanBidsNone ? nil : $0 }
            return LoanCandidatesSheet(gathered: nil, datedLine: nil, notes: [], problem: problem, hint: AdvisorText.loanBidsNone,
                                       fetchAllTitle: nil, clashes: [], players: [])
        }
        let day = bids.gameDate, now = model.settings.currentDate
        var problem = model.loanCandidatesProblem
        if case .failure(let failure)? = model.loanCandidatesResult { problem = problem ?? failure.reason }
        let report = model.loanCandidatesReport
        let names = Dictionary(bids.clubs.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let clashing = Dictionary(grouping: report?.clashes ?? [], by: \.club).mapValues { Set($0.flatMap(\.players)) }
        var notes: [String] = []
        if report?.players.isEmpty == false { notes.append(AdvisorText.loanCandidatesEstimate) }
        if model.loanEnglandOnly == nil { notes.append(AdvisorText.loanEnglandNotKnown) }
        let clubs = Set(bids.bids.map(\.club)).count
        return LoanCandidatesSheet(
            gathered: "Gathered \(dated(day)): \(bids.bids.count) \(bids.bids.count == 1 ? "bid" : "bids"), "
                + "\(clubs) \(clubs == 1 ? "club" : "clubs")",
            datedLine: day == now ? nil : AdvisorText.loanBidsDated(gathered: dated(day), now: dated(now)),
            notes: bids.bids.isEmpty ? [] : notes, problem: problem, hint: bids.bids.isEmpty ? AdvisorText.loanBidsEmpty : nil,
            fetchAllTitle: fetchAllTitle(clubs: model.loanClubsLeftToFetch.count),
            clashes: (report?.clashes ?? []).map { AdvisorText.loanClash($0, club: names[$0.club] ?? "", names: names) },
            players: (report?.players ?? []).map { section($0, names: names, clashing: clashing, model: model) })
    }

    @MainActor private static func section(_ one: LoanCandidatePlayer, names: [Int: String], clashing: [Int: Set<String>],
                                           model: AppModel) -> LoanCandidatesPlayerSection {
        func rows(_ bids: [LoanCandidate]) -> [LoanCandidateRow] {
            bids.map { row($0, of: one, clashes: clashing[$0.club.id]?.contains(one.name) ?? false,
                           squad: model.loanCandidates.squads[$0.club.id]) }
        }
        let suitable = one.bids.filter { $0.unsuitable == nil }, unsuitable = one.bids.filter { $0.unsuitable != nil }
        let named: Int? = switch one.best {
        case .recommended(let club), .bestSoFar(let club): club
        case .nothingFetched, .noneSuitable, .notHeld: nil
        }
        let bestBid = one.bids.first { $0.club.id == named }
        return LoanCandidatesPlayerSection(
            id: one.id, name: one.name,
            facts: one.player.map { player in
                let bar = model.planParameters.outOfPositionBelow.value
                let positions = Position.allCases.filter { player.familiarity[$0] ?? 0 >= bar }.map(PositionText.short)
                return (positions + ["CA \(player.currentAbility)"]).joined(separator: ", ")
            },
            best: AdvisorText.loanBest(one.best, club: named.flatMap { names[$0] },
                                       growth: bestBid?.growth?.ability,
                                       staying: bestBid?.staying?.ability, isOutsideEngland: bestBid?.isOutsideEngland ?? false),
            hasBest: one.best.club != nil, rows: rows(suitable), unsuitable: rows(unsuitable),
            unsuitableTitle: unsuitable.isEmpty ? nil : "Not suitable (\(unsuitable.count))",
            bidsLabel: one.bids.count == 1 ? "1 bid" : "\(one.bids.count) bids")
    }

    private static func row(_ one: LoanCandidate, of player: LoanCandidatePlayer, clashes: Bool,
                            squad: LoanCandidateSquad?) -> LoanCandidateRow {
        let league = one.club.league
        let starts = one.startsAMonth.map(AdvisorText.loanStartsFigure)
            ?? (squad == nil && one.unsuitable == nil ? AdvisorText.loanSquadNotFetched : none)
        return LoanCandidateRow(
            id: "\(player.id)-\(one.club.id)", club: one.club.id, name: one.club.name,
            league: league.map { [$0.name, $0.reputation.map(String.init)].compactMap { $0 }.joined(separator: ", ") } ?? none,
            games: one.games.map(AdvisorText.loanGamesLeft) ?? none, starts: starts,
            growth: one.growth.map { AdvisorText.loanGrowthFigure($0.ability) } ?? none,
            squad: squad.map { DayText.dayAndMonth($0.day) } ?? none, isBest: player.best.club == one.club.id, clashes: clashes,
            reason: one.unsuitable.map(AdvisorText.loanUnsuitable) ?? one.problem,
            caution: one.isOutsideEngland ? AdvisorText.loanNotInEngland : nil, detail: detail(one))
    }

    /// How much he would grow there and by staying, the formations and what who has been starting did, the order at each of his positions, the games, then the terms.
    private static func detail(_ one: LoanCandidate) -> [String] {
        var lines: [String] = []
        if let growth = one.growth { lines.append(AdvisorText.loanGrowth(growth)) }
        if let staying = one.staying { lines.append(AdvisorText.loanStaying(staying)) }
        if let share = one.share {
            var charts: [LoanFitChart] = []
            for reading in share.readings {
                lines.append([AdvisorText.loanReading(reading),
                              AdvisorText.loanStep(reading, games: one.club.leagueGamesPlayed ?? 0)]
                    .compactMap { $0 }.joined(separator: " "))
                for chart in reading.report.charts where !charts.contains(where: { $0.position == chart.position }) {
                    charts.append(chart)
                }
            }
            if !share.rivalStartsKnown { lines.append(AdvisorText.loanRivalNotKnown) }
            let starts = Dictionary(one.club.starts.map { ($0.name, $0.league) }, uniquingKeysWith: { first, _ in first })
            lines += charts.map { AdvisorText.loanOrder($0, starts: starts) }
        }
        if let games = one.games {
            lines.append(AdvisorText.loanGamesByCompetition(games))
            if let note = AdvisorText.loanGamesNote(games) { lines.append(note) }
            lines += games.notCounted.map(AdvisorText.loanCupNotCounted)
        }
        if one.club.league != nil, one.club.league?.reputation == nil { lines.append(AdvisorText.loanReputationNotKnown) }
        lines.append(AdvisorText.loanTerms(one.bid, ends: one.bid.ends.map(dated)))
        return lines
    }

    /// "3 Jan 2034".
    private static func dated(_ day: Day) -> String { "\(DayText.dayAndMonth(day)) \(day.iso.prefix(4))" }
}
