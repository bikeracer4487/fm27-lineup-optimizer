import Foundation

/// The words a young player's outlook and advice use, written once here: the band names, Player Removal's reach line,
/// the working behind a reach, where he stands at his best slot and whether he gets matches here.
extension AdvisorText {
    public static func name(_ band: ReachBand) -> String {
        switch band {
        case .close: "Close"
        case .onCourse: "On course"
        case .possible: "Possible"
        case .notExpected: "Not expected"
        }
    }

    /// Player Removal's one line from his reach, for his level: "Could pass Smith at left back", naming his best slot
    /// through `names`; with no best slot, against the first team's average: "Could reach the level of the first team".
    /// nil for an outlook with no level.
    public static func reachLine(_ outlook: Outlook, names: (SlotID) -> String) -> String? {
        guard let level = outlook.level else { return nil }
        if let best = outlook.best {
            let position = names(best.slot)
            switch level {
            case .couldPassFirst:
                // `best` always has a first choice who is not him; without one the sentences below apply.
                if let first = best.firstChoice { return "Could pass \(first.name) at \(position)" }
            case .couldMakeSecond: return "Could make the second eleven at \(position)"
            case .couldBeCover: return "Could become cover at \(position), no more"
            case .markedlyLower: return "Not expected to reach the level of the squad at any position"
            }
        }
        // Compared with the first team's average: there is no first choice to pass.
        switch level {
        case .couldPassFirst, .couldMakeSecond: return "Could reach the level of the first team"
        case .couldBeCover: return "Could come close to the level of the first team, no more"
        case .markedlyLower: return "Not expected to reach the level of the first team"
        }
    }

    /// The reason on the planner's development floor: "Young player with room to grow: favoured for minutes (×1.07)",
    /// the factor to two decimals as the other reasons show theirs.
    public static func developmentFloor(_ factor: Double) -> String {
        "Young player with room to grow: favoured for minutes (×\(Display.twoDecimals(factor)))"
    }

    /// The reason on the planner's favour for a player kept at home for the squad plan, at his slot in its first eleven
    /// one season on: "In your first eleven a season on at left back (Squad plan): favoured for matches there (×1.05)".
    public static func plannedSuccessor(at slot: SlotID, factor: Double) -> String {
        "\(plannedFirstEleven(at: slot)): favoured for matches there (×\(Display.twoDecimals(factor)))"
    }

    /// The reason on the planner's successor favour, at a slot where he is expected to pass the first choice: "On course
    /// to pass Smith at left back: favoured for matches there (×1.05)", or "Close to passing Smith at left back: …" when
    /// he is close. `position` is the slot in words; the factor is to two decimals, as the floor's is.
    public static func successor(isClose: Bool, passing rival: String, at position: String, factor: Double) -> String {
        let passing = isClose ? "Close to passing" : "On course to pass"
        return "\(passing) \(rival) at \(position): favoured for matches there (×\(Display.twoDecimals(factor)))"
    }

    /// Said where a player on a youth contract younger than `fromAge` would be marked to loan out, or have loan terms
    /// worked out: he can be sold or released, and loaned out only from that age (the owner's correction of 5 December
    /// 2026; FM27 observation).
    public static func youthContractNotLoaned(fromAge: Int) -> String {
        "A player on a youth contract can be loaned out only from \(fromAge); he can be sold or released."
    }

