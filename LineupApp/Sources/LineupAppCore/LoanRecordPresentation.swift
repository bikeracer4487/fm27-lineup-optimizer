import Foundation
import LineupEngine

/// One row of a Loan record table, for the measure chosen: its loan months and players, the change a month, and the
/// home baseline and the difference with the count of months they are means over beside them.
public struct LoanRecordTableRow: Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let months: String
    public let players: String
    public let change: String
    public let baseline: String
    /// The months with a home baseline, which the baseline and the difference are means over.
    public let compared: String
    public let difference: String
    /// Whether the row's figures count: false on "League not set", whose `change` holds "(not counted)" across the
    /// figures' columns.
    public let isCounted: Bool
    /// The engine's notes on the row: how to count a club with no league, and why there is no baseline.
    public let notes: [String]
}

public struct LoanRecordTable: Equatable, Sendable {
    /// "By league".
    public let heading: String
    public let rows: [LoanRecordTableRow]
}

/// A club in a season that a player was on loan at, with the menu of its league.
public struct LoanRecordClubSeasonRow: Equatable, Identifiable, Sendable {
    public var id: ClubSeason { clubSeason }
    public let clubSeason: ClubSeason
    /// "2030/31 · Barnet".
    public let title: String
    public let league: LoansMenu
}

/// A player with a loan month or an expectation of a loan: the panel's line on him, what was expected of his loans and
/// each of his months, in the engine's words.
public struct LoanRecordPlayerRow: Equatable, Identifiable, Sendable {
    public var id: PlayerID { player }
    public let player: PlayerID
    public let name: String
    public let summary: String?
    /// What Loan candidates expected of his loans beside what he got, in the engine's words; none for a loan it had
    /// not rated.
    public let expectationLines: [String]
    public let months: [String]
}

/// The Loan record for one measure: the engine's heading, the two tables under the columns' labels, the club leagues
/// and the players.
public struct LoanRecordSheet: Equatable, Sendable {
    public let heading: String
    /// The labels of the columns after a row's name.
    public let columns: [String]
    public let byLeague: LoanRecordTable
    public let byPlayingTime: LoanRecordTable
    public let clubSeasons: [LoanRecordClubSeasonRow]
    public let players: [LoanRecordPlayerRow]
}

public enum LoanRecordPresentation {
    public static let title = "Loan record"
    public static let byLeagueHeading = "By league"
    public static let byPlayingTimeHeading = "By playing time on loan"
    public static let clubLeaguesHeading = "Club leagues"
    public static let readSheetTitle = "Read leagues from a sheet\u{2026}"
    public static let playersHeading = "Players"
    /// A baseline or a difference there is none of.
    public static let noFigure = "\u{2014}"
    public static let measures: [LoanRecordMeasure] = [.ability, .attributes]

    /// "Ability", "Attributes": the choice between the measures.
    public static func measureLabel(_ measure: LoanRecordMeasure) -> String {
        switch measure {
        case .ability: "Ability"
        case .attributes: "Attributes"
        }
    }

    /// The engine's line while the kept imports are read: "Reading 381 imports…".
    public static func readingLine(imports: Int) -> String {
        AdvisorText.loanRecordReading(imports: imports)
    }

    public static func columns(_ measure: LoanRecordMeasure) -> [String] {
        let change = switch measure {
        case .ability: "Ability a month"
        case .attributes: "Attributes a month"
        }
        return ["Months", "Players", change, "At home, same group", "Compared", "Difference"]
    }

    public static func sheet(_ report: LoanRecordReport, measure: LoanRecordMeasure, leagues: LoanLeagueCatalog,
                             parameters: EngineParameters) -> LoanRecordSheet {
        let rules = parameters.loanOutRules.value.record.value
        func row(_ row: LoanRecordRow) -> LoanRecordTableRow {
            let figure = row.figure(measure)
            let name = AdvisorText.loanRecordRowName(row.key, rules: rules)
            // A club with no league for the season: its months are counted, its figures are not.
            if case .leagueNotSet = row.key {
                return LoanRecordTableRow(
                    id: name, name: name, months: count(figure.months), players: count(figure.players),
                    change: AdvisorText.loanRecordNotCounted, baseline: "", compared: "", difference: "",
                    isCounted: false, notes: [AdvisorText.loanRecordLeagueNotSet])
            }
            // Its own note, then its figure without the stalled months when it holds any (the engine's line).
            let notes = (figure.baseline == nil ? [AdvisorText.loanRecordRowNoBaseline] : [])
                + [AdvisorText.loanRecordWithoutStalled(row, measure)].compactMap { $0 }
            return LoanRecordTableRow(
                id: name, name: name, months: count(figure.months), players: count(figure.players),
                change: AdvisorText.loanRecordFigure(figure.change),
                baseline: figure.baseline.map(AdvisorText.loanRecordFigure) ?? noFigure,
                compared: count(figure.monthsWithBaseline),
                difference: figure.difference.map(AdvisorText.loanRecordFigure) ?? noFigure, isCounted: true,
                notes: notes)
        }
        let names = LoansPresentation.leagueNames(leagues)
        let clubSeasons = report.clubSeasons.map { line in
            LoanRecordClubSeasonRow(
                clubSeason: line.clubSeason, title: "\(line.clubSeason.season.label) \u{00B7} \(line.clubSeason.club)",
                league: LoansMenu(selected: line.league.flatMap { names.contains($0) ? $0 : nil } ?? LoansPresentation.notSet,
                                  choices: [LoansPresentation.notSet] + names))
        }
        let players = report.players.map { player in
            LoanRecordPlayerRow(player: player.player, name: player.name,
                                summary: AdvisorText.loanRecordPanelLine(player),
                                expectationLines: player.expectations.map(AdvisorText.loanExpectationLine),
                                months: player.months.map(AdvisorText.loanRecordMonthLine))
        }
        return LoanRecordSheet(
            heading: AdvisorText.loanRecordHeading(report), columns: columns(measure),
            byLeague: LoanRecordTable(heading: byLeagueHeading, rows: report.byLeague.map(row)),
            byPlayingTime: LoanRecordTable(heading: byPlayingTimeHeading, rows: report.byPlayingTime.map(row)),
            clubSeasons: clubSeasons, players: players)
    }

    /// "1,048".
    private static func count(_ value: Int) -> String { Display.money(value, symbol: "") }
}

extension AppModel {
    /// A choice from a club-season's league menu on the Loan record: "Not set" clears it.
    public func chooseClubLeague(_ choice: String, for clubSeason: ClubSeason) {
        setClubLeague(choice == LoansPresentation.notSet ? nil : choice, for: clubSeason)
    }
}
