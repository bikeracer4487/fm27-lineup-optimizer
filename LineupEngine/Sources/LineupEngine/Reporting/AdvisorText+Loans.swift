import Foundation

/// The Loans tab's words (docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md, section 7).
extension AdvisorText {
    /// "Loan him out to develop him: England only".
    public static func loanHeading(_ purpose: LoanOutPurpose, englandOnly: Bool) -> String {
        let why = switch purpose {
        case .develop: "to develop him"
        case .raiseValue: "to raise his value"
        }
        return "Loan him out \(why): " + (englandOnly ? "England only" : "abroad allowed")
    }

    /// "Tier 6 · Sky Bet League Two, Enterprise National"; Tier 7 named by description.
    public static func loanTierLine(_ option: TierOption) -> String {
        let names = option.options.map(\.league.name)
        let below = LoanOutRules.fm27.tiers.value.belowNationalLeague.name
        if names == [below] {
            return "Tier \(option.tier) · below Enterprise National (Enterprise North or South, or the like abroad)"
        }
        return "Tier \(option.tier) · " + names.joined(separator: ", ")
    }

    public static let loanStatusLine = "Regular Starter or better, with a recall clause"

    /// "He needs about 3.3 starts a month; a regular starter there gets about 3.7."
    public static func loanStartsLine(startsNeeded: Double, expectedStarts: Double) -> String {
        "He needs about \(oneDecimal(startsNeeded)) starts a month; a regular starter there gets about "
            + oneDecimal(expectedStarts) + "."
    }

    /// "A regular starter there gets about 3.7 starts a month.": a league judged on playing time.
    public static func loanRegularStartsLine(_ option: LeagueOption) -> String {
        "A regular starter there gets about \(oneDecimal(option.expectedStarts)) starts a month."
    }

    /// Whether the row is judged on match points or on playing time, with his growth over the next season (one
    /// decimal, rounded down, so a growth just under the threshold never reads as at it) against the threshold (no
    /// decimal when whole).
    public static func loanJudgementLine(_ judgement: LoanJudgement, threshold: Double) -> String {
        let growth = String(format: "%.1f", (judgement.growth * 10 + LoanOut.growthNoise * 10).rounded(.down) / 10)
        let line = threshold == threshold.rounded() ? String(Int(threshold)) : oneDecimal(threshold)
        return switch judgement {
        case .matchPoints:
            "Judged on match points: his growth over the next season is estimated at \(growth), \(line) or more."
        case .playingTime:
            "Judged on playing time: his growth over the next season is estimated at \(growth), under \(line), so "
                + "match points and the level he is established at do not count."
        }
    }

    /// "On loan at Tier 6 as a regular starter: about 139 points a month."
    public static func loanMonthlyLine(monthly: Int, tier: Int) -> String {
        "On loan at Tier \(tier) as a regular starter: about \(monthly) points a month."
    }

    public static func loanStretchLine(tier: Int) -> String {
        "A stretch: Tier \(tier), if a club there will start him."
    }

    /// The month's points if he stays: the credit on the youth path, else his full games.
    public static func loanStayingLine(_ staying: Staying, rules: MatchPointsRules) -> String {
        if let band = staying.floorBand, let professionalism = staying.professionalism {
            return "Staying here: at Professionalism \(professionalism) he is credited \(bandRange(band, rules: rules)) "
                + "points a month whether or not he plays."
        }
        let games = Int(staying.fullGames.rounded())
        return "Staying here: about \(games) full \(games == 1 ? "game" : "games") a season, about \(staying.monthly) "
            + "points a month."
    }

    public static func loanEnglandLine(slot: SlotID) -> String {
        "Projected to pass your first choice at \(PositionText.plain(slot)), and not yet home-grown at your club: "
            + "England only."
    }

    public static let loanHomeGrownWarning =
        "Any loan, in England too, sets back his progress towards home-grown at your club."

    public static let loanJoinDateUnknown =
        "His join date is not known, so he is taken as not yet home-grown at your club."

    public static func loanRenewFirst(monthsOrFewer months: Int) -> String {
        "His contract has \(months) months or fewer left: renew it before a loan."
    }

