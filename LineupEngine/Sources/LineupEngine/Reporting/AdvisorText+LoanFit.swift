import Foundation

/// The Loan fit tab's words (docs/superpowers/specs/2026-12-09-fm27-loan-fit-and-recall-windows-design.md, Part 1).
extension AdvisorText {
    /// "Likely second choice at striker, 1 behind."
    public static func loanFitPlace(_ place: LoanFitPlace) -> String {
        switch place {
        case .first(let position, 0):
            "Likely first choice at \(PositionText.plain(position)), level with the next."
        case .first(let position, let margin?):
            "Likely first choice at \(PositionText.plain(position)), \(margin) ahead of the next."
        case .first(let position, nil):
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

    /// "The Loans tab asks about 3.4 a month of him in Sky Bet League Two."
    public static func loanFitAsked(_ asked: LoanAsked, league: String) -> String {
        "The Loans tab asks about \(oneDecimal(asked.needed)) a month of him in \(league)."
    }

    public static let loanFitNoLeague = "Choose the club's league to see his starts a month."

    public static let loanFitPasteHint = "Copy the loan club's squad in FMRTE, then press Paste squad."

    public static let loanFitChoosePlayer = "Choose one of your players to see where he would stand at this club."

    public static let loanFitYours = "yours, on loan here"

    /// "starts at defensive midfield"
    public static func loanFitStartsAt(_ position: Position) -> String {
        "starts at \(PositionText.plain(position))"
    }

    public static let loanFitOutOfPosition = "out of position"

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
