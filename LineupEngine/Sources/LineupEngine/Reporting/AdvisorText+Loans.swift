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

    /// "Aim: Sky Bet League One, or a league abroad of Good or Fairly Good reputation.": the tier a loan is aimed at.
    public static func loanAimLine(_ option: TierOption) -> String { "Aim: " + tierLeagues(option) + "." }

    /// "Fallback: Sky Bet League Two, or a league abroad of Decent reputation.".
    public static func loanFallbackLine(_ option: TierOption) -> String { "Fallback: " + tierLeagues(option) + "." }

    /// A tier's English leagues by name, then its bands by their words: "Enterprise North, Enterprise South, or a league
    /// abroad of Average, Below Average or Poor reputation".
    static func tierLeagues(_ option: TierOption) -> String {
        let english = option.options.filter { $0.league.band == nil }.map(\.league.name)
        let words = option.options.compactMap { $0.league.band?.word }
        guard !words.isEmpty else { return english.joined(separator: ", ") }
        let bands = words.count == 1 ? words[0] : words.dropLast().joined(separator: ", ") + " or " + words[words.count - 1]
        let abroad = "a league abroad of \(bands) reputation"
        return english.isEmpty ? abroad : english.joined(separator: ", ") + ", or " + abroad
    }

    /// Which league the game would name for him, with his ability's bounds, and (from the National League up to the
    /// Championship, where the loan is aimed a league above) what a league above was worth in the owner's save.
    public static func loanGameLeagueLine(ownTier: Int, rules: LoanOutRules) -> String {
        let lines = rules.gameLeagues.value
        guard let index = lines.firstIndex(where: { $0.tier == ownTier }) else { return "" }
        let line = lines[index]
        let name = line.gameName
        let article = "AEIOU".contains(name.prefix(1)) ? "an" : "a"
        let bounds = index == 0 ? "ability \(line.minimumAbility) or more"
            : index == lines.count - 1 ? "ability under \(lines[index - 1].minimumAbility)"
            : "ability \(line.minimumAbility) to \(lines[index - 1].minimumAbility - 1)"
        let said = "The game would call him \(article) \(name) player (\(bounds))."
        guard index > 0, index < lines.count - 1 else { return said }
        let from = lines[lines.count - 2].minimumAbility
        return said + " In your save a loan a league above the game's league grew a player of \(from) or more about "
            + oneDecimal(rules.save.value.leagueAboveGainPerMonth) + " ability a month more than one at it."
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

    public static func loanStayReason(_ reason: StayReason, rules: LoanOutRules) -> String {
        switch reason {
        case .inTheU18s(let age):
            // The save's figures are for players of 17 or under in the U18s, where it has loans at 17 only.
            "At \(age) he is in the U18s, where in your save a player of \(rules.save.value.stayInTheU18sToAge) grew as fast "
                + "as on a loan with regular starts, and faster than on one without: loan him only for a certain starting place."
        case .tooFewStarts:
            "No league where he would start gives a regular starter about \(bar(rules.startsAMonth.value)) starts a month."
        case .inThePlan(let slot):
            plannedFirstEleven(at: slot) + ": keep him and play him."
        case .growsMoreHere(let staying, let loan, let startsHere, let lastSeason, let league):
            // "Staying is likely to grow him more: about +10.5 at 3.4 starts a month here last season, against about
            // +8.5 as a regular starter in the Premier League (this tool's estimate, from your own loans)."
            "Staying is likely to grow him more: "
                + stayingAgainstLoan(staying: staying, loan: loan,
                                     starts: HomeStarts(aMonth: startsHere, fromLastSeason: lastSeason), league: league)
        }
    }

    /// "about +10.5 at 3.4 starts a month here last season, against about +8.5 as a regular starter in the Premier
    /// League (this tool's estimate, from your own loans)."
    /// With no lineup of last season confirmed: "…with no match of last season confirmed to count his starts from…".
    static func stayingAgainstLoan(staying: Double, loan: Double, starts: HomeStarts, league: LoanLeague) -> String {
        let here = switch starts.basis {
        case .noRecord: "with no match of last season confirmed to count his starts from"
        case .lastSeason: starts.aMonth > 0 ? "at \(oneDecimal(starts.aMonth)) starts a month here last season" : "with no starts here last season"
        case .thisSeason: starts.aMonth > 0 ? "at \(oneDecimal(starts.aMonth)) starts a month here" : "with no starts here counted"
        }
        return "about \(loanGrowthFigure(staying)) " + here + ", against about \(loanGrowthFigure(loan)) as a regular starter in "
            + (league.isBand ? inSentence(league) : "the \(league.name)") + " (this tool's estimate, from your own loans)."
    }

    /// Under a loan offered when staying and the loan are within a point of each other (`LoanOutAdvice.stayOrLoan`).
    public static func loanLevelWithStaying(_ one: StayOrLoan) -> String {
        "About level with staying, so the choice is yours: "
            + stayingAgainstLoan(staying: one.staying, loan: one.loan, starts: one.starts, league: one.league)
    }

    /// A player's place in the squad plan's first eleven one season on, which the Loans advice, Player Removal and the
    /// planner's favour each open a sentence with: "In your first eleven a season on at right midfield (Squad plan)".
    public static func plannedFirstEleven(at slot: SlotID) -> String {
        "In your first eleven a season on at \(PositionText.plain(slot)) (Squad plan)"
    }

    /// What the owner's save showed of first-team starts at home, for a player kept for the squad plan: at
    /// `planStartsYoungToAge` or under the starts to give him (the save has first-team months at home from 18 only, so
    /// a younger player reads the same), from `firstTeamStartsFromAge` to `firstTeamStartsToAge` the sentence loan-out
    /// advice carries, and nothing at any other age.
    public static func loanPlanStarts(age: Int, rules: LoanOutRules) -> String? {
        let save = rules.save.value
        if age <= save.planStartsYoungToAge {
            let starts = save.planStartsYoung
            return "In your save \(starts) or more first-team starts a month grew a player of \(save.planStartsYoungToAge) "
                + "more than a loan with regular starts, and 1 or \(starts - 1) grew him less: give him \(starts)."
        }
        return (save.firstTeamStartsFromAge...save.firstTeamStartsToAge).contains(age) ? loanFirstTeamStarts : nil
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

    public static let loanLeagueAssumed =
        "His loan club's league is not set: his starts are measured against the bar, and the league is kept for the "
            + "Loan record."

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

    /// Said on a stalled player's loan-out advice: 7 players went to a new loan club while this tool called them stalled,
    /// up to 1 July 2033, and none then grew 3 or more (docs/Research/fm27-loans-by-league-in-the-save.md, section 7).
    public static let loanStalled =
        "His growth has stalled: in your save a new loan club restarted none of 7 such players."

    /// Said on a stalled player's last loan (`LoanOutAdvice.lastLoanBy`).
    static func loanLastLine(_ decideBy: Day) -> String {
        "This is his last loan: sell him if he has not grown by \(fullDay(decideBy))."
    }

    /// A running loan's lines: the check, what the save showed of too few starts when he is behind and young, another
    /// loanee sharing his place, then the league being assumed, the start assumed, and a listed league gone.
    /// A loanee to recall (16 December 2026): which eleven and slot he would make, then when he can be recalled.
    public static func loanRecallLines(_ recall: LoanRecall) -> [String] {
        let position = PositionText.plain(recall.slot)
        let lead: String
        switch recall.eleven {
        case .first: lead = "Recall him at the next chance: he would make your first eleven at \(position)."
        case .second:
            lead = "Recall him at the next chance: he would make your second eleven at \(position)"
                + (recall.incumbent.map { ", where \($0) gets his matches now." } ?? ".")
        }
        let when: String
        switch recall.timing {
        case .openUntil(let day): when = "A recall window is open until \(fullDay(day)), if the loan allows it."
        case .opensOn(let day): when = "The next recall window opens on \(fullDay(day)), if the loan allows it."
        case .noWindowBeforeLoanEnds: when = "No recall window opens before his loan ends: he returns at the end of the season."
        }
        return [lead, when]
    }

    /// A loan whose player has not risen for two months of play: since when, what the owner's save showed of such
    /// spells, when he can be recalled (left out with `behind`, for a loan whose other lines already say it) and what he
    /// is likely to gain by the day loans are measured to (30 April), which is left out once that day has passed.
    public static func loanFlatLines(_ flat: LoanFlatSpell, behind: Bool) -> [String] {
        var lines = ["No rise in his ability for \(flat.days) days of play, since \(fullDay(flat.since)). In your save a player "
                     + "who had gone two months without one rose in the following month one time in five."]
        if !behind {
            switch flat.recall {
            case .opensOn(let day):
                lines.append("He can be recalled when the window opens on \(fullDay(day)), if the loan allows it.")
            case .openUntil(let day):
                lines.append("He can be recalled now, while the window is open until \(fullDay(day)), if the loan allows it.")
            case .noWindowBeforeLoanEnds:
                lines.append("No window opens before his loan ends.")
            }
        }
        if let by = flat.likelyBy {
            let more = Int(flat.likelyMore.rounded())
            lines.append(more < 1 ? "At that rate he is not likely to gain more by \(fullDay(by))."
                         : "At that rate he is likely to gain about \(more) more by \(fullDay(by)).")
        }
        return lines
    }

    public static func loanCheckLines(_ check: LoanCheck, rules: LoanOutRules) -> [String] {
        var lines = (check.recallToSquad.map(loanRecallLines) ?? []) + [loanCheckLine(check)]
        if check.state == .behind, check.age <= rules.save.value.fewStartsWorseToAge { lines.append(loanFewStarts(rules: rules)) }
        // A loan behind its starts, or one to recall to the squad, has already said when he can be recalled.
        if let flat = check.flat { lines += loanFlatLines(flat, behind: check.state == .behind || check.recallToSquad != nil) }
        lines += check.sharedWith.map { loanSharedPlace($0, club: check.club) }
        if check.leagueAssumed { lines.append(loanLeagueAssumed) }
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

    /// "Ask for: central midfield, as Midfield Playmaker.", and the target he has still to learn.
    public static func loanAskLines(_ ask: LoanAsk) -> [String] {
        var lines = ["Ask for: \(PositionText.plain(ask.position))\(ask.role.map { ", as \($0)" } ?? "")."]
        if let target = ask.notLearnt {
            lines.append("His target is \(PositionText.plain(target.position)), where he is only \(target.familiarity): train it "
                + "before he goes, since loans hardly ever teach a position.")
        }
        return lines
    }

    /// A row's lines, in order, for the Loans tab and the command line: to loan out, the heading, the league the game
    /// names for him, the aim with its status and starts, the fallback with its starts (and the status when there is no
    /// aim), what to ask the club for (`ask`), then the save's sentences, England and home-grown, and renewing first; better staying, the reason.
    public static func loanLines(_ advice: LoanOutAdvice, rules: LoanOutRules, monthsOrFewer: Int,
                                 ask: LoanAsk? = nil) -> [String] {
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
            lines += [loanHeading(englandOnly: advice.englandOnly, growingToSell: advice.growingToSell),
                      loanGameLeagueLine(ownTier: advice.ownTier, rules: rules)]
            if let aim = advice.aim, !aim.options.isEmpty {
                lines += [loanAimLine(aim), loanStatusLine] + starts(aim)
            }
            if let fallback = advice.fallback, fallback.tier != advice.aim?.tier, !fallback.options.isEmpty {
                lines.append(loanFallbackLine(fallback))
                if advice.aim == nil { lines.append(loanStatusLine) }
                lines += starts(fallback)
            }
            if let level = advice.stayOrLoan {
                lines.append(loanLevelWithStaying(level))
                if let young = level.young { lines.append(loanYoungAtHome(young, squad: level.squad)) }
            }
            if let ask { lines += loanAskLines(ask) }
            let save = rules.save.value
            if (save.firstTeamStartsFromAge...save.firstTeamStartsToAge).contains(advice.age) { lines.append(loanFirstTeamStarts) }
            if advice.isStalled { lines.append(loanStalled) }
            if let day = advice.lastLoanBy { lines.append(loanLastLine(day)) }
            if advice.englandOnly {
                if let slot = advice.projectedFirstAt { lines.append(loanEnglandLine(slot: slot)) }
                lines.append(loanHomeGrownWarning)
                if advice.homeGrown == .unknown { lines.append(loanJoinDateUnknown) }
            }
        } else if let reason = advice.stayReason {
            // Kept for his growth: the comparison itself is at hand, which also knows when last season is not on record.
            if case .growsMoreHere = reason, let found = advice.stayOrLoan {
                lines.append("Staying is likely to grow him more: "
                             + stayingAgainstLoan(staying: found.staying, loan: found.loan, starts: found.starts, league: found.league))
                if let young = found.young { lines.append(loanYoungAtHome(young, squad: found.squad)) }
            } else {
                lines.append(loanStayReason(reason, rules: rules))
            }
            if case .inThePlan = reason, let starts = loanPlanStarts(age: advice.age, rules: rules) { lines.append(starts) }
        }
        if advice.renewFirst { lines.append(loanRenewFirst(monthsOrFewer: monthsOrFewer)) }
        return lines
    }

    /// One decimal, rounded half away from zero; shared by the Loans and Loan fit lines.
    static func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", (value * 10).rounded() / 10)
    }
}
