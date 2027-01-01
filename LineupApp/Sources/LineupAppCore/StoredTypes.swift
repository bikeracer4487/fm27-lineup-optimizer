import Foundation
import LineupEngine

/// A tactic the owner has imported, with a stable identity the fixtures refer to.
public struct StoredTactic: Identifiable, Equatable, Codable, Sendable {
    public var id: UUID
    public var tactic: Tactic

    public init(id: UUID, tactic: Tactic) {
        self.id = id; self.tactic = tactic
    }
}

/// An eleven as it was last planned for a fixture, or as it was confirmed before being unlocked: the starters by
/// slot, their names then, and the tactic's name. Kept so a match that was played but never confirmed can be put right.
public struct PlannedEleven: Equatable, Codable, Sendable {
    public var starters: [SlotID: PlayerID]
    public var names: [PlayerID: String]
    public var tacticName: String

    public init(starters: [SlotID: PlayerID], names: [PlayerID: String], tacticName: String) {
        self.starters = starters; self.names = names; self.tacticName = tacticName
    }
}

/// A match to plan for, as saved. The tactic is referred to by id; nil means the primary tactic.
public struct StoredFixture: Identifiable, Equatable, Codable, Sendable {
    public var id: FixtureID
    public var date: Day
    public var opponent: String
    public var importance: Importance
    public var tacticID: UUID?
    public var overrides: [SlotID: PlayerID]
    public var rejected: Set<PlayerID>
    /// The eleven last planned for it; nil until it has been planned.
    public var lastPlanned: PlannedEleven?
    /// The kind of competition; nil until the owner says.
    public var competition: Competition?
    /// How strong the opponent is compared with the club; nil until the owner says.
    public var opponentStrength: OpponentStrength?
    /// What the last pasted squad of the opponent's showed; nil until one was pasted. The opponent's players are not kept.
    public var opponentReading: OpponentReading?
    /// Where the match is played; nil until the owner says, as for a fixture saved before venues were kept.
    public var venue: Venue?
    /// The opponent's unique number in the game, from a pasted fixture list that gave it (Fixture Copy 0.2.0, 1 January
    /// 2027): with it the club is opened in FMRTE when it has no tab there. Nil for a fixture typed by hand, and for one
    /// saved before numbers were kept.
    public var opponentID: Int?

    public init(
        id: FixtureID, date: Day, opponent: String, importance: Importance, tacticID: UUID? = nil,
        overrides: [SlotID: PlayerID] = [:], rejected: Set<PlayerID> = [], lastPlanned: PlannedEleven? = nil,
        competition: Competition? = nil, opponentStrength: OpponentStrength? = nil,
        opponentReading: OpponentReading? = nil, venue: Venue? = nil, opponentID: Int? = nil
    ) {
        self.id = id; self.date = date; self.opponent = opponent; self.importance = importance
        self.tacticID = tacticID; self.overrides = overrides; self.rejected = rejected; self.lastPlanned = lastPlanned
        self.competition = competition; self.opponentStrength = opponentStrength
        self.opponentReading = opponentReading; self.venue = venue; self.opponentID = opponentID
    }

    private enum CodingKeys: String, CodingKey {
        case id, date, opponent, importance, tacticID, overrides, rejected, lastPlanned, competition, opponentStrength, opponentReading
        case venue, opponentID
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(FixtureID.self, forKey: .id)
        date = try c.decode(Day.self, forKey: .date)
        opponent = try c.decode(String.self, forKey: .opponent)
        importance = try c.decode(Importance.self, forKey: .importance)
        tacticID = try c.decodeIfPresent(UUID.self, forKey: .tacticID)
        overrides = try c.decode([SlotID: PlayerID].self, forKey: .overrides)
        rejected = Set(try c.decode([PlayerID].self, forKey: .rejected))
        // A fixture saved before elevens were remembered has none.
        lastPlanned = try c.decodeIfPresent(PlannedEleven.self, forKey: .lastPlanned)
        // A fixture saved before competitions were kept has neither.
        competition = try c.decodeIfPresent(Competition.self, forKey: .competition)
        opponentStrength = try c.decodeIfPresent(OpponentStrength.self, forKey: .opponentStrength)
        // A fixture saved before squads could be pasted has no reading.
        opponentReading = try c.decodeIfPresent(OpponentReading.self, forKey: .opponentReading)
        // A fixture saved before venues were kept says nothing; a value that is neither home nor away fails the file.
        venue = try c.decodeIfPresent(Venue.self, forKey: .venue)
        // A fixture saved before the clubs' numbers were kept has none.
        opponentID = try c.decodeIfPresent(Int.self, forKey: .opponentID)
    }

