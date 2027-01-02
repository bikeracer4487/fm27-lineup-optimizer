import Foundation

/// What the app has recorded, and the owner set, for one player of his own out on loan.
/// A file saved before 14 December 2026 may also hold `fullGames`, and one before 15 December 2026 `establishedLeague`,
/// which the advice no longer reads (the established level went with P51): both are passed over when read and not
/// written back.
public struct LoanOutEntry: Equatable, Codable, Sendable {
    /// The club the app first saw him on loan at, and the day.
    public var loanClub: String?
    public var loanSeen: Day?
    /// The league of his loan club, as the owner set it.
    public var loanLeague: String?

    public init(loanClub: String? = nil, loanSeen: Day? = nil, loanLeague: String? = nil) {
        self.loanClub = loanClub
        self.loanSeen = loanSeen
        self.loanLeague = loanLeague
    }
}

/// What the Loans advice is handed beyond the squads.
public struct LoanOutInputs: Equatable, Sendable {
    public var entries: [PlayerID: LoanOutEntry]
    public var leagues: LoanLeagueCatalog
    /// The club's confirmed lineups and the fixtures among them that are friendlies: his starts here last season, read
    /// before a new season begins, for staying set against a loan (`LoanOut.stayingAgainstLoan`).
    public var history: StartHistory
    public var friendlies: Set<FixtureID>
    /// Each player's fitness readings and the owner's club: the matches of last season he was injured or away on loan
    /// for are left out of his starts here (`LoanCandidates.homeStarts`).
    public var readings: [PlayerID: [FitnessReading]]
    public var ownClub: String?
    /// The days the imports showed each player at each age, for his birthday (`AgeSightings`).
    public var ages: [PlayerID: AgeSightings]

    public init(entries: [PlayerID: LoanOutEntry], leagues: LoanLeagueCatalog, history: StartHistory = StartHistory([]),
                friendlies: Set<FixtureID> = [], readings: [PlayerID: [FitnessReading]] = [:], ownClub: String? = nil,
                ages: [PlayerID: AgeSightings] = [:]) {
        self.entries = entries
        self.leagues = leagues
        self.history = history
        self.friendlies = friendlies
        self.readings = readings
        self.ownClub = ownClub
        self.ages = ages
    }

