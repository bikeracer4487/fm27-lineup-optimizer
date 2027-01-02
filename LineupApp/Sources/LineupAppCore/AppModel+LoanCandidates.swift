import Foundation
import LineupEngine

/// The Loan candidates tab: the bids the Loan Scout plugin gathered, read from its file, and the squads of the clubs
/// bidding, copied from their tabs open in FMRTE. Nothing here plans or touches a fixture; the bids are judged when the
/// tab reads them.
extension AppModel {
    // MARK: Reading the bids

    /// "Read bids": the plugin's file, whatever its age. A refusal is the engine's sentence and what was held is kept.
    public func readLoanBids() {
        guard !isRefreshing else { return }
        do {
            guard let file = try environment.loanBids() else {
                loanCandidatesProblem = AdvisorText.loanBidsNone
                return
            }
            read(file.data, written: file.modified)
        } catch {
            loanCandidatesProblem = ErrorDescriptions.describe(error)
        }
    }

    /// Reads the file when it was written after the one last read, as the app comes to the front; no file says nothing.
    public func readLoanBidsIfNewer() {
        guard !isRefreshing, let file = try? environment.loanBids(),
              loanCandidates.readFrom.map({ file.modified > $0 }) ?? true else { return }
        read(file.data, written: file.modified)
    }

    private func read(_ data: Data, written: Date) {
        do {
            let bids = try LoanBids.decode(data)
            guard let ownClub else {
                loanCandidatesProblem = RefreshText.clubUnknown
                return
            }
            guard PlayerID.normalise(bids.ownClub) == PlayerID.normalise(ownClub) else {
                loanCandidatesProblem = AdvisorText.loanBidsOtherClub(bids.ownClub, own: ownClub)
                return
            }
            loanCandidatesProblem = nil
            let bidding = Set(bids.bids.map(\.club))
            change(LoanCandidatesState(bids: bids, readFrom: written,
                                       squads: loanCandidates.squads.filter { bidding.contains($0.key) }))
        } catch {
            loanCandidatesProblem = ErrorDescriptions.describe(error)
        }
    }

    /// Stores `state`. What the report held expected of its bids is kept first, when it had been worked out, since the
    /// bids it rated are about to go; `fetched` (squads were just copied) then works the new report out and keeps
    /// what that expects too. Reading the bids alone never works the report out: that takes seconds on a long list,
    /// and the file is read whenever the app comes to the front.
    private func change(_ state: LoanCandidatesState, fetched: Bool = false) {
        keepLoanExpectations(workingItOut: false)
        loanCandidatesCache = nil
        loanCandidates = state
        save(.loanCandidates)
        if fetched { keepLoanExpectations(workingItOut: true) }
    }

    /// What the report expects of each bid whose squad is read is put with those already waiting in the loans file
    /// (`LoanExpectations.merged`), a later rating of a club's bid taking the place of an earlier one. Kept when the
    /// squads are fetched, and from a report already worked out before the bids are replaced or a loan is recorded,
    /// not when the loan shows: by the refresh that shows it the bid may be gone. Without `workingItOut` a report not
    /// yet worked out is left so. Saved only when something changed.
    func keepLoanExpectations(workingItOut: Bool) {
        guard let bids = loanCandidates.bids,
              let report = workingItOut ? loanCandidatesReport : (try? loanCandidatesCache?.get()) else { return }
        let merged = LoanExpectations.merged(loans.waitingExpectations, with: LoanExpectations.rated(report, on: bids.gameDate))
        guard merged != loans.waitingExpectations else { return }
        loans.waitingExpectations = merged
        save(.loans)
    }

    // MARK: Judging them

    /// Every bid judged on the squads fetched so far; nil before any is read, or when the engine stopped.
    public var loanCandidatesReport: LoanCandidatesReport? { try? loanCandidatesResult?.get() }

    /// The report, or the engine's sentence for why there is none; nil before any bids are read. Worked out when first
    /// read after a change of the bids, the squads or the advice.
    var loanCandidatesResult: Result<LoanCandidatesReport, ReadFailure>? {
        _ = adviceGeneration
        guard let bids = loanCandidates.bids else { return nil }
        if let loanCandidatesCache { return loanCandidatesCache }
        let result = judgeLoanCandidates(bids, englandOnly: loanEnglandOnly ?? [])
        loanCandidatesCache = result
        return result
    }

    func judgeLoanCandidates(_ bids: LoanBids, englandOnly: Set<PlayerID>) -> Result<LoanCandidatesReport, ReadFailure> {
        do {
            return .success(try LoanCandidates.report(
                bids: bids, squads: loanCandidates.squads.mapValues(\.players), own: squad.book.allPlayers, ownClub: ownClub,
                englandOnly: englandOnly, leagues: loanLeagues, asOf: bids.gameDate, parameters: planParameters,
                // The club's confirmed lineups, friendlies left out: in July staying is read at last season's starts.
                history: StartHistory(history.map(\.lineup)), friendlies: friendlyFixtures,
                // Matches he was injured or away on loan for are left out of those starts; his birthday ends a youth
                // squad's worth to a player of 17.
                readings: fitness.readings, ages: loans.ages))
        } catch {
            return .failure(ReadFailure(reason: ErrorDescriptions.describe(error)))
        }
    }

    /// The players the Loans tab says to loan in England only; nil while it has no advice.
    var loanEnglandOnly: Set<PlayerID>? {
        guard case .ready(let report) = adviceState else { return nil }
        let loans = report.removal.loanOut
        return Set((loans.loanOut + loans.betterStaying).filter(\.englandOnly).map(\.player))
    }

