import Foundation

/// What the owner has entered, or the app has recorded, for one player of his own.
/// A file saved before 14 December 2026 may also hold `fullGames`, which the advice no longer reads: it is passed over
/// when read and not written back.
public struct LoanOutEntry: Equatable, Codable, Sendable {
    /// The league he is established at (11 or more appearances in a season, at home or on loan); nil: youth football only.
    public var establishedLeague: String?
    /// The club the app first saw him on loan at, and the day.
    public var loanClub: String?
    public var loanSeen: Day?
    /// The league of his loan club, as the owner set it.
    public var loanLeague: String?

    public init(establishedLeague: String? = nil, loanClub: String? = nil, loanSeen: Day? = nil,
                loanLeague: String? = nil) {
        self.establishedLeague = establishedLeague
        self.loanClub = loanClub
        self.loanSeen = loanSeen
        self.loanLeague = loanLeague
    }
}

/// What the Loans advice is handed beyond the squads.
public struct LoanOutInputs: Sendable {
    public var entries: [PlayerID: LoanOutEntry]
    public var leagues: LoanLeagueCatalog
    /// The club's own league as Settings names it (FMRTE's league tab); nil when not set.
    public var clubLeague: String?

    public init(entries: [PlayerID: LoanOutEntry], leagues: LoanLeagueCatalog, clubLeague: String?) {
        self.entries = entries
        self.leagues = leagues
        self.clubLeague = clubLeague
    }

    /// No entries, the bundled leagues (none if they cannot be read), no club league.
    public static var none: LoanOutInputs {
        LoanOutInputs(entries: [:], leagues: (try? LoanLeagueCatalog.bundled()) ?? .empty, clubLeague: nil)
    }
}

extension LoanLeagueCatalog {
    /// No leagues: every tier but the one below Enterprise National then fails.
    public static let empty = try! LoanLeagueCatalog(leagues: [])
}

/// What the advice knows of a player's prospects at the club, from his outlook.
public struct LoanOutProspect: Equatable, Sendable {
    public let worthDeveloping: Bool
    /// The slot where his reach could pass the first choice; nil when it could not anywhere.
    public let couldPassFirstAt: SlotID?
    /// His growth over the next season (`ReachEstimate.nextSeasonGrowth`): whether he is taken as still developing, so that his established level counts.
    public let nextSeasonGrowth: Double
    /// His growth has stalled, as his outlook's estimate reads it (`ReachEstimate.stall`).
    public let isStalled: Bool
    /// Not worth developing here but growing enough to be grown for a sale (`Removal.isGrowingToSell`): considered as
    /// a player worth developing is, under his own heading.
    public let growingToSell: Bool

    public init(worthDeveloping: Bool, couldPassFirstAt: SlotID?, nextSeasonGrowth: Double, isStalled: Bool = false,
                growingToSell: Bool = false) {
        self.worthDeveloping = worthDeveloping
        self.couldPassFirstAt = couldPassFirstAt
        self.nextSeasonGrowth = nextSeasonGrowth
        self.isStalled = isStalled
        self.growingToSell = growingToSell
    }

    /// From his outlook (`Development.outlooks`), his stall with it and whether he is growing to sell by `rules`; with
    /// none, not worth developing.
    public init(outlook: Outlook?, nextSeasonGrowth: Double, rules: LoanOutRules) {
        guard let outlook else {
            self.init(worthDeveloping: false, couldPassFirstAt: nil, nextSeasonGrowth: nextSeasonGrowth)
            return
        }
        self.init(worthDeveloping: Removal.isWorthDeveloping(outlook),
                  couldPassFirstAt: outlook.level == .couldPassFirst ? outlook.best?.slot : nil,
                  nextSeasonGrowth: nextSeasonGrowth, isStalled: outlook.estimate.stall != nil,
                  growingToSell: Removal.isGrowingToSell(outlook, rules: rules))
    }
}

