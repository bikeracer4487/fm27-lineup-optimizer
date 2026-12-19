import Foundation

/// Whether FMRTE's window can be driven. `keyboardLayoutUnsupported`: the keyboard layout in use does not type "a" and
/// "c" on the keys the copy sends.
public enum FMRTEReadiness: Equatable, Sendable {
    case ready, notRunning, noPermission, windowNotReadable, noTabs, controlsMissing, keyboardLayoutUnsupported
}

/// FMRTE's window as the refresh drives it. Every call blocks; none is made on the main actor.
public protocol FMRTEWindow: Sendable {
    /// With `askingForPermission`, a missing permission also has macOS show its own prompt.
    func readiness(askingForPermission: Bool) -> FMRTEReadiness
    /// The open tabs' names in the strip's order. Names repeat: tabs are addressed by index.
    func tabs() -> [String]
    func selectedTab() -> Int?
    /// True once that tab is showing.
    func selectTab(at index: Int) -> Bool
    /// The side rail's section titles on the tab showing, and the one showing.
    func sections() -> [String]
    func selectedSection() -> String?
    func selectSection(_ title: String) -> Bool
    /// The squad rows' titles on a club's Squads section ("Oxford City", "Oxford City U21", ...).
    func squadRows() -> [String]
    func selectSquadRow(_ title: String) -> Bool
    /// True once `btnRefresh` was pressed and its wait has passed.
    func pressRefresh() -> Bool
    /// Waits, up to a limit, until the squad showing has stopped changing: FMRTE fills its list a player at a time, and
    /// a man it has not shown before comes in after the rest.
    func waitForSquad()
    /// The number of players FMRTE shows below a squad's grid ("( 27 Players )"); nil when it shows none.
    func playerCount() -> Int?
    /// The clipboard's text when it changed after Command-A and Command-C were sent to the grid; nil when it did not.
    func copyGrid() -> String?
    /// Keeps every item on the clipboard, every type.
    func keepClipboard()
    /// Puts the kept items back, unless something other than the run wrote to the clipboard since its last copy:
    /// then leaves it and returns false.
    func restoreClipboard() -> Bool
}

/// No FMRTE: what the app's environment has until the live one is given. Every call answers "not running", empty or false.
public struct NoFMRTE: FMRTEWindow {
    public init() {}
    public func readiness(askingForPermission: Bool) -> FMRTEReadiness { .notRunning }
    public func tabs() -> [String] { [] }
    public func selectedTab() -> Int? { nil }
    public func selectTab(at index: Int) -> Bool { false }
    public func sections() -> [String] { [] }
    public func selectedSection() -> String? { nil }
    public func selectSection(_ title: String) -> Bool { false }
    public func squadRows() -> [String] { [] }
    public func selectSquadRow(_ title: String) -> Bool { false }
    public func pressRefresh() -> Bool { false }
    public func waitForSquad() {}
    public func playerCount() -> Int? { nil }
    public func copyGrid() -> String? { nil }
    public func keepClipboard() {}
    public func restoreClipboard() -> Bool { false }
}

/// Reads FMRTE's own texts.
public enum FMRTEText {
    /// The player count among a squad page's texts in the order shown. FMRTE writes it as four texts: "(", "27",
    /// "Players" and ")". Nil when they are not there.
    public static func playerCount(in texts: [String]) -> Int? {
        guard texts.count >= 4 else { return nil }
        for start in 0...(texts.count - 4)
        where texts[start] == "(" && ["Player", "Players"].contains(texts[start + 2]) && texts[start + 3] == ")" {
            if let count = Int(texts[start + 1]) { return count }
        }
        return nil
    }
}