    // MARK: Fetching the squads

    /// The day a squad fetched now is of: the bids' day, or the app's when it has moved on since.
    private var loanSquadDay: Day { max(loanCandidates.bids?.gameDate ?? settings.currentDate, settings.currentDate) }

    /// The clubs "Fetch all" would copy: each that may suit a player and was not fetched on this day.
    var loanClubsLeftToFetch: [Int] {
        (loanCandidatesReport?.clubsToFetch ?? []).filter { loanCandidates.squads[$0]?.day != loanSquadDay }
    }

    /// One club's "Fetch".
    public func fetchLoanSquad(club: Int) async { await fetchLoanSquads([club]) }

    /// "Fetch all": every club left, each once.
    public func fetchAllLoanSquads() async { await fetchLoanSquads(loanClubsLeftToFetch) }

    private func fetchLoanSquads(_ wanted: [Int]) async {
        guard !isRefreshing, let bids = loanCandidates.bids else { return }
        let clubs = wanted.compactMap { bids.club($0) }
        guard !clubs.isEmpty else { return }
        refreshRun &+= 1
        let run = refreshRun
        // At once, before the first wait, so the buttons are disabled before anything else can be pressed.
        opponentsProgress = RefreshProgress(part: .opponent, index: 1, count: clubs.count, opponent: clubs[0].name)

        // FMRTE's tabs are found by name, so two bidding clubs of one name cannot be told apart.
        var notFetched: [String] = []
        let byName = Dictionary(grouping: bids.clubs, by: { PlayerID.normalise($0.name) })
        var asked: [LoanBidClub] = []
        for club in clubs {
            let same = byName[PlayerID.normalise(club.name)] ?? []
            guard same.count > 1 else { asked.append(club); continue }
            let sentence = AdvisorText.loanClubsOfOneName(club.name, nations: Set(same.compactMap { $0.league?.nation ?? $0.nation }).sorted())
            if !notFetched.contains(sentence) { notFetched.append(sentence) }
        }

        let config: Data
        do {
            config = try environment.fmrteConfig(settings.fmrteConfigPath)
        } catch {
            return finishRefresh(loanReport([], notFetched: [describeConfigFailure(error)]))
        }
        let window = environment.fmrte
        // With its id, a club that has no tab open in FMRTE is opened there, read and closed again; one already open
        // is left open (the owner's request of 1 January 2027).
        let targets = asked.map { OpponentToFetch(club: $0.name, date: nil, clubID: $0.id) }
        let fetch = await Task.detached {
            RefreshFetcher.fetchOpponents(targets, from: window) { index, club in
                Task { @MainActor in self.showOpponentsProgress(index: index, count: targets.count, club: club, run: run) }
            }
        }.value
        switch fetch {
        case .stopped(let readiness):
            finishRefresh(loanReport([], notFetched: [RefreshText.stop(for: readiness) ?? RefreshText.windowNotReadable],
                                     needsPermission: readiness == .noPermission))
        case .fetched(let copies):
            finishRefresh(keep(copies, of: asked, config: config, notFetched: notFetched))
        }
    }

    /// Keeps each squad copied that reads as another club's, and saves them once. Returns the report.
    private func keep(_ copies: OpponentCopies, of clubs: [LoanBidClub], config: Data, notFetched: [String]) -> RefreshReport {
        var state = loanCandidates
        var fetched: [String] = []
        var notFetched = notFetched
        var warnings: [String] = []
        for club in clubs {
            guard let text = copies.texts[club.name] else {
                if let failure = copies.failures[club.name], !notFetched.contains(failure) { notFetched.append(failure) }
                continue
            }
            do {
                let players = try Importer.importPlayers(clipboard: text, fmrteConfig: config, squad: .firstTeam,
                                                         currency: squad.book.money?.symbol).players
                _ = try LoanFit.check(theirs: players, named: club.name, own: squad.book.allPlayers, ownClub: ownClub)
                state.squads[club.id] = LoanCandidateSquad(day: loanSquadDay, players: players)
                fetched.append(RefreshText.loanClubFetched(club.name, players: players.count))
                if let warning = copies.warnings[club.name] { warnings.append(warning) }
            } catch {
                notFetched.append(RefreshText.notReadable(.opponent, reason: ErrorDescriptions.describe(error), opponent: club.name))
                // A tab left open in FMRTE is still said, though what it copied was not kept.
                if let warning = copies.warnings[club.name], warning.hasSuffix(RefreshText.tabNotClosed(club.name)) {
                    warnings.append(RefreshText.tabNotClosed(club.name))
                }
            }
        }
        if !fetched.isEmpty { change(state, fetched: true) }
        if fetched.count > RefreshText.opponentLinesListed { fetched = [RefreshText.loanClubsFetchedCount(fetched.count)] }
        return loanReport(fetched, notFetched: notFetched, warnings: warnings, clipboardLeftAlone: copies.clipboardLeftAlone)
    }

    private func loanReport(_ fetched: [String], notFetched: [String], warnings: [String] = [], clipboardLeftAlone: Bool = false,
                            needsPermission: Bool = false) -> RefreshReport {
        RefreshReport(heading: fetched.isEmpty ? RefreshText.opponentsNotFetchedHeading
                        : RefreshText.loanClubsFetchedHeading(loanSquadDay),
                      fetched: fetched, notFetched: notFetched,
                      notes: clipboardLeftAlone ? [RefreshText.clipboardLeftAlone] : [], warnings: warnings,
                      needsPermission: needsPermission)
    }
}