    /// How his reach was worked out, as a reach figure is never shown without it: "Ability 53, potential 114. At 16 with
    /// Professionalism 13 this tool expects about 21 points a season now, fewer later: could reach about 99."
    /// "now, fewer later" is said only when his estimate's growth falls in a later season (`growthFallsLater`), which
    /// it does in every season but his last, each taking its share of less room. Growth that rounds to nothing is "less
    /// than 1 point a season". A reach that rounds to his potential under a ceiling at his potential is ": could reach
    /// his potential."; a player with no room is "At 22 he is at his potential: this tool expects no more growth."
    /// ("above" when he is past it). Ambition and Determination are not named: they do not move his growth. A Professionalism that
    /// holds him back is said to, as the estimate's flag says ("His Professionalism holds his growth back; mentoring
    /// could change that."), without repeating the pace, which is his room's too. Figures are whole numbers. For a player with a score it
    /// goes on to where his ceiling comes from: "Players with his personality most often stop at 85% or 95% of their
    /// potential (85 or 95)." (left out when no cap has a chance), "This tool takes his ceiling as about 88 (its own
    /// estimate; the score is carried over from FM24).", and when no facilities are typed, "Training facilities are not
    /// set in Settings, so 10 of 20 is used." A player whose growth has stopped gets only his ability and potential and
    /// `stallLine`.
    public static func reachWorking(_ estimate: ReachEstimate) -> String {
        let figures = "Ability \(estimate.current), potential \(estimate.potential)."
        // His growth has stopped: no growth is expected and no cap is likely, so the working says only what stopped it.
        if let stall = estimate.stall { return "\(figures) \(stallLine(stall))" }
        return ([growthWorking(estimate)] + [estimate.roomCounted.map(roomCountedLine)].compactMap { $0 }
                + ceilingSentences(estimate) + [estimate.pausedSince.map { pausedLine(since: $0) }].compactMap { $0 })
            .joined(separator: " ")
    }

    /// For a player who has not risen for six months of play and has more than 20 points of room: his estimate stands.
    public static func pausedLine(since: Day) -> String {
        "His growth has paused: no rise in his readings since \(fullDay(since)). In your save three in four such players "
            + "with more than 20 points of room rose again within a year."
    }

    /// For a player with more room below his potential than a season's growth counts (`GrowthRules.roomCounted`).
    static func roomCountedLine(_ counted: Int) -> String {
        "Only \(counted) points of his room are counted: in your save more room than that did not add to a season."
    }

    /// The working before the ceiling's: his ability and potential, the growth this tool expects and where it leads.
    private static func growthWorking(_ estimate: ReachEstimate) -> String {
        let figures = "Ability \(estimate.current), potential \(estimate.potential)."
        // Past the last growth step there are no seasons ahead.
        guard estimate.bySeason.count > 1 else { return "\(figures) At \(estimate.age) this tool expects no more growth." }
        // No room: he is at his potential or above it, and there is no growth or reach to name.
        if estimate.potential <= estimate.current {
            let place = estimate.potential == estimate.current ? "at" : "above"
            return "\(figures) At \(estimate.age) he is \(place) his potential: this tool expects no more growth."
        }
        let named = "Professionalism \(estimate.professionalism)"
        let expects = "\(figures) At \(estimate.age) with \(named) this tool expects \(pace(estimate, unit: true, later: true))"
        // His path nears his potential without landing on it. Only a ceiling at his potential makes his potential the
        // figure; below it, the figure of his reach is.
        if reachIsHisPotential(estimate) { return "\(expects): could reach his potential." }
        let reach = "\(expects): could reach about \(whole(estimate.reach))."
        guard estimate.professionalismHoldsBack else { return reach }
        // His pace is already said, and it is his room's as much as his Professionalism's: only the cause is added.
        return "\(reach) His Professionalism holds his growth back; mentoring could change that."
    }

    /// His path nears his potential without landing on it: under a ceiling at his potential, a reach that rounds to his
    /// potential is said as his potential, in his working and in why he falls short of a rival.
    private static func reachIsHisPotential(_ estimate: ReachEstimate) -> Bool {
        estimate.ceiling >= Double(estimate.potential) && whole(estimate.reach) >= estimate.potential
    }

    /// The growth this tool expects of him this season, for the working ("about 13 points a season now, fewer later")
    /// and, without the unit, for the standing ("about 13 a season now, fewer later"). Under half a point rounds to
    /// none: it is said as "less than 1", never "about 0", and is too small to say it falls. "now, fewer later" is
    /// said with `later` when a later season grows less (`growthFallsLater`).
    private static func pace(_ estimate: ReachEstimate, unit: Bool, later: Bool) -> String {
        guard whole(estimate.seasonGrowth) >= 1 else { return "less than 1\(unit ? " point" : "") a season" }
        let amount = unit ? points(estimate.seasonGrowth) : "\(whole(estimate.seasonGrowth))"
        return "about \(amount) a season\(later && estimate.growthFallsLater ? " now, fewer later" : "")"
    }

