import Foundation
import LineupEngine

/// The Loan fit tab: the player chosen, the loan club's squad pasted from FMRTE (held in memory only), and each club's
/// formation and league (saved). Nothing here plans; the verdict is worked out when the tab reads it.
extension AppModel {
    /// The formations the tab offers, in the engine's order.
    var loanFitFormations: [LoanFitFormation] { planParameters.loanOutRules.value.fit.value.formations }

    /// The club the tab shows: the pasted rows' common club, else the name typed; nil when neither is there.
    var loanFitShownClub: String? {
        if let paste = loanFitPaste, let common = SquadBook.commonClub(among: paste) { return common }
        let typed = loanFitClubName.trimmingCharacters(in: .whitespacesAndNewlines)
        return typed.isEmpty ? nil : typed
    }

    /// The league the Loans tab holds for the club this season, matched by normalised name.
    private func loansTabLeague(for club: String) -> String? {
        let season = currentSeason
        let key = PlayerID.normalise(club)
        return loans.clubLeagues
            .filter { $0.key.season == season && PlayerID.normalise($0.key.club) == key }
            .sorted { $0.key.club < $1.key.club }.first?.value
    }

    /// The club's settings: what is saved, else the first formation, following the Loans tab's league.
    func loanFitSettings(for club: String) -> LoanFitClub {
        if let saved = loanFit.clubs[PlayerID.normalise(club)] { return saved }
        let first = loanFitFormations[0]
        return LoanFitClub(formation: first.name, positions: first.positions, league: .followsLoansTab)
    }

    /// The club's league by name: the one chosen in Loan fit, none when "Not set" was chosen there, else the one the
    /// Loans tab holds for the club this season.
    func loanFitLeague(for club: String) -> String? {
        switch loanFitSettings(for: club).league {
        case .followsLoansTab: loansTabLeague(for: club)
        case .notSet: nil
        case .chosen(let name): name
        }
    }

    /// Saves the shown club's settings after `change`; nothing when no club is shown.
    private func changeLoanFit(_ change: (inout LoanFitClub) -> Void) {
        guard let club = loanFitShownClub else { return }
        var settings = loanFitSettings(for: club)
        change(&settings)
        loanFit.clubs[PlayerID.normalise(club)] = settings
        save(.loanFit)
    }

    public func choosePlayerForLoanFit(_ id: PlayerID) {
        loanFitPlayer = id
    }

    public func setLoanFitClubName(_ name: String) {
        loanFitClubName = name
        loanFitProblem = nil
    }

    /// Reads the squad on the clipboard as the loan club's. A refusal is the engine's sentence and what was held is
    /// kept. Nothing happens while a Refresh from FMRTE is going. Saves nothing and does not plan.
    public func pasteLoanFitSquad() {
        guard !isRefreshing else { return }
        let text: String, config: Data
        switch readClipboardAndConfig() {
        case .success(let read): (text, config) = read
        case .failure(let failure):
            loanFitProblem = failure.reason
            return
        }
        let result: ImportResult
        do {
            result = try Importer.importPlayers(clipboard: text, fmrteConfig: config, squad: .firstTeam,
                                                currency: squad.book.money?.symbol)
        } catch {
            loanFitProblem = ErrorDescriptions.describe(error)
            return
        }
        // The engine's checks on the squad, with or without a player; with one chosen, the squad is also read as it
        // would be shown, in the club's formation, so a squad that cannot be read is refused now.
        do {
            let player = loanFitPlayerValue
            let club = try LoanFit.check(theirs: result.players, named: loanFitClubName, own: squad.book.allPlayers,
                                         ownClub: ownClub, besides: player)
            if let player {
                _ = try readLoanFit(player: player, theirs: result.players,
                                    positions: loanFitSettings(for: club).positions)
            }
        } catch {
            loanFitProblem = ErrorDescriptions.describe(error)
            return
        }
        loanFitProblem = nil
        loanFitPaste = result.players
    }

    /// Lets the pasted squad and any refusal go.
    public func clearLoanFitSquad() {
        loanFitPaste = nil
        loanFitProblem = nil
    }

    /// A formation of the engine's presets, by name.
    public func chooseLoanFitFormation(_ name: String) {
        guard let formation = loanFitFormations.first(where: { $0.name == name }) else { return }
        changeLoanFit {
            $0.formation = formation.name
            $0.positions = formation.positions
        }
    }

    /// One position of the shown club's formation; the first (the goalkeeper) stays. The formation then reads as the
    /// preset with these positions, or as custom.
    public func setLoanFitPosition(_ position: Position, at index: Int) {
        guard (1..<11).contains(index) else { return }
        let presets = loanFitFormations
        changeLoanFit {
            guard $0.positions.indices.contains(index) else { return }
            $0.positions[index] = position
            let now = $0.positions
            $0.formation = presets.first { $0.positions == now }?.name
        }
    }

    /// One position of the shown club's formation, by its token ("D L") as the tab's menus write it; a token that names
    /// no position changes nothing.
    public func setLoanFitPosition(token: String, at index: Int) {
        guard let position = Position.allCases.first(where: { $0.displayName == token }) else { return }
        setLoanFitPosition(position, at: index)
    }

    /// The club's league, chosen here, so it no longer follows the Loans tab's; "Not set" means no league.
    public func chooseLoanFitLeague(_ name: String) {
        let league: LoanFitLeagueChoice = name == LoansPresentation.notSet ? .notSet : .chosen(name)
        changeLoanFit { $0.league = league }
    }

    var loanFitPlayerValue: Player? {
        guard let id = loanFitPlayer else { return nil }
        return squad.book.allPlayers.first { $0.id == id }
    }

    /// What the Loans tab would ask of him in `league`: his growth as the loan advice reads it
    /// (`LoanOut.nextSeasonGrowth`, from his reach estimate: the advice's outlook, when he has one, is worked out from
    /// the same estimate), judged and costed by the engine as for a loan running.
    private func loanFitAsked(for player: Player, in league: LoanLeague?) throws -> LoanAsked? {
        guard let league else { return nil }
        let rules = planParameters.loanOutRules.value
        let growth = try LoanOut.nextSeasonGrowth(for: player, outlook: nil, parameters: planParameters,
                                                  growth: growthContext)
        let entry = loanEntries[player.id] ?? LoanOutEntry()
        let established = entry.establishedLeague.flatMap { loanLeagues.league(named: $0) }?.level
        let judgement = LoanOut.judgement(growth: growth, rules: rules)
        let needed = LoanOut.startsAsked(in: league, established: established, judgement: judgement, rules: rules)
        return LoanAsked(needed: needed, judgement: judgement)
    }

    /// The engine's reading of `theirs` for the player, with the league and the Loans tab's asking for the shown club.
    func readLoanFit(player: Player, theirs: [Player], positions: [Position], leagueName: String? = nil) throws
        -> LoanFitReport {
        let league = leagueName.flatMap { loanLeagues.league(named: $0) }
        return try LoanFit.read(player, theirs: theirs, named: loanFitClubName.trimmingCharacters(in: .whitespacesAndNewlines), own: squad.book.allPlayers,
                                ownClub: ownClub, positions: positions, league: league,
                                asked: try loanFitAsked(for: player, in: league), parameters: planParameters)
    }
}
