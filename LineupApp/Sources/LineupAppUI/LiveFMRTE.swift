import AppKit
import ApplicationServices
import Carbon.HIToolbox
import Foundation
import LineupAppCore
import Synchronization

/// FMRTE 27's window, driven through Accessibility and key events, as the design's section 7 found it works. Every
/// call blocks and none may be made on the main actor. Only the real app and `--fmrte-dry-run` make one: no test, picture
/// run or sample-data run touches FMRTE or the clipboard.
///
/// What it does to FMRTE: it sets `AXSelected` on tabs, side-rail sections and squad rows, presses `btnRefresh`, gives a
/// cell of the grid focus and sends Command-A then Command-C to FMRTE's process alone. To open a club it sends Command-F
/// the same way, sets the search field's text, gives the club's result row focus and sends Return; to close a tab it
/// presses the tab's own button (`openClub(id:)`, `closeTab(at:)`). It never brings FMRTE to the front and sends no
/// other key: the keys go by position, so on a keyboard layout that does not type "a", "c" and "f" there it sends
/// nothing (on AZERTY the first would be Command-Q, which quits FMRTE).
public final class LiveFMRTE: FMRTEWindow {
    static let bundleIdentifier = "com.braca.fmrte27"
    /// The title every tab row in `MainTabStrip` carries; the tab's name is the text inside it.
    static let tabRowTitle = "Fmrte.Mvvm.ViewModels.MainTabItemViewModel"
    /// Nothing in the window marks a refresh as done, so after the press the run waits this long: the time the test of
    /// 2 December 2026 used, which moved League One's table on by a match. A shorter wait was not tried.
    static let refreshSettle: Duration = .seconds(6)
    /// How often a condition is read again while waiting for it.
    static let poll: Duration = .milliseconds(100)
    /// The longest wait for a tab, section or squad row to show as selected, with its content.
    static let selectLimit: Duration = .seconds(5)
    /// After a tab reports selected with a grid or a rail, the longest wait for its content to differ from the tab's
    /// before. A second tab of the same club on the same section looks the same, so past this the tab is taken as showing.
    static let tabChangeLimit: Duration = .seconds(2)
    /// The longest wait for the grid's cell to take the focus the keystrokes go to.
    static let focusLimit: Duration = .seconds(1)
    /// The longest wait for the clipboard to change after Command-C.
    static let copyLimit: Duration = .seconds(3)
    /// The longest one Accessibility call on FMRTE's application element may block when FMRTE does not answer (the
    /// system's own is 6 seconds). It bounds calls on that element only: the windows and controls below it keep the
    /// system's limit.
    static let messagingTimeout: Float = 2
    /// The key codes of Command-A and Command-C, by position: A and C on a QWERTY keyboard.
    static let selectAllKey: CGKeyCode = 0
    static let copyKey: CGKeyCode = 8
    /// Command-F, which opens FMRTE's search, by position, and Return, which opens the result that has the focus.
    static let findKey: CGKeyCode = 3
    static let returnKey: CGKeyCode = 36
    /// FMRTE's search: the field and the list of its overlay, a result's row by its title, the type a club's row
    /// carries as its last text, and the button that shows every result in a tab of this name (the spike of
    /// 1 January 2027, FMRTE 27.2.1-build21).
    static let searchField = "QuickSearchInput"
    static let searchList = "QuickSearchList"
    static let searchRowTitle = "Fmrte.Mvvm.ViewModels.Search.QuickSearchItemRow"
    static let clubResultType = "Club"
    static let searchSeeAllButton = "QuickSearchSeeAllButton"
    static let searchResultsTab = "Search Results"
    /// The longest waits for the search to open, for its results to follow the text, and for a tab to open or close.
    static let searchOpenLimit: Duration = .seconds(3)
    static let searchResultsLimit: Duration = .seconds(5)
    static let tabOpenLimit: Duration = .seconds(8)
    static let tabCloseLimit: Duration = .seconds(5)
    /// How many of the search's Club rows are tried for an id, in FMRTE's order, and how long the rows must stand still.
    static let clubRowsTried = 3
    static let resultsSettle: Duration = .milliseconds(300)
    /// No walk of the window reads more elements than this: the whole window was about 1,300 on 2 December 2026.
    static let walkLimit = 20_000

