import Foundation
import Observation
import LineupEngine

/// A message for the owner that stays until dismissed.
public struct Notice: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let text: String

    public init(text: String) {
        self.id = UUID(); self.text = text
    }
}

/// What one successful import did.
public struct ImportSummary: Equatable, Sendable {
    public let squad: Squad
    /// The day the import is dated with: the game's current date when it was made.
    public let date: Day
    /// The FMRTE grid recognised.
    public let grid: String
    public let playerCount: Int
    /// How the paste wrote money: the currency on its wages and the period FMRTE shows them by.
    public let money: MoneyStyle
    /// Names of players out on loan, in the order of the paste.
    public let onLoan: [String]
    /// The engine's sentences for the import's warnings, then one for each match before the current date with no
    /// confirmed lineup.
    public let warnings: [String]
    public let change: SquadChange
    /// The order of the snapshot kept of this import among those of its date and squad: 1 for the first, 2 when the
    /// date was imported before. Nil when the snapshot could not be written.
    public let snapshotOrder: Int?

    public init(squad: Squad, date: Day, grid: String, playerCount: Int, money: MoneyStyle, onLoan: [String],
                warnings: [String], change: SquadChange, snapshotOrder: Int?) {
        self.squad = squad; self.date = date; self.grid = grid; self.playerCount = playerCount; self.money = money
        self.onLoan = onLoan; self.warnings = warnings; self.change = change; self.snapshotOrder = snapshotOrder
    }
}

public enum ImportOutcome: Equatable, Sendable {
    case imported(ImportSummary)
    /// The squad that was to be imported, and why it was not.
    case failed(Squad, reason: String)
}

/// What the model reads from outside its files: the date, the clipboard, FMRTE's settings file and a clock.
/// Not called "Environment", which SwiftUI already uses.
public struct AppEnvironment: Sendable {
    public var today: @Sendable () -> Day
    public var clipboard: @Sendable () -> String?
    /// The contents of FMRTE's settings file at the path, or at its usual place when the path is nil.
    public var fmrteConfig: @Sendable (_ path: String?) throws -> Data
    /// FMRTE's window, which the refresh drives; `NoFMRTE` until the live one is given.
    public var fmrte: any FMRTEWindow
    /// Seconds on a clock that only moves forward, whatever the Mac's date and time are set to, for timing one action
    /// against the one before.
    public var now: @Sendable () -> TimeInterval
    /// The bids file the Loan Scout plugin writes, and when it was written; nil when there is none.
    public var loanBids: @Sendable () throws -> (data: Data, modified: Date)?
    /// The Mac's date and time, stamped on each snapshot of an import; not used to time anything.
    public var clock: @Sendable () -> Date

    public init(
        today: @escaping @Sendable () -> Day,
        clipboard: @escaping @Sendable () -> String?,
        fmrteConfig: @escaping @Sendable (_ path: String?) throws -> Data,
        fmrte: any FMRTEWindow = NoFMRTE(),
        now: @escaping @Sendable () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
        clock: @escaping @Sendable () -> Date = { Date() },
        loanBids: @escaping @Sendable () throws -> (data: Data, modified: Date)? = { nil }
    ) {
        self.today = today; self.clipboard = clipboard; self.fmrteConfig = fmrteConfig; self.fmrte = fmrte; self.now = now
        self.clock = clock; self.loanBids = loanBids
    }
}

