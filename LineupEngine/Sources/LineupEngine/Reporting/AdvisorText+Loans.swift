import Foundation

/// The Loans tab's words (docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md, section 7).
extension AdvisorText {
    /// "Loan him out to develop him: England only".
    /// A loan is advised to develop a player the club wants back, or to grow one for a sale (`growingToSell`): "Loan
    /// him out to grow him for a sale: abroad allowed".
    public static func loanHeading(englandOnly: Bool, growingToSell: Bool) -> String {
        (growingToSell ? "Loan him out to grow him for a sale: " : "Loan him out to develop him: ")
            + (englandOnly ? "England only" : "abroad allowed")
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

    /// "He needs about 3 starts a month; a regular starter there gets about 3.7.": the bar, whole when it is whole.
    public static func loanStartsLine(startsNeeded: Double, expectedStarts: Double) -> String {
        "He needs about \(bar(startsNeeded)) starts a month; a regular starter there gets about "
            + oneDecimal(expectedStarts) + "."
    }

    /// Settings' line over the English leagues' reputations.
    public static let leagueReputationsHelp =
        "Each English league's reputation in your save, from 0 to 200, as FMRTE shows it. They change each season: "
            + "bring them up to date at its start. An empty field goes back to the figure this tool came with. A league "
            + "outside England is chosen by the game's word for its reputation, which needs no figure."

    /// Said when what was typed for a league's reputation is not a whole number from 0 to 200.
    public static func leagueReputationRefused(_ typed: String) -> String {
        "A league's reputation must be a whole number from 0 to 200, not \(typed)."
    }

    /// A league as a sentence names it: its name, or "a league abroad of Good reputation" for a band.
    public static func inSentence(_ league: LoanLeague) -> String {
        guard let band = league.band else { return league.name }
        return "a league abroad of \(band.word) reputation"
    }

    /// What to look for in a league abroad, whose games the table does not hold: "Abroad, a regular starter gets that
    /// in a league of 38 games or more over 10 months."; with the bar, when no line before it has said it.
    public static func loanStartsAbroad(startsNeeded: Double?, games: Int, months: Int) -> String {
        let rest = "a regular starter gets that in a league of \(games) games or more over \(months) months."
        guard let startsNeeded else { return "Abroad, " + rest }
        return "He needs about \(bar(startsNeeded)) starts a month; abroad, " + rest
    }

    /// "3", or "3.5" for a bar that is not whole.
    static func bar(_ starts: Double) -> String {
        starts == starts.rounded() ? String(Int(starts)) : oneDecimal(starts)
    }

    /// Whether he is taken as still developing or judged on playing time, with his growth over the next season (one
    /// decimal, rounded down, so a growth just under the threshold never reads as at it) against the threshold (no
    /// decimal when whole). Both are asked the same starts; the difference is whether his established level counts.
    public static func loanJudgementLine(_ judgement: LoanJudgement, threshold: Double) -> String {
        let growth = growthFigure(judgement.growth)
        let line = threshold == threshold.rounded() ? String(Int(threshold)) : oneDecimal(threshold)
        return switch judgement {
        case .developing:
            "Likely to keep developing: his growth over the next season is estimated at \(growth), \(line) or more, so "
                + "the level he is established at counts."
        case .playingTime:
            "Judged on playing time: his growth over the next season is estimated at \(growth), under \(line), so "
                + "the level he is established at does not count."
        }
    }

    public static func loanStretchLine(tier: Int) -> String {
        "A stretch: Tier \(tier), if a club there will start him."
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

    public static func loanStayReason(_ reason: StayReason, established: LoanLeague?, rules: LoanOutRules) -> String {
        switch reason {
        case .inTheU18s(let age):
            // The save's figures are for players of 17 or under in the U18s, where it has loans at 17 only.
            "At \(age) he is in the U18s, where in your save a player of \(rules.save.value.stayInTheU18sToAge) grew as fast "
                + "as on a loan with regular starts, and faster than on one without: loan him only for a certain starting place."
        case .belowEstablished:
            "Every league where he would start is below \(established.map(inSentence) ?? "the level he is established at"), "
                + "where he is established."
        case .tooFewStarts:
            // With an established level, only leagues at or above it were looked at: one below it may give the starts.
            "No league \(established.map { "at or above \(inSentence($0)) " } ?? "")where he would start gives a regular starter "
                + "about \(bar(rules.startsAMonth.value)) starts a month."
        case .noLeagueListed:
            "No league in the list is in the tiers where he would start."
        }
    }

    public static func loanNotConsidered(_ reason: NotConsideredReason) -> String {
        switch reason {
        case .tooOld(let age):
            "\(age + 1) or over: a loan adds little growth; loan him for fitness or squad space, not development."
        case .atPotential: "At his potential ability: a loan cannot grow him."
        case .notWorthDeveloping: "Not worth developing here, and a loan does not raise his value."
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

    /// How a player comes to be established at a league, with the rule's numbers: the Loans tab's line.
    public static func loanEstablishedRule(rules: LoanOutRules) -> String {
        let rule = rules.established.value
        return "A player is established at a league once an import shows \(rule.starts) start\(rule.starts == 1 ? "" : "s") "
            + "or \(Display.money(rule.minutes, symbol: "")) minutes for his club there in one season. Substitute "
            + "appearances count only by their minutes. The level is raised, never lowered: change it in his "
            + "Established at menu."
    }

    public static let loanLeagueAssumed =
        "His loan club's league is not set: set it so that a season there can count towards the level he is "
            + "established at."

    /// What the owner's save showed of a loan behind its starts, for a player of `fewStartsWorseToAge` or under: "In your
    /// save a player of 18 or under with fewer than 3 starts a month grew less on loan than at home."
    public static func loanFewStarts(rules: LoanOutRules) -> String {
        "In your save a player of \(rules.save.value.fewStartsWorseToAge) or under with fewer than "
            + "\(bar(rules.startsAMonth.value)) starts a month grew less on loan than at home."
    }

    /// Said on loan-out advice for a player of `firstTeamStartsFromAge` to `firstTeamStartsToAge`.
    public static let loanFirstTeamStarts =
        "In your save one or two first-team starts a month here grew a player of his age as much as a loan with regular "
            + "starts."

    /// Said on a stalled player's loan-out advice: six stalled players went to a new loan club in the owner's save.
    public static let loanStalled =
        "His growth has stalled: in your save a new loan club restarted one of six such players."

    public static func loanBelowEstablished(club: String) -> String {
        "\(club)'s league is below the level he is established at."
    }

    /// A running loan's lines: the check, what the save showed of too few starts when he is behind and young, another loanee sharing his place, how it is judged, then the league being assumed or below his level, the start
    /// assumed, and a listed league gone.
    public static func loanCheckLines(_ check: LoanCheck, rules: LoanOutRules) -> [String] {
        var lines = [loanCheckLine(check)]
        if check.state == .behind, check.age <= rules.save.value.fewStartsWorseToAge { lines.append(loanFewStarts(rules: rules)) }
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
    /// optimal tier with its status and starts, the minimum when it is another tier, the stretch, then England and
    /// home-grown, a listed league gone, and renewing first; better staying, how it is judged and the reason.
    public static func loanLines(_ advice: LoanOutAdvice, rules: LoanOutRules, monthsOrFewer: Int) -> [String] {
        let judgement = loanJudgementLine(advice.judgement, threshold: rules.developingGrowthFrom.value)
        /// A tier's starts: a regular starter's in its first league with a season, then what to look for abroad when
        /// it holds a band.
        func starts(_ tier: TierOption) -> [String] {
            var lines: [String] = []
            let needed = tier.options.first?.startsNeeded ?? rules.startsAMonth.value
            if let expected = tier.options.lazy.compactMap(\.expectedStarts).first {
                lines.append(loanStartsLine(startsNeeded: needed, expectedStarts: expected))
            }
            if tier.options.contains(where: { $0.expectedStarts == nil }) {
                lines.append(loanStartsAbroad(startsNeeded: lines.isEmpty ? needed : nil,
                                              games: LoanTiers.gamesForTheBar(rules: rules),
                                              months: rules.seasonMonths.value))
            }
            return lines
        }
        var lines: [String] = []
        if advice.loanHimOut {
            lines += [loanHeading(englandOnly: advice.englandOnly, growingToSell: advice.growingToSell), judgement]
            if let optimal = advice.optimal, !optimal.options.isEmpty {
                lines += ["Optimal tier: " + loanTierLine(optimal), loanStatusLine] + starts(optimal)
            }
            if let minimum = advice.minimum, minimum.tier != advice.optimal?.tier, !minimum.options.isEmpty {
                lines.append("Minimum tier: " + loanTierLine(minimum))
                if advice.optimal == nil { lines.append(loanStatusLine) }
                lines += starts(minimum)
            }
            if let stretch = advice.stretchTier { lines.append(loanStretchLine(tier: stretch)) }
            let save = rules.save.value
            if (save.firstTeamStartsFromAge...save.firstTeamStartsToAge).contains(advice.age) { lines.append(loanFirstTeamStarts) }
            if advice.isStalled { lines.append(loanStalled) }
            if advice.englandOnly {
                if let slot = advice.projectedFirstAt { lines.append(loanEnglandLine(slot: slot)) }
                lines.append(loanHomeGrownWarning)
                if advice.homeGrown == .unknown { lines.append(loanJoinDateUnknown) }
            }
        } else {
            lines.append(judgement)
            if let reason = advice.stayReason {
                lines.append(loanStayReason(reason, established: advice.established, rules: rules))
            }
        }
        if let unlisted = advice.establishedUnlisted { lines.append(loanLeagueUnlisted(unlisted)) }
        if advice.renewFirst { lines.append(loanRenewFirst(monthsOrFewer: monthsOrFewer)) }
        return lines
    }

    /// One decimal, rounded half away from zero; shared by the Loans and Loan fit lines.
    static func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", (value * 10).rounded() / 10)
    }
}