    /// What is put back on the clipboard: every item's every type, as FMRTE's run found them.
    private struct KeptItem: Sendable {
        var types: [(type: String, data: Data)]
    }

    private struct State: Sendable {
        var kept: [KeptItem] = []
        /// The clipboard's change count when it was kept; nil until it is.
        var keptCount: Int?
        /// The change count after the run's last own copy; nil while it has copied nothing.
        var lastOwnCount: Int?
    }

    private let state = Mutex(State())

    public init() {}

    // MARK: Readiness

    public func readiness(askingForPermission: Bool) -> FMRTEReadiness {
        guard let app = application() else { return .notRunning }
        // The literal is the value of `kAXTrustedCheckOptionPrompt`, a C global Swift 6 will not read off the main actor.
        let options = ["AXTrustedCheckOptionPrompt": askingForPermission] as CFDictionary
        guard AXIsProcessTrustedWithOptions(options) else { return .noPermission }
        guard Self.layoutTypesSelectAllAndCopy() else { return .keyboardLayoutUnsupported }
        // With the screen asleep, Accessibility shows FMRTE's menu bar and no window.
        guard !windows(of: app.element).isEmpty else { return .windowNotReadable }
        guard tabStrip() != nil, refreshButton() != nil else { return .controlsMissing }
        return tabRows().isEmpty ? .noTabs : .ready
    }

    // MARK: Tabs

    public func tabs() -> [String] {
        tabRows().map { row in
            first(below: row.element) { $0.value.map { !$0.isEmpty } ?? false }?.value ?? ""
        }
    }

    public func selectedTab() -> Int? {
        tabRows().firstIndex { isSelected($0.element) }
    }

    public func selectTab(at index: Int) -> Bool {
        let rows = tabRows()
        guard rows.indices.contains(index) else { return false }
        let row = rows[index].element
        if isSelected(row) {
            return wait(limit: Self.selectLimit) { contentHasGridOrRail() }
        }
        let before = contentSignature()
        // `AXPress` on a tab reports success and does nothing; setting `AXSelected` switches it.
        guard select(row) else { return false }
        let start = ContinuousClock.now
        return wait(limit: Self.selectLimit) {
            guard isSelected(row), contentHasGridOrRail() else { return false }
            return contentSignature() != before || ContinuousClock.now - start >= Self.tabChangeLimit
        }
    }

    // MARK: Sections

    public func sections() -> [String] {
        sectionButtons().compactMap(\.title)
    }

    public func selectedSection() -> String? {
        sectionButtons().first { holdsSelectedPipe($0.element) }?.title
    }

    public func selectSection(_ title: String) -> Bool {
        guard let button = sectionButtons().first(where: { $0.title == title }) else { return false }
        if holdsSelectedPipe(button.element) { return true }
        // As on the tabs, `AXPress` does nothing here.
        guard select(button.element) else { return false }
        return wait(limit: Self.selectLimit) {
            sectionButtons().first { $0.title == title }.map { holdsSelectedPipe($0.element) } ?? false
        }
    }

    // MARK: Squad rows

    public func squadRows() -> [String] {
        squadRowNodes().compactMap(\.title)
    }

    /// Waits for the row to show as selected and for the grid to show another squad than before. Every step is tried
    /// again until the limit: the window reads as empty while the owner is on Football Manager's full-screen desktop,
    /// and a short visit there should not fail the squad. A row selected here whose grid reads the same as before is taken as showing after
    /// `tabChangeLimit`, as a tab is: it was that squad's already.
    public func selectSquadRow(_ title: String) -> Bool {
        var before: [String]?
        var selectedAt: ContinuousClock.Instant?
        return wait(limit: Self.selectLimit) {
            guard let row = squadRowNodes().first(where: { $0.title == title })?.element else {
                return false
            }
            guard isSelected(row) else {
                if selectedAt == nil { before = gridSignature() }
                if select(row), selectedAt == nil { selectedAt = ContinuousClock.now }
                return false
            }
            guard let now = gridSignature() else {
                return false
            }
            guard let selectedAt else { return true }
            return now != before || ContinuousClock.now - selectedAt >= Self.tabChangeLimit
        }
    }