    /// Where the ceiling came from, for a player with a score: the caps players with his personality most often stop
    /// at (none when none has a chance), the ceiling this tool takes, and, when the facilities were not typed, the level
    /// used instead. Empty for a player with no score.
    private static func ceilingSentences(_ estimate: ReachEstimate) -> [String] {
        guard estimate.score != nil else { return [] }
        var sentences: [String] = []
        let caps = estimate.likelyCaps
        if !caps.isEmpty {
            let shares = caps.map { "\(whole($0.share * 100))%" }.joined(separator: " or ")
            let abilities = caps.map { "\(whole($0.ability))" }.joined(separator: " or ")
            sentences.append("Players with his personality most often stop at \(shares) of their potential (\(abilities)).")
        }
        sentences.append("This tool takes his ceiling as about \(whole(estimate.ceiling)) (its own estimate; the score is carried over "
                         + "from FM24).")
        if let level = estimate.assumedFacilities {
            sentences.append("Training facilities are not set in Settings, so \(level) of 20 is used.")
        }
        return sentences
    }

    /// His growth has stopped, as his kept readings show: "His growth seems to have stopped at 85% of his potential: no
    /// growth in his readings since 7 May 2026 (this tool's estimate; the caps are FM27, read from save files)." at a
    /// cap, and between caps "His growth seems to have stopped: he is above the 75% cap and has not grown in his
    /// readings since 7 May 2026 (this tool's estimate; the caps are FM27, read from save files)."
    public static func stallLine(_ stall: GrowthStall) -> String {
        let cap = "\(whole(stall.capShare * 100))%", since = fullDay(stall.since)
        if stall.isAtCap {
            return "His growth seems to have stopped at \(cap) of his potential: no growth in his readings since \(since) "
                + "(this tool's estimate; the caps are FM27, read from save files)."
        }
        return "His growth seems to have stopped: he is above the \(cap) cap and has not grown in his readings since "
            + "\(since) (this tool's estimate; the caps are FM27, read from save files)."
    }

    /// Said beside the Training facilities field in Settings: where to read it.
    public static var trainingFacilitiesHelp: String {
        "Read it in FMRTE's club view, from 1 to 20. It sets how far young players' ability is likely to grow, which "
            + "this tool estimates; until it is typed, \(EngineParameters.fm27.growthRules.value.neutralFacilities) is used."
    }

    /// Said when what was typed in the Training facilities field is not a whole number from 1 to 20.
    public static func trainingFacilitiesRefused(_ typed: String) -> String {
        "Training facilities must be a whole number from 1 to 20, not \(typed)."
    }

