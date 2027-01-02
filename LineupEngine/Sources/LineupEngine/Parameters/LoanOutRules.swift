import Foundation

/// The ages and the figure behind the sentences the owner's save gave the Loans advice (14 and 15 December 2026).
public struct LoanSaveRules: Equatable, Sendable {
    /// Up to this age a player in the U18 squad is better staying: he grew as fast there as on a loan with regular
    /// starts, and faster than on one without.
    public var stayInTheU18sToAge: Int
    /// Up to this age a loan behind its starts is said to have grown players less than staying did.
    public var fewStartsWorseToAge: Int
    /// The ages at which one or two first-team starts a month at home matched a loan with regular starts.
    public var firstTeamStartsFromAge: Int
    public var firstTeamStartsToAge: Int
    /// Ability a month by which a loan a league above the game's league for him beat one at it, for a player the game
    /// places in the National League or above: the Loans advice's line on why it aims a league up.
    public var leagueAboveGainPerMonth: Double
    /// Up to this age a player kept at home for the squad plan is asked `planStartsYoung` first-team starts a month:
    /// at 18 that many grew him more than a loan with regular starts, and one or two grew him less.
    public var planStartsYoungToAge: Int
    public var planStartsYoung: Int

    public init(stayInTheU18sToAge: Int, fewStartsWorseToAge: Int, firstTeamStartsFromAge: Int, firstTeamStartsToAge: Int,
                leagueAboveGainPerMonth: Double, planStartsYoungToAge: Int, planStartsYoung: Int) {
        self.stayInTheU18sToAge = stayInTheU18sToAge
        self.fewStartsWorseToAge = fewStartsWorseToAge
        self.firstTeamStartsFromAge = firstTeamStartsFromAge
        self.firstTeamStartsToAge = firstTeamStartsToAge
        self.leagueAboveGainPerMonth = leagueAboveGainPerMonth
        self.planStartsYoungToAge = planStartsYoungToAge
        self.planStartsYoung = planStartsYoung
    }
}

/// Where the game first names a league for a player's current ability: the coach report's line under Current Ability
/// ("Good Sky Bet League Two player"). A player of `minimumAbility` or more, and under the line above, is the game's
/// player of the league of `tier`, which the game calls `gameName`.
public struct GameLeagueLine: Equatable, Sendable {
    public var minimumAbility: Int
    public var tier: Int
    public var gameName: String

    public init(minimumAbility: Int, tier: Int, gameName: String) {
        self.minimumAbility = minimumAbility
        self.tier = tier
        self.gameName = gameName
    }
}

/// The tiers of league for a loan: one for each English league, strongest first, each by the names of its leagues
/// (Enterprise North and South share one). A tier's span of reputation, which places a band abroad, is drawn from its
/// leagues' reputations (`LoanTiers.spans(in:rules:)`).
public struct LoanTierRules: Equatable, Sendable {
    public var tierLeagues: [[String]]

    public init(tierLeagues: [[String]]) {
        self.tierLeagues = tierLeagues
    }
}

/// When a player is home-grown at his club: so many seasons there before an age.
public struct HomeGrownRule: Equatable, Sendable {
    public var seasons: Int
    public var beforeAge: Int

    public init(seasons: Int, beforeAge: Int) {
        self.seasons = seasons
        self.beforeAge = beforeAge
    }
}

/// The bands and groups of the Loan record: how a month's starts are banded, the groups of the home baseline, and the
/// fewest home months a group needs to give one.
public struct LoanRecordRules: Equatable, Sendable {
    /// From this many starts in a month: some playing time (fewer is none).
    public var someStartsFrom: Int
    /// From this many starts in a month: regular playing time.
    public var regularStartsFrom: Int
    /// The age groups at a month's start: up to each age in turn, then every age above the last.
    public var ageBandsUpTo: [Int]
    /// The groups of room below potential (potential less ability) at a month's start: each from its figure.
    public var roomBandsFrom: [Int]
    /// The calendar months of the off season (1 is January); the rest are in season.
    public var offSeasonMonths: [Int]
    /// The fewest home months a group needs to give a baseline.
    public var minimumHomeMonths: Int