/// How a loan is judged: as a developing player's while he is likely to keep developing (his growth over the next
/// season reaches `LoanOutRules.developingGrowthFrom`), so no league below his established level is offered; on playing
/// time otherwise, when that level does not count (docs/superpowers/specs/2026-12-08-fm27-loans-judged-by-growth-design.md).
/// Both are asked the same starts a month since 14 December 2026.
public enum LoanJudgement: Equatable, Sendable {
    case developing(growth: Double)
    case playingTime(growth: Double)

    public var growth: Double {
        switch self {
        case .developing(let growth), .playingTime(let growth): growth
        }
    }
}

public enum HomeGrownReading: Equatable, Sendable {
    case yes
    case no(yearsBefore21: Int)
    /// His join date is missing or does not read.
    case unknown
}

/// One league of a tier, for him: the starts a month he is asked for (the bar) and a regular starter's there, nil for
/// a reputation band.
public struct LeagueOption: Equatable, Sendable {
    public let league: LoanLeague
    public let startsNeeded: Double
    public let expectedStarts: Double?
}

/// A tier and its leagues that pass for him, England's first, then the file's order.
public struct TierOption: Equatable, Sendable {
    public let tier: Int
    public let options: [LeagueOption]
}

public enum StayReason: Equatable, Sendable {
    /// In the U18 squad at `age`, `LoanSaveRules.stayInTheU18sToAge` or under: the owner's save had him growing as fast
    /// there as on a loan with regular starts.
    case inTheU18s(age: Int)
    /// Every league where he would start is below his established level.
    case belowEstablished
    /// No league where he would start gives a regular starter the bar.
    case tooFewStarts
    /// No listed league is in the tiers where he would start.
    case noLeagueListed
}

public struct LoanOutAdvice: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let ability: Int
    public let positionsText: String
    public let loanHimOut: Bool
    public let optimal: TierOption?
    public let minimum: TierOption?
    public let stretchTier: Int?
    public let englandOnly: Bool
    public let projectedFirstAt: SlotID?
    public let homeGrown: HomeGrownReading
    public let established: LoanLeague?
    /// An entry naming a league the table no longer holds.
    public let establishedUnlisted: String?
    public let renewFirst: Bool
    public let stayReason: StayReason?
    public let judgement: LoanJudgement
    /// His growth has stalled (`LoanOutProspect.isStalled`): the advice says how rarely a loan restarted such a player.
    public let isStalled: Bool
    public let basis: Evidence
    /// He is grown for a sale (`LoanOutProspect.growingToSell`), not to come back: the heading says so.
    public var growingToSell = false
}

public enum NotConsideredReason: Equatable, Sendable {
    /// Older than the oldest age the advice considers, given (`LoanOutRules.considerToAge`).
    case tooOld(consideredToAge: Int)
    /// His current ability has reached his potential: a loan cannot grow him, at any age.
    case atPotential
    /// His prospect is not worth developing here (`LoanOutProspect.worthDeveloping` false) and he is not growing to sell
    /// (`growingToSell` false): a loan is advised only to develop a player the club wants back, since a loan does not
    /// raise a player's value (the owner's decision of 13 December 2026,
    /// docs/superpowers/specs/2026-12-13-fm27-no-loans-for-value-design.md), or to grow one for a sale (15 December
    /// 2026, docs/superpowers/specs/2026-12-15-fm27-growing-to-sell-design.md). Checked last.
    case notWorthDeveloping
    case firstChoice(SlotID), neededAsCover(SlotID)
    /// Second choice at a slot where cover is thin, though he does not count as cover there himself.
    case nextWhereThin(SlotID)
    case gettingMatches
    /// On a youth contract and younger than the age given, from which one can be loaned out (`Removal.youthContractLoanBar`).
    case youthContract(loanFromAge: Int)
    /// Player Removal advises moving him on.
    case advisedToLeave
}

public enum LoanOutPlacement: Equatable, Sendable {
    case notConsidered(NotConsideredReason)
    case advice(LoanOutAdvice)
}

