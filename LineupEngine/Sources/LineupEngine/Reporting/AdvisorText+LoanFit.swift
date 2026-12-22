import Foundation

/// Where a player would stand at a loan club, in words (docs/superpowers/specs/2026-12-09-fm27-loan-fit-and-recall-windows-design.md, Part 1).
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