    /// Where he stands at his best slot: "Needs about 14 more ability points to match Smith at left back; this tool
    /// expects about 12 a season now, fewer later. On course." (his pace in the working's words, `pace`), with " Smith is 31." for a first choice the engine names with his age
    /// (`Rival.isAgeNamed`) and " Smith is 20 and
    /// still growing." for one compared at his own reach. It then says why he cannot pass the first choice when his
    /// ability decides it (`fallsShortLine`: " His potential, 72, is below Matthew Lusty's ability, 83."), or else, when
    /// he would pass the first choice but a second choice who overtakes them both stays ahead of him, " Billie Tourle is
    /// 17 and expected to pass Matthew Lusty there first." Begins "First choice at striker." at a slot he is first choice
    /// at; when that slot's words are his best slot's (two defensive midfield slots), that is all it says. nil when he
    /// is first choice nowhere and has no slot with a first choice to pass. A stalled player's sentence leaves out "this tool
    /// expects about N a season"; where the band is Possible but his ceiling (or, stalled, his ability) is below the first
    /// choice's ability it says "Possible only if his growth is not capped: his likely ceiling, about 82, is below Smith's
    /// ability, 83." ("Possible only if he grows again: his ability, 75, is below Smith's ability, 83." when stalled), in
    /// place of "Possible." and of both the fall-short and the second-choice sentences.
    public static func standing(_ outlook: Outlook, names: (SlotID) -> String) -> String? {
        var parts: [String] = []
        let home = outlook.slots.first(where: \.isFirstChoice).map { names($0.slot) }
        if let home { parts.append("First choice at \(home).") }
        if let best = outlook.best, names(best.slot) != home, let first = best.firstChoice,
           let needed = best.pointsNeeded, let band = best.band {
            let need = needed == 0 ? "Needs no more ability points"
                : "Needs about \(needed) more ability \(needed == 1 ? "point" : "points")"
            // A stalled player is not expected to grow, so the sentence does not say how much.
            let growth = outlook.estimate.stall == nil
                ? "; this tool expects \(pace(outlook.estimate, unit: false, later: true))" : ""
            var sentence = "\(need) to match \(first.name) at \(names(best.slot))\(growth). "
                + "\(bandSentence(band, outlook.estimate, of: first))"
            if first.compared > first.rating {
                sentence += " \(first.name) is \(first.age) and still growing."
            } else if first.isAgeNamed {
                sentence += " \(first.name) is \(first.age)."
            }
            // The sentence for a Possible that his ceiling or his stall limits already says his figure is below the first
            // choice's ability, and no second choice "expected to pass him first" belongs after it.
            let limited = isLimitedPossible(band, outlook.estimate, of: first)
            if !limited, let short = fallsShortLine(outlook.estimate, of: first) {
                sentence += " " + short
            } else if !limited, let second = best.secondChoice, Development.overtakes(second, first),
                      best.reachRating >= first.compared, best.level != .couldPassFirst {
                // He would pass the first choice, but the second choice gets there first and stays ahead of him.
                sentence += " \(second.name) is \(second.age) and expected to pass \(first.name) there first."
            }
            parts.append(sentence)
        }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    /// The band as a sentence: its name, or for Possible where his ceiling is below the first choice's ability, that it
    /// is possible only if his growth is not capped (`Development.band` counts his potential, not his ceiling), or, for a
    /// player whose growth has stopped, only if he grows again.
    private static func bandSentence(_ band: ReachBand, _ estimate: ReachEstimate, of rival: Rival) -> String {
        guard isLimitedPossible(band, estimate, of: rival) else { return "\(name(band))." }
        // His ability today is his ceiling when he has stalled; the stall line above says why.
        if estimate.stall != nil {
            return "Possible only if he grows again: his ability, \(estimate.current), is below \(rivalAbility(rival))."
        }
        return "Possible only if his growth is not capped: his likely ceiling, about \(whole(estimate.ceiling)), is below "
            + "\(rivalAbility(rival))."
    }

    private static func isLimitedPossible(_ band: ReachBand, _ estimate: ReachEstimate, of rival: Rival) -> Bool {
        band == .possible && Development.fallsShort(estimate.ceiling, of: rival)
    }

    /// "Smith's ability, 83", or for a rival who is developing too "the ability Smith could reach, about 95".
    private static func rivalAbility(_ rival: Rival) -> String {
        rival.comparedAbility > Double(rival.ability)
            ? "the ability \(rival.name) could reach, about \(whole(rival.comparedAbility))"
            : "\(rival.name)'s ability, \(rival.ability)"
    }

    /// Why his reach cannot pass `rival` whatever the ratings say, when it cannot (`Development.fallsShort`): "His
    /// potential, 72, is below Matthew Lusty's ability, 83." (when his reach rounds to his potential under a ceiling at
    /// his potential, as his working says it), with "His reach, about 68," when his reach stops short of his potential, "His ability, 25," for a player whose growth has stopped, and "below the ability Smith could reach,
    /// about 95" for a rival who is developing too.
    static func fallsShortLine(_ estimate: ReachEstimate, of rival: Rival) -> String? {
        guard Development.fallsShort(estimate.reach, of: rival) else { return nil }
        // A stalled player's reach is his ability today, which is what is said.
        let his = estimate.stall != nil ? "His ability, \(estimate.current),"
            : reachIsHisPotential(estimate)
            ? "His potential, \(estimate.potential),"
            : "His reach, about \(whole(estimate.reach)),"
        return "\(his) is below \(rivalAbility(rival))."
    }

    /// "He has started 1 of the last 9 matches here.", with "he could play in" when some were left out because he was
    /// injured or not yet at the club; when they are not counted, or none is confirmed, that too few are. Counted over
    /// a whole season (`MatchesHere.since`): "He has started 35 of your 67 matches since 1 Aug 2034, not counting
    /// friendlies."
    public static func matchesHere(_ matches: MatchesHere) -> String {
        guard matches.isCounted, matches.matches > 0 else { return tooFewToCount }
        if let since = matches.since {
            let counted = matches.missed > 0 ? "the \(matches.matches) matches he could play in" : "your \(matches.matches) matches"
            return "He has started \(matches.starts) of \(counted) since \(fullDay(since)), not counting friendlies."
        }
        return "He has started \(matches.starts) of the last \(matches.matches) "
            + "\(matches.matches == 1 ? "match" : "matches") here"
            + (matches.missed > 0 ? " he could play in" : "") + ", not counting friendlies."
    }

    /// The lines that show a young player's outlook and advice, in order: how his reach was worked out, where he stands
    /// at his best slot when he has a standing, whether he gets matches here when that line adds something, and why the
    /// action, each ending with a full stop. The matches line is shown for a player kept to play, loaned for matches or
    /// kept to develop, except where the why already says his starts were not counted (a second choice kept to play, or
    /// too few matches confirmed) or where matches do not come into it (kept to develop at his age). Positions are named
    /// through `names`. Empty for a player without an outlook.
    public static func youngLines(_ advice: RemovalAdvice, names: (SlotID) -> String) -> [String] {
        guard let outlook = advice.outlook else { return [] }
        var lines = [reachWorking(outlook.estimate)]
        if let standing = standing(outlook, names: names) { lines.append(standing) }
        let basis = advice.matchesHere?.basis
        let showsMatches: Bool
        switch advice.action {
        case .play: showsMatches = basis != .solidSecondChoice
        case .loanForMatches: showsMatches = basis != .tooFewConfirmed
        case .develop: showsMatches = basis != .tooFewConfirmed
        case .release, .terminate, .sell, .monitor, .keep: showsMatches = false
        }
        if showsMatches, let matches = advice.matchesHere { lines.append(matchesHere(matches)) }
        // Every line here is a sentence; a why written for the table without a full stop gains one.
        let reason = why(advice.action, for: advice)
        lines.append(reason.hasSuffix(".") ? reason : reason + ".")
        return lines
    }

    /// Why a young player is kept to develop, for `why(_:for:)`. When his starts were not counted (`basis` is too few
    /// confirmed), it says he has no solid place in the elevens, not that he is not getting matches.
    /// `plannedAt` is his slot in the squad plan's first eleven a season on, for `.inThePlan`.
    static func whyDevelop(_ reason: KeepReason?, _ basis: MatchesHereBasis?, plannedAt: SlotID? = nil) -> String {
        let uncounted = startsNotCounted(basis)
        switch reason {
        case .stayingBetter?: return "Staying is better for his growth: see Loans."
        case .inThePlan?:
            // Player Removal gives the reason only with his slot; without one the place is left out.
            return (plannedAt.map(plannedFirstEleven(at:)) ?? "In your first eleven a season on (Squad plan)")
                + ": keep him and play him."
        case .youthContract?:
            return uncounted
                ? "He has no solid place in the first or second eleven, and is too young to be loaned out on a youth "
                    + "contract. " + tooFewToCount
                : "He is not getting matches here, and is too young to be loaned out on a youth contract."
        case .shortContract?:
            return uncounted
                ? "He has no solid place in the first or second eleven: renew his contract before a loan. " + tooFewToCount
                : "He is not getting matches here: renew his contract before a loan."
        case .onLoan?: return "He is worth developing and is out on loan: see Loans for how his loan is going."
        // Player Removal gives every advice to develop a reason; one built without is said plainly.
        case nil: return "He is worth developing here."
        }
    }

    /// Why a young player is loaned for matches, read from `basis` as `whyDevelop` reads it, pointing to the Loans tab
    /// for where and on what terms.
    static func whyLoanForMatches(_ basis: MatchesHereBasis?) -> String {
        let reason = startsNotCounted(basis)
            ? "He is worth developing and has no solid place in the first or second eleven: a loan gives him matches. "
                + tooFewToCount
            : "He is worth developing and is not getting matches here: a loan gives him matches."
        return reason + " See Loans for where and on what terms."
    }

    /// Why a player growing to sell is kept to develop or loaned, for `why(_:for:)`: "He is growing about 9.4 a season
    /// and will not make your team: keep him growing to sell. …". Nil for any other action, or to develop with no reason.
    public static func whyGrowingToSell(_ action: RemovalAction, keepReason: KeepReason?, growth: Double,
                                       shown: Bool = false) -> String? {
        let growing = shown ? "He has grown \(shownFigure(growth)) in the past year"
            : "He is growing about \(growthFigure(growth)) a season"
        let opening = growing + " and will not make your team: "
        let keep = "keep him growing to sell. "
        switch action {
        case .develop:
            switch keepReason {
            case .youthContract?: return opening + keep + "He is too young to be loaned out on a youth contract."
            case .stayingBetter?: return opening + keep + "Staying is better for his growth: see Loans."
            case .shortContract?: return opening + keep + "Renew his contract before a loan."
            case .onLoan?: return opening + keep + "He is out on loan: see Loans for how his loan is going."
            // A player of the plan's first eleven is never growing to sell.
            case .inThePlan?, nil: return nil
            }
        case .loanForMatches:
            return opening + "a loan gives him the matches to grow before a sale. See Loans for where and on what terms."
        case .release, .terminate, .sell, .monitor, .play, .keep: return nil
        }
    }

    /// Why a stalled player given one more loan is loaned or kept, for `why(_:for:)`; nil for any other action.
    static func whyLastLoan(_ action: RemovalAction, keepReason: KeepReason?, _ last: LastLoan) -> String? {
        let sell = "sell him if he has not grown by \(fullDay(last.decideBy))."
        let another = "His growth has stalled, and another loan gives him a new chance to grow: "
        switch action {
        case .loanForMatches: return another + sell + " See Loans for where and on what terms."
        case .develop:
            switch keepReason {
            case .onLoan?:
                return last.hasBegun ? "His growth has stalled and this is his last loan: " + sell : another + sell
            case .youthContract?:
                return "His growth has stalled, and he is too young to be loaned out on a youth contract: " + sell
            case .shortContract?: return "His growth has stalled. Renew his contract before a last loan: " + sell
            // A player of the plan's first eleven gets no last loan.
            case .inThePlan?: return nil
            case .stayingBetter?, nil: return "His growth has stalled, and a loan would not help him (see Loans): " + sell
            }
        case .release, .terminate, .sell, .monitor, .play, .keep: return nil
        }
    }

    /// Added to the reach line of a player the squad plan has in its first eleven a season on though his reach says
    /// cover at best or less, and to the wage line of one paid twice his limit who is not otherwise still developing.
    static let notCountedForThePlan = ": not counted against him, as the squad plan has him in your first eleven"

    /// Player Removal's line for such a player: "In your first eleven a season on at left back (Squad plan), so he is
    /// developed for the team."
    static func developedForThePlan(at slot: SlotID) -> String {
        plannedFirstEleven(at: slot) + ", so he is developed for the team."
    }

    /// Added to the reach line of a stalled player given one more loan: ": not counted against him until 1 Jan 2034,
    /// his last chance to grow".
    static func notCountedOnLastLoan(_ last: LastLoan) -> String {
        ": not counted against him until \(fullDay(last.decideBy)), his last chance to grow"
    }

    /// "January".
    static func monthName(_ day: Day) -> String {
        ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November",
         "December"][day.month - 1]
    }