/// The app's state, which every screen reads and changes through its actions. Each action that changes
/// state saves the file concerned before it returns.
@MainActor @Observable public final class AppModel {
    public internal(set) var squad: SquadState
    public internal(set) var tactics: [StoredTactic]
    /// In date order, then by id.
    public internal(set) var fixtures: [StoredFixture]
    public internal(set) var history: [ConfirmedRecord]
    public internal(set) var settings: AppSettings
    public internal(set) var notices: [Notice]
    public internal(set) var lastImport: ImportOutcome?
    /// The part a Refresh from FMRTE is fetching; nil when no run is going. Set before the run's first wait, so the
    /// buttons it disables are disabled at once.
    public internal(set) var refreshProgress: RefreshProgress? = nil
    /// The club a fetch of the next opponents is copying, and its place; nil when none is going.
    public internal(set) var opponentsProgress: RefreshProgress? = nil
    /// What the last refresh brought in and what it did not; nil until one has run, and after a paste or "Dismiss".
    public internal(set) var lastRefresh: RefreshReport? = nil
    /// What Refresh is asking before it runs: set when the button is pressed on a date that already has an import of a
    /// squad, and cleared by the answer. Nil at every other time.
    public internal(set) var refreshDateQuestion: RefreshDateQuestion? = nil
    /// Counts the refreshes started, so a run's progress is shown only while that run is going.
    @ObservationIgnored var refreshRun = 0
    /// The plan for the saved fixtures, worked out again by every action that changes what it depends on.
    public internal(set) var planState: PlanState
    /// Whether Fixtures and Match Selection show the matches from before the days the advice reads (`isEarlier`) as
    /// well. Held here only: never saved, so it is off at every launch. Changed through `setShowsEarlierMatches`.
    public internal(set) var showsEarlierMatches = false
    /// Unsaved changes to saved tactics, by tactic id, kept in their own file until saved or reverted. Changed only
    /// through `changeDrafts`, which saves them.
    private(set) var tacticDrafts: [UUID: TacticDraft] = [:]
    /// The retrainings accepted and turned down, and how the accepted ones are going. Changed only through
    /// `changeTraining`, which saves it and replans.
    public private(set) var training: TrainingState
    /// The players the owner has marked to sell or to loan out. Changed only through `setMark(_:for:)` and
    /// `dropSpentMarks()`.
    public internal(set) var marks: [PlayerID: SaleMark]
    /// Where each banned player is banned, as the owner said. Changed only in `AppModel+Bans`, which saves it.
    public internal(set) var bans: [PlayerID: StoredBan]
    /// The league table, its format and the day it was pasted. Changed only through `pasteLeagueTable()`,
    /// `removeLeagueTable()` and `setLeagueFormatDraft(_:)`, which save it; none of them plans.
    public internal(set) var league: LeagueState
    /// The season pasted from the game and not yet applied or cancelled. Not saved.
    public internal(set) var pastedFixtures: FixtureSheet?
    /// Why the last paste of fixtures was refused, in the engine's sentence; nil after a good paste. Not saved.
    public internal(set) var fixturePasteProblem: String?
    /// Why the last paste of the table was refused, in the engine's sentence; nil after a good paste. Not saved.
    public internal(set) var leaguePasteProblem: String?
    /// The three numbers as typed; starts from the saved format. Not saved.
    public internal(set) var leagueFormatDraft: LeagueFormatDraft
    /// Why the format typed was not saved, in the engine's sentence. Not saved.
    public internal(set) var leagueFormatProblem: String?
    /// A fitness reading of every player at each import, and the day to measure from. Changed by every import
    /// (`recordFitness(after:on:)`) and by `measureTrendAgain()`, which save it; the rates are worked out from it each time
    /// the plan or the advice is (`fitnessTrends`).
    public internal(set) var fitness: FitnessState
    /// `fillReadingLoans` has run this launch.
    @ObservationIgnored var readingLoansFilled = false
    /// `fillAges` is reading the kept imports.
    @ObservationIgnored var agesFilling = false
    /// For a marked player in no squad, the squads imported since he was last seen. His mark goes only once every squad
    /// held has been imported without him: squads are imported one at a time, so a player moved between two is in
    /// neither for a moment. Not saved: after a restart the count starts again, which only keeps a mark longer.
    @ObservationIgnored var marksAbsentFrom: [PlayerID: Set<Squad>] = [:]
    public let catalog: RoleCatalog
    /// What the game's individual training screen marks for each focus and role.
    let trainingCatalog: TrainingCatalog
    /// The rating profile the plan is made with: the engine's standard one.
    let profile: RatingProfile

