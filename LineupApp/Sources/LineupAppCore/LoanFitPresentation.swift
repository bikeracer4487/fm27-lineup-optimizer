import Foundation
import LineupEngine

/// One position's depth chart on the Loan fit tab.
public struct LoanFitChartRows: Equatable, Sendable {
    /// "Striker (2 places)".
    public let heading: String
    public let rows: [LoanFitChartRow]
}

/// A row of a chart: "1", "Martin Howes", "CA 92" and "yours, on loan here", flagged when it is the chosen player.
public struct LoanFitChartRow: Equatable, Sendable {
    /// His place in the order: "1".
    public let place: String
    public let name: String
    /// "CA 92".
    public let ability: String
    /// The engine's notes on him, "yours, on loan here" and "starts here" (he holds one of this position's places in
    /// their eleven) or "starts at defensive midfield", joined by commas; nil with none.
    public let note: String?
    public let isHim: Bool

    /// The row as one line: "1  Martin Howes  CA 92  yours, on loan here".
    public var text: String { ([place, name, ability] + [note].compactMap { $0 }).joined(separator: "  ") }
}

/// One place of the club's eleven: its token ("ST") in its line's colour, who takes it and his CA, and "out of
/// position" when nobody comfortable there was left.
public struct LoanFitElevenRow: Equatable, Sendable {
    public let token: String
    public let line: PitchLine
    /// "nobody" when no player was left.
    public let name: String
    /// "CA 91"; nil when nobody takes the place.
    public let ability: String?
    public let note: String?

    /// The row as one line: "ST  Tom Smith  CA 91".
    public var text: String { ([token, name] + [ability, note].compactMap { $0 }).joined(separator: "  ") }
}

/// The Loan fit tab: the player menu, the formation, the league, and what the engine found.
/// The two fields a reputation band adds: its league's games in a season (empty until typed) and its months.
public struct LoanFitSeasonFields: Equatable, Sendable {
    public let games: String
    public let months: String

    public init(games: String, months: String) {
        self.games = games
        self.months = months
    }
}

public struct LoanFitSheet: Equatable, Sendable {
    public let playerMenu: (selected: PlayerID?, choices: [(id: PlayerID, label: String)])
    public let formationMenu: LoansMenu
    /// The club's name as typed, and what the empty field shows: the pasted rows' club when they carry one.
    public let clubField: String
    public let clubPrompt: String
    /// Whether there is a pasted squad or a refusal for "Clear" to let go.
    public let canClear: Bool
    /// The formation's eleven positions as tokens, "GK", "D L", ..., goalkeeper first.
    public let tokens: [String]
    /// Whether each token is a menu of the positions: all but the goalkeeper's, which is fixed.
    public let tokenEditable: [Bool]
    /// Each token's line, for its magnet's colour, and its position in words, for its help.
    public let tokenLines: [PitchLine]
    public let tokenNames: [String]
    /// What a position can be changed to: the fourteen, written as the tokens are.
    public let positionChoices: [String]
    public let leagueMenu: LoansMenu
    /// The league's games and months, to type for a league abroad; nil for an English league or none.
    public let seasonFields: LoanFitSeasonFields?
    public let hint: String?
    public let problem: String?
    /// The engine's sentences: his place, his starts a month (or the line asking for the league), what the Loans tab asks.
    public let verdict: [String]
    public let charts: [LoanFitChartRows]
    /// "ST  Tom Smith  CA 91", with "out of position" where nobody comfortable was left.
    public let eleven: [LoanFitElevenRow]

    public static func == (a: LoanFitSheet, b: LoanFitSheet) -> Bool {
        a.playerMenu.selected == b.playerMenu.selected
            && a.playerMenu.choices.map(\.id) == b.playerMenu.choices.map(\.id)
            && a.playerMenu.choices.map(\.label) == b.playerMenu.choices.map(\.label)
            && a.formationMenu == b.formationMenu && a.clubField == b.clubField && a.clubPrompt == b.clubPrompt
            && a.canClear == b.canClear && a.tokens == b.tokens && a.tokenEditable == b.tokenEditable && a.tokenLines == b.tokenLines
            && a.tokenNames == b.tokenNames && a.positionChoices == b.positionChoices
            && a.leagueMenu == b.leagueMenu && a.seasonFields == b.seasonFields && a.hint == b.hint && a.problem == b.problem && a.verdict == b.verdict
            && a.charts == b.charts && a.eleven == b.eleven
    }
}