    /// Added to the reach line of a player growing to sell, whose reach is not counted against him: ": not counted
    /// against him while he grows about 9.4 a season, to sell later".
    /// With `shown`, the growth is his readings': ": not counted against him while he grows (10 points in the past year), to
    /// sell later".
    static func notCountedWhileGrowing(_ growth: Double, shown: Bool = false) -> String {
        shown ? ": not counted against him while he grows (\(shownFigure(growth)) in the past year), to sell later"
            : ": not counted against him while he grows about \(growthFigure(growth)) a season, to sell later"
    }

    /// Growth his readings show, in whole points: "10 points".
    static func shownFigure(_ growth: Double) -> String { "\(Int(growth)) points" }

    /// A growth over a season to one decimal, rounded down so a growth just under a line never reads as at it, with
    /// `LoanOut.growthNoise` so one that is at it does: "9.4".
    static func growthFigure(_ growth: Double) -> String {
        String(format: "%.1f", (growth * 10 + LoanOut.growthNoise * 10).rounded(.down) / 10)
    }

    private static let tooFewToCount = "Too few matches he could play in are confirmed to count his starts."

    /// His starts were not counted: too few matches confirmed, and no solid place to decide it for him.
    private static func startsNotCounted(_ basis: MatchesHereBasis?) -> Bool {
        switch basis {
        case .tooFewConfirmed?: true
        case .firstChoice?, .startedEnough?, .startedTooFew?, .solidSecondChoice?, nil: false
        }
    }