    public init(someStartsFrom: Int, regularStartsFrom: Int, ageBandsUpTo: [Int], roomBandsFrom: [Int],
                offSeasonMonths: [Int], minimumHomeMonths: Int) {
        self.someStartsFrom = someStartsFrom
        self.regularStartsFrom = regularStartsFrom
        self.ageBandsUpTo = ageBandsUpTo
        self.roomBandsFrom = roomBandsFrom
        self.offSeasonMonths = offSeasonMonths
        self.minimumHomeMonths = minimumHomeMonths
    }
}

/// A transfer window as month and day pairs; one that closes in an earlier month than it opens closes the next year.
public struct RecallWindow: Equatable, Codable, Sendable {
    public let opensMonth: Int
    public let opensDay: Int
    public let closesMonth: Int
    public let closesDay: Int

    public init(opensMonth: Int, opensDay: Int, closesMonth: Int, closesDay: Int) {
        self.opensMonth = opensMonth
        self.opensDay = opensDay
        self.closesMonth = closesMonth
        self.closesDay = closesDay
    }
}

/// When a loan can be recalled: the windows, and the day a loan ends.
public struct RecallRules: Equatable, Codable, Sendable {
    public var windows: [RecallWindow]
    public var loanEndsMonth: Int
    public var loanEndsDay: Int

    public init(windows: [RecallWindow], loanEndsMonth: Int, loanEndsDay: Int) {
        self.windows = windows
        self.loanEndsMonth = loanEndsMonth
        self.loanEndsDay = loanEndsDay
    }
}

/// The share of a league's games a player starts, by his place at the loan club (Loan fit).
public struct LoanFitShares: Equatable, Codable, Sendable {
    /// First choice, ahead of the player who would come in without him by more than `closeMargin` (or nobody would).
    public var firstClear: Double
    /// First choice, ahead by `closeMargin` or less.
    public var firstClose: Double
    /// Second choice, behind the weakest holder by `closeMargin` or less.
    public var secondClose: Double
    /// Second choice, behind by more.
    public var secondBehind: Double
    /// Third choice or lower.
    public var lower: Double

    public init(firstClear: Double, firstClose: Double, secondClose: Double, secondBehind: Double, lower: Double) {
        self.firstClear = firstClear
        self.firstClose = firstClose
        self.secondClose = secondClose
        self.secondBehind = secondBehind
        self.lower = lower
    }
}

/// How a loan club's squad is read (`LoanFit`): the margin within which a place is close, and the shares of games
/// started.
public struct LoanFitRules: Equatable, Codable, Sendable {
    /// Current ability: a first choice ahead by this or less, or a second choice behind by this or less, is close.
    public var closeMargin: Int
    public var shares: LoanFitShares

    public init(closeMargin: Int, shares: LoanFitShares) {
        self.closeMargin = closeMargin
        self.shares = shares
    }
}