    /// The notice showing for each file that could not be saved, so a file that keeps failing is noticed once.
    @ObservationIgnored private var saveFailureNotices: [StoreFile: Notice.ID] = [:]
    /// The notice saying what the last accepting or turning down did, so the next replaces it.
    @ObservationIgnored var trainingNotice: Notice.ID?
    /// When the last training action arrived, on `environment.now`'s clock; nil before the first.
    @ObservationIgnored var lastTrainingAction: TimeInterval?
    /// When the last "Hide" or "Show again" on the Scouting screen ended, by the environment's clock.
    @ObservationIgnored var lastScoutingAction: TimeInterval?
    /// When the last "Dismiss" or "Show again" on the Contracts screen ended, by the environment's clock.
    @ObservationIgnored var lastContractsAction: TimeInterval?
    /// The squads imported since a player with a contract entry was last seen, as `marksAbsentFrom` is for marks.
    @ObservationIgnored var contractsAbsentFrom: [PlayerID: Set<Squad>] = [:]
    /// When the last suggestion was taken from the Fixtures table, on `environment.now`'s clock; nil before the first.
    @ObservationIgnored var lastSuggestionAction: TimeInterval?

    /// The advice since the last replan; nil until it is first read after one (see `adviceState`).
    @ObservationIgnored var adviceCache: AdviceCache?
    /// Changed by every replan, so whatever read the advice is drawn again once there is new advice to work out.
    private(set) var adviceGeneration = 0
    /// The holiday-level Rest advice and the `adviceGeneration` it was worked out for (see `holidayAdvice`).
    @ObservationIgnored var holidayCache: (generation: Int, advice: [RestAdvice]?)?
    /// The players of the last paste on the Scouting screen, held in memory only: never saved, so gone when the app
    /// quits. Changed only through `hold(_:)`, which `pasteCandidates()`, `clearCandidates()` and the sample data call.
    public internal(set) var scoutingPaste: ScoutingPaste?
    /// The pasted players the owner has hidden. Changed only through `hideCandidate(_:for:)` and
    /// `showCandidateAgain(_:for:)`; a paste and "Clear" leave it alone.
    public internal(set) var scouting: ScoutingState
    /// The club's wage figures, the agents' figures and the players not being renewed. Changed only through the
    /// actions in `AppModel+Contracts.swift`, which save it and nothing else; none plans.
    public internal(set) var contracts: ContractsState
    /// The owner's loan entries, and what each import records of the loans running and the level a player is
    /// established at. Changed only through `AppModel+Loans.swift`, which saves it and works the advice out again.
    public internal(set) var loans: LoansState
    /// The bids last read and the squads fetched for the Loan candidates tab. Changed only through
    /// `AppModel+LoanCandidates.swift`, which saves it and plans nothing.
    public internal(set) var loanCandidates: LoanCandidatesState
    /// Why the bids file was last refused; nil once one is read.
    public internal(set) var loanCandidatesProblem: String?
    /// The bids judged since the last change to them or to the advice; nil until read after one.
    @ObservationIgnored var loanCandidatesCache: Result<LoanCandidatesReport, ReadFailure>?
    /// The player and the slot chosen in the Retraining tab's two menus, until the button is pressed; not saved.
    public internal(set) var chosenTrainingPlayer: PlayerID?
    public internal(set) var chosenTrainingSlot: SlotID?
    /// The table of leagues as bundled, loaded once; empty when it cannot be read (a notice says why).
    let bundledLoanLeagues: LoanLeagueCatalog
    /// The table of leagues the Loans advice reads: the bundled one with the Settings' English reputations laid over it,
    /// made again when they change (`update`).
    public internal(set) var loanLeagues: LoanLeagueCatalog
    /// The Loan record: not read, being read from the kept imports, ready, or why it could not be. Changed only through
    /// `AppModel+LoanRecord.swift`; an import sets it back to not read.
    public internal(set) var loanRecordState: LoanRecordState = .notRead
    /// What the last read of the kept imports found, kept until the next import or a change of club, so that a change
    /// of a club's league makes the record again without reading.
    @ObservationIgnored var loanRecordReadings: LoanRecordReadings?
    /// Counts the reads started and forgotten, so a read that an import overtook is dropped when it ends.
    @ObservationIgnored var loanRecordRun = 0
    /// How many times the kept imports have been read for the Loan record.
    @ObservationIgnored var timesLoanRecordRead = 0
    /// The retraining record, for the Training area's Record tab: read from the kept imports when the tab asks
    /// (`AppModel+RetrainingRecord.swift`); an import sets it back to not read.
    public internal(set) var retrainingRecordState: RetrainingRecordState = .notRead
    /// What the last read of the kept imports found, kept until the next import.
    @ObservationIgnored var retrainingRecordReadings: RetrainingRecordReadings?
    /// Raised at each read and each import, so a read an import overtook is dropped.
    @ObservationIgnored var retrainingRecordRun = 0
    /// How often the kept imports have been read for the retraining record; the tests read it.
    @ObservationIgnored var timesRetrainingRecordRead = 0
    /// Why the last paste on the Scouting screen was refused, in the engine's sentence; nil after a good paste.
    public internal(set) var scoutingPasteProblem: String?

