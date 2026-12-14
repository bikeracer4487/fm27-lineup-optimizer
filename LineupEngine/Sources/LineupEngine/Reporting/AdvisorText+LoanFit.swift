import Foundation

/// The Loan fit tab's words (docs/superpowers/specs/2026-12-09-fm27-loan-fit-and-recall-windows-design.md, Part 1).
extension AdvisorText {
    /// "Likely second choice at striker, 1 behind."; "Likely first choice at left back, 12 ahead of Ollie Prentice, who
    /// would take his place."
    public static func loanFitPlace(_ place: LoanFitPlace) -> String {
        switch place {
        case .first(let position, let margin?, let name?):
            if margin > 0 {
                "Likely first choice at \(PositionText.plain(position)), \(margin) ahead of \(name), who would take his place."
            } else if margin == 0 {
                "Likely first choice at \(PositionText.plain(position)), level with \(name), who would take his place."
            } else {
                "Likely first choice at \(PositionText.plain(position)), \(-margin) behind \(name), "
                    + "who would move across to take his place."
            }
        case .first(let position, _, _):
            "Likely first choice at \(PositionText.plain(position)); nobody else can take his place."
        case .second(let position, let behind):
            "Likely second choice at \(PositionText.plain(position)), \(gap(behind))."
        case .lower(let position, let place, let behind):
            "Likely \(choiceOrdinal(place)) choice at \(PositionText.plain(position)), \(gap(behind))."
        case .notComfortable:
            "He is not comfortable at any position this formation plays."
        }
    }

    /// "About 1.3 starts a month (this tool's estimate)."
    public static func loanFitStarts(_ starts: Double) -> String {
        "About \(oneDecimal(starts)) starts a month (this tool's estimate)."
    }

    /// "The Loans tab asks about 3 a month of him in Sky Bet League Two.": the bar, whole when it is whole; a band as a
    /// sentence names it.
    public static func loanFitAsked(_ asked: LoanAsked, league: LoanLeague) -> String {
        "The Loans tab asks about \(bar(asked.needed)) a month of him in \(inSentence(league))."
    }

    /// Said when what was typed for a league's games is not a whole number from 1 to `most`.
    public static func loanFitGamesRefused(_ typed: String, most: Int) -> String {
        "A league's games in a season must be a whole number from 1 to \(most), not \(typed)."
    }

    /// Said when what was typed for a season's months is not a whole number from 1 to 12.
    public static func loanFitMonthsRefused(_ typed: String) -> String {
        "A season's months must be a whole number from 1 to 12, not \(typed)."
    }

    /// For a league abroad, a band whose games the table does not hold.
    public static let loanFitGamesNeeded = "Type the league's games in a season to see his starts a month."

    public static let loanFitNoLeague = "Choose the club's league to see his starts a month."

    public static let loanFitPasteHint = "Copy the loan club's squad in FMRTE, then press Paste squad."

    public static let loanFitChoosePlayer = "Choose one of your players to see where he would stand at this club."

    public static let loanFitYours = "yours, on loan here"

    /// "starts at defensive midfield"
    public static func loanFitStartsAt(_ position: Position) -> String {
        "starts at \(PositionText.plain(position))"
    }

    public static let loanFitOutOfPosition = "out of position"

    /// On a chart's row that holds one of that position's places in the club's eleven.
    public static let loanFitStartsHere = "starts here"

    /// "1 behind", or "level with the player ahead" at 0.
    private static func gap(_ behind: Int) -> String {
        behind == 0 ? "level with the player ahead" : "\(behind) behind"
    }

    /// In words to "fifth", then "6th", "11th", "21st".
    private static func choiceOrdinal(_ n: Int) -> String {
        switch n {
        case 1: return "first"
        case 2: return "second"
        case 3: return "third"
        case 4: return "fourth"
        case 5: return "fifth"
        default:
            let suffix = if (11...13).contains(n % 100) { "th" } else {
                switch n % 10 {
                case 1: "st"
                case 2: "nd"
                case 3: "rd"
                default: "th"
                }
            }
            return "\(n)\(suffix)"
        }
    }
}