/// Every number behind the Loans advice, each with its own evidence and source.
public struct LoanOutRules: Sendable {
    /// The starts a month every loan is asked for, in every league.
    public var startsAMonth: Parameter<Double>
    /// The ages of the sentences the owner's save gave.
    public var save: Parameter<LoanSaveRules>
    public var tiers: Parameter<LoanTierRules>
    /// The game's own league for a player's current ability, highest first, ending at 0.
    public var gameLeagues: Parameter<[GameLeagueLine]>
    /// The share of a league's matches a regular starter starts.
    public var regularStarterShare: Parameter<Double>
    /// The months of the club's own season.
    public var seasonMonths: Parameter<Int>
    public var homeGrown: Parameter<HomeGrownRule>
    /// The oldest age the advice considers.
    public var considerToAge: Parameter<Int>
    /// The youngest age at which a player on a youth contract can be loaned out; younger, he can be sold or released.
    public var youthContractLoanFromAge: Parameter<Int>
    /// The growth, over the next season by his outlook's estimate or over the past year by his readings, from which a
    /// player not worth developing here is grown for a sale (`Removal.saleGrowth`).
    public var developingGrowthFrom: Parameter<Double>
    /// A stalled young player's one more loan before he is sold (`LastLoan`).
    public var lastLoan: Parameter<LastLoanRules>
    /// The Loan record's bands and groups.
    public var record: Parameter<LoanRecordRules>
    /// The windows in which a loan can be recalled, and the day a loan ends.
    public var recall: Parameter<RecallRules>
    /// How a loan club's squad is read.
    public var fit: Parameter<LoanFitRules>
    /// How the clubs bidding for a player on loan are judged.
    public var candidates: Parameter<LoanCandidateRules>
    /// How much a loan is likely to grow him, by his starts and the league.
    public var growth: Parameter<LoanGrowthRules>
    /// The fit of a player's transfer value, for what another season is worth to one who is not in the team.
    public var sale: Parameter<SaleValueRules>

    public init(startsAMonth: Parameter<Double>, save: Parameter<LoanSaveRules>,
                tiers: Parameter<LoanTierRules>, gameLeagues: Parameter<[GameLeagueLine]>,
                regularStarterShare: Parameter<Double>, seasonMonths: Parameter<Int>, homeGrown: Parameter<HomeGrownRule>,
                considerToAge: Parameter<Int>, youthContractLoanFromAge: Parameter<Int>,
                developingGrowthFrom: Parameter<Double>, lastLoan: Parameter<LastLoanRules>,
                record: Parameter<LoanRecordRules>,
                recall: Parameter<RecallRules>, fit: Parameter<LoanFitRules>,
                candidates: Parameter<LoanCandidateRules>, growth: Parameter<LoanGrowthRules>,
                sale: Parameter<SaleValueRules>) {
        self.startsAMonth = startsAMonth
        self.save = save
        self.tiers = tiers
        self.gameLeagues = gameLeagues
        self.regularStarterShare = regularStarterShare
        self.seasonMonths = seasonMonths
        self.homeGrown = homeGrown
        self.considerToAge = considerToAge
        self.youthContractLoanFromAge = youthContractLoanFromAge
        self.developingGrowthFrom = developingGrowthFrom
        self.lastLoan = lastLoan
        self.record = record
        self.recall = recall
        self.fit = fit
        self.candidates = candidates
        self.growth = growth
        self.sale = sale
    }

    /// Each rule's name, evidence and source, in a fixed order.
    public var all: [(name: String, evidence: Evidence, source: String)] {
        [("startsAMonth", startsAMonth.evidence, startsAMonth.source),
         ("save", save.evidence, save.source),
         ("tiers", tiers.evidence, tiers.source),
         ("gameLeagues", gameLeagues.evidence, gameLeagues.source),
         ("regularStarterShare", regularStarterShare.evidence, regularStarterShare.source),
         ("seasonMonths", seasonMonths.evidence, seasonMonths.source),
         ("homeGrown", homeGrown.evidence, homeGrown.source),
         ("considerToAge", considerToAge.evidence, considerToAge.source),
         ("youthContractLoanFromAge", youthContractLoanFromAge.evidence, youthContractLoanFromAge.source),
         ("developingGrowthFrom", developingGrowthFrom.evidence, developingGrowthFrom.source),
         ("lastLoan", lastLoan.evidence, lastLoan.source),
         ("record", record.evidence, record.source),
         ("recall", recall.evidence, recall.source),
         ("fit", fit.evidence, fit.source),
         ("candidates", candidates.evidence, candidates.source),
         ("growth", growth.evidence, growth.source),
         ("sale", sale.evidence, sale.source)]
    }