    /// `rejected` is written as an array in key order, because a set has no fixed order of its own.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(date, forKey: .date)
        try c.encode(opponent, forKey: .opponent)
        try c.encode(importance, forKey: .importance)
        try c.encodeIfPresent(tacticID, forKey: .tacticID)
        try c.encode(overrides, forKey: .overrides)
        try c.encode(rejected.sorted { $0.key < $1.key }, forKey: .rejected)
        try c.encodeIfPresent(lastPlanned, forKey: .lastPlanned)
        try c.encodeIfPresent(competition, forKey: .competition)
        try c.encodeIfPresent(opponentStrength, forKey: .opponentStrength)
        try c.encodeIfPresent(opponentReading, forKey: .opponentReading)
        try c.encodeIfPresent(venue, forKey: .venue)
        try c.encodeIfPresent(opponentID, forKey: .opponentID)
    }
}

/// Where a banned player is banned, as the owner said, and the matches played since that he missed through it.
public struct StoredBan: Equatable, Codable, Sendable {
    /// The matches he was to miss in each competition when it was entered; empty for a ban in none of the club's.
    public var matches: BanCounts
    /// The confirmed matches that count towards it.
    public var servedIn: [Competition: Set<FixtureID>]
    public var enteredOn: Day

    public init(matches: BanCounts, servedIn: [Competition: Set<FixtureID>] = [:], enteredOn: Day) {
        self.matches = matches; self.servedIn = servedIn; self.enteredOn = enteredOn
    }

    /// The matches still to miss in each competition with any left.
    public var left: BanCounts {
        var left: BanCounts = [:]
        for (competition, count) in matches {
            let remaining = count - (servedIn[competition]?.count ?? 0)
            if remaining > 0 { left[competition] = remaining }
        }
        return left
    }
}

/// A lineup the owner confirmed, with the names and tactic as they were at the time.
public struct ConfirmedRecord: Equatable, Codable, Sendable {
    public var lineup: ConfirmedLineup
    public var names: [PlayerID: String]
    public var tacticName: String
    /// The squads not imported since this lineup was confirmed: their imported fitness does not include the match.
    public var awaitingImport: Set<Squad>

    public init(lineup: ConfirmedLineup, names: [PlayerID: String], tacticName: String, awaitingImport: Set<Squad> = []) {
        self.lineup = lineup; self.names = names; self.tacticName = tacticName; self.awaitingImport = awaitingImport
    }

    private enum CodingKeys: String, CodingKey {
        case lineup, names, tacticName, awaitingImport
    }

    /// A record saved before `awaitingImport` existed has nothing awaited.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        lineup = try c.decode(ConfirmedLineup.self, forKey: .lineup)
        names = try c.decode([PlayerID: String].self, forKey: .names)
        tacticName = try c.decode(String.self, forKey: .tacticName)
        awaitingImport = Set(try c.decodeIfPresent([Squad].self, forKey: .awaitingImport) ?? [])
    }

    /// `awaitingImport` is written as an array in raw-value order, because a set has no fixed order of its own.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(lineup, forKey: .lineup)
        try c.encode(names, forKey: .names)
        try c.encode(tacticName, forKey: .tacticName)
        try c.encode(awaitingImport.sorted { $0.rawValue < $1.rawValue }, forKey: .awaitingImport)
    }
}

