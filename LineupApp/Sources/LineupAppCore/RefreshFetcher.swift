import Foundation
import LineupEngine

/// What one Refresh from FMRTE is to fetch.
public struct RefreshRequest: Sendable {
    /// The owner's club, as the app knows it; FMRTE's tab and squad rows are matched to it after `PlayerID.normalise`.
    public let club: String
    /// The setting "League's tab in FMRTE"; nil, or a tab that is not open, makes the run search for the league.
    public let leagueTab: String?
    public let opponent: OpponentTarget
    /// The club's own unique number in the game, and the opponent's: with one, a club that has no tab open in FMRTE is
    /// opened there by it, read and its tab closed again (the owner's request of 1 January 2027). Nil opens nothing.
    public var clubID: Int? = nil
    public var opponentID: Int? = nil
    /// The number of teams when a copy reads as a league table with the club in it, nil when it does not. The league
    /// search keeps the competition whose table has the most teams, so a cup's group with the club in it is passed over.
    public let leagueTeams: @Sendable (String) -> Int?

    public init(club: String, leagueTab: String?, opponent: OpponentTarget,
                leagueTeams: @escaping @Sendable (String) -> Int?) {
        self.club = club
        self.leagueTab = leagueTab
        self.opponent = opponent
        self.leagueTeams = leagueTeams
    }

    /// The check the app makes: the league table's own importer, with FMRTE's settings file, the club and the parameters
    /// a paste of the table is read with.
    public static func leagueTeams(config: Data, club: String,
                                   parameters: EngineParameters) -> @Sendable (String) -> Int? {
        { text in
            (try? LeagueTableImporter.read(clipboard: text, fmrteConfig: config, ownClub: club, parameters: parameters))?
                .teams.count
        }
    }
}

/// Whose squad the opponent part fetches, or why it fetches none.
public enum OpponentTarget: Sendable, Equatable {
    case fetch(fixture: FixtureID, club: String, date: Day)
    /// No fixture to come, or the fixture is open for editing: the reason is the part's sentence.
    case skip(reason: String)
}

/// How a run ended: stopped before anything was touched, or with a copy or a sentence for each part.
public enum RefreshFetch: Sendable, Equatable {
    case stopped(FMRTEReadiness)
    case fetched(RefreshCopies)
}

/// What a run copied. A part has a text or a failure, except the U21s and U18s when the club's tab is missing or shows
/// no Squads section: the first team's one sentence says none of the three squads was fetched.
public struct RefreshCopies: Sendable, Equatable {
    public var texts: [RefreshPart: String]
    /// The sentence for each part not copied.
    public var failures: [RefreshPart: String]
    /// The sentence for each squad copied whose rows differ in number from the player count FMRTE shows.
    public var warnings: [RefreshPart: String] = [:]
    /// The league's tab, set when the league was found by searching: the competition whose table has the most teams.
    public var foundLeagueTab: String?
    /// True when the owner copied something during the run, so the clipboard was left with their copy.
    public var clipboardLeftAlone: Bool

    public init(texts: [RefreshPart: String] = [:], failures: [RefreshPart: String] = [:], foundLeagueTab: String? = nil,
                clipboardLeftAlone: Bool = false) {
        self.texts = texts
        self.failures = failures
        self.foundLeagueTab = foundLeagueTab
        self.clipboardLeftAlone = clipboardLeftAlone
    }
}

/// One club whose squad "Fetch next opponents" copies, with the date of its earliest fixture among those fetched, which
/// the sentence for a missing tab names; nil for a club bidding to loan a player, which has no fixture.
public struct OpponentToFetch: Sendable, Equatable {
    public let club: String
    public let date: Day?
    /// The club's unique id in the game: with it, a club that has no tab open in FMRTE is opened there, read, and its
    /// tab closed again (docs/superpowers/specs/2027-01-01-fm27-open-clubs-in-fmrte-design.md). Nil opens nothing.
    public let clubID: Int?

    public init(club: String, date: Day?, clubID: Int? = nil) {
        self.club = club; self.date = date; self.clubID = clubID
    }
}

/// How a fetch of opponents ended: stopped before anything was touched, or with a copy or a sentence for each club.
public enum OpponentsFetch: Sendable, Equatable {
    case stopped(FMRTEReadiness)
    case fetched(OpponentCopies)
}