    public func playerCount() -> Int? {
        guard let content = contentRoot() else { return nil }
        // The count is below the grid, not in it.
        return FMRTEText.playerCount(in: all(in: content) { $0.role == kAXStaticTextRole }.compactMap(\.value))
    }

    // MARK: Refresh and copy

    public func pressRefresh() -> Bool {
        guard let button = refreshButton(),
              AXUIElementPerformAction(button, kAXPressAction as CFString) == .success else { return false }
        Thread.sleep(forTimeInterval: Self.seconds(Self.refreshSettle))
        return true
    }

    public func copyGrid() -> String? {
        guard let app = application(), let content = contentRoot(), let grid = gridNode(in: content)?.element,
              let cell = first(below: grid, where: { $0.role == kAXCellRole })?.element else { return nil }
        _ = AXUIElementSetAttributeValue(cell, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        // The keystrokes go only to a grid that has the focus.
        guard wait(limit: Self.focusLimit, until: { focusIsInside(grid, cell: cell, app: app.element) }) else { return nil }
        // Asked again before every copy, since the layout can be switched during a run; the fetcher then finds FMRTE not
        // ready and gives the keyboard's sentence.
        guard Self.layoutTypesSelectAllAndCopy() else { return nil }
        let source = CGEventSource(stateID: .hidSystemState)
        var events: [CGEvent] = []
        // Command-A, then Command-C, each down and up.
        for key in [Self.selectAllKey, Self.copyKey] {
            for down in [true, false] {
                guard let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down) else { return nil }
                event.flags = .maskCommand
                events.append(event)
            }
        }
        let board = NSPasteboard.general
        let before = board.changeCount
        for event in events { event.postToPid(app.pid) }
        guard wait(limit: Self.copyLimit, until: { board.changeCount != before }) else { return nil }
        let count = board.changeCount
        state.withLock { $0.lastOwnCount = count }
        // A copy with no text is the fetcher's to refuse as not the grid's rows.
        return board.string(forType: .string) ?? ""
    }

    // MARK: Opening and closing a club's tab

    /// Opens the club through FMRTE's search, all with FMRTE left where it is: Command-F to its process opens the
    /// search, whose field takes the id as its text through Accessibility; a result of type Club is selected and given
    /// focus, and Return opens it in a new tab at the end of the strip. Nothing else opens a result: a press on the row
    /// does nothing, and the toolbar's search box takes no text.
    ///
    /// A short id also finds other clubs (915 is FC Bayern's, and is in other clubs' numbers and names): FMRTE lists
    /// the club of that very id first (the owner's report of 1 January 2027, when the run still refused more than one
    /// Club row). So the Club rows are tried in FMRTE's order, `clubRowsTried` at most, and the tab each opens must show
    /// the id on its page; one that does not is closed again and the next is tried. Nil when no row's tab shows the
    /// id or a step fails, with the search closed again.
    public func openClub(id: Int) -> Int? {
        guard let app = application() else { return nil }
        let text = String(id)
        for attempt in 0..<Self.clubRowsTried {
            let namesBefore = tabs()
            let before = namesBefore.count
            guard before > 0 else { return nil }
            if searchInput() == nil {
                guard Self.layoutTypes([(Self.findKey, "f")]), post(Self.findKey, command: true, to: app.pid) else { return nil }
            }
            guard wait(limit: Self.searchOpenLimit, until: { searchInput() != nil }), let input = searchInput() else { return nil }
            // Emptied first, and waited for, so results left from an earlier search are never read as this one's: the
            // field keeps the last search's text and rows (the review's finding of 1 January 2027).
            guard AXUIElementSetAttributeValue(input, kAXValueAttribute as CFString, "" as CFString) == .success,
                  wait(limit: Self.searchResultsLimit, until: { (searchText() ?? "").isEmpty && searchResults().isEmpty }),
                  AXUIElementSetAttributeValue(input, kAXValueAttribute as CFString, text as CFString) == .success,
                  let rows = settledClubResults(for: text), rows.indices.contains(attempt) else {
                closeSearch(tabsBefore: before)
                return nil
            }
            let row = rows[attempt]
            guard AXUIElementSetAttributeValue(row, kAXSelectedAttribute as CFString, kCFBooleanTrue) == .success,
                  AXUIElementSetAttributeValue(row, kAXFocusedAttribute as CFString, kCFBooleanTrue) == .success,
                  post(Self.returnKey, command: false, to: app.pid),
                  wait(limit: Self.tabOpenLimit, until: { tabRows().count == before + 1 && searchInput() == nil }) else {
                closeSearch(tabsBefore: before)
                return nil
            }
            guard let opened = FMRTEText.openedTab(before: namesBefore, after: tabs(), showing: selectedTab()) else { return nil }
            // The tab must be the club asked for: a club's page opens on its Information, whose first field is its
            // unique id. Another club's is closed again, nothing is read from it, and the next row is tried.
            if selectTab(at: opened), wait(limit: Self.selectLimit, until: { shownClubID() == text }) { return opened }
            guard closeTab(at: opened) else { return nil }
        }
        return nil
    }