public struct AppSettings: Equatable, Codable, Sendable {
    public var currentDate: Day
    public var plan: PlanSettings
    /// Overrides the club worked out from the squad.
    public var clubName: String?
    public var primaryTacticID: UUID?
    /// Nil: the engine's value.
    public var conditionFloor: Double?
    /// Nil: FMRTE's usual location under Application Support.
    public var fmrteConfigPath: String?
    /// Where the club stands in the league, as the owner says; nil in a file from before it was kept.
    public var leagueSituation: LeagueSituation?
    /// The club's training facilities level, 1 to 20, as the owner typed it; nil until he does, and in a file from
    /// before it was kept.
    public var trainingFacilities: Int?
    /// The name of the FMRTE tab that shows the league, found by the refresh or typed by the owner; nil at first and in
    /// a file from before it was kept.
    public var fmrteLeagueTab: String?
    /// Each English league's reputation where the owner has typed one that differs from the bundled figure, by the
    /// league's name; nil with none typed, and in a file from before they were kept.
    public var englishLeagueReputations: [String: Int]?
    /// The club's own unique number in the game, from a pasted fixture list that gave it: with it Refresh from FMRTE
    /// opens the club there when it has no tab. Nil until such a paste, after the club's name changes, and in a file from
    /// before it was kept.
    public var clubID: Int?

    /// The situation the suggestions use: the owner's, or in contention until he says.
    public var situation: LeagueSituation { leagueSituation ?? .inContention }

    public init(currentDate: Day) {
        self.currentDate = currentDate
        self.plan = .standard
        self.clubName = nil
        self.primaryTacticID = nil
        self.conditionFloor = nil
        self.fmrteConfigPath = nil
        self.leagueSituation = nil
        self.trainingFacilities = nil
        self.fmrteLeagueTab = nil
        self.englishLeagueReputations = nil
        self.clubID = nil
    }
}

public struct SquadState: Equatable, Codable, Sendable {
    public var book: SquadBook
    public var importedOn: [Squad: Day]

    public init() {
        self.book = SquadBook()
        self.importedOn = [:]
    }
}

/// A player's attributes as one import had them: what his growth under a training setting is measured from.
public struct AttributeReading: Equatable, Codable, Sendable {
    /// The day of the import the figures are from.
    public var day: Day
    public var age: Int
    public var currentAbility: Int
    public var potentialAbility: Int
    /// Every attribute his record holds, the hidden ones among them: personality decides how fast a player grows.
    public var attributes: [Attribute: Int]

    public init(_ player: Player, on day: Day) {
        self.day = day
        age = player.age
        currentAbility = player.currentAbility
        potentialAbility = player.potentialAbility
        attributes = player.attributes
    }

    /// Whether this holds the same figures as `other`, whatever their days.
    func hasTheFigures(of other: AttributeReading) -> Bool {
        age == other.age && currentAbility == other.currentAbility && potentialAbility == other.potentialAbility
            && attributes == other.attributes
    }
}

/// Whether a player was the club's own or on loan to it, and from which club, as the app's loan rule read him: the
/// game clears a player's individual training when that changes.
public enum LoanStanding: Equatable, Codable, Sendable {
    case own
    case loanedIn(from: String?)

    /// Nil for a player out on loan, who is not trained here.
    public init?(_ status: LoanStatus) {
        switch status {
        case .own: self = .own
        case .loanedIn(let from): self = .loanedIn(from: from)
        case .loanedOut: return nil
        }
    }

    /// Whether the two are the same standing, parent clubs compared as `PlayerID.normalise` leaves them.
    public func isSame(as other: LoanStanding) -> Bool {
        switch (self, other) {
        case (.own, .own): true
        case (.loanedIn(let a), .loanedIn(let b)): a.map(PlayerID.normalise) == b.map(PlayerID.normalise)
        case (.own, .loanedIn), (.loanedIn, .own): false
        }
    }
}