/// What a fetch of opponents copied, keyed by each club as `OpponentToFetch.club` gives it: a text or a sentence each.
public struct OpponentCopies: Sendable, Equatable {
    public var texts: [String: String]
    public var failures: [String: String]
    /// The sentence for each club whose rows differ in number from the player count FMRTE shows.
    public var warnings: [String: String] = [:]
    /// True when the owner copied something during the run, so the clipboard was left with their copy.
    public var clipboardLeftAlone: Bool

    public init(texts: [String: String] = [:], failures: [String: String] = [:], clipboardLeftAlone: Bool = false) {
        self.texts = texts; self.failures = failures; self.clipboardLeftAlone = clipboardLeftAlone
    }
}

/// Copies the three squads, the league table and the opponent's squad from FMRTE's window, each part failing on its
/// own, and puts FMRTE's tab and sections and the clipboard back. Synchronous and blocking: never call it on the main
/// actor. It imports nothing; the copies are applied after it (design, sections 6.1 to 6.5).
public enum RefreshFetcher {
    /// The section a club's squads are on, and the one a competition's standings are on.
    static let squadsSection = "Squads"
    static let informationSection = "Information"
    /// The section only a competition's tab has.
    static let competitionSection = "Stages / Fixtures"
    /// How many times a squad is refreshed and copied while the copy's rows differ in number from FMRTE's player count.
    static let squadCopyAttempts = 2

    public static func fetch(_ request: RefreshRequest, from window: any FMRTEWindow,
                             progress: @Sendable (RefreshPart) -> Void) -> RefreshFetch {
        let readiness = window.readiness(askingForPermission: true)
        guard readiness == .ready else { return .stopped(readiness) }
        var run = Run(window: window)
        if case .fetch(_, let club, _) = request.opponent { run.currentOpponent = club }
        window.keepClipboard()
        run.startTab = window.selectedTab().flatMap { run.identity(ofTabAt: $0) }
        do {
            // Every way out of the parts puts FMRTE and the clipboard back.
            defer { run.copies.clipboardLeftAlone = run.putBack() }
            run.fetchParts(request, progress: progress)
        }
        return .fetched(run.copies)
    }

    /// Copies each club's squad from its tab open in FMRTE, in order, with the steps of the refresh's opponent part, each
    /// club failing on its own, and puts FMRTE's tab and sections and the clipboard back. `progress` is told each club's
    /// place from 1 before it is fetched. Synchronous and blocking: never call it on the main actor. An empty list
    /// touches nothing.
    /// A fetch of clubs opens no more of them once this many in a row would not open (FMRTE's search has most likely
    /// changed, and each would wait up to 18 seconds for nothing), or once this many opened tabs would not close (each
    /// more would leave another tab in FMRTE's memory, which closing them is for). This tool's choice of 1 January 2027.
    static let clubsNotOpenedBeforeStopping = 3
    static let tabsNotClosedBeforeStopping = 2

    public static func fetchOpponents(_ clubs: [OpponentToFetch], from window: any FMRTEWindow,
                                      progress: @Sendable (_ index: Int, _ club: String) -> Void) -> OpponentsFetch {
        guard !clubs.isEmpty else { return .fetched(OpponentCopies()) }
        let readiness = window.readiness(askingForPermission: true)
        guard readiness == .ready else { return .stopped(readiness) }
        var run = Run(window: window)
        var copies = OpponentCopies()
        window.keepClipboard()
        run.startTab = window.selectedTab().flatMap { run.identity(ofTabAt: $0) }
        do {
            defer { copies.clipboardLeftAlone = run.putBack() }
            for (offset, opponent) in clubs.enumerated() {
                if let stop = run.stopSentence {
                    copies.failures[opponent.club] = stop
                    continue
                }
                progress(offset + 1, opponent.club)
                run.currentOpponent = opponent.club
                do {
                    let (text, warning) = try run.copyOpponent(opponent.club, date: opponent.date, clubID: opponent.clubID)
                    copies.texts[opponent.club] = text
                    if let warning { copies.warnings[opponent.club] = warning }
                    run.opponentCopies.append((opponent.club, text))
                } catch {
                    copies.failures[opponent.club] = run.failureSentence(error.sentence)
                }
            }
        }
        return .fetched(copies)
    }
}

/// A part that could not be copied, with its sentence.
private struct PartFailed: Error {
    let sentence: String
}