public enum LoanCheckState: Equatable, Sendable { case onCourse, behind, tooSoon, noStats }

/// When a loan behind its starts can be recalled.
public enum RecallTiming: Equatable, Sendable {
    /// A window is open now, until this day.
    case openUntil(Day)
    /// The next window opens on this day.
    case opensOn(Day)
    /// No window opens before the loan ends.
    case noWindowBeforeLoanEnds
}

/// Another player on loan at the same club who is comfortable at a position he is too.
public struct SharedLoanPlace: Equatable, Sendable {
    public let name: String
    /// The positions both are comfortable at, in `Position.allCases` order.
    public let positions: [Position]

    public init(name: String, positions: [Position]) {
        self.name = name
        self.positions = positions
    }
}

/// A loan running: his starts at the loan club this season against what he needed by now.
public struct LoanCheck: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let club: String
    public let league: LoanLeague?
    public let leagueUnlisted: String?
    /// No league set (or one no longer listed): the bar is the same, and a season there cannot establish him.
    public let leagueAssumed: Bool
    /// The loan club's league is below the level he is established at, for a player still developing. Never on
    /// playing time.
    public let belowEstablished: Bool
    public let starts: Int?
    /// Starts a month: the bar, `LoanOutRules.startsAMonth`.
    public let needed: Double
    public let judgement: LoanJudgement
    public let began: Day
    /// The loan was running at the first import that showed it: counted from the season's start.
    public let beganAssumed: Bool
    /// Months of the season counted.
    public let seasonMonths: Int
    public let state: LoanCheckState
    /// When he can be recalled; set only when he is behind.
    public let recall: RecallTiming?
    /// Other loanees at the same club who play a position he does; set by the report, which knows every loanee.
    public var sharedWith: [SharedLoanPlace] = []

    public var neededByNow: Int { Int((needed * Double(seasonMonths)).rounded(.up)) }
}

public struct NotConsidered: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let reason: NotConsideredReason
}

/// The Loans advice for the squad.
public struct LoanOutReport: Equatable, Sendable {
    public let loanOut: [LoanOutAdvice]
    public let betterStaying: [LoanOutAdvice]
    public let outOnLoan: [LoanCheck]
    public let notConsidered: [NotConsidered]
    /// The club's own league, when Settings names one the table holds.
    public let clubLeague: LoanLeague?
    /// As Settings gives it, for the line when the table does not hold it.
    public let clubLeagueName: String?

    public init(loanOut: [LoanOutAdvice], betterStaying: [LoanOutAdvice], outOnLoan: [LoanCheck],
                notConsidered: [NotConsidered], clubLeague: LoanLeague?, clubLeagueName: String?) {
        self.loanOut = loanOut
        self.betterStaying = betterStaying
        self.outOnLoan = outOnLoan
        self.notConsidered = notConsidered
        self.clubLeague = clubLeague
        self.clubLeagueName = clubLeagueName
    }

    public static let empty = LoanOutReport(loanOut: [], betterStaying: [], outOnLoan: [], notConsidered: [],
                                            clubLeague: nil, clubLeagueName: nil)
}

