import Foundation
import LineupEngine

/// The owner's loan entries (`loans`), and what the Loans advice is handed.
extension AppModel {
    /// What the Loans advice reads beyond the squads: the entries, the table of leagues and the days each player was
    /// seen at each age. Each running loan's league is its club's for the current season (`loanEntries`). Player
    /// Removal adds the confirmed lineups, the friendlies, the readings and the club it is handed itself.
    var loanInputs: LoanOutInputs {
        LoanOutInputs(entries: loanEntries, leagues: loanLeagues, ages: loans.ages)
    }

    /// The season of the game's current day.
    var currentSeason: Season { Season(containing: settings.currentDate) }

    /// The entries with each loan's league filled in from the club leagues: his loan club's for the current season,
    /// none when that is not set. A player out on loan with no entry, or one not naming his club (a loans file read
    /// fresh, squads held from before the Loans tab), gets one holding his club's league. The Loans advice and the
    /// Loans tab's menus read these.
    var loanEntries: [PlayerID: LoanOutEntry] {
        let season = currentSeason
        let clubs = loanClubs
        var entries = loans.entries
        for id in Set(entries.keys).union(clubs.keys) {
            var entry = entries[id] ?? LoanOutEntry()
            entry.loanLeague = (clubs[id] ?? entry.loanClub).flatMap { loans.clubLeagues[ClubSeason(club: $0, season: season)] }
            entries[id] = entry
        }
        return entries
    }

    /// Each player the squads show out on loan, with his club: the club the engine's check measures and his row names.
    var loanClubs: [PlayerID: String] {
        var clubs: [PlayerID: String] = [:]
        for player in squad.book.allPlayers where clubs[player.id] == nil {
            if case .loanedOut(let club) = LoanStatus.of(player, ownClub: ownClub) { clubs[player.id] = club }
        }
        return clubs
    }

    /// The league of his loan club this season (the club the squads show him at, else his entry's), which is that
    /// club's league for every loan there; nil: not set. Nothing is set for a player not on loan.
    public func setLoanLeague(_ name: String?, for player: PlayerID) {
        guard let club = loanClubs[player] ?? loans.entries[player]?.loanClub else { return }
        setClubLeague(name, for: ClubSeason(club: club, season: currentSeason))
    }

    /// A club's league for a season; nil: not set. Saved, and the advice worked out again.
    public func setClubLeague(_ name: String?, for clubSeason: ClubSeason) {
        guard loans.clubLeagues[clubSeason] != name else { return }
        loans.clubLeagues[clubSeason] = name
        storeClubLeagues()
    }

    /// Reads the owner's sheet of club leagues (`ClubLeagueSheet`): its leagues are merged in, each replacing the one
    /// set for its club and season (a row with no league changes nothing), and a notice says how many were read. A
    /// sheet that cannot be read changes nothing, and the notice says why.
    public func readClubLeagueSheet(text: String) {
        let read: [ClubSeason: String]
        do {
            read = try ClubLeagueSheet.read(text, leagues: loanLeagues)
        } catch {
            notice(ErrorDescriptions.describe(error))
            return
        }
        let merged = loans.clubLeagues.merging(read) { _, sheet in sheet }
        if merged != loans.clubLeagues {
            loans.clubLeagues = merged
            storeClubLeagues()
        }
        notice(AdvisorText.clubLeaguesRead(read.count))
    }

    /// Reads the sheet in the file the owner chose (the Loan record's "Read leagues from a sheet…"): as UTF-8, without
    /// the byte-order mark a spreadsheet's "CSV UTF-8" puts first, then as `readClubLeagueSheet(text:)`. A file that
    /// cannot be opened, or is not UTF-8, changes nothing, and the notice says so.
    public func readClubLeagueSheet(file url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let name = url.lastPathComponent
        guard let data = try? Data(contentsOf: url) else {
            return notice(ErrorDescriptions.describe(ClubLeagueSheetError.couldNotOpen(name)))
        }
        guard var text = String(data: data, encoding: .utf8) else {
            return notice(ErrorDescriptions.describe(ClubLeagueSheetError.notText(name)))
        }
        if text.hasPrefix("\u{FEFF}") { text.removeFirst() }
        readClubLeagueSheet(text: text)
    }

    /// When the app starts: each entry's own loan league, from a file written before the club leagues, becomes its
    /// club's for the current season (unless that is set) and leaves the entry; his club is the one the squads show
    /// him at, else his entry's, and with neither the entry keeps its league. Stored league names first move to the
    /// game's. Saved only when something changed.
    func moveLoanLeaguesToClubs() {
        guard !store.isLeftUnread(.loans) else { return }
        // Names first, so an old loan league lands in the club leagues under the game's name.
        let renamed = loans.renameLeagues()
        let moved = loans.moveLoanLeagues(to: currentSeason, clubs: loanClubs)
        if renamed || moved { save(.loans) }
    }

    /// After an import of `target` on `day`, against `previous` (every player held before it) and whether the squad had
    /// been imported before: each loan's club and first day seen (none for a loan already running)
    /// (`LoanOut.updatedEntries`), and for a loan first seen the expectation Loan candidates had of it
    /// (`LoanExpectations.settled`). Saved only when something changed.
    func recordLoans(of target: Squad, on day: Day, previous: [Player], squadWasHeld: Bool) {
        let players = squad.book.current[target] ?? []
        let updated = LoanOut.updatedEntries(loans.entries, players: players, previous: previous,
                                             squadWasHeld: squadWasHeld, ownClub: ownClub, today: day)
        // A loan first seen today takes the expectation waiting for its club; waiting ones that are too old lapse.
        // What a report already worked out expects is kept first, in case it was looked at since the last fetch.
        keepLoanExpectations(workingItOut: false)
        let began = players.filter { player in
            guard let entry = updated[player.id], entry.loanClub != nil, entry.loanSeen == day else { return false }
            return entry.loanClub != loans.entries[player.id]?.loanClub
        }
        let settled = LoanExpectations.settled(waiting: loans.waitingExpectations, kept: loans.expectations, began: began,
                                               today: day, rules: planParameters.loanOutRules.value.candidates.value)
        guard updated != loans.entries || settled.waiting != loans.waitingExpectations
            || settled.kept != loans.expectations else { return }
        let expectationsChanged = settled.kept != loans.expectations
        loans.entries = updated
        loans.waitingExpectations = settled.waiting
        loans.expectations = settled.kept
        save(.loans)
        if expectationsChanged { remakeLoanRecord() }
    }

    private func storeClubLeagues() {
        save(.loans)
        // The club leagues change the running loans' checks: worked out again as an entry's change is.
        replan()
        // And the Loan record's league rows, made again from what was read without reading again.
        remakeLoanRecord()
    }
}