/// A player whose individual training the owner has set in the game: what was set, the squad he was in then, the
/// game's date that day, and his attributes since.
public struct IndividualTrainingMark: Equatable, Codable, Sendable {
    public var setting: TrainingSetting
    public var squad: Squad
    /// The game's date when he was set; nil only in a mark saved before dates were kept, until the next start dates it.
    public var setOn: Day?
    /// His name when he was set, for the record kept once he has left.
    public var name: String?
    /// In day order: his attributes at the import before he was set, then at each later import that found a figure
    /// changed.
    public var readings: [AttributeReading]
    /// Whether he was the club's own or on loan to it when he was set; nil only in a mark saved before it was kept,
    /// until the next import settles it.
    public var standing: LoanStanding?

    public init(setting: TrainingSetting, squad: Squad, setOn: Day? = nil, name: String? = nil,
                readings: [AttributeReading] = [], standing: LoanStanding? = nil) {
        self.setting = setting
        self.squad = squad
        self.setOn = setOn
        self.name = name
        self.readings = readings
        self.standing = standing
    }

    private enum CodingKeys: String, CodingKey { case setting, squad, setOn, name, readings, standing }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        setting = try c.decode(TrainingSetting.self, forKey: .setting)
        squad = try c.decode(Squad.self, forKey: .squad)
        // Absent from a mark saved by the first build with the Set button.
        setOn = try c.decodeIfPresent(Day.self, forKey: .setOn)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        readings = try c.decodeIfPresent([AttributeReading].self, forKey: .readings) ?? []
        // Absent from a mark saved before the loan standing was kept.
        standing = try c.decodeIfPresent(LoanStanding.self, forKey: .standing)
    }

    /// Takes a reading of him on `day`: readings after `day` go first (the game's date was moved back), one of the
    /// same day is replaced, and a reading with the figures of the one before it is not kept.
    mutating func record(_ player: Player, on day: Day) {
        readings.removeAll { $0.day >= day }
        let reading = AttributeReading(player, on: day)
        if let last = readings.last, last.hasTheFigures(of: reading) { return }
        readings.append(reading)
    }
}

/// A focus moved on from for a player, with the game's date that day: the owner said so, the game having reported that it
/// was making no difference to him, or none of its attributes had risen for the engine's `focusNoRiseDays`.
public struct SpentFocus: Equatable, Codable, Sendable {
    public var focus: String
    public var on: Day
    /// The focus's attributes as they stood that day, from which a fall is measured; nil only for one moved on from
    /// before they were kept, until the next start fills them.
    public var values: [Attribute: Int]?
    /// How many days it had gone without a rise when the app moved on from it by itself; nil when the owner did.
    public var daysWithoutRise: Int?

    public init(focus: String, on: Day, values: [Attribute: Int]? = nil, daysWithoutRise: Int? = nil) {
        self.focus = focus
        self.on = on
        self.values = values
        self.daysWithoutRise = daysWithoutRise
    }
}

/// An individual training setting that has ended: who had it, what it was, from when to when by the game's date, and
/// his attributes over it. Kept so that what each setting did can be measured later.
public struct PastIndividualTraining: Equatable, Codable, Sendable {
    public var player: PlayerID
    public var name: String
    public var setting: TrainingSetting
    public var squad: Squad
    public var setOn: Day
    public var endedOn: Day
    public var readings: [AttributeReading]
}