/// Which young players to loan out, to which tier of league, and how the loans running are going
/// (docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md, section 6).
public enum LoanOut {
    /// Where a player of the club's own, here and not on loan, stands. It reads none of his attributes (the youth floor
    /// that read his Professionalism went with the match-points arithmetic), so it cannot fail.
    public static func placement(for player: Player, prospect: LoanOutProspect, gettingMatches: Bool,
                                 firstChoiceAt: SlotID?, neededAt: SlotID?, nextWhereThin: SlotID? = nil, inputs: LoanOutInputs, asOf: Day, rules: LoanOutRules,
                                 renewAtMonthsOrFewer: Int) -> LoanOutPlacement {
        if player.age > rules.considerToAge.value {
            return .notConsidered(.tooOld(consideredToAge: rules.considerToAge.value))
        }
        if let fromAge = Removal.youthContractLoanBar(player, rules: rules) {
            return .notConsidered(.youthContract(loanFromAge: fromAge))
        }
        if let firstChoiceAt { return .notConsidered(.firstChoice(firstChoiceAt)) }
        if let neededAt { return .notConsidered(.neededAsCover(neededAt)) }
        if let nextWhereThin { return .notConsidered(.nextWhereThin(nextWhereThin)) }
        if gettingMatches { return .notConsidered(.gettingMatches) }
        if player.currentAbility >= player.potentialAbility { return .notConsidered(.atPotential) }
        if !prospect.worthDeveloping && !prospect.growingToSell { return .notConsidered(.notWorthDeveloping) }
        let entry = inputs.entries[player.id] ?? LoanOutEntry()
        var established: LoanLeague?
        var establishedUnlisted: String?
        if let name = entry.establishedLeague {
            established = inputs.leagues.league(named: name)
            if established == nil { establishedUnlisted = name }
        }
        let homeGrown = homeGrown(joined: player.extras["JoinedClubDate"], age: player.age, asOf: asOf,
                                  rule: rules.homeGrown.value)
        let projected = prospect.couldPassFirstAt
        let englandOnly = projected != nil && homeGrown != .yes

        let judgement = judgement(growth: prospect.nextSeasonGrowth, rules: rules)
        let tiers = rules.tiers.value
        let comfortable = LoanTiers.comfortableTier(ability: player.currentAbility, rules: tiers)
        let last = tiers.tierMinimumLevel.count
        let candidates = [comfortable, min(last, comfortable + 1)]
        let bar = rules.startsAMonth.value
        func leagues(in tier: Int) -> [LoanLeague] {
            let all = tier == last ? [tiers.belowNationalLeague]
                : inputs.leagues.leagues.filter { LoanTiers.tiersOffered($0, rules: tiers).contains(tier) }
            let allowed = englandOnly ? all.filter { $0.nation == "England" } : all
            return allowed.filter { $0.nation == "England" } + allowed.filter { $0.nation != "England" }
        }
        /// Below his established level, for a player still developing; that level does not count on playing time.
        func isBelowEstablished(_ league: LoanLeague) -> Bool {
            guard case .developing = judgement, let level = established?.level else { return false }
            return league.level < level
        }
        func option(_ tier: Int) -> TierOption? {
            let passing = leagues(in: tier).filter { !isBelowEstablished($0) }.compactMap { league -> LeagueOption? in
                // A band is offered with no starts figure: its leagues' games are not known, and the lines say what to
                // look for.
                guard let expected = LoanTiers.expectedStarts(league: league, rules: rules) else {
                    return LeagueOption(league: league, startsNeeded: bar, expectedStarts: nil)
                }
                // A league at the bar exactly (30 games in 8 months) is offered, whatever the last digit of the product.
                return expected + startsNoise >= bar
                    ? LeagueOption(league: league, startsNeeded: bar, expectedStarts: expected) : nil
            }
            return passing.isEmpty ? nil : TierOption(tier: tier, options: passing)
        }
        // The owner's save: at 17 the U18s grew a player as fast as a loan with regular starts, and faster than one
        // without, so he is better staying there whatever the leagues offer.
        let inTheU18s = player.squad == .u18 && player.age <= rules.save.value.stayInTheU18sToAge
        let optimal = inTheU18s ? nil : option(candidates[0])
        var minimum = inTheU18s ? nil : (candidates[1] == candidates[0] ? optimal : option(candidates[1]))
        if minimum == nil && optimal != nil { minimum = optimal }
        let loanHimOut = optimal != nil || minimum != nil

        var stayReason: StayReason?
        if !loanHimOut {
            let candidateLeagues = candidates.flatMap(leagues(in:))
            let atHisLevel = candidateLeagues.filter { !isBelowEstablished($0) }
            if inTheU18s {
                stayReason = .inTheU18s(age: player.age)
            } else if candidateLeagues.isEmpty {
                stayReason = .noLeagueListed
            } else if atHisLevel.isEmpty {
                stayReason = .belowEstablished
            } else {
                stayReason = .tooFewStarts
            }
        }

        var advice = LoanOutAdvice(
            player: player.id, name: player.name, age: player.age, ability: player.currentAbility,
            positionsText: player.positionsText, loanHimOut: loanHimOut,
            optimal: optimal, minimum: minimum, stretchTier: comfortable > 1 ? comfortable - 1 : nil,
            englandOnly: englandOnly, projectedFirstAt: englandOnly ? projected : nil, homeGrown: homeGrown,
            established: established, establishedUnlisted: establishedUnlisted,
            renewFirst: loanHimOut && (player.monthsLeft.map { $0 <= renewAtMonthsOrFewer } ?? true),
            stayReason: stayReason, judgement: judgement, isStalled: prospect.isStalled,
            basis: Evidence.weakest(rules.all.map(\.evidence))!)
        advice.growingToSell = prospect.growingToSell
        return .advice(advice)
    }

