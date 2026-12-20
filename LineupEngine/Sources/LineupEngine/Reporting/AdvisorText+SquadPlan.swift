import Foundation

/// The words of the squad plan (`docs/superpowers/specs/2026-12-20-fm27-squad-plan-design.md`).
extension AdvisorText {
    /// A step's caution when the weeks to learn what he lacks run past the plan's horizon, or his age band's own pace
    /// gives no weeks.
    public static func squadPlanMayNotFit(seasons: Int) -> String {
        "This may take longer than \(seasons == 1 ? "one season" : "\(seasons) seasons")"
    }
}