    /// How many times the plan has been worked out, so tests can tell when a change did not replan.
    @ObservationIgnored var timesPlanned = 0
    /// How many times the plan has worked out whom Player Removal advises to leave (`advisedToLeaveForPlan`).
    @ObservationIgnored var timesAdvisedToLeaveWorkedOut = 0
    /// What the last plan worked out of the advice, with what it was worked out for; nil before the first plan, with the
    /// Development setting at 0 and when it could not be worked out. The advice uses it only for an equal request.
    @ObservationIgnored var planRemoval: PlanRemoval?
    /// Whom the last plan was told the squad plan has in its first eleven (`plannedFirstEleven`).
    @ObservationIgnored var planFirstEleven: [PlayerID: Set<Position>]?
    /// The request the kept advice was last worked out from, to tell when a change that plans nothing again (a place
    /// turned down on the Squad plan tab, a player not renewed) has changed it (`squadPlanChanged`).
    @ObservationIgnored var advisedRequest: AdvisorsRequest?
    /// How many times the advice has used `planRemoval` and not worked the elevens and Player Removal out again.
    @ObservationIgnored var timesAdviceUsedThePlansRemoval = 0
    /// How many times the advice, and the elevens of a tactic other than the primary, have been worked out.
    @ObservationIgnored var timesAdvised = 0
    @ObservationIgnored var timesElevensWorkedOut = 0
    /// How many times the individual training advice has been worked out.
    @ObservationIgnored var timesIndividualTrainingWorkedOut = 0
    /// How many times the retraining table has been worked out.
    @ObservationIgnored var timesRetrainingOptionsWorkedOut = 0
    /// How many times a squad plan has been worked out.
    @ObservationIgnored var timesSquadPlanWorkedOut = 0
    /// How often the review of the retrainings under way has been worked out; the tests read it.
    @ObservationIgnored var timesRetrainingReviewWorkedOut = 0
    /// How many times the held candidates have been judged.
    @ObservationIgnored var timesCandidatesJudged = 0
    @ObservationIgnored let store: Store
    @ObservationIgnored let environment: AppEnvironment

