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
    /// The number of players FMRTE shows below a squad's grid ("( 27 Players )"); nil when it shows none.
    func playerCount() -> Int?
    /// The clipboard's text when it changed after Command-A and Command-C were sent to the grid; nil when it did not.
    func copyGrid() -> String?
    /// Keeps every item on the clipboard, every type.
    func keepClipboard()
    /// Puts the kept items back, unless something other than the run wrote to the clipboard since its last copy:
    /// then leaves it and returns false.
    func restoreClipboard() -> Bool
    /// Opens the club of that unique id in a new tab, through FMRTE's own search, and returns the new tab's index in the
    /// strip; nil when it could not be opened, with the search left closed. A club already open gets a second tab:
    /// the caller looks at the open tabs first.
    func openClub(id: Int) -> Int?
    /// Closes the tab at that index; true once it is gone.
    func closeTab(at index: Int) -> Bool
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
    public func playerCount() -> Int? { nil }
    public func copyGrid() -> String? { nil }
    public func keepClipboard() {}
    public func restoreClipboard() -> Bool { false }
    public func openClub(id: Int) -> Int? { nil }
    public func closeTab(at index: Int) -> Bool { false }
}

/// Reads FMRTE's own texts.
public enum FMRTEText {
    /// The index of the tab FMRTE opened, from the strip's names before and after: the one tab whose removal gives the
    /// strip as it was, so that no other tab is ever read or closed as the club's. FMRTE adds it as the last, showing
    /// (1 January 2027). With two of one name side by side either fits: the one showing is taken, else the later. Nil
    /// when the strip changed otherwise, as when a tab of the owner's went as one came.
    public static func openedTab(before: [String], after: [String], showing: Int?) -> Int? {
        guard after.count == before.count + 1 else { return nil }
        let fitting = after.indices.filter { index in
            var without = after
            without.remove(at: index)
            return without == before
        }
        if let showing, fitting.contains(showing) { return showing }
        return fitting.last
    }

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