@MainActor public enum LoanFitPresentation {
    public static let customFormation = "Custom"
    public static let playerLabel = "Player"
    public static let choosePlayer = "Choose a player"
    public static let clubLabel = "Club"
    public static let clubPromptWhenNone = "Their name"
    public static let pasteButton = "Paste squad"
    public static let clearButton = "Clear"
    public static let leagueLabel = "League"
    public static let gamesLabel = "League games in a season"
    public static let monthsLabel = "Months in the season"
    public static let formationLabel = "Formation"
    public static let elevenHeading = "Their eleven, as this tool reads it"

    /// The club the tab shows: the pasted rows' club, else the name typed.
    public static func shownClub(_ model: AppModel) -> String? { model.loanFitShownClub }

    public static func sheet(model: AppModel) -> LoanFitSheet {
        let parameters = model.planParameters
        let club = model.loanFitShownClub
        let settings = club.map { model.loanFitSettings(for: $0) }
            ?? LoanFitClub(formation: model.loanFitFormations[0].name, positions: model.loanFitFormations[0].positions,
                           league: .followsLoansTab)
        let leagueNames = LoansPresentation.leagueNames(model.loanLeagues, parameters: parameters)
        let leagueValue = club.flatMap { model.loanFitLeagueValue(for: $0) }
        let league = leagueValue?.name
        let seasonFields: LoanFitSeasonFields? = leagueValue?.isBand == true
            ? LoanFitSeasonFields(games: settings.games.map(String.init) ?? "",
                                  months: String(settings.months ?? model.loanFitDefaultMonths))
            : nil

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
        var eleven: [LoanFitElevenRow] = []
        if let paste = model.loanFitPaste, let player = model.loanFitPlayerValue {
            do {
                let report = try model.readLoanFit(player: player, theirs: paste, positions: settings.positions,
                                                   league: leagueValue)
                verdict = Self.verdict(report)
                charts = report.charts.map(Self.chart)
                eleven = report.eleven.map(Self.line)
            } catch {
                problem = problem ?? ErrorDescriptions.describe(error)
            }
        }
        let hint: String? = model.loanFitPaste == nil ? AdvisorText.loanFitPasteHint
            : model.loanFitPlayerValue == nil ? AdvisorText.loanFitChoosePlayer : nil
        let rowsClub = model.loanFitPaste.flatMap { SquadBook.commonClub(among: $0) }
        return LoanFitSheet(
            playerMenu: (model.loanFitPlayer, choices), formationMenu: formationMenu,
            clubField: model.loanFitClubName, clubPrompt: rowsClub ?? clubPromptWhenNone,
            canClear: model.loanFitPaste != nil || model.loanFitProblem != nil,
            tokens: settings.positions.map(\.displayName),
            tokenEditable: settings.positions.indices.map { $0 != 0 }, tokenLines: settings.positions.map { PitchLine($0) },
            tokenNames: settings.positions.map { PositionText.plain($0) },
            positionChoices: Position.allCases.map(\.displayName),
            leagueMenu: LoansMenu(selected: league ?? LoansPresentation.notSet,
                                  choices: [LoansPresentation.notSet] + leagueNames),
            seasonFields: seasonFields, hint: hint, problem: problem, verdict: verdict, charts: charts, eleven: eleven)
    }

    static func verdict(_ report: LoanFitReport) -> [String] {
        var lines = [AdvisorText.loanFitPlace(report.place)]
        if report.share != nil {
            if let starts = report.startsAMonth {
                lines.append(AdvisorText.loanFitStarts(starts))
            } else {
                // A league abroad is a band, with no games until they are typed.
                lines.append(report.league?.isBand == true ? AdvisorText.loanFitGamesNeeded : AdvisorText.loanFitNoLeague)
            }
        }
        if let asked = report.asked, let league = report.league {
            lines.append(AdvisorText.loanFitAsked(asked, league: league))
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
            if row.holdsAPlace {
                notes.append(AdvisorText.loanFitStartsHere)
            } else if let elsewhere = row.startsAt {
                notes.append(AdvisorText.loanFitStartsAt(elsewhere))
            }
            return LoanFitChartRow(place: "\(index + 1)", name: row.name, ability: "CA \(row.ability)",
                                   note: notes.isEmpty ? nil : notes.joined(separator: ", "), isHim: row.isHim)
        }
        return LoanFitChartRows(heading: "\(heading) (\(places))", rows: rows)
    }

    static func line(_ slot: LoanFitSlot) -> LoanFitElevenRow {
        let taken = slot.name.flatMap { name in slot.ability.map { (name, "CA \($0)") } }
        return LoanFitElevenRow(token: slot.position.displayName, line: PitchLine(slot.position),
                                name: taken?.0 ?? nobody, ability: taken?.1,
                                note: slot.outOfPosition ? AdvisorText.loanFitOutOfPosition : nil)
    }

    /// Where no player is left for a place of the eleven.
    public static let nobody = "nobody"
}