    public init(store: Store, environment: AppEnvironment) {
        self.store = store
        self.environment = environment
        let catalog: RoleCatalog
        do {
            catalog = try RoleCatalog.fm27()
        } catch {
            fatalError("The engine's role list could not be loaded: the app was built without the engine's resources.")
        }
        self.catalog = catalog
        do {
            trainingCatalog = try TrainingCatalog.fm27()
        } catch {
            fatalError("The engine's training lists could not be loaded: the app was built without the engine's resources.")
        }
        do {
            profile = try RatingProfile.standard()
        } catch {
            fatalError("The engine's rating profile could not be loaded: the app was built without the engine's resources.")
        }

        let settings = store.load(.settings, as: AppSettings.self, otherwise: AppSettings(currentDate: environment.today()))
        let tactics = store.load(.tactics, as: [StoredTactic].self, otherwise: [])
        let fixtures = store.load(.fixtures, as: [StoredFixture].self, otherwise: [])
        let history = store.load(.history, as: [ConfirmedRecord].self, otherwise: [])
        let squad = store.load(.squad, as: SquadState.self, otherwise: SquadState())
        let drafts = store.load(.drafts, as: [StoredTactic].self, otherwise: [])
        let training = store.load(.training, as: TrainingState.self, otherwise: TrainingState())
        let marks = store.load(.marks, as: [PlayerID: SaleMark].self, otherwise: [:])
        let bans = store.load(.bans, as: [PlayerID: StoredBan].self, otherwise: [:])
        let league = store.load(.league, as: LeagueState.self, otherwise: LeagueState())
        let fitness = store.load(.fitness, as: FitnessState.self, otherwise: FitnessState())
        let scouting = store.load(.scouting, as: ScoutingState.self, otherwise: ScoutingState())
        let contracts = store.load(.contracts, as: ContractsState.self, otherwise: ContractsState())
        let loans = store.load(.loans, as: LoansState.self, otherwise: LoansState())
        let loanCandidates = store.load(.loanCandidates, as: LoanCandidatesState.self, otherwise: LoanCandidatesState())
        var leaguesNotice: String?
        let bundledLeagues: LoanLeagueCatalog
        do {
            bundledLeagues = try LoanLeagueCatalog.bundled()
        } catch {
            bundledLeagues = .empty
            leaguesNotice = ErrorDescriptions.describe(error)
        }
        self.bundledLoanLeagues = bundledLeagues
        let withReputations = AppModel.loanLeagues(bundled: bundledLeagues, settings: settings.value)
        self.loanLeagues = withReputations.table
        leaguesNotice = leaguesNotice ?? withReputations.problem
        self.settings = settings.value
        self.tactics = tactics.value
        self.fixtures = fixtures.value.sorted(by: Self.dateOrder)
        self.history = history.value
        self.squad = squad.value
        self.training = training.value
        self.marks = marks.value
        self.bans = bans.value
        self.league = league.value
        self.fitness = fitness.value
        self.scouting = scouting.value
        self.contracts = contracts.value
        self.loans = loans.value
        self.loanCandidates = loanCandidates.value
        self.leagueFormatDraft = LeagueFormatDraft(league.value.format)
        // A draft is kept only for a saved tactic it differs from. When the tactics file could not be read and was left
        // where it is, its tactics are still on disk, so every draft is kept for them.
        let saved = Dictionary(tactics.value.map { ($0.id, $0.tactic) }, uniquingKeysWith: { first, _ in first })
        let tacticsLeftUnread = store.isLeftUnread(.tactics)
        let kept = tacticsLeftUnread
            ? drafts.value
            : drafts.value.filter { saved[$0.id] != nil && saved[$0.id] != $0.tactic }
        self.tacticDrafts = Dictionary(kept.map { ($0.id, TacticDraft($0.tactic)) }, uniquingKeysWith: { first, _ in first })
        self.notices = [settings.notice, tactics.notice, fixtures.notice, history.notice, squad.notice, drafts.notice,
                        training.notice, marks.notice, bans.notice, league.notice, fitness.notice, scouting.notice,
                        contracts.notice, loans.notice, loanCandidates.notice, leaguesNotice]
            .compactMap { $0 }.map(Notice.init(text:))
        self.lastImport = nil
        self.planState = .needsSquad
        // A file that was missing, or was unreadable and kept aside, is written now, so the next start neither reports
        // it missing nor keeps it aside again.
        let replaced: [(StoreFile, Bool)] = [(.settings, settings.replaceOnDisk), (.tactics, tactics.replaceOnDisk),
                                            (.fixtures, fixtures.replaceOnDisk), (.history, history.replaceOnDisk),
                                            (.squad, squad.replaceOnDisk),
                                            (.drafts, drafts.replaceOnDisk || kept.count != drafts.value.count),
                                            (.training, training.replaceOnDisk), (.marks, marks.replaceOnDisk),
                                            (.bans, bans.replaceOnDisk),
                                            (.league, league.replaceOnDisk), (.fitness, fitness.replaceOnDisk),
                                            (.scouting, scouting.replaceOnDisk),
                                            (.contracts, contracts.replaceOnDisk), (.loans, loans.replaceOnDisk),
                                            (.loanCandidates, loanCandidates.replaceOnDisk)]
        for (file, replace) in replaced where replace { save(file) }
        // A state saved before fitness was read at each import has no reading: start from the squads held. Not when the
        // file could be neither read nor moved aside, which is never written over.
        if self.fitness.readings.isEmpty && !store.isLeftUnread(.fitness) {
            recordFirstFitness()
        }
        dateUndatedIndividualTrainingMarks()
        fillSpentFocusValues()
        moveOnFromFocusesWithoutRise()
        moveLoanLeaguesToClubs()
        replan()
    }

    public func dismiss(_ notice: Notice) {
        notices.removeAll { $0.id == notice.id }
    }

    /// Clears what the last import said.
    public func dismissImport() {
        lastImport = nil
    }

    /// Fixtures by date, then by id, so the order never depends on how they were added.
    static func dateOrder(_ a: StoredFixture, _ b: StoredFixture) -> Bool {
        (a.date, a.id.raw) < (b.date, b.id.raw)
    }