/// One run's state: what was copied, and what to put back.
private struct Run {
    /// A tab by its normalised name and which of the tabs of that name it is, so it is found again after another tab
    /// closes and the indices move.
    struct TabIdentity: Equatable {
        let name: String
        let ordinal: Int
    }

    let window: any FMRTEWindow
    var copies = RefreshCopies()
    /// The opponent whose squad is being fetched, named in the part's sentences: the refresh's one opponent, or the
    /// club a fetch of opponents has reached.
    var currentOpponent: String?
    /// Each opponent copied so far by a fetch of opponents, in order: a later club's copy equal to one is refused.
    var opponentCopies: [(club: String, text: String)] = []
    var startTab: TabIdentity?
    /// Each tab whose section the run changed, with the section it showed before, in the order changed.
    var changedSections: [(tab: TabIdentity, section: String)] = []
    /// Set when the first team found no club tab, or no Squads section on it: the U21s and U18s are then not tried.
    var otherSquadsSkipped = false
    /// Set once a failed step found FMRTE no longer ready, its window gone most often: every part left fails with the
    /// sentence that would have stopped the run.
    var stopSentence: String?
    /// The owner's club's tab, when the refresh opened it by the club's number, until its squads are read; and whether
    /// it had no tab and could not be opened, which the first team's sentence then says.
    var ownClubOpened: TabIdentity?
    var ownClubNotOpened = false
    /// The clubs in a row that FMRTE would not open, and the opened tabs that would not close, in a fetch of clubs.
    var notOpenedInARow = 0
    var tabsNotClosed = 0
    /// Set once either passed its limit: the sentence each club left with no tab open then fails with.
    var openingStopped: String?

    // MARK: The parts

    mutating func fetchParts(_ request: RefreshRequest, progress: @Sendable (RefreshPart) -> Void) {
        openOwnClub(request)
        for part in RefreshPart.allCases {
            if part == .leagueTable { closeOwnClub(request.club) }
            if let stopSentence {
                copies.failures[part] = stopSentence
                continue
            }
            switch part {
            case .firstTeam, .u21, .u18:
                if otherSquadsSkipped { continue }
                progress(part)
                do { copies.texts[part] = try copySquad(part, club: request.club) } catch { fail(part, error.sentence) }
            case .leagueTable:
                progress(part)
                do { copies.texts[part] = try copyLeague(request) } catch { fail(part, error.sentence) }
            case .opponent:
                switch request.opponent {
                case .skip(let reason):
                    copies.failures[part] = reason
                case .fetch(_, let club, let date):
                    progress(part)
                    do {
                        let (text, warning) = try copyOpponent(club, date: date, clubID: request.opponentID)
                        copies.texts[part] = text
                        if let warning { copies.warnings[part] = warning }
                    } catch { fail(part, error.sentence) }
                }
            }
        }
    }

    /// The owner's club has no tab open and its number is known: it is opened by the number, for the three squads. The
    /// tab opened must carry the club's name, by which its squads are found; another club's (a number gone stale) is
    /// closed again and nothing is read from it.
    private mutating func openOwnClub(_ request: RefreshRequest) {
        guard firstTab(named: request.club) == nil, let id = request.clubID else { return }
        ownClubNotOpened = true
        guard let opened = window.openClub(id: id), let identity = identity(ofTabAt: opened) else { return }
        guard identity.name == PlayerID.normalise(request.club) else {
            _ = window.closeTab(at: opened)
            return
        }
        ownClubNotOpened = false
        ownClubOpened = identity
    }

    /// Closes the club's own tab once its squads are read, when the run opened it: one that was open is left open.
    private mutating func closeOwnClub(_ club: String) {
        guard let identity = ownClubOpened else { return }
        ownClubOpened = nil
        changedSections.removeAll { $0.tab == identity }
        guard let index = index(of: identity), !window.closeTab(at: index) else { return }
        let notClosed = RefreshText.tabNotClosed(club)
        // Said with the first team's failure when it was not read, since its warning is shown only when it was.
        if let failure = copies.failures[.firstTeam] {
            copies.failures[.firstTeam] = failure + " " + notClosed
        } else {
            copies.warnings[.firstTeam] = [copies.warnings[.firstTeam], notClosed].compactMap { $0 }.joined(separator: " ")
        }
    }