    /// The search's Club rows once they have stood still for `text`: the same number of them on two readings
    /// `resultsSettle` apart, and at least one. Nil when the search shows none in time.
    private func settledClubResults(for text: String) -> [AXUIElement]? {
        var last = -1
        var found: [AXUIElement] = []
        let settled = wait(limit: Self.searchResultsLimit) {
            guard searchText() == text else { last = -1; return false }
            found = clubResults()
            let same = !found.isEmpty && found.count == last
            last = found.count
            if !same { Thread.sleep(forTimeInterval: Self.seconds(Self.resultsSettle)) }
            return same
        }
        return settled ? found : nil
    }

    /// The unique id the tab showing gives: the value of the first text field of its page, on a club's Information.
    private func shownClubID() -> String? {
        guard let content = contentRoot() else { return nil }
        return first(below: content, where: { $0.role == kAXTextFieldRole })?.value
    }

    public func closeTab(at index: Int) -> Bool {
        let rows = tabRows()
        guard rows.indices.contains(index),
              let button = first(below: rows[index].element, where: { $0.role == kAXButtonRole })?.element,
              AXUIElementPerformAction(button, kAXPressAction as CFString) == .success else { return false }
        return wait(limit: Self.tabCloseLimit) { tabRows().count == rows.count - 1 }
    }

    private func searchInput() -> AXUIElement? { firstInWindows { $0.identifier == Self.searchField }?.element }

    /// The search field's text; nil when the search is closed, and also when the field is empty, which Accessibility
    /// gives no value for (found on the owner's FMRTE, 1 January 2027).
    private func searchText() -> String? { firstInWindows { $0.identifier == Self.searchField }?.value }

    /// The search's results of type Club: a row's texts are its name, then for a player his age, positions and club,
    /// and last its type.
    private func clubResults() -> [AXUIElement] {
        searchResults().filter { row in
            all(in: row) { $0.role == kAXStaticTextRole }.last?.value == Self.clubResultType
        }
    }

    /// Every result row the search shows.
    private func searchResults() -> [AXUIElement] {
        guard let list = firstInWindows(where: { $0.identifier == Self.searchList }) else { return [] }
        return all(in: list.element) { $0.role == kAXRowRole && $0.title == Self.searchRowTitle }.map(\.element)
    }