    /// Why a young player is kept to play, from what decided that he gets his matches here; one not worth developing
    /// (`isWorthDeveloping` false) is also told that he keeps the place until the squad has someone better.
    static func whyPlay(_ basis: MatchesHereBasis?, isWorthDeveloping: Bool) -> String {
        let reason: String
        switch basis {
        case .firstChoice?: reason = "He is first choice here."
        case .startedEnough?: reason = "He is getting his matches here."
        case .solidSecondChoice?:
            reason = "He is second choice here, and too few matches he could play in are confirmed to count his starts."
        // Player Removal keeps a player to play only on the three above; an advice built otherwise is said plainly.
        case .startedTooFew?, .tooFewConfirmed?, nil: return "Nothing here says he should go"
        }
        return isWorthDeveloping ? reason : reason + " He keeps the place until the squad has someone better there."
    }

    /// Why a player is watched; a player without an outlook keeps the general sentence. One not worth developing
    /// (`isWorthDeveloping` false) is told how far his reach goes, from `level`, his outlook's level; needed for cover, he
    /// is told he stays until the squad has someone better, since he is never considered for a loan.
    static func whyWatch(_ reason: WatchReason?, level: ReachLevel?, isWorthDeveloping: Bool) -> String {
        let general = "Not enough against him to act: watch how he does"
        switch reason {
        case .neededForCover?:
            return isWorthDeveloping
                ? "He is needed as cover here, so a loan would leave the squad short."
                : "He is needed as cover here: he stays until the squad has someone better there."
        case .notWorthDeveloping?:
            switch level {
            case .couldBeCover?: return "This tool expects him to become cover at best: watch how he does."
            case .markedlyLower?: return "This tool does not expect him to reach the level of the squad: watch how he does."
            // Player Removal watches a player for this reason only at the two levels above; one built otherwise is said
            // plainly.
            case .couldPassFirst?, .couldMakeSecond?, nil: return general
            }
        case nil: return general
        }
    }

