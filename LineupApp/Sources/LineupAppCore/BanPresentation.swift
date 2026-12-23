import LineupEngine

/// The labels round the banned players on Match Selection.
public enum BanText {
    public static let heading = "Banned"
    public static let ask = "Which competition?"
    /// A ban in a competition the club's first team is not in, as a young player's can be.
    public static let none = "None of our competitions"
    /// Every match entered has been played, and FMRTE has not been read since.
    public static let served = "Served"
    public static let explanation = "Tick each competition he is banned in and how many matches he misses there."
    public static let done = "Done"
    public static func title(_ name: String) -> String { "Where is \(name) banned?" }
    public static func matches(_ count: Int) -> String { count == 1 ? "1 match" : "\(count) matches" }
}

/// One banned player on a planned fixture.
public struct BanRow: Identifiable, Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    /// What his closed field shows: where he is banned, as said, or the question.
    public let field: String
    public let standing: BanStanding
    public var id: PlayerID { player }
    public var sentence: String { AdvisorText.banStanding(standing) }

    /// Whether the line needs the owner: nothing said yet, or a match a ban cannot be placed in.
    public var needsAttention: Bool {
        switch standing {
        case .askingMissesThis, .askingFree, .competitionUnclear, .cupNotNamed: true
        case .missesThis, .free, .friendly: false
        }
    }
}

/// The list of competitions for one player while it is open: ticks and counts, taken up when it closes.
public struct BanDraft: Equatable, Sendable {
    public static let matchRange = 1...20

    public struct Choice: Identifiable, Equatable, Sendable {
        public let competition: Competition
        public let title: String
        public fileprivate(set) var isTicked: Bool
        public fileprivate(set) var matches: Int
        public var id: Competition { competition }
    }

    public private(set) var choices: [Choice]
    public private(set) var isNone: Bool

    init(choices: [(competition: Competition, title: String)], ban: StoredBan?) {
        let left = ban?.left ?? [:]
        self.choices = choices.map {
            Choice(competition: $0.competition, title: $0.title, isTicked: left[$0.competition] != nil,
                   matches: left[$0.competition] ?? 1)
        }
        isNone = ban?.matches.isEmpty == true
    }

    /// Ticks or unticks a competition; ticking one takes the tick off None.
    public mutating func tick(_ competition: Competition, _ isTicked: Bool) {
        guard let index = choices.firstIndex(where: { $0.competition == competition }) else { return }
        choices[index].isTicked = isTicked
        if isTicked { isNone = false }
    }

    public mutating func setMatches(_ matches: Int, in competition: Competition) {
        guard let index = choices.firstIndex(where: { $0.competition == competition }) else { return }
        choices[index].matches = min(max(matches, Self.matchRange.lowerBound), Self.matchRange.upperBound)
    }

    /// Ticks or unticks None; ticking it takes every other tick off.
    public mutating func tickNone(_ isTicked: Bool) {
        isNone = isTicked
        if isTicked { for index in choices.indices { choices[index].isTicked = false } }
    }

    /// What is said: nil with nothing ticked, empty for None.
    public var result: BanCounts? {
        if isNone { return [:] }
        let ticked = choices.filter(\.isTicked)
        return ticked.isEmpty ? nil : Dictionary(uniqueKeysWithValues: ticked.map { ($0.competition, $0.matches) })
    }
}

extension AppModel {
    /// A line for each player FMRTE shows banned who is neither injured nor out on loan, by name, for a planned fixture;
    /// none for a confirmed or missed one.
    public func banRows(in plan: FixturePlan) -> [BanRow] {
        guard case .planned = plan.body, let selection = plan.selection else { return [] }
        let club = ownClub
        return players.filter { player in
            if case .loanedOut = LoanStatus.of(player, ownClub: club) { return false }
            return player.isBanned && !player.isInjured
        }.sorted { ($0.name, $0.id.key) < ($1.name, $1.id.key) }.map { player in
            BanRow(player: player.id, name: player.name, field: banField(player.id),
                   standing: standing(of: bans[player.id], misses: selection.banned.contains(player.id),
                                      competition: plan.fixture.competition))
        }
    }

    /// The list for a player as it opens.
    public func banDraft(for player: PlayerID) -> BanDraft {
        BanDraft(choices: banCompetitions(for: player).map { ($0, banTitle($0)) }, ban: bans[player])
    }

    /// Takes up the list when it closes. Closed as it was opened, it changes nothing: a ban already served stays so.
    public func setBan(_ draft: BanDraft, for player: PlayerID) {
        guard draft.result != banDraft(for: player).result else { return }
        setBan(draft.result, for: player)
    }

    private func standing(of ban: StoredBan?, misses: Bool, competition: Competition?) -> BanStanding {
        if competition == .friendly { return .friendly }
        guard let left = ban?.left else { return misses ? .askingMissesThis : .askingFree }
        if misses { return .missesThis }
        switch competition {
        case nil: return left.isEmpty ? .free : .competitionUnclear
        case .cup, .minorCup: return left[.faCup] == nil && left[.carabaoCup] == nil ? .free : .competitionUnclear
        case .faCup, .carabaoCup: return left[.cup] == nil && left[.minorCup] == nil ? .free : .cupNotNamed
        case .league, .championsLeague, .europaLeague, .conferenceLeague, .friendly: return .free
        }
    }

    private func banField(_ player: PlayerID) -> String {
        guard let ban = bans[player] else { return BanText.ask }
        if ban.matches.isEmpty { return BanText.none }
        let left = ban.left
        let parts = Competition.allCases.compactMap { competition in
            left[competition].map { "\(banTitle(competition)) (\($0))" }
        }
        return parts.isEmpty ? BanText.served : parts.joined(separator: ", ")
    }

    /// The league by its name in Settings, any other by the engine's.
    private func banTitle(_ competition: Competition) -> String {
        if competition == .league, let league = settings.fmrteLeagueTab, !league.isEmpty { return league }
        return AdvisorText.name(competition)
    }

    /// The competitions a ban can be in, in the menu's order. "Cup" and "Minor cup" only while a match not yet confirmed
    /// is saved as one, or his ban is in one.
    private func banCompetitions(for player: PlayerID) -> [Competition] {
        let confirmed = Set(history.map(\.lineup.fixture))
        let toPlay = Set(fixtures.filter { $0.date >= settings.currentDate && !confirmed.contains($0.id) }.compactMap(\.competition))
        return Competition.allCases.filter { competition in
            switch competition {
            case .league, .championsLeague, .europaLeague, .conferenceLeague, .faCup, .carabaoCup: true
            case .cup, .minorCup: toPlay.contains(competition) || bans[player]?.left[competition] != nil
            case .friendly: false
            }
        }
    }
}