    /// His growth over the next season as the loan advice reads it, for `judgement(growth:rules:)`: his outlook's
    /// estimate when he has one, else his reach estimate when he is `considerToAge` or younger, else 0 (a player too
    /// old to be considered is turned away before his growth is read). Player Removal and the Loan fit tab both use
    /// it, so their judgements never differ for a player the advice considers. A loan already running is judged from
    /// his reach estimate at any age (`Removal.report`), so past `considerToAge` the Loan fit tab judges him on
    /// playing time where the running check may take him as still developing; both ask the same starts. Throws what `Reach.estimate` throws.
    public static func nextSeasonGrowth(for player: Player, outlook: Outlook?, parameters: EngineParameters,
                                        growth: GrowthContext) throws -> Double {
        if let outlook { return outlook.estimate.nextSeasonGrowth }
        guard player.age <= parameters.loanOutRules.value.considerToAge.value else { return 0 }
        return try Reach.estimate(for: player, parameters: parameters, growth: growth).nextSeasonGrowth
    }

    /// Rounding noise in a regular starter's starts a month (a share times games over months).
    static let startsNoise = 1e-9

    /// Rounding noise in a growth figure (the ceiling is a product of fractions): the judgement and its line both allow
    /// it, so a growth that reads "5.0" is never judged under 5.
    static let growthNoise = 1e-9

    /// Still developing when his growth over the next season reaches `developingGrowthFrom`, on playing time under it.
    public static func judgement(growth: Double, rules: LoanOutRules) -> LoanJudgement {
        growth + growthNoise >= rules.developingGrowthFrom.value
            ? .developing(growth: growth) : .playingTime(growth: growth)
    }

    /// How a loan running is going, judged as `judgement(growth:rules:)` says for his growth over the next season.
    public static func check(for player: Player, inputs: LoanOutInputs, asOf: Day, rules: LoanOutRules,
                             nextSeasonGrowth: Double) -> LoanCheck {
        let club = player.loanedTo ?? ""
        let entry = inputs.entries[player.id] ?? LoanOutEntry()
        var league: LoanLeague?
        var unlisted: String?
        if let name = entry.loanLeague {
            league = inputs.leagues.league(named: name)
            if league == nil { unlisted = name }
        }
        let established = entry.establishedLeague.flatMap { inputs.leagues.league(named: $0) }?.level
        let judgement = judgement(growth: nextSeasonGrowth, rules: rules)
        // The same bar in every league, so a loan whose league is not set is measured as any other.
        let needed = startsAsked(rules: rules)
        let belowEstablished: Bool = switch judgement {
        case .developing: league.flatMap { league in established.map { league.level < $0 } } ?? false
        case .playingTime: false
        }
        let seasonStart = seasonStart(of: asOf)
        let seen = entry.loanClub == club ? entry.loanSeen : nil
        let began = max(seen ?? seasonStart, seasonStart)
        var months = 0
        while months < rules.seasonMonths.value, began.adding(months: months + 1) <= asOf { months += 1 }
        let startsText = player.extras["StatsContainer.OverallClub.Starts"]?.trimmingCharacters(in: .whitespaces) ?? ""
        let starts = Int(startsText)
        let byNow = Int((needed * Double(months)).rounded(.up))
        let state: LoanCheckState = months < 1 ? .tooSoon
            : starts == nil ? .noStats
            : starts! >= byNow ? .onCourse : .behind
        return LoanCheck(player: player.id, name: player.name, age: player.age, club: club, league: league,
                         leagueUnlisted: unlisted, leagueAssumed: league == nil, belowEstablished: belowEstablished,
                         starts: starts, needed: needed, judgement: judgement, began: began, beganAssumed: seen == nil, seasonMonths: months,
                         state: state, recall: state == .behind ? recallTiming(on: asOf, rules: rules.recall.value) : nil)
    }