    private static let research = "docs/Research/fm27-league-level-minutes-and-development.md"
    private static let design = "docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md"

    private static let save = "docs/Research/fm27-development-in-the-save.md"
    private static let byLeague = "docs/Research/fm27-loans-by-league-in-the-save.md"

    public static let fm27 = LoanOutRules(
        startsAMonth: Parameter(
            3, .fm27Measured,
            source: "the owner's save, \(save) section 2: growth rose by 0.16 ability a month for each start up to about 4 "
                + "a month (1,013 months of 101 players) and was the same at a player's established level (section 7), "
                + "so one bar for every loan in place of the starts the FM24 match-points arithmetic asked, 3.3 to 4.8 by "
                + "his established level (the owner's choice of 14 December 2026, "
                + "docs/superpowers/specs/2026-12-14-fm27-loans-on-starts-design.md)"),
        save: Parameter(
            LoanSaveRules(stayInTheU18sToAge: 17, fewStartsWorseToAge: 17, firstTeamStartsFromAge: 19,
                          firstTeamStartsToAge: 23, leagueAboveGainPerMonth: 0.3, planStartsYoungToAge: 18,
                          planStartsYoung: 3),
            .fm27Measured,
            source: "the owner's save, \(save) section 5: at 17 the U18s grew +2.1 ability a month (28 months of 11 "
                + "players), a loan with 3 or more starts +1.9 and one with fewer +1.0 to +1.2; at 19 to 23 one or two "
                + "first-team starts a month at home gave +0.8 and a loan with 3 or more starts +0.7 to +1.0. With "
                + "2031/32 complete (\(byLeague)): section 6, at 17 a loan with 1 or 2 starts was 1.24 a month under the "
                + "U18s (se 0.29) but at 18 it grew as the U21s did (+0.65 against +0.59), so the few-starts sentence "
                + "runs to 17 (P53, 15 December 2026); section 3, from 84 a loan a league above the game's league for "
                + "him grew +0.32 a month more than one at it (se 0.15, 24 loans against 17). For a player kept at home "
                + "for the squad plan (31 December 2026): \(save) section 5, at 18 three or more first-team starts a "
                + "month at home gave +1.5 (16 months of 5 players), one or two +0.6 and a loan with 3 or more starts "
                + "+0.95"),
        tiers: Parameter(
            LoanTierRules(tierLeagues: [["Premier League"], ["Sky Bet Championship"], ["Sky Bet League One"],
                                        ["Sky Bet League Two"], ["Enterprise National"],
                                        ["Enterprise North", "Enterprise South"], [LeagueNames.belowNorthAndSouth]]),
            .derived,
            source: "one tier for each English league in the table, so that the league above a player's own is the tier "
                + "above (docs/superpowers/specs/2026-12-15-fm27-loans-by-the-games-lines-design.md, approach B, the "
                + "owner's choice of 15 December 2026); spans halfway between neighbouring leagues' reputations are that "
                + "design's call, so each league stays alone in its tier whatever reputations are set"),
        gameLeagues: Parameter(
            [GameLeagueLine(minimumAbility: 128, tier: 1, gameName: "Premier League"),
             GameLeagueLine(minimumAbility: 116, tier: 2, gameName: "Sky Bet Championship"),
             GameLeagueLine(minimumAbility: 105, tier: 3, gameName: "Sky Bet League One"),
             GameLeagueLine(minimumAbility: 95, tier: 4, gameName: "Sky Bet League Two"),
             GameLeagueLine(minimumAbility: 84, tier: 5, gameName: "Enterprise National"),
             GameLeagueLine(minimumAbility: 0, tier: 6, gameName: "Enterprise North/South")],
            .fm27Observation,
            source: "the coach report's line under Current Ability, read by the owner for 59 players at the end of "
                + "2031/32 against the import of 1 July 2032 (\(byLeague), section 2); each line where the game first "
                + "names the league, blurred by 2 or 3 points; no player was named by a league below North/South, down "
                + "to ability 61"),
        regularStarterShare: Parameter(
            0.8, .derived,
            source: "\(design) 6.5: Sports Interactive's 'the majority of matches in the starting eleven', set at 0.8 "
                + "by the owner's loanees on full-season loans in 2029/30, who started 22 to 46 games; no measurement "
                + "exists (docs/Research/fm27-loan-playing-time.md)"),
        seasonMonths: Parameter(10, .derived, source: "\(design) 6.2: the club's season, August to May"),
        homeGrown: Parameter(
            HomeGrownRule(seasons: 3, beforeAge: 21), .carriedOverFM26,
            source: "FM26 squad-registration rules (FMTweak, 'FM27 Squad Registration Explained'), \(research) Q9 "
                + "(E14), to check in FM27"),
        considerToAge: Parameter(
            23, .carriedOverFM26,
            source: "the owner's decision of 13 December 2026, from \(research) Part 3: from 24 a loan adds little "
                + "growth, at most about +1 CA a month at the top band (E1, FM24); 24 and 25 were considered from 5 "
                + "December 2026 only for loans to raise value, which "
                + "docs/Research/fm27-loans-playing-time-development-value.md found a loan does not do"),
        youthContractLoanFromAge: Parameter(
            17, .fm27Observation,
            source: "the owner's FM27 save, his correction of 5 December 2026: a player on a youth contract can be "
                + "loaned out from 17 (it had read as never, from his correction of 22 November 2026)"),
        developingGrowthFrom: Parameter(
            5.0, .derived,
            source: "the owner's decision of 8 December 2026 "
                + "(docs/superpowers/specs/2026-12-08-fm27-loans-judged-by-growth-design.md): 5 ability over a season "
                + "usually moves a player's value; 1 or 2 is rounding. The growth of the past year counts as well as the "
                + "estimate since his decision of 30 December 2026"),
        lastLoan: Parameter(
            LastLoanRules(upToAge: 19, decideMonth: 1), .derived,
            source: "the owner's decision of 20 December 2026: a stalled player of 19 or under is loaned once more, and sold "
                + "if he has not grown by January. A loan rolls the growth cap again (carried over from FM24, "
                + "docs/Research/fm27-progression-tier-ca-cap.md); in the owner's save none of 7 stalled players grew 3 or "
                + "more after one (\(byLeague), section 7)"),
        record: Parameter(
            LoanRecordRules(someStartsFrom: 1, regularStartsFrom: 3, ageBandsUpTo: [18, 20, 23, 25],
                            roomBandsFrom: [0, 10, 30], offSeasonMonths: [6, 7], minimumHomeMonths: 10),
            .derived,
            source: "docs/superpowers/specs/2026-12-09-fm27-loan-record-design.md, The measures: this tool's first "
                + "bands, to tune once the data shows its spread"),
        recall: Parameter(
            RecallRules(windows: [RecallWindow(opensMonth: 1, opensDay: 1, closesMonth: 2, closesDay: 1),
                                  RecallWindow(opensMonth: 6, opensDay: 14, closesMonth: 9, closesDay: 1)],
                        loanEndsMonth: 6, loanEndsDay: 30),
            .derived,
            source: "the winter window's opening on 1 January is the owner's FM27 observation of 9 December 2026; its "
                + "close and the summer window are the real English windows, to be checked in the game; every 2030/31 "
                + "loan ended on 30 June (docs/Research/fm27-loan-playing-time-in-the-save.md) and the imports carry "
                + "no loan's end"),
        fit: Parameter(
            LoanFitRules(
                closeMargin: 5,
                shares: LoanFitShares(firstClear: 0.8, firstClose: 0.65, secondClose: 0.35, secondBehind: 0.15,
                                      lower: 0.05)),
            .derived,
            source: "this tool's estimate: the two close shares are anchored on the one measured pair, Howes and "
                + "Agholor at Crawley in 2030/31 (first choice by 2 started 30 of about 46; second by 2, 14; "
                + "docs/Research/fm27-loan-playing-time-in-the-save.md); the first choice's share is "
                + "regularStarterShare's"),
        candidates: Parameter(
            LoanCandidateRules(regularShare: 0.7, irregularShare: 0.4, leastLeagueGames: 10, newArrivalDays: 90,
                               stageGapDays: 30, leastFormationShare: 10, leastMonths: 1, acceptWithin: 1,
                               noLeagueStartsAMonth: 4, noLeagueFromMonth: 8, noLeagueToMonth: 4, expectationKeptDays: 120),
            .derived,
            source: "this tool's estimate (docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md, Part 3), not "
                + "yet checked against how often loaned players start; acceptWithin is the owner's, 22 December 2026; a club with "
                + "no league: 22 loans in the owner's save started 4.3 a month, August to April, rounded down "
                + "(docs/Research/fm27-loans-below-enterprise-north-south-in-the-save.md)"),
        growth: Parameter(
            LoanGrowthRules(perStart: 0.19, perStartALevel: 0.067, mostStarts: 4, youngToAge: 18, youngBase: -0.39,
                            olderBase: -0.64, perRoom: 0.036, roomCounted: 40, perProfessionalism: 0.056,
                            professionalismFrom: 13, atHomeFirstTeam: 0.18, atHomeU21: 0.02, atHomeU21Young: 0.63,
                            atHomeU18: 1.01, measuredToMonth: 4, measuredToDay: 30, seasonReadFromMatches: 6,
                            levelWithin: 1, birthdayGapDaysAtMost: 62),
            .fm27Measured,
            source: "the owner's save to 14 July 2035, docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md "
                + "section 6: 2,918 months of 208 players of 23 and under, home and loan, August to April; a start was worth "
                + "0.19 (se 0.03) at the game's league for him and 0.067 (se 0.017) more or less for each league above or "
                + "below, room counted to 40 points at 0.036 a point (se 0.003), Professionalism 0.056 a point from 13 (se "
                + "0.011); at home against a loan: 0.18 a month more in the first-team squad (se 0.10), 0.02 in the U21s "
                + "(0.63 at 17 or under) and 1.01 in the U18s; each season predicted from a fit on the other five, out by "
                + "2.9 ability over 319 stays against 3.5 with the numbers of 22 December 2026 (the owner's choice of 1 "
                + "January 2027, P57); staying and a loan within a point are about level (the owner's choice of 1 January "
                + "2027, the margin he chose on 22 December 2026 for two loan clubs); a birthday is read from imports at "
                + "most 62 days apart, two months, and a new season's starts from six confirmed matches (this tool's calls)"),
        sale: Parameter(
            SaleValueRules(intercept: 9.1812, perAbility: 0.0326, perPotential: 0.0203, perYear: -0.1029,
                           perYearSquared: 0.0103, ageCentre: 23, perLogReputation: 0.8582, reputationBase: 3000,
                           reputationPerPoint: 0.0103, fewestAbility: 100, toAge: 27, olderFromAge: 24,
                           mostValue: 160_000_000, league: "Premier League", symbol: "$", players: 102),
            .fm27Observation,
            source: "102 players' transfer values read from the owner's screenshots of the game in mid-July 2035 "
                + "(docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md, section 10): the logarithm of value fitted "
                + "on ability, potential, age, age squared and the logarithm of world reputation, explaining 87% of the "
                + "spread, out by a factor of 1.27 on a player left out; reputationPerPoint from 349 seasons of the owner's "
                + "own players of 26 and under (se 0.001). Players of other clubs aged 18 to 28, ability 96 to 170, values "
                + "$6M to $150M, on one day: shown, and read by nothing (the owner's choice of 1 January 2027, P61)"))
}