    /// Closes the search when no result was opened. Escape and a press outside do nothing from here: the button that
    /// shows every result opens them in a tab and closes the search, and that tab is then closed.
    private func closeSearch(tabsBefore: Int) {
        guard searchInput() != nil, let button = firstInWindows(where: { $0.identifier == Self.searchSeeAllButton })?.element,
              AXUIElementPerformAction(button, kAXPressAction as CFString) == .success,
              wait(limit: Self.tabOpenLimit, until: { searchInput() == nil && tabRows().count == tabsBefore + 1 }),
              tabs().last == Self.searchResultsTab else { return }
        _ = closeTab(at: tabsBefore)
    }

    /// One key, down and up, to FMRTE's process alone.
    private func post(_ key: CGKeyCode, command: Bool, to pid: pid_t) -> Bool {
        let source = CGEventSource(stateID: .hidSystemState)
        for down in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down) else { return false }
            event.flags = command ? .maskCommand : []
            event.postToPid(pid)
        }
        return true
    }

    // MARK: The keyboard layout

    /// True when the keyboard layout in use types "a" on `selectAllKey` and "c" on `copyKey`, with Command held and
    /// without. The input source functions are called on the main thread, as their header requires: the run waits off
    /// the main actor, so the main thread is free to answer.
    static func layoutTypesSelectAllAndCopy() -> Bool { layoutTypes([(selectAllKey, "a"), (copyKey, "c")]) }

    /// True when the layout in use types each letter on its key, with Command held and without.
    static func layoutTypes(_ keys: [(CGKeyCode, String)]) -> Bool {
        if Thread.isMainThread { return layoutTypesHere(keys) }
        return DispatchQueue.main.sync { layoutTypesHere(keys) }
    }

    private static func layoutTypesHere(_ keys: [(CGKeyCode, String)]) -> Bool {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return false }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(data) else { return false }
        let keyboardType = UInt32(LMGetKbdType())
        return bytes.withMemoryRebound(to: UCKeyboardLayout.self, capacity: 1) { layout in
            keys.allSatisfy { key, letter in
                [false, true].allSatisfy { command in
                    typed(key, command: command, layout: layout, keyboardType: keyboardType)?.lowercased() == letter
                }
            }
        }
    }

    /// What the key types on the layout, with Command held or not; nil when the layout cannot say.
    private static func typed(_ key: CGKeyCode, command: Bool, layout: UnsafePointer<UCKeyboardLayout>,
                              keyboardType: UInt32) -> String? {
        var deadKeys: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let modifiers = command ? UInt32((cmdKey >> 8) & 0xFF) : 0
        let status = UCKeyTranslate(layout, key, UInt16(kUCKeyActionDown), modifiers, keyboardType,
                                    OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, characters.count, &length,
                                    &characters)
        guard status == noErr else { return nil }
        return String(utf16CodeUnits: characters, count: length)
    }

    // MARK: The clipboard

    public func keepClipboard() {
        let board = NSPasteboard.general
        let items = (board.pasteboardItems ?? []).map { item in
            KeptItem(types: item.types.compactMap { type in item.data(forType: type).map { (type.rawValue, $0) } })
        }
        let count = board.changeCount
        state.withLock { $0 = State(kept: items, keptCount: count, lastOwnCount: nil) }
    }

    public func restoreClipboard() -> Bool {
        let board = NSPasteboard.general
        let (kept, keptCount, ownCount) = state.withLock { ($0.kept, $0.keptCount, $0.lastOwnCount) }
        // Nothing kept: nothing to put back.
        guard let keptCount else { return true }
        guard board.changeCount == (ownCount ?? keptCount) else { return false }
        // The run copied nothing and nobody else wrote: the clipboard is as it was, and writing it again would only move
        // its change count.
        guard ownCount != nil else { return true }
        board.clearContents()
        let items = kept.map { kept in
            let item = NSPasteboardItem()
            for entry in kept.types { item.setData(entry.data, forType: NSPasteboard.PasteboardType(entry.type)) }
            return item
        }
        if !items.isEmpty { board.writeObjects(items) }
        let count = board.changeCount
        state.withLock { $0 = State(kept: kept, keptCount: count, lastOwnCount: nil) }
        return true
    }

    // MARK: Elements

    /// One element with the attributes the walks read, fetched in one call.
    private struct Node {
        let element: AXUIElement
        let role: String?
        let title: String?
        let identifier: String?
        let value: String?
        let children: [AXUIElement]
    }

    private static let walkedAttributes = [kAXRoleAttribute, kAXTitleAttribute, kAXIdentifierAttribute, kAXValueAttribute,
                                           kAXChildrenAttribute]

    private func node(_ element: AXUIElement) -> Node {
        var values: CFArray?
        let error = AXUIElementCopyMultipleAttributeValues(element, Self.walkedAttributes as CFArray,
                                                           AXCopyMultipleAttributeOptions(),
                                                           &values)
        // A missing attribute comes back as an error value, which reads as nil below.
        let read = error == .success ? (values as? [AnyObject]) ?? [] : []
        func string(_ index: Int) -> String? { read.indices.contains(index) ? read[index] as? String : nil }
        return Node(element: element, role: string(0), title: string(1), identifier: string(2), value: string(3),
                    children: read.indices.contains(4) ? Self.elements(read[4]) : [])
    }

    private static func elements(_ value: AnyObject) -> [AXUIElement] {
        guard let array = value as? [AnyObject] else { return [] }
        return array.compactMap { item in
            CFGetTypeID(item) == AXUIElementGetTypeID() ? unsafeDowncast(item, to: AXUIElement.self) : nil
        }
    }

    /// What a walk does at a node: keep looking below it, pass over what is below it, or stop.
    private enum Step { case descend, skipBelow, stop }

    /// Visits `root` and what is below it in the order shown, never below FMRTE's menu bar.
    private func walk(_ root: AXUIElement, _ visit: (Node) -> Step) {
        var stack = [root]
        var seen = 0
        while let element = stack.popLast(), seen < Self.walkLimit {
            seen += 1
            let node = node(element)
            if node.role == kAXMenuBarRole { continue }
            switch visit(node) {
            case .stop: return
            case .skipBelow: continue
            case .descend: stack.append(contentsOf: node.children.reversed())
            }
        }
    }

    /// The first element below `root`, not `root` itself, that matches.
    private func first(below root: AXUIElement, where matches: (Node) -> Bool) -> Node? {
        var found: Node?
        walk(root) { node in
            if !CFEqual(node.element, root), matches(node) { found = node; return .stop }
            return .descend
        }
        return found
    }

    /// Every element in `root`'s tree that matches, not looking inside a grid unless `intoGrids`.
    private func all(in root: AXUIElement, intoGrids: Bool = false, where matches: (Node) -> Bool) -> [Node] {
        var found: [Node] = []
        walk(root) { node in
            if matches(node) { found.append(node) }
            return !intoGrids && node.role == "AXGrid" ? .skipBelow : .descend
        }
        return found
    }

    private func application() -> (element: AXUIElement, pid: pid_t)? {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: Self.bundleIdentifier)
            .first(where: { !$0.isTerminated }) else { return nil }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        _ = AXUIElementSetMessagingTimeout(element, Self.messagingTimeout)
        return (element, app.processIdentifier)
    }

    private func windows(of app: AXUIElement) -> [AXUIElement] {
        node(app).children.filter { node($0).role == kAXWindowRole }
    }

    /// The first element of FMRTE's windows that matches.
    private func firstInWindows(where matches: (Node) -> Bool) -> Node? {
        guard let app = application() else { return nil }
        for window in windows(of: app.element) {
            var found: Node?
            walk(window) { node in
                if matches(node) { found = node; return .stop }
                return node.role == "AXGrid" ? .skipBelow : .descend
            }
            if let found { return found }
        }
        return nil
    }

    private func tabStrip() -> Node? { firstInWindows { $0.identifier == "MainTabStrip" } }

    private func refreshButton() -> AXUIElement? { firstInWindows { $0.identifier == "btnRefresh" }?.element }

    private func tabRows() -> [Node] {
        guard let strip = tabStrip() else { return [] }
        return all(in: strip.element) { $0.role == kAXRowRole && $0.title == Self.tabRowTitle }
    }

    /// The tab showing's content: `pageHost`, which holds only that tab's page.
    private func contentRoot() -> AXUIElement? { firstInWindows { $0.identifier == "pageHost" }?.element }

    private func sectionButtons() -> [Node] {
        guard let content = contentRoot() else { return [] }
        return all(in: content) { $0.role == kAXRadioButtonRole && $0.title != nil }
    }

    private func squadRowNodes() -> [Node] {
        guard let content = contentRoot() else { return [] }
        return all(in: content) { $0.role == kAXRowRole && $0.title.map { !$0.isEmpty && $0 != Self.tabRowTitle } ?? false }
    }

    /// The club's player grid when there is one, else the first grid.
    private func gridNode(in content: AXUIElement) -> Node? {
        let grids = all(in: content) { $0.role == "AXGrid" }
        return grids.first { $0.identifier == "dataGrid" } ?? grids.first
    }

    private func contentHasGridOrRail() -> Bool {
        guard let content = contentRoot() else { return false }
        return first(below: content) { $0.role == "AXGrid" || $0.role == kAXRadioButtonRole } != nil
    }

    /// The first texts of the tab showing's content, enough to tell one tab's page from another's.
    private func contentSignature() -> [String]? {
        contentRoot().map { signature(of: $0) }
    }

    /// The first texts of the grid, enough to tell one squad's rows from another's; nil when there is no grid.
    private func gridSignature() -> [String]? {
        guard let content = contentRoot(), let grid = gridNode(in: content) else { return nil }
        return signature(of: grid.element)
    }

    private func signature(of root: AXUIElement, limit: Int = 400) -> [String] {
        var texts: [String] = []
        walk(root) { node in
            for text in [node.title, node.value] {
                if let text, !text.isEmpty { texts.append(text) }
            }
            return texts.count >= limit ? .stop : .descend
        }
        return texts
    }

    private func holdsSelectedPipe(_ element: AXUIElement) -> Bool {
        first(below: element) { $0.identifier == "PART_SelectedPipe" } != nil
    }

    private func isSelected(_ element: AXUIElement) -> Bool {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element, kAXSelectedAttribute as CFString, &value) == .success else { return false }
        return (value as? Bool) ?? false
    }

    private func select(_ element: AXUIElement) -> Bool {
        AXUIElementSetAttributeValue(element, kAXSelectedAttribute as CFString, kCFBooleanTrue) == .success
    }

    /// True when the cell reports focus, or FMRTE's focused element is the grid or inside it.
    private func focusIsInside(_ grid: AXUIElement, cell: AXUIElement, app: AXUIElement) -> Bool {
        var value: AnyObject?
        if AXUIElementCopyAttributeValue(cell, kAXFocusedAttribute as CFString, &value) == .success,
           (value as? Bool) == true {
            return true
        }
        guard AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &value) == .success,
              let focused = value, CFGetTypeID(focused) == AXUIElementGetTypeID() else { return false }
        var element: AXUIElement? = unsafeDowncast(focused, to: AXUIElement.self)
        var steps = 0
        while let current = element, steps < 200 {
            if CFEqual(current, grid) { return true }
            var parent: AnyObject?
            guard AXUIElementCopyAttributeValue(current, kAXParentAttribute as CFString, &parent) == .success,
                  let parent, CFGetTypeID(parent) == AXUIElementGetTypeID() else { return false }
            element = unsafeDowncast(parent, to: AXUIElement.self)
            steps += 1
        }
        return false
    }

    // MARK: Waiting

    /// Reads the condition every `poll` until it holds or the limit passes.
    private func wait(limit: Duration, until condition: () -> Bool) -> Bool {
        let deadline = ContinuousClock.now + limit
        while true {
            if condition() { return true }
            if ContinuousClock.now >= deadline { return false }
            Thread.sleep(forTimeInterval: Self.seconds(Self.poll))
        }
    }

    private static func seconds(_ duration: Duration) -> TimeInterval {
        let parts = duration.components
        return TimeInterval(parts.seconds) + TimeInterval(parts.attoseconds) / 1e18
    }
}