    public static func loanStayReason(_ reason: StayReason, established: LoanLeague?, rules: MatchPointsRules) -> String {
        switch reason {
        case .floorAtLeast(let band):
            "He is credited \(bandRange(band, rules: rules)) points a month here; no league where he would start gives "
                + "more than that as a regular starter."
        case .noTierReaches:
            "No league where he would start gives a regular starter \(rules.targetPoints) points a month, the step "
                + "where growth moves."
        case .belowEstablished:
            "Every league where he would start is below \(established?.name ?? "the level he is established at"), "
                + "where he is established; a match there is worth about half."
        case .noLeagueListed:
            "No league in the list is in the tiers where he would start."
        }
    }

    public static func loanNotConsidered(_ reason: NotConsideredReason) -> String {
        switch reason {
        case .tooOld(let age):
            "\(age + 1) or over: a loan adds little growth; loan him for fitness, value or squad space, not development."
        case .atPotential: "At his potential ability: a loan cannot grow him, so it cannot raise his value that way."
        case .youthContract(let fromAge):
            "On a youth contract, which can be loaned out only from \(fromAge); he can be sold or released."
        case .firstChoice(let slot): "First choice at \(PositionText.plain(slot))."
        case .neededAsCover(let slot): "Needed as cover at \(PositionText.plain(slot))."
        case .nextWhereThin(let slot): "Next in line at \(PositionText.plain(slot)), where cover is thin."
        case .gettingMatches: "Getting his matches here."
        case .advisedToLeave: "Player Removal advises moving him on."
        }
    }

    public static func loanCheckLine(_ check: LoanCheck) -> String {
        switch check.state {
        case .onCourse:
            "On course: \(check.starts ?? 0) starts at \(check.club), where about \(check.neededByNow) were needed by now."
        case .behind:
            loanBehindLine(check)
        case .tooSoon: "Not a month of the season yet: too soon to say."
        case .noStats: "No starts are shown for him at \(check.club) yet."
        }
    }

    private static func loanBehindLine(_ check: LoanCheck) -> String {
        let behind = "By now he needed about \(check.neededByNow) starts at \(check.club) and has \(check.starts ?? 0). "
        switch check.recall {
        case .opensOn(let day)?:
            return behind + "Raise his playing time with their manager, or recall him when the window opens on "
                + "\(fullDay(day)), if the loan allows it."
        case .openUntil(let day)?:
            return behind + "Raise his playing time with their manager, or recall him now, while the window is open "
                + "until \(fullDay(day)), if the loan allows it."
        case .noWindowBeforeLoanEnds?:
            return behind + "Raise his playing time with their manager. No window opens before his loan ends, so he can "
                + "be recalled only at the end of the season."
        case nil:
            return behind + "Raise his playing time with their manager, or recall him if the loan allows it."
        }
    }

    public static let loanLeagueAssumed =
        "His loan club's league is not set, so he is measured against the lowest English level; set it for his "
            + "league's own figure."

    public static func loanBelowEstablished(club: String) -> String {
        "\(club)'s league is below the level he is established at: a match there is worth about half."
    }

    /// A running loan's lines: the check, another loanee sharing his place, how it is judged, then the league being assumed or below his level, the start
    /// assumed, and a listed league gone.
    public static func loanCheckLines(_ check: LoanCheck, rules: LoanOutRules) -> [String] {
        var lines = [loanCheckLine(check)]
        lines += check.sharedWith.map { loanSharedPlace($0, club: check.club) }
        lines.append(loanJudgementLine(check.judgement, threshold: rules.developingGrowthFrom.value))
        if check.leagueAssumed { lines.append(loanLeagueAssumed) }
        if check.belowEstablished { lines.append(loanBelowEstablished(club: check.club)) }
        if check.beganAssumed { lines.append(loanBeganAssumed) }
        if let unlisted = check.leagueUnlisted { lines.append(loanLeagueUnlisted(unlisted)) }
        return lines
    }

    /// "Martin Howes is also on loan at Crawley and plays striker too: one of them may lose the place."
    public static func loanSharedPlace(_ shared: SharedLoanPlace, club: String) -> String {
        let names = shared.positions.map { PositionText.plain($0) }
        let list = names.count <= 1 ? (names.first ?? "")
            : names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
        return "\(shared.name) is also on loan at \(club) and plays \(list) too: one of them may lose the place."
    }