    /// The part's sentence, or the stop's when the failure was FMRTE no longer being ready (the window going).
    private mutating func fail(_ part: RefreshPart, _ sentence: String) {
        copies.failures[part] = failureSentence(sentence)
    }

    /// The sentence for a failed part or club: its own, or the stop's when FMRTE is no longer ready, which then fails
    /// every part or club left.
    mutating func failureSentence(_ sentence: String) -> String {
        guard let stop = RefreshText.stop(for: window.readiness(askingForPermission: false)) else { return sentence }
        stopSentence = stop
        return stop
    }

    private mutating func copySquad(_ part: RefreshPart, club: String) throws(PartFailed) -> String {
        // Only the first team says none of the three was fetched; a later squad whose tab has gone since says so of
        // itself.
        let noTab = part == .firstTeam ? (ownClubNotOpened ? RefreshText.ownClubNotOpened(club) : RefreshText.noClubTab(club))
            : RefreshText.clubTabClosed(part, club: club)
        guard let (index, tabName) = firstTab(named: club) else {
            if part == .firstTeam { otherSquadsSkipped = true }
            throw PartFailed(sentence: noTab)
        }
        // As for a missing tab, the first team's one line covers the three when the tab shows no Squads section.
        let noSection = part == .firstTeam ? RefreshText.noSquadsSection(tab: tabName)
            : RefreshText.noSection(RefreshFetcher.squadsSection, tab: tabName, part: part, opponent: nil)
        do throws(PartFailed) {
            try show(tabAt: index, section: RefreshFetcher.squadsSection, noTab: noTab, noSection: noSection)
        } catch {
            if part == .firstTeam, error.sentence == noSection { otherSquadsSkipped = true }
            throw error
        }
        let rowName: String
        switch part {
        case .u21: rowName = "\(club) U21"
        case .u18: rowName = "\(club) U18"
        case .firstTeam, .leagueTable, .opponent: rowName = club
        }
        let key = PlayerID.normalise(rowName)
        let noRow = RefreshText.noSquadRow(part, club: club)
        guard let row = window.squadRows().first(where: { PlayerID.normalise($0) == key }) else {
            throw PartFailed(sentence: noRow)
        }
        let (text, warning) = try copySquad(row: row, part: part, noRow: noRow)
        if let warning { copies.warnings[part] = warning }
        return text
    }

    /// The club's copy, with the sentence for a player count that differs from its rows: from its tab open in FMRTE.
    /// With no tab of its name open and an id given, the club is opened there by the id, read from the tab opened (the
    /// id decides, whatever the tab is called), and that tab is closed again whatever the read did: a tab that was open
    /// before is left open. The tab is found again by its name and which of that name it is, so a tab of the owner's is
    /// never closed for it; one he closed himself meanwhile is gone, as wanted. A tab that will not close is said, on
    /// the copy's warning or on the failure's sentence. Once `clubsNotOpenedBeforeStopping` clubs in a row would not
    /// open, or `tabsNotClosedBeforeStopping` tabs would not close, no more clubs are opened in the run: those left with
    /// no tab fail at once with the sentence, and those with a tab open are still read.
    mutating func copyOpponent(_ club: String, date: Day?, clubID: Int? = nil) throws(PartFailed) -> (text: String, warning: String?) {
        let noTab = date.map { RefreshText.noOpponentTab(club, on: $0) } ?? RefreshText.noLoanClubTab(club)
        if let (index, _) = firstTab(named: club) { return try copySquad(ofTabAt: index, club: club, noTab: noTab) }
        guard let clubID else { throw PartFailed(sentence: noTab) }
        if let openingStopped { throw PartFailed(sentence: openingStopped) }
        guard let opened = window.openClub(id: clubID), let identity = identity(ofTabAt: opened) else {
            notOpenedInARow += 1
            if notOpenedInARow >= RefreshFetcher.clubsNotOpenedBeforeStopping {
                openingStopped = RefreshText.openingStopped(after: notOpenedInARow)
            }
            throw PartFailed(sentence: RefreshText.clubNotOpened(club))
        }
        notOpenedInARow = 0
        var read: (text: String, warning: String?)?
        var failure: PartFailed?
        do { read = try copySquad(ofTabAt: opened, club: club, noTab: noTab) } catch { failure = error }
        // The tab is closed: there is no section of it to put back.
        changedSections.removeAll { $0.tab == identity }
        var notClosed: String?
        if let index = index(of: identity), !window.closeTab(at: index) {
            notClosed = RefreshText.tabNotClosed(club)
            tabsNotClosed += 1
            if tabsNotClosed >= RefreshFetcher.tabsNotClosedBeforeStopping {
                openingStopped = RefreshText.closingStopped(after: tabsNotClosed)
            }
        }
        if let failure { throw PartFailed(sentence: [failure.sentence, notClosed].compactMap { $0 }.joined(separator: " ")) }
        let warnings = [read!.warning, notClosed].compactMap { $0 }
        return (read!.text, warnings.isEmpty ? nil : warnings.joined(separator: " "))
    }