    /// No entries, the bundled leagues (none if they cannot be read).
    public static var none: LoanOutInputs {
        LoanOutInputs(entries: [:], leagues: (try? LoanLeagueCatalog.bundled()) ?? .empty)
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
    /// His growth has stalled, as his outlook's estimate reads it (`ReachEstimate.stall`).
    public let isStalled: Bool
    /// Not worth developing here but growing enough to be grown for a sale (`Removal.isGrowingToSell`): considered as
    /// a player worth developing is, under his own heading.
    public let growingToSell: Bool
    /// Stalled and given one more loan (`LastLoan`): considered as a player growing to sell is. The day he must have
    /// grown by.
    public var lastLoanBy: Day? = nil
    /// His slot in the squad plan's first eleven one season on (`Outlook.plannedFirstAt`): he stays at home to play.
    public var plannedFirstAt: SlotID? = nil

    public init(worthDeveloping: Bool, couldPassFirstAt: SlotID?, isStalled: Bool = false,
                growingToSell: Bool = false) {
        self.worthDeveloping = worthDeveloping
        self.couldPassFirstAt = couldPassFirstAt
        self.isStalled = isStalled
        self.growingToSell = growingToSell
    }

    /// From his outlook (`Development.outlooks`), his stall with it and whether he is growing to sell by `rules`; with
    /// none, not worth developing.
    public init(outlook: Outlook?, rules: LoanOutRules) {
        guard let outlook else {
            self.init(worthDeveloping: false, couldPassFirstAt: nil)
            return
        }
        self.init(worthDeveloping: Removal.isWorthDeveloping(outlook),
                  couldPassFirstAt: outlook.level == .couldPassFirst ? outlook.best?.slot : nil,
                  isStalled: outlook.estimate.stall != nil,
                  growingToSell: Removal.isGrowingToSell(outlook, rules: rules))
        plannedFirstAt = outlook.plannedFirstAt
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
    /// No league where he would start gives a regular starter the bar.
    case tooFewStarts
    /// In the squad plan's first eleven one season on, at `slot` (`LoanOutProspect.plannedFirstAt`): kept to play here,
    /// whatever the leagues offer (the owner's decision of 31 December 2026,
    /// docs/superpowers/specs/2026-12-31-fm27-stay-for-the-plan-design.md).
    case inThePlan(slot: SlotID)
    /// Staying is likely to grow him as much as the better of the leagues he would be aimed at, or more, by the growth
    /// estimate: `staying` at his `startsHere` a month (`lastSeason`'s, before a new season begins) against `loan` as a
    /// regular starter in `league`, over the same months (1 January 2027).
    case growsMoreHere(staying: Double, loan: Double, startsHere: Double, lastSeason: Bool, league: LoanLeague)
}

public struct LoanOutAdvice: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let ability: Int
    public let positionsText: String
    public let loanHimOut: Bool
    /// The tier of the league the game names for his current ability (`LoanOutRules.gameLeagues`).
    public let ownTier: Int
    /// The tier a loan is aimed at: the league above his own from the National League up (`LoanTiers.aimAndFallback`).
    public let aim: TierOption?
    /// His own tier, or the one below at the top and at the lowest league the game names; nil when it is the aim's.
    public let fallback: TierOption?
    public let englandOnly: Bool
    public let projectedFirstAt: SlotID?
    public let homeGrown: HomeGrownReading
    public let renewFirst: Bool
    public let stayReason: StayReason?
    /// His growth has stalled (`LoanOutProspect.isStalled`): the advice says how rarely a loan restarted such a player.
    public let isStalled: Bool
    public let basis: Evidence
    /// He is grown for a sale (`LoanOutProspect.growingToSell`), not to come back: the heading says so.
    public var growingToSell = false
    /// The loan is a stalled player's last (`LoanOutProspect.lastLoanBy`): the day he must have grown by, or be sold.
    public var lastLoanBy: Day? = nil
    /// Staying set against the loan, when that decided or qualified the advice: he stays because staying is ahead by
    /// more than `levelWithin` (`stayReason` is `.growsMoreHere`), or a loan is offered with the two within it of each
    /// other, which the lines call about level. Nil when the loan is ahead by more, or nothing was compared.
    public var stayOrLoan: StayOrLoan? = nil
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

/// Staying set against a loan by the growth estimate (`LoanOut.stayingAgainstLoan`): what each is likely to add over
/// the same months, his starts here, the league the loan is judged in, and, for a player of 17 in the youth `squad`
/// he is in, how its worth to him was counted.
public struct StayOrLoan: Equatable, Sendable {
    public let staying: Double
    public let loan: Double
    public let starts: HomeStarts
    public let league: LoanLeague
    public let young: YoungAtHome?
    public let squad: Squad

    public init(staying: Double, loan: Double, starts: HomeStarts, league: LoanLeague, young: YoungAtHome?, squad: Squad) {
        self.staying = staying; self.loan = loan; self.starts = starts; self.league = league; self.young = young
        self.squad = squad
    }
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

/// A loan whose player has gone `GrowthRules.flatSpellDays` or more days of play without a rise in ability: a mark on
/// his loan, whatever his starts say.
public struct LoanFlatSpell: Equatable, Sendable {
    public let since: Day
    public let days: Int
    /// What he is likely to gain by the end of the months loans are measured over, never above his room.
    public let likelyMore: Double
    public let recall: RecallTiming
    /// The day that ends the months loans are measured over, which `likelyMore` runs to; nil once it has passed, when
    /// nothing more is forecast.
    public let likelyBy: Day?

    public init(since: Day, days: Int, likelyMore: Double, recall: RecallTiming, likelyBy: Day?) {
        self.since = since; self.days = days; self.likelyMore = likelyMore; self.recall = recall
        self.likelyBy = likelyBy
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
    /// No league set (or one no longer listed): the bar is the same.
    public let leagueAssumed: Bool
    public let starts: Int?
    /// Starts a month: the bar, `LoanOutRules.startsAMonth`.
    public let needed: Double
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
    /// He would make an eleven here and get his games: recall him (`LoanOut.recalls`, 16 December 2026). Set by the
    /// report from the recalls its caller worked out.
    public var recallToSquad: LoanRecall? = nil
    /// He has not risen in ability for two months of play or more (`LoanOut.flatSpell`, 1 January 2027). Set by the
    /// report from its growth context.
    public var flat: LoanFlatSpell? = nil

    public var neededByNow: Int { Int((needed * Double(seasonMonths)).rounded(.up)) }
}

/// The eleven a player out on loan would make, put back into the squad.
public enum RecallEleven: String, Sendable { case first, second }

/// A player out on loan to recall: he would make the first eleven at `slot`, or hold a real second-eleven place there
/// whose player now (`incumbent`) gets his matches here; with when he can be recalled.
public struct LoanRecall: Equatable, Sendable {
    public let slot: SlotID
    public let eleven: RecallEleven
    /// The second-eleven player at the slot in the elevens without him; nil for a first-eleven place.
    public let incumbent: String?
    public let timing: RecallTiming

    public init(slot: SlotID, eleven: RecallEleven, incumbent: String?, timing: RecallTiming) {
        self.slot = slot; self.eleven = eleven; self.incumbent = incumbent; self.timing = timing
    }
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

    public init(loanOut: [LoanOutAdvice], betterStaying: [LoanOutAdvice], outOnLoan: [LoanCheck],
                notConsidered: [NotConsidered]) {
        self.loanOut = loanOut
        self.betterStaying = betterStaying
        self.outOnLoan = outOnLoan
        self.notConsidered = notConsidered
    }

    public static let empty = LoanOutReport(loanOut: [], betterStaying: [], outOnLoan: [], notConsidered: [])
}

/// Which young players to loan out, to which tier of league, and how the loans running are going
/// (docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md, section 6).
public enum LoanOut {
    /// Where a player of the club's own, here and not on loan, stands. Of his attributes it reads Professionalism alone,
    /// for a player it would offer a league, in the growth it sets that league against staying by
    /// (`stayingAgainstLoan`), and throws `RatingError.missingAttribute` for one without it. Advice is placed
    /// by the league the game names for his current ability (`LoanOutRules.gameLeagues`): aimed a league above it, with
    /// his own as the fallback (docs/superpowers/specs/2026-12-15-fm27-loans-by-the-games-lines-design.md). Throws
    /// what `LoanTiers.spans(in:rules:)` throws when the table lacks a tier's league or its reputations are out of order.
    public static func placement(for player: Player, prospect: LoanOutProspect, gettingMatches: Bool,
                                 firstChoiceAt: SlotID?, neededAt: SlotID?, nextWhereThin: SlotID? = nil, inputs: LoanOutInputs, asOf: Day, rules: LoanOutRules,
                                 renewAtMonthsOrFewer: Int) throws -> LoanOutPlacement {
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
        if !prospect.worthDeveloping && !prospect.growingToSell && prospect.lastLoanBy == nil
            && prospect.plannedFirstAt == nil { return .notConsidered(.notWorthDeveloping) }
        let homeGrown = homeGrown(joined: player.extras["JoinedClubDate"], age: player.age, asOf: asOf,
                                  rule: rules.homeGrown.value)
        let projected = prospect.couldPassFirstAt
        let englandOnly = projected != nil && homeGrown != .yes

        let tiers = rules.tiers.value
        let spans = try LoanTiers.spans(in: inputs.leagues, rules: tiers)
        let lines = rules.gameLeagues.value
        let ownTier = LoanTiers.ownTier(ability: player.currentAbility, lines: lines)
        let (aimTier, fallbackTier) = LoanTiers.aimAndFallback(ownTier: ownTier, lines: lines, tierCount: spans.count)
        let bar = rules.startsAMonth.value
        // An English league is in its own tier by name, whatever its figure (Enterprise North and South set apart stay
        // together); a band in every tier its range reaches into.
        let tierOfLeague = Dictionary(tiers.tierLeagues.enumerated().flatMap { index, names in names.map { ($0, index + 1) } },
                                      uniquingKeysWith: { first, _ in first })
        func leagues(in tier: Int) -> [LoanLeague] {
            let all = inputs.leagues.leagues.filter { league in
                league.isBand ? LoanTiers.tiersOffered(league, spans: spans).contains(tier) : tierOfLeague[league.name] == tier
            }
            let allowed = englandOnly ? all.filter { $0.nation == "England" } : all
            return allowed.filter { $0.nation == "England" } + allowed.filter { $0.nation != "England" }
        }
        func option(_ tier: Int) -> TierOption? {
            let passing = leagues(in: tier).compactMap { league -> LeagueOption? in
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
        // In the squad plan's first eleven a season on he stays to play, before any other reason to stay: the plan
        // has him learning a place a loan club would not train, and the save had first-team starts at home growing a
        // player as much as a loan.
        let planned = prospect.plannedFirstAt
        let stays = inTheU18s || planned != nil
        var aim = stays ? nil : option(aimTier)
        var fallback = stays || fallbackTier == aimTier ? nil : option(fallbackTier)
        // A league passes the bar of starts, but would he grow more there than here? Until 1 January 2027 nothing on
        // this tab asked: a player who started over three matches a month at home was sent out for the same starts.
        // Staying keeps him only when it is ahead by more than a point (`levelWithin`: the owner's choice of 1 January
        // 2027; the estimate is not good to less). Within a point either way the loan is still offered and the advice
        // says the two are about level: the choice is his.
        var growsMoreHere: StayReason?
        var stayOrLoan: StayOrLoan?
        if let found = try stayingAgainstLoan(player, aim: aim, fallback: fallback, asOf: asOf, inputs: inputs, rules: rules) {
            let margin = rules.growth.value.levelWithin + growthNoise
            if found.staying - found.loan > margin {
                growsMoreHere = .growsMoreHere(staying: found.staying, loan: found.loan, startsHere: found.starts.aMonth,
                                               lastSeason: found.starts.fromLastSeason, league: found.league)
                stayOrLoan = found
                aim = nil
                fallback = nil
            } else if found.loan - found.staying <= margin {
                stayOrLoan = found
            }
        }
        let loanHimOut = aim != nil || fallback != nil
        // Every tier holds its English league, so with no option left he stays for want of starts.
        let stayReason: StayReason? = loanHimOut ? nil
            : planned.map { .inThePlan(slot: $0) } ?? (inTheU18s ? .inTheU18s(age: player.age) : growsMoreHere ?? .tooFewStarts)

        var advice = LoanOutAdvice(
            player: player.id, name: player.name, age: player.age, ability: player.currentAbility,
            positionsText: player.positionsText, loanHimOut: loanHimOut,
            ownTier: ownTier, aim: aim, fallback: fallback,
            englandOnly: englandOnly, projectedFirstAt: englandOnly ? projected : nil, homeGrown: homeGrown,
            renewFirst: loanHimOut && (player.monthsLeft.map { $0 <= renewAtMonthsOrFewer } ?? true),
            stayReason: stayReason, isStalled: prospect.isStalled,
            basis: Evidence.weakest(rules.all.map(\.evidence))!)
        advice.growingToSell = planned == nil && (prospect.growingToSell || prospect.lastLoanBy != nil)
        advice.lastLoanBy = planned == nil ? prospect.lastLoanBy : nil
        advice.stayOrLoan = stayOrLoan
        return .advice(advice)
    }

    /// Rounding noise in a regular starter's starts a month (a share times games over months).
    static let startsNoise = 1e-9

    /// Rounding noise in a growth figure (the ceiling is a product of fractions): growing to sell allows it, so a growth
    /// that reads "5.0" is never taken as under 5.
    static let growthNoise = 1e-9

    /// How a loan running is going: his starts this season against the bar.
    public static func check(for player: Player, inputs: LoanOutInputs, asOf: Day, rules: LoanOutRules) -> LoanCheck {
        let club = player.loanedTo ?? ""
        let entry = inputs.entries[player.id] ?? LoanOutEntry()
        var league: LoanLeague?
        var unlisted: String?
        if let name = entry.loanLeague {
            league = inputs.leagues.league(named: name)
            if league == nil { unlisted = name }
        }
        // The same bar in every league, so a loan whose league is not set is measured as any other.
        let needed = startsAsked(rules: rules)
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
                         leagueUnlisted: unlisted, leagueAssumed: league == nil,
                         starts: starts, needed: needed, began: began, beganAssumed: seen == nil, seasonMonths: months,
                         state: state, recall: state == .behind ? recallTiming(on: asOf, rules: rules.recall.value) : nil)
    }

    /// Staying set against a loan by the growth estimate, for a player the leagues of `aim` and `fallback` would take;
    /// nil with neither. Both run over the same months: from the later of `asOf` and 1 August to the day loans are
    /// measured to (`LoanGrowthRules.measuredToMonth` and `measuredToDay`, 30 April) of the season in hand, or of the
    /// next once that day has passed. Staying is at his starts here (`LoanCandidates.homeStarts`) in the squad he is
    /// in, a youth squad's worth to a player of 17 counted to his 18th birthday (`LoanCandidates.grownAtHome`); the
    /// loan is the better of the two tiers', as a regular starter in the tier's first league with a figure for
    /// its starts (the bar, for a tier of reputation bands alone), and `league` is that league. May is left out of
    /// both: it grew players a little at home and a little less on loan. Throws `RatingError.missingAttribute` for a
    /// player without Professionalism.
    static func stayingAgainstLoan(_ player: Player, aim: TierOption?, fallback: TierOption?, asOf: Day,
                                   inputs: LoanOutInputs, rules: LoanOutRules) throws
        -> StayOrLoan? {
        let options = [aim, fallback].compactMap { $0 }
        guard !options.isEmpty else { return nil }
        let numbers = rules.growth.value
        let professionalism = try LoanCandidates.professionalism(of: player)
        func measuredTo(_ season: Season) -> Day {
            Day(year: season.startYear + 1, month: numbers.measuredToMonth, day: numbers.measuredToDay) ?? season.start
        }
        var season = Season(containing: asOf)
        // On the day itself nothing is left to compare: the season to come is.
        if asOf >= measuredTo(season) { season = Season(startYear: season.startYear + 1) }
        let months = Double(max(max(asOf, season.start).days(to: measuredTo(season)), 0)) / LoanGames.daysAMonth
        let home = LoanCandidates.homeStarts(player, asOf: asOf, history: inputs.history, friendlies: inputs.friendlies,
                                             readings: inputs.readings[player.id] ?? [], ownClub: inputs.ownClub, rules: numbers)
        let staying = LoanCandidates.grownAtHome(player, professionalism: professionalism, from: max(asOf, season.start),
                                                 months: months, startsAMonth: home.aMonth, ages: inputs.ages[player.id],
                                                 rules: rules)
        var best: (growth: Double, league: LoanLeague)?
        for option in options {
            guard let choice = option.options.first(where: { $0.expectedStarts != nil }) ?? option.options.first else { continue }
            let growth = LoanCandidates.growth(age: player.age, ability: player.currentAbility, potential: player.potentialAbility,
                                               professionalism: professionalism, tier: option.tier,
                                               startsAMonth: choice.expectedStarts ?? rules.startsAMonth.value, months: months,
                                               rules: rules).ability
            if best.map({ growth > $0.growth }) ?? true { best = (growth, choice.league) }
        }
        return best.map {
            StayOrLoan(staying: staying.ability, loan: $0.growth, starts: home, league: $0.league, young: staying.young,
                       squad: player.squad)
        }
    }

    /// The mark for a loan whose player, of `flatSpellToAge` or under and below his potential, has gone
    /// `flatSpellDays` or more days of play since the loan `began` without a rise: what he is likely to gain from `asOf` to the season's
    /// `flatSpellEndsDay` at the rate for a spell of that length, and when he can be recalled. Nil for anyone else.
    public static func flatSpell(for player: Player, spell: FlatSpell?, began: Day, asOf: Day, rules: LoanOutRules,
                                 growth: GrowthRules) -> LoanFlatSpell? {
        guard let spell, player.age <= growth.flatSpellToAge, player.currentAbility < player.potentialAbility else { return nil }
        // The mark is the loan's: the days of the spell before it began are not counted against it.
        let since = max(spell.since, began)
        let days = spell.days - growth.stallDaysCounted(from: spell.since, to: since)
        guard days >= growth.flatSpellDays,
              let rate = growth.flatSpellRates.last(where: { $0.fromDays <= days }) else { return nil }
        let season = Season(containing: asOf).startYear
        let ends = Day(year: season + 1, month: growth.flatSpellEndsMonth, day: growth.flatSpellEndsDay)
        let months = Double(max(ends.map { asOf.days(to: $0) } ?? 0, 0)) / LoanGames.daysAMonth
        return LoanFlatSpell(since: since, days: days,
                             likelyMore: min(rate.aMonth * months, Double(player.potentialAbility - player.currentAbility)),
                             recall: recallTiming(on: asOf, rules: rules.recall.value),
                             likelyBy: ends.flatMap { asOf <= $0 ? $0 : nil })
    }

    /// The players of the club's own out on loan to recall (16 December 2026, the owner: "Bring them back when they
    /// would make the Second XI and get enough games"): each put back alone into the elevens for `tactic` (injured
    /// players kept in, as the advisors read them), he is recalled with a first-eleven place, or with a second-eleven
    /// place within `depthCoverShare` of the slot's first choice whose second-eleven player in the elevens without him
    /// gets his matches here (`Development.matchesHere(...).isEnough`). An open second place recalls nobody. Throws what
    /// `SquadTiers.compute` and `Development.matchesHere` throw.
    /// `friendlies` are left out of the matches the holder's starts are counted over, as `matchesHere` leaves them.
    public static func recalls(tactic: Tactic, players: [Player], ownClub: String?, history: StartHistory,
                               readings: [PlayerID: [FitnessReading]] = [:], asOf: Day, catalog: RoleCatalog,
                               profile: RatingProfile, parameters: EngineParameters,
                               friendlies: Set<FixtureID> = []) throws -> [PlayerID: LoanRecall] {
        let loanees = players.sorted { $0.id.key < $1.id.key }.filter {
            if case .loanedOut = LoanStatus.of($0, ownClub: ownClub) { return true }
            return false
        }
        guard !loanees.isEmpty else { return [:] }
        let assignments = try tactic.assignments(catalog: catalog)
        // Everyone here is rated once; each loanee put back is rated alone and the elevens solved again.
        let rated = try RatedSquad(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                   profile: profile, parameters: parameters, ignoringInjuries: true)
        let without = rated.tiers()
        let byID = Dictionary(players.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let timing = recallTiming(on: asOf, rules: parameters.loanOutRules.value.recall.value)
        var found: [PlayerID: LoanRecall] = [:]
        for loanee in loanees {
            var back = loanee
            back.loanedTo = nil
            let with = try rated.adding(back).tiers()
            guard let (slot, tier) = with.slot(of: loanee.id) else { continue }
            if tier == 1 {
                found[loanee.id] = LoanRecall(slot: slot, eleven: .first, incumbent: nil, timing: timing)
                continue
            }
            guard let first = with.first[slot], let mine = with.ratings[loanee.id]?[slot],
                  let firstRating = with.ratings[first]?[slot],
                  Depth.isWithinCoverShare(rating: mine, firstChoiceRating: firstRating, parameters: parameters),
                  let holder = without.second[slot].flatMap({ byID[$0] }) else { continue }
            let here = try Development.matchesHere(for: holder, assignments: assignments, tiers: without, history: history,
                                                   readings: readings[holder.id] ?? [], asOf: asOf, ownClub: ownClub,
                                                   parameters: parameters, friendlies: friendlies)
            guard here.isEnough else { continue }
            found[loanee.id] = LoanRecall(slot: slot, eleven: .second, incumbent: holder.name, timing: timing)
        }
        return found
    }

    /// The starts a month every loan asks of him, in every league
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
    /// time; one no longer on loan has his loan cleared. No level is recorded since 15 December 2026 (P51). Entries of
    /// players in no squad are kept; an entry left empty is dropped.
    public static func updatedEntries(_ entries: [PlayerID: LoanOutEntry], players: [Player], previous: [Player],
                                      squadWasHeld: Bool, ownClub: String?, today: Day) -> [PlayerID: LoanOutEntry] {
        var updated = entries
        let before = Dictionary(previous.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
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
            case .own:
                entry.loanClub = nil
                entry.loanSeen = nil
                entry.loanLeague = nil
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