    /// The starts a month every loan asks of him, in every league and whatever his established level
    /// (`LoanOutRules.startsAMonth`). `check`, the advice's leagues and the Loan fit tab all use it, so they never differ.
    public static func startsAsked(rules: LoanOutRules) -> Double { rules.startsAMonth.value }

    /// The other loanees at his loan club (by normalised name) sharing at least one position both are comfortable at
    /// (familiarity at `outOfPositionBelow` or more), ordered by name. Throws `RatingError.missingFamiliarity`.
    public static func sharedPlaces(for player: Player, among loanees: [Player],
                                    parameters: EngineParameters) throws -> [SharedLoanPlace] {
        let club = PlayerID.normalise(player.loanedTo ?? "")
        let bar = parameters.outOfPositionBelow.value
        func comfortable(_ one: Player) throws -> [Position] {
            try Position.allCases.filter { position in
                guard let familiarity = one.familiarity[position] else {
                    throw RatingError.missingFamiliarity(player: one.name, position: position)
                }
                return familiarity >= bar
            }
        }
        let mine = Set(try comfortable(player))
        var places: [SharedLoanPlace] = []
        for other in loanees where other.id != player.id {
            guard let otherClub = other.loanedTo, PlayerID.normalise(otherClub) == club else { continue }
            let both = try comfortable(other).filter { mine.contains($0) }
            if !both.isEmpty { places.append(SharedLoanPlace(name: other.name, positions: both)) }
        }
        return places.sorted { $0.name != $1.name ? $0.name < $1.name : $0.positions.count < $1.positions.count }
    }

    /// Whether a window is open on `day`, and when it closes; otherwise the next window that opens and closes before the
    /// loan ends, on the season's `loanEnds` day; otherwise none.
    public static func recallTiming(on day: Day, rules: RecallRules) -> RecallTiming {
        let season = Season(containing: day).startYear
        let endYear = rules.loanEndsMonth >= 7 ? season : season + 1
        guard let loanEnds = Day(year: endYear, month: rules.loanEndsMonth, day: rules.loanEndsDay) else {
            return .noWindowBeforeLoanEnds
        }
        var next: Day?
        for year in (season - 1)...(season + 1) {
            for window in rules.windows {
                let closesYear = window.closesMonth < window.opensMonth ? year + 1 : year
                guard let opens = Day(year: year, month: window.opensMonth, day: window.opensDay),
                      let closes = Day(year: closesYear, month: window.closesMonth, day: window.closesDay),
                      closes <= loanEnds else { continue }
                if opens <= day, day <= closes { return .openUntil(closes) }
                if opens > day, next.map({ opens < $0 }) ?? true { next = opens }
            }
        }
        return next.map { .opensOn($0) } ?? .noWindowBeforeLoanEnds
    }