    private mutating func copySquad(ofTabAt index: Int, club: String, noTab: String) throws(PartFailed)
        -> (text: String, warning: String?) {
        let names = window.tabs()
        guard names.indices.contains(index) else { throw PartFailed(sentence: noTab) }
        try show(tabAt: index, section: RefreshFetcher.squadsSection, noTab: noTab,
                 noSection: RefreshText.noSection(RefreshFetcher.squadsSection, tab: names[index], part: .opponent, opponent: club))
        // The first row is the club's main squad.
        let noRow = RefreshText.noOpponentSquad(club)
        guard let row = window.squadRows().first else { throw PartFailed(sentence: noRow) }
        return try copySquad(row: row, part: .opponent, noRow: noRow)
    }

    private mutating func copyLeague(_ request: RefreshRequest) throws(PartFailed) -> String {
        let club = request.club
        if let name = request.leagueTab, let (index, tabName) = firstTab(named: name) {
            try show(tabAt: index, section: RefreshFetcher.informationSection, noTab: RefreshText.noLeagueTab(club: club),
                     noSection: RefreshText.noSection(RefreshFetcher.informationSection, tab: tabName, part: .leagueTable,
                                                      opponent: nil))
            try refresh(.leagueTable)
            return try copy(.leagueTable)
        }
        return try searchLeague(request)
    }

    /// Reads every competition's tab in the strip's order and keeps the one whose copy reads as a league table with the
    /// club in it and has the most teams, the first of them on a tie: a cup's group holds the club too, with fewer.
    private mutating func searchLeague(_ request: RefreshRequest) throws(PartFailed) -> String {
        var best: (tab: String, text: String, teams: Int)?
        var index = 0
        while index < window.tabs().count {
            defer { index += 1 }
            let names = window.tabs()
            guard names.indices.contains(index) else { break }
            guard let identity = identity(ofTabAt: index), window.selectTab(at: index) else {
                if notReady { break }
                continue
            }
            guard window.sections().contains(RefreshFetcher.competitionSection) else { continue }
            guard switchSection(of: identity, to: RefreshFetcher.informationSection), window.pressRefresh(),
                  let text = window.copyGrid() else {
                if notReady { break }
                continue
            }
            if let teams = request.leagueTeams(text), teams > best?.teams ?? 0 {
                best = (names[index], text, teams)
            }
        }
        // A league read before the window went is kept; the next part finds the window gone for itself.
        if let best {
            copies.foundLeagueTab = best.tab
            return best.text
        }
        try stopIfNotReady()
        throw PartFailed(sentence: RefreshText.noLeagueTab(club: request.club))
    }

    // MARK: Steps

    /// True when FMRTE is no longer ready: its window gone, most often.
    private var notReady: Bool {
        window.readiness(askingForPermission: false) != .ready
    }

    /// During the league search a failed step moves on to the next tab, unless FMRTE is no longer ready.
    private func stopIfNotReady() throws(PartFailed) {
        if let stop = RefreshText.stop(for: window.readiness(askingForPermission: false)) {
            throw PartFailed(sentence: stop)
        }
    }

    /// Selects the tab, then the section if another is showing, noting the section it showed to put back.
    private mutating func show(tabAt index: Int, section: String, noTab: String, noSection: String) throws(PartFailed) {
        guard let identity = identity(ofTabAt: index), window.selectTab(at: index) else {
            throw PartFailed(sentence: noTab)
        }
        guard window.sections().contains(section), switchSection(of: identity, to: section) else {
            throw PartFailed(sentence: noSection)
        }
    }