    /// Writes the file from the state in memory, and whether it was written. A failure becomes a notice, unless one
    /// for the same file is still showing, and the state is kept.
    @discardableResult func save(_ file: StoreFile) -> Bool {
        do {
            switch file {
            case .settings: try store.save(settings, to: .settings)
            case .tactics: try store.save(tactics, to: .tactics)
            case .fixtures: try store.save(fixtures, to: .fixtures)
            case .history: try store.save(history, to: .history)
            case .squad: try store.save(squad, to: .squad)
            case .drafts: try store.save(savedDrafts, to: .drafts)
            case .training: try store.save(training, to: .training)
            case .marks: try store.save(marks, to: .marks)
            case .bans: try store.save(bans, to: .bans)
            case .league: try store.save(league, to: .league)
            case .fitness: try store.save(fitness, to: .fitness)
            case .scouting: try store.save(scouting, to: .scouting)
            case .contracts: try store.save(contracts, to: .contracts)
            case .loans: try store.save(loans, to: .loans)
            case .loanCandidates: try store.save(loanCandidates, to: .loanCandidates)
            }
            return true
        } catch {
            if let showing = saveFailureNotices[file], notices.contains(where: { $0.id == showing }) { return false }
            let subject = file.description.prefix(1).uppercased() + file.description.dropFirst()
            let text = (error as? StoreError)?.description
                ?? "\(subject) could not be saved: \(error.localizedDescription) "
                + "The change is kept while the app is open and is saved the next time that part of the app changes."
            let notice = Notice(text: text)
            notices.append(notice)
            saveFailureNotices[file] = notice.id
            return false
        }
    }

    /// Works the plan out again from the saved state, and leaves the advice to be worked out again when next read.
    /// Every action that changes the squad, the saved tactics, the fixtures, the history, the settings or the
    /// retrainings calls this after saving.
    func replan() {
        timesPlanned += 1
        planRemoval = nil   // the plan sets it again when it works Player Removal out
        planFirstEleven = nil   // and this, when it hands it to the planner
        planState = rememberingElevens(workedOutPlan())
        adviceCache = nil
        loanCandidatesCache = nil
        adviceGeneration &+= 1
    }

    /// Leaves the advice to be worked out again when next read, with the plan left as it is: for a change the plan
    /// does not read.
    func adviceNeedsWorkingOut() {
        adviceCache = nil
        loanCandidatesCache = nil
        adviceGeneration &+= 1
    }

    /// The drafts as saved: each with its tactic's id, in the order the tactics are listed; then, by id, those kept for
    /// tactics in a file that could not be read.
    private var savedDrafts: [StoredTactic] {
        let listed = tactics.compactMap { stored in
            tacticDrafts[stored.id].map { StoredTactic(id: stored.id, tactic: $0.tactic) }
        }
        let known = Set(tactics.map(\.id))
        let unread = tacticDrafts.filter { !known.contains($0.key) }
            .sorted { $0.key.uuidString < $1.key.uuidString }
            .map { StoredTactic(id: $0.key, tactic: $0.value.tactic) }
        return listed + unread
    }

    /// Applies `change` to the unsaved drafts and saves them if it changed anything.
    func changeDrafts(_ change: (inout [UUID: TacticDraft]) -> Void) {
        var drafts = tacticDrafts
        change(&drafts)
        guard drafts != tacticDrafts else { return }
        tacticDrafts = drafts
        save(.drafts)
    }

    /// Applies `change` to the retrainings and, if it changed anything, keeps the accepted ones in their fixed order,
    /// drops names no pair needs, saves them and replans unless `replanning` is false.
    func changeTraining(replanning: Bool = true, _ change: (inout TrainingState) -> Void) {
        var state = training
        change(&state)
        state.accepted.sort { TrainingState.order(TrainingState.choice($0), TrainingState.choice($1)) }
        state.forgetUnusedNames()
        guard state != training else { return }
        // Scouting counts a candidate's weeks of retraining at these paces.
        if state.paces != training.paces { adviceCache?.candidates = [:] }
        training = state
        save(.training)
        if replanning { replan() }
    }

    func notice(_ text: String) {
        notices.append(Notice(text: text))
    }
}