/// The position retrainings the owner has accepted or turned down, and how each accepted one is going; and the players
/// whose individual training he has set in the game as advised.
public struct TrainingState: Equatable, Codable, Sendable {
    /// In `order`; the model keeps at most one per player, since a player learns one position at a time.
    public var accepted: [Retraining]
    public var rejected: Set<RetrainingChoice>
    /// For each accepted retraining, the player's familiarity at the position, one a day, in day order.
    public var observations: [RetrainingChoice: [FamiliarityObservation]]
    /// Each player's name as it was when a retraining of his was last accepted or turned down.
    public var names: [PlayerID: String]
    /// The players set in the game as the Individual tab advised, each with what was set. A player is hidden on that
    /// tab while the advice for him is what he was set to.
    public var individualSet: [PlayerID: IndividualTrainingMark]
    /// The settings that have ended, oldest first: replaced by another, dropped at an import, or cleared by Show all.
    public var individualPast: [PastIndividualTraining]
    /// For a player, the focuses the owner has said to move on from, in the order he said so. They are not advised for
    /// him again until he asks.
    public var individualFocusesMovedOn: [PlayerID: [SpentFocus]]
    /// For a player, the focuses moved on from that were offered again because an attribute fell, in the order found;
    /// his row says so until he is set again.
    public var individualFocusesOfferedAgain: [PlayerID: [FocusOfferedAgain]]
    /// For a player whose set focus was offered again after it was moved on from, the day it was: the days without a rise
    /// are counted from then, or the next import would move on from it at once.
    public var individualFocusWaitsFrom: [PlayerID: Day]
    /// The retrainings stopped or replaced after they had been read on two days or more, in the order they ended, each
    /// with its readings: the Record tab counts them beside those under way.
    public var past: [PastRetraining]
    /// The paces of the owner's retrainings by age band, as the Record tab last worked them out from the kept imports;
    /// the Retraining tab's weeks use them.
    public var paces: RetrainingPaces
    /// The players and slots the owner turned down on the Squad plan tab: the plan does not have him learn the slot,
    /// or one the same to play. Its own list: a position turned down on the Retraining tab is not in it.
    public var planTurnedDown: Set<SquadPlanChoice>
    /// Each player's training target as the last import left it, so that a near tie does not move it (26 December 2026).
    public var targets: [PlayerID: KeptTrainingTarget]

    /// `accepted` is kept in `order`, as decoding keeps it, so a state equals its own round trip.
    public init(accepted: [Retraining] = [], rejected: Set<RetrainingChoice> = [],
                observations: [RetrainingChoice: [FamiliarityObservation]] = [:], names: [PlayerID: String] = [:],
                individualSet: [PlayerID: IndividualTrainingMark] = [:], individualPast: [PastIndividualTraining] = [],
                individualFocusesMovedOn: [PlayerID: [SpentFocus]] = [:],
                individualFocusesOfferedAgain: [PlayerID: [FocusOfferedAgain]] = [:],
                individualFocusWaitsFrom: [PlayerID: Day] = [:],
                past: [PastRetraining] = [], paces: RetrainingPaces = .none,
                planTurnedDown: Set<SquadPlanChoice> = [], targets: [PlayerID: KeptTrainingTarget] = [:]) {
        self.accepted = accepted.sorted { Self.order(Self.choice($0), Self.choice($1)) }
        self.rejected = rejected; self.observations = observations; self.names = names
        self.individualSet = individualSet
        self.individualPast = individualPast
        self.individualFocusesMovedOn = individualFocusesMovedOn
        self.individualFocusesOfferedAgain = individualFocusesOfferedAgain
        self.individualFocusWaitsFrom = individualFocusWaitsFrom
        self.past = past; self.paces = paces
        self.planTurnedDown = planTurnedDown
        self.targets = targets
    }

    /// Takes a reading on `day` of each of `players` who is set, as `IndividualTrainingMark.record` does.
    mutating func recordIndividualReadings(_ players: [Player], on day: Day) {
        for player in players { individualSet[player.id]?.record(player, on: day) }
    }

    /// Ends the player's setting on `day`, the game's date: it is forgotten as set and, when it has a date and a
    /// reading, kept as past, with a last reading of `player` as he is now when he is still held (`readOn` is the day
    /// of his squad's import). A mark with no date was never measured and is only forgotten.
    mutating func endIndividualTraining(of id: PlayerID, on day: Day, player: Player? = nil, readOn: Day? = nil) {
        guard var mark = individualSet.removeValue(forKey: id) else { return }
        if let player, let readOn { mark.record(player, on: readOn) }
        guard let setOn = mark.setOn, !mark.readings.isEmpty else { return }
        individualPast.append(PastIndividualTraining(
            player: id, name: mark.name ?? player?.name ?? id.key, setting: mark.setting, squad: mark.squad,
            setOn: setOn, endedOn: max(day, setOn), readings: mark.readings))
    }