    /// On the tab showing, selects the section if another is showing, noting the first section seen on that tab.
    private mutating func switchSection(of tab: TabIdentity, to section: String) -> Bool {
        let showing = window.selectedSection()
        if showing == section { return true }
        if let showing, !changedSections.contains(where: { $0.tab == tab }) {
            changedSections.append((tab, showing))
        }
        return window.selectSection(section)
    }

    private func refresh(_ part: RefreshPart) throws(PartFailed) {
        guard window.pressRefresh() else {
            throw PartFailed(sentence: RefreshText.refreshNotPressed(part, opponent: currentOpponent))
        }
    }

    /// The grid's copy, unless it is the same text as an earlier part's: FMRTE's grid may still show the rows before
    /// (the live window waits only for its first texts to change), and every squad copies to one shape, so the importer
    /// would take the first team's rows for the U21s.
    private func copy(_ part: RefreshPart) throws(PartFailed) -> String {
        guard let text = window.copyGrid() else {
            throw PartFailed(sentence: RefreshText.copyNeverArrived(part, opponent: currentOpponent))
        }
        if let earlier = RefreshPart.allCases.first(where: { copies.texts[$0] == text }) {
            throw PartFailed(sentence: RefreshText.notTheGrid(part, sameAs: earlier, opponent: currentOpponent))
        }
        if let earlier = opponentCopies.first(where: { $0.text == text }), let club = currentOpponent {
            throw PartFailed(sentence: RefreshText.sameRowsAsOpponent(club, sameAs: earlier.club))
        }
        return text
    }

    /// Shows the squad, has FMRTE refresh it, then copies it. The squad must be showing when refresh is pressed: FMRTE
    /// reads again only the squad showing, and a squad switched to afterwards shows the older list it holds, without a
    /// player signed or moved since (19 December 2026). The row is selected again in case the refresh moved off it.
    ///
    /// A copy with another number of rows than FMRTE's player count is refreshed and made again; if they still differ
    /// the rows are used, with the sentence that says so, since the count can be the one out of date. With no count
    /// shown, or a copy that is no grid (the importer's to refuse), there is nothing to compare.
    private func copySquad(row: String, part: RefreshPart,
                           noRow: String) throws(PartFailed) -> (text: String, warning: String?) {
        var attempt = 1
        while true {
            guard window.selectSquadRow(row) else { throw PartFailed(sentence: noRow) }
            try refresh(part)
            guard window.selectSquadRow(row) else { throw PartFailed(sentence: noRow) }
            let text = try copy(part)
            guard let shown = window.playerCount(), let copied = (try? ClipboardText.rows(text))?.count,
                  copied != shown else { return (text, nil) }
            if attempt == RefreshFetcher.squadCopyAttempts {
                return (text, RefreshText.playerCountDiffers(part, shown: shown, copied: copied, opponent: currentOpponent))
            }
            attempt += 1
        }
    }

    // MARK: Tabs

    /// The first open tab of that name, compared after `PlayerID.normalise`, with its name as FMRTE shows it.
    private func firstTab(named name: String) -> (index: Int, name: String)? {
        let key = PlayerID.normalise(name)
        let names = window.tabs()
        guard let index = names.firstIndex(where: { PlayerID.normalise($0) == key }) else { return nil }
        return (index, names[index])
    }

    func identity(ofTabAt index: Int) -> TabIdentity? {
        let names = window.tabs()
        guard names.indices.contains(index) else { return nil }
        let key = PlayerID.normalise(names[index])
        let ordinal = names[..<index].filter { PlayerID.normalise($0) == key }.count
        return TabIdentity(name: key, ordinal: ordinal)
    }

    private func index(of identity: TabIdentity) -> Int? {
        var seen = 0
        for (index, name) in window.tabs().enumerated() where PlayerID.normalise(name) == identity.name {
            if seen == identity.ordinal { return index }
            seen += 1
        }
        return nil
    }

    // MARK: Putting back

    /// Each changed tab to the section it showed, then the tab showing at the start, then the clipboard. Returns true
    /// when the clipboard was left alone because the owner copied something during the run. Every step is tried, even
    /// with the window gone.
    func putBack() -> Bool {
        for change in changedSections {
            if let index = index(of: change.tab), window.selectTab(at: index) {
                _ = window.selectSection(change.section)
            }
        }
        if let start = startTab, let index = index(of: start) {
            _ = window.selectTab(at: index)
        }
        return !window.restoreClipboard()
    }
}