    public static let loanBeganAssumed =
        "His loan was already running at the first import that showed it, so it is counted from 1 August."

    public static func loanLeagueUnlisted(_ name: String) -> String {
        "\(name) is no longer in the list of leagues, so it is not used."
    }

    public static func loanClubLeagueNotFound(_ name: String?) -> String {
        guard let name else {
            return "Your club's league is not set in Settings, so a player's established level is not set from his "
                + "games here."
        }
        return "Your club's league, \(name), is not in the list of leagues, so a player's established level is not set "
            + "from his games here."
    }

    /// A row's lines, in order, for the Loans tab and the command line: to loan out, the heading, how it is judged, the
    /// optimal tier with its status and starts, the minimum when it is another tier, the stretch, staying and the
    /// loan's month (on match points only), then England and home-grown, a listed league gone, and renewing first;
    /// better staying, how it is judged, staying (on match points only) and the reason.
    public static func loanLines(_ advice: LoanOutAdvice, rules: LoanOutRules, monthsOrFewer: Int) -> [String] {
        let points = rules.matchPoints.value
        let judgement = loanJudgementLine(advice.judgement, threshold: rules.developingGrowthFrom.value)
        let onPoints = if case .matchPoints = advice.judgement { true } else { false }
        // A league judged on match points carries its points; one judged on playing time does not.
        func starts(_ option: LeagueOption) -> String {
            guard let needed = option.startsNeeded else { return loanRegularStartsLine(option) }
            return loanStartsLine(startsNeeded: needed, expectedStarts: option.expectedStarts)
        }
        var lines: [String] = []
        if advice.loanHimOut {
            lines += [loanHeading(advice.purpose, englandOnly: advice.englandOnly), judgement]
            if let optimal = advice.optimal, let first = optimal.options.first {
                lines += ["Optimal tier: " + loanTierLine(optimal), loanStatusLine, starts(first)]
            }
            if let minimum = advice.minimum, minimum.tier != advice.optimal?.tier, let first = minimum.options.first {
                lines.append("Minimum tier: " + loanTierLine(minimum))
                if advice.optimal == nil { lines.append(loanStatusLine) }
                lines.append(starts(first))
            }
            if let stretch = advice.stretchTier { lines.append(loanStretchLine(tier: stretch)) }
            if onPoints {
                lines.append(loanStayingLine(advice.staying, rules: points))
                if let best = advice.optimal ?? advice.minimum, let monthly = best.options.first?.monthly {
                    lines.append(loanMonthlyLine(monthly: monthly, tier: best.tier))
                }
            }
            if advice.englandOnly {
                if let slot = advice.projectedFirstAt { lines.append(loanEnglandLine(slot: slot)) }
                lines.append(loanHomeGrownWarning)
                if advice.homeGrown == .unknown { lines.append(loanJoinDateUnknown) }
            }
        } else {
            lines.append(judgement)
            if onPoints { lines.append(loanStayingLine(advice.staying, rules: points)) }
            if let reason = advice.stayReason {
                lines.append(loanStayReason(reason, established: advice.established, rules: points))
            }
        }
        if let unlisted = advice.establishedUnlisted { lines.append(loanLeagueUnlisted(unlisted)) }
        if advice.renewFirst { lines.append(loanRenewFirst(monthsOrFewer: monthsOrFewer)) }
        return lines
    }

    public static let loansFoot =
        "These thresholds come from the FM24 code as FM-Arena decoded it, carried over and not yet measured in FM27."

    /// "100 to 124" for band 4; "150 or more" for the top band.
    private static func bandRange(_ band: Int, rules: MatchPointsRules) -> String {
        let floors = rules.bandFloors
        guard band >= 0, band < floors.count else { return "under \(floors.first ?? 0)" }
        return band + 1 < floors.count ? "\(floors[band]) to \(floors[band + 1] - 1)" : "\(floors[band]) or more"
    }

    /// One decimal, rounded half away from zero; shared by the Loans and Loan fit lines.
    static func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", (value * 10).rounded() / 10)
    }
}