    /// A figure rounded to the nearest whole number.
    private static func whole(_ x: Double) -> Int { Int(x.rounded()) }

    /// "13 points", "1 point".
    private static func points(_ x: Double) -> String {
        let n = whole(x)
        return n == 1 ? "1 point" : "\(n) points"
    }
}

extension AdvisorText {
    /// What a player's kept readings show of his ability, at any age: "His ability has risen 3 since 12 Sep 2029, last
    /// on 4 Feb 2030."; "No rise in his ability since 4 Jun 2029: 121 then and now." (or "123 then, 121 now."); "His ability is 4 below his best,
    /// 125 on 4 Jun 2029."; that he is at his potential; that the readings are too short to say; or that none are kept.
    public static func abilityRecordLine(_ record: AbilityRecord) -> String {
        switch record {
        case .unknown:
            return "No readings of his ability are kept yet."
        case .atPotential(let ability):
            return "He is at his potential ability, \(ability): there is no room to rise."
        case .rising(let points, let since, let lastRise):
            return "His ability has risen \(points) since \(fullDay(since)), last on \(fullDay(lastRise))."
        case .tooShort(let days):
            let months = days / 30
            let span = months == 0 ? "less than a month" : "only \(months) month\(months == 1 ? "" : "s")"
            // Six months or more are too short only for the close season in them.
            let uncounted = months >= 6 ? " once June and July are left out" : ""
            return "His readings cover \(span), too short\(uncounted) to say whether he is still improving."
        case .falling(let best, let bestDay, let below):
            return "His ability is \(below) below his best, \(best) on \(fullDay(bestDay))."
        case .flat(let ability, let was, let since):
            let figures = was == ability ? "\(ability) then and now" : "\(was) then, \(ability) now"
            return "No rise in his ability since \(fullDay(since)): \(figures)."
        }
    }
}