    /// The entries after an import on `today` of `players` (the squad imported), against `previous` (every player held
    /// before it) and whether this squad had been imported before: a player out on loan at a club his entry does not
    /// name is at that club from now (its league cleared), seen today when the loan is new, and with no day (counted from
    /// the season's start) when it was already running: shown so in `previous`, or in a squad imported for the first
    /// time; one no longer on loan has his loan cleared; a player of the
    /// club's own here, or one out on loan at a club whose league the owner has set for the season (`loanLeagues`, by
    /// player, as the app's club leagues give it), with the `established` rule's starts or its minutes this season there
    /// (FMRTE's `StatsContainer.OverallClub.Starts` and `.Minutes`, cup games included; a figure that is blank or not
    /// imported counts as none, and its count of appearances, which a minute from the bench adds to, is not read) is
    /// established at the club's league when that is above his entry's level, and never lowered. Nothing is set from appearances when the club's league is not in
    /// `leagues`. Entries of players in no squad are kept; an entry left empty is dropped.
    public static func updatedEntries(_ entries: [PlayerID: LoanOutEntry], players: [Player], previous: [Player],
                                      squadWasHeld: Bool, ownClub: String?, clubLeague: String?,
                                      loanLeagues: [PlayerID: String],
                                      leagues: LoanLeagueCatalog, today: Day,
                                      parameters: EngineParameters) -> [PlayerID: LoanOutEntry] {
        var updated = entries
        let before = Dictionary(previous.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let club = clubLeague.flatMap { leagues.league(named: $0) }
        let needed = parameters.loanOutRules.value.established.value
        /// Raises his established league to `league` when he has the starts or the minutes there and it is above his own.
        func establish(_ entry: inout LoanOutEntry, at league: LoanLeague?, _ player: Player) {
            let starts = LoanRecord.statistic(player.extras["StatsContainer.OverallClub.Starts"]) ?? 0
            let minutes = LoanRecord.statistic(player.extras["StatsContainer.OverallClub.Minutes"]) ?? 0
            guard let league, starts >= needed.starts || minutes >= needed.minutes else { return }
            let current = entry.establishedLeague.flatMap { leagues.league(named: $0) }?.level ?? 0
            if league.level > current { entry.establishedLeague = league.name }
        }
        for player in players {
            var entry = updated[player.id] ?? LoanOutEntry()
            switch LoanStatus.of(player, ownClub: ownClub) {
            case .loanedOut:
                if entry.loanClub != player.loanedTo {
                    let running = before[player.id].map { $0.loanedTo == player.loanedTo } ?? !squadWasHeld
                    entry.loanClub = player.loanedTo
                    entry.loanSeen = running ? nil : today
                    entry.loanLeague = nil
                }
                // His starts and minutes are his loan club's (FMRTE's counts start again at each club: the owner's imports
                // show a player's 11 appearances at home blank on the first day of his loan and 1 after his first game
                // there), so they establish him at its league for the season, when the owner has set it (`loanLeagues`).
                establish(&entry, at: loanLeagues[player.id].flatMap { leagues.league(named: $0) }, player)
            case .own:
                entry.loanClub = nil
                entry.loanSeen = nil
                entry.loanLeague = nil
                establish(&entry, at: club, player)
            case .loanedIn:
                continue
            }
            updated[player.id] = entry == LoanOutEntry() ? nil : entry
        }
        return updated
    }

    /// 1 August of the season `day` is in: this year's from July, last year's before.
    static func seasonStart(of day: Day) -> Day { Season(containing: day).start }

    /// Whether he is home-grown at the club: `rule.seasons` whole years there before `rule.beforeAge`, from FMRTE's
    /// join date (month/day/year) and his age today; unknown when the date is missing or does not read.
    public static func homeGrown(joined: String?, age: Int, asOf: Day, rule: HomeGrownRule) -> HomeGrownReading {
        guard let date = Day(fmrteDate: joined), date <= asOf else { return .unknown }
        var years = 0
        while date.adding(months: 12 * (years + 1)) <= asOf { years += 1 }
        let before = max(0, years - max(0, age - rule.beforeAge))
        return before >= rule.seasons ? .yes : .no(yearsBefore21: before)
    }
}
