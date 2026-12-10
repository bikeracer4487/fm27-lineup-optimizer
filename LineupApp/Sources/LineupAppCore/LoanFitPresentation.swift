import Foundation
import LineupEngine

/// One position's depth chart on the Loan fit tab.
public struct LoanFitChartRows: Equatable, Sendable {
    /// "Striker (2 places)".
    public let heading: String
    public let rows: [LoanFitChartRow]
}

/// A row of a chart: "1  Martin Howes  CA 92  yours, on loan here", flagged when it is the chosen player.
public struct LoanFitChartRow: Equatable, Sendable {
    public let text: String
    public let isHim: Bool
}

/// The Loan fit tab: the player menu, the formation, the league, and what the engine found.
public struct LoanFitSheet: Equatable, Sendable {
    public let playerMenu: (selected: PlayerID?, choices: [(id: PlayerID, label: String)])
    public let formationMenu: LoansMenu
    /// The formation's eleven positions as tokens, "GK", "D L", ..., goalkeeper first.
    public let tokens: [String]
    /// What a position can be changed to: the fourteen, written as the tokens are.
    public let positionChoices: [String]
    public let leagueMenu: LoansMenu
    public let hint: String?
    public let problem: String?
    /// The engine's sentences: his place, his starts a month (or the line asking for the league), what the Loans tab asks.
    public let verdict: [String]
    public let charts: [LoanFitChartRows]
    /// "ST  Tom Smith  CA 91", with "out of position" where nobody comfortable was left.
    public let eleven: [String]

    public static func == (a: LoanFitSheet, b: LoanFitSheet) -> Bool {
        a.playerMenu.selected == b.playerMenu.selected
            && a.playerMenu.choices.map(\.id) == b.playerMenu.choices.map(\.id)
            && a.playerMenu.choices.map(\.label) == b.playerMenu.choices.map(\.label)
            && a.formationMenu == b.formationMenu && a.tokens == b.tokens && a.positionChoices == b.positionChoices
            && a.leagueMenu == b.leagueMenu && a.hint == b.hint && a.problem == b.problem && a.verdict == b.verdict
            && a.charts == b.charts && a.eleven == b.eleven
    }
}

@MainActor public enum LoanFitPresentation {
    public static let customFormation = "Custom"

    /// The club the tab shows: the pasted rows' club, else the name typed.
    public static func shownClub(_ model: AppModel) -> String? { model.loanFitShownClub }

    public static func sheet(model: AppModel) -> LoanFitSheet {
        let parameters = model.planParameters
        let club = model.loanFitShownClub
        let settings = club.map { model.loanFitSettings(for: $0) }
            ?? LoanFitClub(formation: model.loanFitFormations[0].name, positions: model.loanFitFormations[0].positions,
                           league: nil)
        let leagueNames = LoansPresentation.leagueNames(model.loanLeagues, parameters: parameters)
        let league = settings.league.flatMap { leagueNames.contains($0) ? $0 : nil }

        let ownClub = model.ownClub
        let choices = model.players.filter {
            if case .loanedIn = LoanStatus.of($0, ownClub: ownClub) { return false }
            return true
        }.sorted {
            let order = $0.name.localizedStandardCompare($1.name)
            return order != .orderedSame ? order == .orderedAscending : $0.id.key < $1.id.key
        }.map { player in
            (id: player.id, label: ([player.name, "CA \(player.currentAbility)"]
                + (player.positionsText.trimmingCharacters(in: .whitespaces).isEmpty ? []
                    : [player.positionsText.trimmingCharacters(in: .whitespaces)])).joined(separator: " · "))
        }

        let names = model.loanFitFormations.map(\.name)
        let formation = settings.formation ?? customFormation
        let formationMenu = LoansMenu(selected: formation, choices: names + (settings.formation == nil ? [customFormation] : []))

        var problem = model.loanFitProblem
        var verdict: [String] = []
        var charts: [LoanFitChartRows] = []
        var eleven: [String] = []
        if let paste = model.loanFitPaste, let player = model.loanFitPlayerValue {
            do {
                let report = try model.readLoanFit(player: player, theirs: paste, positions: settings.positions,
                                                   leagueName: league)
                verdict = Self.verdict(report)
                charts = report.charts.map(Self.chart)
                eleven = report.eleven.map(Self.line)
            } catch {
                problem = problem ?? ErrorDescriptions.describe(error)
            }
        }
        return LoanFitSheet(
            playerMenu: (model.loanFitPlayer, choices), formationMenu: formationMenu,
            tokens: settings.positions.map(\.displayName), positionChoices: Position.allCases.map(\.displayName),
            leagueMenu: LoansMenu(selected: league ?? LoansPresentation.notSet,
                                  choices: [LoansPresentation.notSet] + leagueNames),
            hint: model.loanFitPaste == nil ? AdvisorText.loanFitPasteHint : nil, problem: problem,
            verdict: verdict, charts: charts, eleven: eleven)
    }

    static func verdict(_ report: LoanFitReport) -> [String] {
        var lines = [AdvisorText.loanFitPlace(report.place)]
        if report.share != nil {
            if let starts = report.startsAMonth {
                lines.append(AdvisorText.loanFitStarts(starts))
            } else {
                lines.append(AdvisorText.loanFitNoLeague)
            }
        }
        if let asked = report.asked, let league = report.league {
            lines.append(AdvisorText.loanFitAsked(asked, league: league.name))
        }
        return lines
    }

    static func chart(_ chart: LoanFitChart) -> LoanFitChartRows {
        let name = PositionText.plain(chart.position)
        let heading = name.prefix(1).uppercased() + name.dropFirst()
        let places = chart.places == 1 ? "1 place" : "\(chart.places) places"
        let rows = chart.rows.enumerated().map { index, row -> LoanFitChartRow in
            var notes: [String] = []
            if row.isYours { notes.append(AdvisorText.loanFitYours) }
            if let elsewhere = row.startsAt { notes.append(AdvisorText.loanFitStartsAt(elsewhere)) }
            let text = (["\(index + 1)", row.name, "CA \(row.ability)"] + notes).joined(separator: "  ")
            return LoanFitChartRow(text: text, isHim: row.isHim)
        }
        return LoanFitChartRows(heading: "\(heading) (\(places))", rows: rows)
    }

    static func line(_ slot: LoanFitSlot) -> String {
        var parts = [slot.position.displayName]
        if let name = slot.name, let ability = slot.ability {
            parts += [name, "CA \(ability)"]
        } else {
            parts.append("nobody")
        }
        if slot.outOfPosition { parts.append(AdvisorText.loanFitOutOfPosition) }
        return parts.joined(separator: "  ")
    }
}