    /// The focus the player is set to, the day he has been on it since, and his attributes over that time: his setting's
    /// readings and those of the settings before it with the same focus, each of which ended the day the next began (a
    /// change of role alone is a new setting). From `individualFocusWaitsFrom` when that is later. Nil for a player
    /// not set, set to no focus, or whose mark has no date.
    func focusRun(of player: PlayerID) -> (focus: String, since: Day, readings: [DatedAttributes])? {
        guard let mark = individualSet[player], var since = mark.setOn, mark.setting.focus != TrainingCatalog.noFocus else {
            return nil
        }
        var readings = mark.readings
        for past in individualPast.reversed() where past.player == player {
            guard past.setting.focus == mark.setting.focus, past.endedOn >= since else { break }
            since = min(since, past.setOn)
            readings = past.readings + readings
        }
        if let from = individualFocusWaitsFrom[player] { since = max(since, from) }
        return (mark.setting.focus, since, readings.map { DatedAttributes(day: $0.day, values: $0.attributes) })
    }

    /// By the player's key, then by the position's place in `Position.allCases`.
    static func order(_ a: RetrainingChoice, _ b: RetrainingChoice) -> Bool {
        (a.player.key, place(a.position)) < (b.player.key, place(b.position))
    }

    private static func place(_ position: Position) -> Int {
        Position.allCases.firstIndex(of: position) ?? Position.allCases.count
    }

    static func choice(_ retraining: Retraining) -> RetrainingChoice {
        RetrainingChoice(player: retraining.player, position: retraining.position)
    }

    /// Records the familiarity for an accepted pair on the day: a second one that day replaces the first, and none is
    /// recorded before the day the pair was accepted or for a pair that is not accepted.
    mutating func record(_ familiarity: Int, for choice: RetrainingChoice, on day: Day) {
        guard let retraining = accepted.first(where: { Self.choice($0) == choice }), day >= retraining.acceptedOn else {
            return
        }
        var list = observations[choice, default: []].filter { $0.day != day }
        list.append(FamiliarityObservation(day: day, familiarity: familiarity))
        list.sort { $0.day < $1.day }
        observations[choice] = list
    }

    /// Ends the accepted retraining of the pair on `day`: it is forgotten as accepted and, when it was read on two days
    /// or more, kept as past with its readings. One stopped before a second reading leaves nothing, so an acceptance
    /// taken straight back is not kept.
    mutating func end(_ choice: RetrainingChoice, on day: Day) {
        guard let retraining = accepted.first(where: { Self.choice($0) == choice }) else { return }
        let seen = observations[choice] ?? []
        if seen.count >= 2 {
            past.append(PastRetraining(player: retraining.player, position: retraining.position,
                                       acceptedOn: retraining.acceptedOn, endedOn: day, observations: seen))
        }
        accepted.removeAll { Self.choice($0) == choice }
        observations[choice] = nil
    }

    /// Every retraining the Record tab counts: those under way, with their readings, then the past.
    var everyRetraining: [PastRetraining] {
        accepted.map {
            PastRetraining(player: $0.player, position: $0.position, acceptedOn: $0.acceptedOn, endedOn: nil,
                           observations: observations[Self.choice($0)] ?? [])
        } + past
    }

    /// Keeps a name only for a player in an accepted or rejected pair, or with a past retraining.
    mutating func forgetUnusedNames() {
        let held = Set(accepted.map(\.player)).union(rejected.map(\.player)).union(past.map(\.player))
            .union(planTurnedDown.map(\.player))
        names = names.filter { held.contains($0.key) }
    }

    /// One pair's observations, as saved.
    private struct Observed: Codable {
        var choice: RetrainingChoice
        var observations: [FamiliarityObservation]
    }

    private enum CodingKeys: String, CodingKey {
        case accepted, rejected, observations, names, individualSet, individualPast, individualFocusesMovedOn
        case individualFocusesOfferedAgain, individualFocusWaitsFrom, past, paces, planTurnedDown, targets
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        accepted = try c.decode([Retraining].self, forKey: .accepted).sorted { Self.order(Self.choice($0), Self.choice($1)) }
        rejected = Set(try c.decode([RetrainingChoice].self, forKey: .rejected))
        let observed = try c.decode([Observed].self, forKey: .observations)
        observations = Dictionary(observed.map { ($0.choice, $0.observations) }, uniquingKeysWith: { first, _ in first })
        names = try c.decode([PlayerID: String].self, forKey: .names)
        // Absent from a file saved before the Individual tab had its buttons.
        individualSet = try c.decodeIfPresent([PlayerID: IndividualTrainingMark].self, forKey: .individualSet) ?? [:]
        individualPast = try c.decodeIfPresent([PastIndividualTraining].self, forKey: .individualPast) ?? []
        individualFocusesMovedOn = try c.decodeIfPresent([PlayerID: [SpentFocus]].self, forKey: .individualFocusesMovedOn) ?? [:]
        individualFocusesOfferedAgain = try c.decodeIfPresent([PlayerID: [FocusOfferedAgain]].self,
                                                               forKey: .individualFocusesOfferedAgain) ?? [:]
        // Absent from a file saved before a focus was moved on from by itself (29 December 2026).
        individualFocusWaitsFrom = try c.decodeIfPresent([PlayerID: Day].self, forKey: .individualFocusWaitsFrom) ?? [:]
        // Absent from a file saved before the retraining record (13 December 2026).
        past = try c.decodeIfPresent([PastRetraining].self, forKey: .past) ?? []
        paces = try c.decodeIfPresent(RetrainingPaces.self, forKey: .paces) ?? .none
        // Absent from a file saved before the squad plan (20 December 2026).
        planTurnedDown = Set(try c.decodeIfPresent([SquadPlanChoice].self, forKey: .planTurnedDown) ?? [])
        // Absent from a file saved before the training targets (26 December 2026).
        targets = try c.decodeIfPresent([PlayerID: KeptTrainingTarget].self, forKey: .targets) ?? [:]
    }

    /// Every list is written in `order`, because neither a set nor a dictionary keyed by pairs has a fixed order.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(accepted.sorted { Self.order(Self.choice($0), Self.choice($1)) }, forKey: .accepted)
        try c.encode(rejected.sorted(by: Self.order), forKey: .rejected)
        let observed = observations.sorted { Self.order($0.key, $1.key) }
            .map { Observed(choice: $0.key, observations: $0.value) }
        try c.encode(observed, forKey: .observations)
        try c.encode(names, forKey: .names)
        try c.encode(individualSet, forKey: .individualSet)
        try c.encode(individualPast, forKey: .individualPast)
        try c.encode(individualFocusesMovedOn, forKey: .individualFocusesMovedOn)
        try c.encode(individualFocusesOfferedAgain, forKey: .individualFocusesOfferedAgain)
        try c.encode(individualFocusWaitsFrom, forKey: .individualFocusWaitsFrom)
        try c.encode(past, forKey: .past)
        try c.encode(paces, forKey: .paces)
        try c.encode(planTurnedDown.sorted(by: Self.order), forKey: .planTurnedDown)
        try c.encode(targets, forKey: .targets)
    }

    /// By the player's key, then by the slot's place on the pitch (`SlotID.allCases`).
    static func order(_ a: SquadPlanChoice, _ b: SquadPlanChoice) -> Bool {
        func place(_ slot: SlotID) -> Int { SlotID.allCases.firstIndex(of: slot) ?? SlotID.allCases.count }
        return (a.player.key, place(a.slot)) < (b.player.key, place(b.slot))
    }
}
